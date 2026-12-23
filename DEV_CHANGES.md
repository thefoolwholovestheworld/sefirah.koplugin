# DEV_CHANGES — journal des modifications en cours

Ce fichier est la **source unique** des notes de version. Il ne s'écrit pas tout seul : chaque
modification (ajout, correction, changement) doit y recevoir une entrée AU MOMENT où elle est faite.
Au moment de publier, on en tire le `CHANGELOG.md` (FR + EN) sans rien redécouvrir dans le code.

## Règles (pour Claude et pour le développeur)
1. Avant de toucher au code : lire ce fichier. Après chaque modification : ajouter une entrée ci-dessous.
2. Une entrée = un changement visible pour l'utilisateur. Pas d'entrée pour un refactor invisible.
3. Les textes FR et EN sont déjà rédigés dans le style du `CHANGELOG.md` (gras sur le nom, une ligne).
4. `Statut` doit être honnête : « code vérifié » (relu dans le code), « NON testé sur liseuse », ou « À CONFIRMER ».
5. Ne jamais supprimer le dossier `extensions/` du zip : seulement son contenu `*.lua` (garder `.gitkeep`).
6. Penser aux endroits où la version est codée : `_meta.lua` ET `main.lua` (`_G.SEFIRAH_VERSION`).
7. Sources (Hub) : les fichiers `extensions/*.lua` ne sont pas livrés avec le plugin ; une correction de source
   se publie sur Sefirah Source Hub (le noter dans « Fichiers »).
8. À la publication : copier les entrées dans `CHANGELOG.md`, puis vider la section « En cours ».

## Format d'une entrée
```
### [Nouveauté | Correction | Changement]
- FR: **Titre** : phrase.
- EN: **Title**: sentence.
- Origine: issue #N / Reddit / rapport du développeur / déduit du code
- Fichiers: chemins touchés
- Statut: code vérifié | NON testé sur liseuse | À CONFIRMER
```

---

# En cours : v1.8.1

## Corrections

### [Nouveauté]
- FR: **Blocage du contenu +18 (activé par défaut)** : les œuvres pour adultes sont masquées de Parcourir et de la recherche (toutes les extensions). Une œuvre est jugée adulte si la source la marque ainsi, ou si son titre, ses genres ou ses tags contiennent un terme comme « 18+ », « R-18 », « adult », « hentai », « smut », « nsfw », « mature ». Une page entièrement masquée n'arrête pas la liste : la suivante est chargée. Les sites qui ont un filtre « adulte » (Madara avec recherche avancée, ScrollersPub, LNCrawler) reçoivent aussi « sans contenu adulte ». Réglage : Paramètres › « Bloquer le contenu +18 » (désactiver demande une confirmation). La Bibliothèque n'est pas filtrée. Les sources MangaThemesia et Madara (Asia Lotus, Ragnarok Scanlation, Inmortal Scan…) dont les cartes n'ont pas de genres sont vérifiées sur la fiche de chaque œuvre (genres), 8 fiches à la fois en parallèle ; le verdict est gardé sur la liseuse (sefirah/adult_cache.lua), donc une œuvre n'est lue qu'une fois. Filtre strict : une fiche illisible reste masquée (et sera relue). Sur MangaThemesia, les genres adultes du site sont aussi exclus de la requête (genre[]=-slug). « ecchi » fait partie des termes. Termes lus sans accents (« Erótico »), avec l'espagnol et le portugais.
- EN: **18+ content blocking (on by default)**: adult titles are hidden from Browse and search (all extensions). A title counts as adult if the source flags it, or if its title, genres or tags contain a term such as "18+", "R-18", "adult", "hentai", "smut", "nsfw", "mature". A fully hidden page does not stop the list: the next one is loaded. Sites with an "adult" filter (Madara with advanced search, ScrollersPub, LNCrawler) also get "no adult content". Setting: Settings › "Block 18+ content" (turning it off asks for confirmation). The Library is not filtered. MangaThemesia and Madara sources (Asia Lotus, Ragnarok Scanlation, Inmortal Scan…) whose cards have no genres are checked on each title's page (genres); 8 pages are read at a time in parallel; the verdict is kept on the e-reader (sefirah/adult_cache.lua), so a title is only read once. Strict filter: an unreadable page stays hidden (and is retried). On MangaThemesia, the site's adult genres are also excluded from the request (genre[]=-slug). "ecchi" is one of the terms. Terms are matched without accents ("Erótico"), with Spanish and Portuguese.
- Origine: demande du développeur ; capture de la liseuse (Asia Lotus affichait encore des œuvres +18)
- Fichiers: core/adult.lua (nouveau, liste de termes `TERMS`, `filterDeep`, cache), core/mangathemesia.lua et core/madara.lua (`adultDeep = true`), sefirah_settings.lua (`adult_filter = true`), ui/browse.lua (liste + recherche globale), ui/settings_dialog.lua, core/madara.lua, extensions/scrollerspub.lua et extensions/lncrawler.lua (à publier sur Sefirah Source Hub), main.lua (REQUIRED_FILES), locales/en.lua
- Statut: détection testée en Lua hors KOReader (13 cas : drapeaux, titre, genres, tags, faux positifs comme « Adulthood ») ; syntaxe vérifiée ; écran Paramètres et Parcourir NON testés sur liseuse. À CONFIRMER : la vérification sur la fiche ajoute une requête par œuvre inconnue, en parallèle (Parcourir est plus lent la première fois ; les genres lus sont écrits dans le journal KOReader, ligne « Sefirah/Adult ») ; l'exclusion genre[]=-slug côté site n'est pas vérifiée sur le vrai site ; elle ne couvre pas les autres sources (NovelFire, Royal Road…) dont les cartes n'ont pas de genres : seuls le titre ou un drapeau du site les bloquent. Un site qui n'étiquette pas ses genres adultes laisse passer.

### [Correction]
- FR: **Manhwa : lecture en bande continue** : les images du chapitre s'enchaînent sans coupure. Toucher l'écran (hors centre) ou glisser vers le haut / la gauche descend ; glisser vers le bas remonte. Un toucher ne fait plus jamais reculer (avant, la moitié haute de l'écran revenait en arrière et on passait de la page 4/15 à la 3). Le n° de page est celui de l'image en haut de l'écran ; tout en bas = dernière page (« lu »). Mode AUTO : bande si au moins un tiers des images sont hautes ; MANHWA : toujours ; MANGA : page par page comme avant. Appui long / écarter = gros plan sur une image, un toucher revient à la bande. Un toucher sur le côté (30 % gauche / droite) descend d'un écran entier, au centre de 85 %.
- EN: **Manhwa: continuous strip reading**: the chapter's images are chained without breaks. Tap (outside the centre) or swipe up / left to go down; swipe down to go back up. A tap never goes backwards any more (before, the top half of the screen went back, so page 4/15 jumped to 3). The page number is the image at the top of the screen; the very bottom counts as the last page ("read"). AUTO mode: strip if at least a third of the images are tall; MANHWA: always; MANGA: page by page as before. Long press / spread = close-up on one image, a tap returns to the strip. A tap on the side (30 % left / right) scrolls a full screen, in the middle 85 %.
- Origine: demande du développeur
- Fichiers: ui/imagereader.lua (_buildStrip, scroll, _clampScroll, gros plan « solo », taps / swipes)
- Statut: logique testée avec un faux KOReader (Lua, images synthétiques : défilement, fin de chapitre, n° de page monotone) ; NON testé sur liseuse. À CONFIRMER : fluidité du rafraîchissement e-ink, mémoire sur de très longues images, gros plan par appui long en mode bande.


### [Changement]
- FR: **Images/GIF des commentaires : pleine taille et plus grandes** : l'image jointe est maintenant téléchargée en pleine taille quand elle pèse moins de 500 Ko (la miniature sert de repli), puis affichée jusqu'à 90 % de la largeur et 50 % de la hauteur de l'écran, au lieu d'une miniature agrandie et floue. Les commentaires lus depuis le cache hors-ligne téléchargent aussi leurs images si le Wi-Fi est déjà connecté.
- EN: **Comment images/GIFs: full size and larger**: the attached image is now downloaded at full size when it weighs less than 500 KB (the thumbnail is the fallback), then shown up to 90% of the screen width and 50% of its height, instead of a blurry enlarged thumbnail. Comments read from the offline cache also download their images when Wi-Fi is already connected.
- Origine: capture de la liseuse : le GIF agrandi reste petit et flou
- Fichiers: core/avatars.lua (`prefetchImages` pleine taille puis repli, `prefetchImagesIfOnline`, `imageUrls` renvoie {primary, fallback}), ui/panel.lua (`appendImageRows`), ui/readerview.lua (chemins « cache hors-ligne »)
- Statut: logique de téléchargement testée avec des modules simulés (pleine taille, repli miniature, un seul essai par session) ; affichage NON testé sur liseuse.

### [Changement]
- FR: **Images/GIF des commentaires plus grands** : l'image jointe est agrandie pour occuper la largeur de la fiche (jusqu'à 40 % de la hauteur de l'écran) au lieu de rester à la taille minuscule de la miniature.
- EN: **Larger comment images/GIFs**: the attached image is enlarged to fill the card width (up to 40% of the screen height) instead of staying at the tiny thumbnail size.
- Origine: capture de la liseuse : le GIF s'affiche mais petit, avec beaucoup d'espace vide
- Fichiers: core/avatars.lua (`getImage(url, w, h, upscale)`, agrandissement jusqu'à x3), ui/panel.lua (`appendImageRows` : zone 90 % de la largeur × 40 % de la hauteur)
- Statut: syntaxe vérifiée, NON testé sur liseuse. Une miniature agrandie est un peu floue (e-ink).

### [Correction]
- FR: **Images/GIF des commentaires absents malgré le rechargement** : les commentaires déjà gardés hors-ligne (fils de paragraphe et commentaires de fin de chapitre) étaient affichés tels quels depuis le cache, donc sans le champ `images` ajouté ensuite. Les anciens caches sont maintenant ignorés (version de format 2) et les commentaires sont re-téléchargés avec leurs images.
- EN: **Comment images/GIFs missing even after reloading**: comments already stored offline (paragraph threads and end-of-chapter comments) were shown as-is from the cache, so without the `images` field added later. Old caches are now ignored (format version 2) and comments are re-downloaded with their images.
- Origine: capture de la liseuse : le commentaire d'Akatsuki (GIF seul) s'affiche sans image, même après avoir retéléchargé le chapitre et actualisé le roman
- Fichiers: core/cache.lua (`COMMENTS_SCHEMA_REV`, clé `__rev` dans le fichier de cache), core/db.lua (`rev = 2` dans le cache des commentaires de chapitre) ; extensions/novelfrance.lua (v1.2.0, pièces jointes `images`) — publiée aussi sur le Hub
- Statut: syntaxe vérifiée, NON testé sur liseuse. À CONFIRMER : la source NovelFrance installée doit être la v1.2.0 (sinon l'API est lue sans les pièces jointes, même avec un cache vidé).

### [Nouveauté]
- FR: **Heure et batterie** affichées en haut de chaque écran de Sefirah.
- EN: **Clock and battery** shown at the top of every Sefirah screen.
- Origine: rapport du développeur
- Fichiers: core/statusbar.lua (nouveau), ui/panel.lua, ui/imagereader.lua
- Statut: NON testé sur liseuse

### [Correction]
- FR: **Recherche par auteur** : fonctionne sur Royal Road, AO3, ZonaTMO, MangaLivre et LNCrawler ; le bouton est masqué pour les sources qui ne la proposent pas.
- EN: **Author search**: works on Royal Road, AO3, ZonaTMO, MangaLivre and LNCrawler; the button is hidden for sources without it.
- Origine: rapport du développeur
- Fichiers: ui/browse.lua, extensions/*.lua (à publier sur Sefirah Source Hub)
- Statut: NON testé sur liseuse

### [Changement]
- FR: **NovelFire** : les longs romans se chargent beaucoup plus vite ; les anciens chapitres s'affichent sous la forme « Chapter N ».
- EN: **NovelFire**: long novels load much faster; older chapters show as "Chapter N".
- Origine: rapport du développeur (Shadow Slave)
- Fichiers: extensions/novelfire.lua (1.6.0, à publier sur Sefirah Source Hub)
- Statut: NON testé sur liseuse

### [Correction]
- FR: **NovelFire** : quand le site est en panne, l'extension passe sur son miroir NovelPhoenix.
- EN: **NovelFire**: when the site is down, the extension switches to its NovelPhoenix mirror.
- Origine: rapport du développeur (erreur 522)
- Fichiers: extensions/novelfire.lua (1.5.0, à publier sur Sefirah Source Hub)
- Statut: NON testé sur liseuse

### [Changement]
- FR: **Toucher le nom de l'extension ramène à son accueil** (toutes les extensions), depuis n'importe quelle page ou recherche, et remet les filtres par défaut.
- EN: **Tap the extension name to go back to its home** (all extensions), from any page or search, and resets the filters.
- Origine: rapport du développeur
- Fichiers: ui/browse.lua
- Statut: NON testé sur liseuse

### [Correction]
- FR: **Parcourir : plus de romans en double, triple…** (toutes les extensions). Parcourir enchaîne jusqu'à 6 pages de la source pour remplir l'écran ; quand un site renvoie la même page au-delà de la dernière (ou répète un titre), le même roman s'affichait plusieurs fois (ex. une recherche à un seul résultat montrait 6 copies). Les titres déjà affichés (pages précédentes ou même page) sont maintenant écartés ; une page qui ne contient que des titres déjà vus est traitée comme la fin des résultats.
- EN: **Browse: no more duplicate novels** (all extensions). Browse chains up to 6 source pages to fill the screen; when a site returns the same page past the last one (or repeats a title), the same novel showed several times (e.g. a one-result search showed 6 copies). Titles already shown (earlier pages or the same page) are now dropped; a page made only of already-seen titles is treated as the end of the results.
- Origine: rapport du développeur (capture de la recherche « el renacimiento » sur Inmortal Scan)
- Fichiers: core/uniq.lua (nouveau), ui/browse.lua
- Statut: module testé en Lua 5.1 hors KOReader (dont le scénario de la capture) ; branchement dans l'écran Parcourir NON testé sur liseuse. La recherche globale dédoublonnait déjà ses résultats.

### [Correction]
- FR: **Sources Madara : synopsis tronqué (Inmortal Scan)** : le synopsis, les genres et le statut sont maintenant lus dans la mise en page personnalisée d'Inmortal Scan ; avant, seule la méta-description coupée (« …Tras… ») s'affichait.
- EN: **Madara sources: truncated synopsis (Inmortal Scan)**: the synopsis, genres and status are now read from Inmortal Scan's custom layout; before, only the site's cut-off meta description was shown.
- Origine: rapport du développeur (capture de la liseuse + HTML de la page)
- Fichiers: core/madara.lua
- Statut: testé sur un extrait réel de la page (Lua 5.1, hors KOReader) ; NON testé sur liseuse. D'autres sites Madara à thème personnalisé peuvent avoir le même défaut.

### [Correction]
- FR: **Chaleur de l'éclairage au doigt** : glisser le long du bord droit ne changeait presque rien sur beaucoup de liseuses (Kobo, Kindle), alors que la bulle affichait un pourcentage élevé. La chaleur se règle maintenant correctement et la bulle affiche la valeur réellement appliquée. Sur les anciennes liseuses sans mélangeur, l'éclairage est allumé au besoin.
- EN: **Warmth by swipe**: swiping along the right edge did almost nothing on many e-readers (Kobo, Kindle) while the bubble showed a high percentage. Warmth is now set correctly and the bubble shows the value actually applied. On older e-readers without a light mixer, the light is turned on when needed.
- Origine: issue #14 (maddovr)
- Fichiers: core/brightness.lua
- Statut: cause = mélange de l'échelle native (0-10 / 0-24) et de l'API publique de KOReader (0-100) ; simulé avec un faux PowerD (échelles 10, 24, 100), NON testé sur liseuse.

## Nouveautés

### [Nouveauté]
- FR: **Images et GIF dans les commentaires** : les commentaires et avis qui portent une pièce jointe (GIF Klipy, image) l'affichent sous le texte, dans les avis, les commentaires de paragraphe et ceux de fin de chapitre. Un commentaire qui ne contient qu'un GIF est maintenant visible. Sur liseuse, un GIF est montré en image fixe (première image) ; toucher l'image l'ouvre en grand. Source NovelFrance (Hub) mise à jour (v1.2.0) ; l'API fournit `attachments` avec `url` et `previewUrl` (miniature plus légère, utilisée à l'écran).
- EN: **Images and GIFs in comments**: comments and reviews with an attachment (Klipy GIF, image) now show it under the text, in reviews, paragraph comments and end-of-chapter comments. A comment containing only a GIF is now visible. On an e-reader a GIF is shown as a still (first frame); tapping the image opens it larger. NovelFrance source (Hub) updated (v1.2.0); the API provides `attachments` with `url` and `previewUrl` (lighter thumbnail, used on screen).
- Origine: demande du développeur (exemple de réponse de /api/comments/chapter/<id>/paragraph/<id> avec un GIF en pièce jointe)
- Fichiers: core/db.lua (cache d'images séparé `comment_images/`, `loadImageCache`/`saveImageCache`/`pruneImages`), core/avatars.lua (`getImage`, `prefetchImages`, `imageUrls`, limite 400 Ko, 24 images décodées en mémoire), ui/panel.lua (`makeImageBlock`, `showImage`, `appendImageRows`), ui/detail.lua (avis), ui/readerview.lua (commentaires de paragraphe et de chapitre) ; Hub : sources/novelfrance.lua (`comment_images`, champ `images`, `review_cache_rev` = 2), manifest.json
- Statut: lecture des pièces jointes testée avec le vrai fichier novelfrance.lua sur l'exemple d'API (GIF seul, image relative, sans pièce jointe) ; le code de l'interface se charge sans erreur de syntaxe mais N'A PAS été exécuté dans KOReader. À CONFIRMER sur liseuse : affichage du bloc image, ouverture au toucher, temps de chargement. Les commentaires de paragraphe déjà en cache n'ont pas d'images tant qu'ils ne sont pas rechargés.

### [Nouveauté]
- FR: **Inventario Oculto : avis et filtres** : l'onglet Avis lit désormais les commentaires WordPress standard de la fiche (auteur, avatar, date, réponses imbriquées), en repli quand le site n'a pas le plugin dlc-*. Filtres de recherche avancée ajoutés (47 genres du site, condition OU/ET, statut, contenu adulte, année). Dates espagnoles (« 29 julio, 2026 ») comprises.
- EN: **Inventario Oculto: reviews and filters**: the Reviews tab now reads the standard WordPress comments of the page (author, avatar, date, nested replies) as a fallback when the site has no dlc-* plugin. Advanced-search filters added (47 site genres, OR/AND condition, status, adult content, year). Spanish dates (\"29 julio, 2026\") are understood.
- Origine: demande du développeur (le site affiche 2 commentaires sur Kagurabachi, onglet Avis vide) ; code HTML de la fiche Kagurabachi et de la page « Fantasy » fourni
- Fichiers: core/madara.lua (wp_comments, repli dans parse_reviews, mois espagnols dans when_to_epoch), extensions/inventariooculto.lua (v0.3.0 : reviews, advanced, genres)
- Statut: analyse des avis testée avec le vrai moteur sur un extrait réel de la fiche (2 avis, auteurs, dates, avatars OK) ; 5 filtres générés (genre ×47, condition, statut, adulte, année) ; NON testé sur liseuse. À CONFIRMER : le site accepte la recherche avancée (/?s=&post_type=wp-manga&genre[]=…) ; son pare-feu renvoie 403 à certains navigateurs.

### [Nouveauté]
- FR: **Inventario Oculto : avis** : l'onglet Avis est activé (option `reviews` du moteur Madara). Il lit les commentaires du plugin « Disqus-like comments » s'ils sont dans la fiche ; sinon l'onglet reste vide.
- EN: **Inventario Oculto: reviews**: the Reviews tab is enabled (Madara engine `reviews` option). It reads the \"Disqus-like comments\" plugin comments if they are in the novel page; otherwise the tab stays empty.
- Origine: demande du développeur (site inaccessible depuis son navigateur : 403)
- Fichiers: extensions/inventariooculto.lua (v0.2.0, `reviews = true`)
- Statut: NON testé ; À CONFIRMER : le site utilise-t-il le plugin dlc-* ? (page d'une fiche non fournie). Ragnarok Scanlation n'est PAS concerné : ses commentaires sont chargés en JavaScript (Crowment), illisibles sur liseuse.

### [Nouveauté]
- FR: **Ragnarok Scanlation : chapitres « Ads »** : les chapitres derrière le parcours publicitaire du site (badge « Ads ») sont masqués de la liste, car une liseuse ne peut pas passer la pub et affichait « Aucune page disponible ». Si l'un d'eux est quand même ouvert, un message explique qu'il faut passer la pub dans un navigateur. Ajout de l'icône de la source.
- EN: **Ragnarok Scanlation: \"Ads\" chapters**: chapters behind the site's ad journey (\"Ads\" badge) are hidden from the list, since an e-reader cannot pass the ad and showed \"No pages available\". If one is opened anyway, a message explains the ad must be passed in a web browser. Source icon added.
- Origine: demande du développeur (captures de la liste et du message d'erreur, page du chapitre 371 fournie)
- Fichiers: core/madara.lua (parse_novel : liste VelnioChaptersUI lue sur les derniers chapitres ; chapter_images : erreur `ad_gate`), ui/mangaopen.lua (message `ad_gate`), locales/en.lua, extensions/ragnarokscanlation.lua (v0.3.0), resources/sources/ragnarokscanlation.png (icône) ; Hub : sources/ragnarokscanlation.lua (autonome), manifest.json, icons/, knowledge.json
- Statut: code Lua chargé sans erreur et motif de lecture de VelnioChaptersUI vérifié sur l'extrait réel de la page ; NON testé sur liseuse. À CONFIRMER : le script est lu sur les 3 derniers chapitres (s'il n'y est pas, aucun chapitre n'est masqué) ; le cache de Sefirah peut garder l'ancienne liste.

### [Nouveauté]
- FR: **Ragnarok Scanlation : filtres** : Parcourir et la recherche proposent maintenant les filtres de la recherche avancée du site : **genres** (39, choix multiple) avec condition « au moins un / tous », **statut** (en cours, terminé, annulé, en pause, à venir ; choix multiple), **contenu adulte** et **année de sortie**, en plus du tri. Nouvelles options `advanced` et `genres` du moteur Madara (désactivées par défaut : les autres sites Madara ne changent pas). Pas de filtre auteur / artiste : les filtres de Sefirah n'ont pas de champ texte.
- EN: **Ragnarok Scanlation: filters**: Browse and search now offer the site's advanced-search filters: **genres** (39, multi-select) with an \"at least one / all\" condition, **status** (ongoing, completed, canceled, on hold, upcoming; multi-select), **adult content** and **release year**, besides sorting. New Madara engine options `advanced` and `genres` (off by default: other Madara sites are unchanged). No author / artist filter: Sefirah filters have no text field.
- Origine: demande du développeur (page de recherche avancée de ragnarokscanlation.org fournie)
- Fichiers: core/madara.lua (adv_query, ADV_FILTERS, options `advanced` / `genres`), extensions/ragnarokscanlation.lua (v0.2.0, liste des genres), locales/en.lua
- Statut: testé en Lua 5.1 hors KOReader (filtres déclarés, adresses générées identiques à celles de la recherche avancée du site : genre[]=…&op=1&status[]=…&adult=…&release=…) ; NON testé sur liseuse ni contre le vrai site. À CONFIRMER : le site a les genres en double (Acción / Action, Aventura / Adventure…) car ce sont des étiquettes distinctes côté site ; les deux listes sont proposées.

### [Nouveauté]
- FR: **Inmortal Scan : onglet Avis** : les commentaires de la fiche (mangas et romans) s'affichent dans l'onglet Avis, avec pseudo, avatar, date (« il y a 13 h » convertie en date), nombre de « 👍 » et réponses indentées sous leur commentaire. La note moyenne du site (ex. ★4.5) apparaît aussi sur la fiche. Nouvelle option `reviews = true` du moteur Madara, activée seulement pour Inmortal Scan (les autres sites Madara n'ont pas ce système de commentaires).
- EN: **Inmortal Scan: Reviews tab**: the comments of the title page (manga and novels) are shown in the Reviews tab, with username, avatar, date ("13 hours ago" converted to a date), 👍 count and replies indented under their parent. The site's average rating (e.g. ★4.5) is also shown on the title page. New Madara engine option `reviews = true`, enabled only for Inmortal Scan (other Madara sites do not use this comment system).
- Origine: demande du développeur (HTML de la fiche « El renacimiento del Demonio Divino »)
- Fichiers: core/madara.lua (parse_reviews, when_to_epoch, note du site, option `reviews`), extensions/inmortalscan.lua (v0.3.0, publié sur Sefirah Source Hub : sources/inmortalscan.lua + manifeste, type « mixed », statut « non vérifié »), resources/sources/inmortalscan.png (icône)
- Statut: testé en Lua 5.1 hors KOReader sur un extrait réel de la fiche (commentaire + réponse imbriquée simulée, note 4,5) ; NON testé sur liseuse. À CONFIRMER : (1) la structure des réponses (`data-depth` > 0) est déduite du code du plugin, la fiche fournie n'avait qu'un commentaire ; (2) seuls les commentaires déjà dans le HTML de la fiche sont lus (pas de « charger plus ») ; (3) le site ne note pas les commentaires : pas d'étoiles par avis.

### [Nouveauté]
- FR: **Extensions mixtes (mangas + romans) : 3e colonne « Mixtes »** à côté de Novels | Mangas (Parcourir et Sources). Une extension « mixte » (`type = "mixed"`) expose deux sources filles, une pour les mangas et une pour les romans : Parcourir ouvre chaque titre avec la bonne, donc le lecteur d'images, le lecteur de texte, la Bibliothèque et les téléchargements fonctionnent sans changement. Première extension mixte : **Inmortal Scan** (mangas `/mg/` et romans `/novelas/`, catalogue et recherche, filtre Type). Avant, ses romans restaient introuvables.
- EN: **Mixed extensions (manga + novels): 3rd "Mixed" column** next to Novels | Mangas (Browse and Sources). A "mixed" extension (`type = "mixed"`) exposes two child sources, one for manga and one for novels: Browse opens each title with the right one, so the image reader, the text reader, the Library and downloads work unchanged. First mixed extension: **Inmortal Scan** (manga `/mg/` and novels `/novelas/`, catalogue and search, Type filter). Before, its novels could not be found.
- Origine: demande du développeur (pages d'Inmortal Scan fournies)
- Fichiers: core/extmgr.lua (sources filles, kindOf/currentKind/kindCounts « mixed »), core/madara.lua (options `novelSub` et `catalog`, filtre Type, texte des chapitres de roman, cartes du catalogue d'Inmortal Scan), core/catalog.lua (le Hub peut annoncer « mixed »), ui/panel.lua (3e colonne), ui/browse.lua et ui/sources.lua (active la colonne), main.lua (ouverture d'un titre avec l'id de sa source fille), extensions/inmortalscan.lua, locales/en.lua
- Statut: testé en Lua 5.1 hors KOReader (vrai ExtMgr, moteur Madara sur des extraits réels du site : catalogue /novelas/, fiche de roman) ; interface (3e colonne) NON testée sur liseuse. À CONFIRMER : (1) le catalogue /mg/ est supposé identique à /novelas/ (page /mg/ non fournie) ; (2) le texte d'un chapitre de roman suit la structure Madara standard (page d'un chapitre non fournie) ; (3) les titres Inmortal Scan déjà ajoutés à la Bibliothèque avant cette version (id « inmortalscan ») sont à rajouter : leur source est maintenant « inmortalscan-manga ».

### [Nouveauté]
- FR: **16 sources de manga en espagnol** : nouveau moteur `core/madara.lua` (thème Madara) et 16 petites extensions. Madara : Dragon Translation, House of Otakus, Inmortal Scan, Inventario Oculto, Kazokuden, Marmota, Ragnarok Scanlation, Taurus Fansub, Yuri Online. MangaThemesia (moteur existant) : Asia Lotus, ByMichi Scan, Cerberus Series, Neko Scans, Rakuen Translations, Uchuujin Projects, Under Translations. Liste, recherche, fiche, chapitres, lecture, adresse modifiable dans Sources › ⚙. Les chapitres payants sont ignorés.
- EN: **16 Spanish manga sources**: new `core/madara.lua` engine (Madara theme) and 16 small extensions. Madara: Dragon Translation, House of Otakus, Inmortal Scan, Inventario Oculto, Kazokuden, Marmota, Ragnarok Scanlation, Taurus Fansub, Yuri Online. MangaThemesia (existing engine): Asia Lotus, ByMichi Scan, Cerberus Series, Neko Scans, Rakuen Translations, Uchuujin Projects, Under Translations. List, search, novel page, chapters, reading, site address editable in Sources › ⚙. Paid chapters are skipped.
- Origine: demande du développeur (sources du plugin LectorIncho, MIT)
- Fichiers: core/madara.lua (nouveau), core/mangathemesia.lua (option `root`, sans effet pour les sites existants ; sert à Cerberus Series dont le site est sous /wp), extensions/{dragontranslation,houseofotakus,inmortalscan,inventariooculto,kazokuden,marmota,ragnarokscanlation,taurusfansub,yurionline,asialotus,bymichiscan,cerberusseries,nekoscans,rakuentranslations,uchuujinprojects,undertranslations}.lua (à publier aussi sur Sefirah Source Hub), locales/en.lua, THIRD_PARTY_NOTICES.md
- Statut: syntaxe et logique vérifiées en Lua 5.1 avec de fausses pages (liste, recherche, fiche, chapitres par POST puis repli sur la fiche, pages, mode archive, option `root`) ; NON testé sur liseuse ni contre les vrais sites. À CONFIRMER : (1) les 16 adresses sont celles données par LectorIncho et peuvent avoir changé ; (2) le POST `ajax/chapters/` est fait avec ssl.https directement (core.net ne fait que des GET), donc sans le contournement DNS ; (3) pas d'icône dans resources/sources/ (icône par défaut) ; (4) sites derrière Cloudflare : message d'erreur seulement.

### [Nouveauté]
- FR: **Classement en cache** : chaque actualisation réussie enregistre le classement (général et hebdo) et les œuvres populaires sur la liseuse. Au démarrage, hors ligne ou si le serveur ne répond pas, la dernière copie s'affiche au lieu d'un écran vide. Une ligne « Dernière actualisation : jj/mm hh:mm » est toujours affichée sous les onglets (classement et œuvres populaires), suivie de « · copie enregistrée » quand on regarde la copie hors ligne. Une actualisation forcée qui échoue ne vide plus les œuvres populaires.
- EN: **Cached leaderboard**: every successful refresh saves the leaderboard (overall and weekly) and the popular works on the e-reader. At startup, offline, or when the server is down, the last copy is shown instead of an empty screen. A "Last refreshed: dd/mm hh:mm" line is always shown under the tabs (leaderboard and popular works), followed by "· saved copy" when viewing the offline copy. A failed forced refresh no longer empties the popular works.
- Origine: demande du développeur
- Fichiers: core/leaderboard.lua, ui/progress.lua, locales/en.lua ; fichier créé sur la liseuse : <réglages KOReader>/sefirah/leaderboard_cache.lua (50 joueurs par période max.)
- Statut: logique testée avec un faux serveur et un faux disque (actualisation, redémarrage, hors ligne, hebdo, changement d'URL, reset) ; la ligne « Dernière actualisation » dans progress.lua n'a PAS été vue à l'écran, NON testé sur liseuse. Le cache est ignoré si l'URL du serveur change et vidé au reset d'XP.

## Informations (pas des changements de code)
- Boutons physiques confirmés par maddovr sur Kobo Libra 2 et Kindle Voyage (issue #16). La Voyage a besoin du patch KOReader `2-voyage-pagekeys` (hors plugin, à ne pas embarquer : il vit dans `koreader/patches/`).
