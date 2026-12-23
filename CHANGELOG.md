# Sefirah v1.9

## Français

### Nouveautés
- **Manhwa en lecture continue** : les images d'un chapitre s'enchaînent sans coupure. On descend en touchant l'écran (un toucher sur le côté descend d'un écran entier) ou en glissant vers le haut ; glisser vers le bas remonte. Un toucher ne fait plus jamais reculer, fini les sauts de la page 4/15 à la 3. L'appui long sur une case et le zoom restent disponibles, et un toucher revient à la bande. Le mode AUTO passe en lecture continue quand au moins un tiers des images sont hautes ; choisis MANHWA dans le menu du lecteur pour la forcer, ou MANGA pour revenir page par page.
- **Blocage du contenu +18** : activé par défaut, il masque les œuvres pour adultes dans Parcourir et la recherche, pour toutes les sources. Les sources de manga en espagnol (Asia Lotus, Ragnarok Scanlation, Inmortal Scan…) sont vérifiées sur les genres de la fiche de chaque œuvre (plusieurs fiches à la fois) ; le résultat est gardé sur la liseuse, donc Parcourir n'est plus lent qu'à la première ouverture. Dans le doute (fiche illisible), l'œuvre reste masquée. Réglage : Paramètres › « Bloquer le contenu +18 » (le désactiver demande une confirmation). La Bibliothèque n'est pas filtrée.
- **Heure et batterie** affichées en haut de chaque écran de Sefirah.
- **Images et GIF dans les commentaires** : les commentaires et avis qui portent une pièce jointe l'affichent sous le texte, dans les avis, les commentaires de paragraphe et ceux de fin de chapitre. Un commentaire qui ne contient qu'un GIF est enfin visible. Sur liseuse, un GIF est montré en image fixe ; toucher l'image l'ouvre en grand.
- **Classement en cache** : le classement (général et hebdo) et les œuvres populaires sont gardés sur la liseuse. Hors ligne ou si le serveur ne répond pas, la dernière copie s'affiche, avec la ligne « Dernière actualisation ».
- **Extensions mixtes (mangas + romans)** : nouvelle colonne « Mixtes » à côté de Novels et Mangas, dans Parcourir et Sources. Première extension concernée : Inmortal Scan, dont les romans restaient introuvables.
- **16 sources de manga en espagnol** : Dragon Translation, House of Otakus, Inmortal Scan, Inventario Oculto, Kazokuden, Marmota, Ragnarok Scanlation, Taurus Fansub, Yuri Online, Asia Lotus, ByMichi Scan, Cerberus Series, Neko Scans, Rakuen Translations, Uchuujin Projects et Under Translations. Liste, recherche, fiche, chapitres et lecture ; l'adresse du site se modifie dans Sources › ⚙. Les chapitres payants sont ignorés.
- **Inmortal Scan : avis** : l'onglet Avis affiche les commentaires de la fiche (pseudo, avatar, date, 👍, réponses indentées) et la note moyenne du site.
- **Inventario Oculto : avis et filtres** : l'onglet Avis lit les commentaires de la fiche, et la recherche avancée propose 47 genres, la condition OU/ET, le statut, le contenu adulte et l'année.
- **Ragnarok Scanlation : filtres** : 39 genres (choix multiple), statut, contenu adulte et année de sortie, en plus du tri.
- **Ragnarok Scanlation : chapitres « Ads »** : les chapitres cachés derrière la publicité du site sont masqués de la liste, car une liseuse ne peut pas passer la pub. Si l'un d'eux est ouvert quand même, un message explique qu'il faut passer la pub dans un navigateur.

### Changements
- **Images et GIF des commentaires plus grands** : l'image est téléchargée en pleine taille quand elle pèse moins de 500 Ko, puis affichée jusqu'à 90 % de la largeur et 50 % de la hauteur de l'écran, au lieu d'une miniature floue.
- **NovelFire** : les longs romans se chargent beaucoup plus vite ; les anciens chapitres s'affichent sous la forme « Chapter N ».
- **Nom de l'extension** : toucher le nom de l'extension ramène à son accueil, depuis n'importe quelle page ou recherche, et remet les filtres par défaut.

### Corrections
- **Parcourir : plus de romans en double** : quand un site répétait un titre ou renvoyait la même page au-delà de la dernière, le même roman s'affichait plusieurs fois (une recherche à un seul résultat en montrait 6).
- **Images et GIF absents des commentaires** : les anciens caches de commentaires sont ignorés et les commentaires sont re-téléchargés avec leurs images.
- **Recherche par auteur** : fonctionne sur Royal Road, AO3, ZonaTMO, MangaLivre et LNCrawler ; le bouton est masqué pour les sources qui ne la proposent pas.
- **NovelFire** : quand le site est en panne (erreur 522), l'extension bascule sur son miroir NovelPhoenix.
- **Inmortal Scan : synopsis tronqué** : le synopsis, les genres et le statut sont maintenant lus en entier.

---

# Sefirah v1.8.1

## Français

### Corrections
- **Chaleur de l'éclairage au doigt** : glisser le long du bord droit ne changeait presque rien sur beaucoup de liseuses (Kobo, Kindle), alors que la bulle affichait un pourcentage élevé. La chaleur se règle maintenant correctement et la bulle affiche la valeur réellement appliquée. Sur les anciennes liseuses sans mélangeur, l'éclairage est allumé au besoin.

### Informations
- **Boutons physiques** : confirmés sur Kobo Libra 2 et Kindle Voyage. Sur Kindle Voyage, il faut aussi installer le patch KOReader `2-voyage-pagekeys` (sans lui, les boutons ne fonctionnent dans aucune partie de KOReader).

## English

### Fixes
- **Warmth by swipe**: swiping along the right edge did almost nothing on many e-readers (Kobo, Kindle) while the bubble showed a high percentage. Warmth is now set correctly and the bubble shows the value actually applied. On older e-readers without a light mixer, the light is turned on when needed.

### Info
- **Physical buttons**: confirmed on Kobo Libra 2 and Kindle Voyage. On the Kindle Voyage you also need to install the KOReader patch `2-voyage-pagekeys` (without it, the buttons don't work anywhere in KOReader).

---

# Sefirah v1.8

## Français

### Nouveautés
- **XP ×10** : toute l'XP est multipliée par 10 pour progresser bien plus vite. Lecture : 50 XP par page et 200 par chapitre (mangas : 20 et 100). Quêtes du jour, de la semaine et du mois : 250 à 5 000 XP. Succès : ×10 aussi. La courbe des niveaux ne change pas (250 XP, puis +75 par palier). Les limites anti-triche du serveur sont multipliées par 10.
- **Royal Road : commentaires des chapitres** : le panneau affiche enfin les commentaires (10 par page, bouton « Charger plus »). Glisser à gauche/droite change de page, glisser vers le bas ferme le panneau.
- **Royal Road : réponses (fils de discussion)** : les réponses s'affichent sous chaque commentaire, avec un décalage visuel (3 niveaux max). Nouveau réglage « Réponses aux commentaires » : toutes, les 3 premières ou aucune.
- **Symbole de téléchargement** : les chapitres téléchargés sont précédés d'un « ↓ » dans la liste, pour voir d'un coup d'œil ceux disponibles hors ligne. Les chapitres exportés en EPUB gardent leur « ⇩ ».
- **Vérifier les chapitres téléchargés** : dans les actions d'un manga, détecte les pages tronquées (zones grises) et les fichiers vides, puis permet de retélécharger uniquement les chapitres abîmés. Pour les romans, vérifie que les chapitres ne sont pas vides.
- **Luminosité et chaleur au doigt** : dans les lecteurs (roman et manga), glisser vers le haut/bas le long du bord gauche règle la luminosité, le long du bord droit la température de couleur (sinon la luminosité aussi). La valeur s'affiche pendant le geste. Désactivable dans Paramètres.
- **Boutons physiques** : les boutons de tourne-page fonctionnent dans les listes et les écrans, et passent au chapitre suivant en fin de chapitre. Support à confirmer sur Kobo Libra / Kindle Signature, Voyage, Oasis.
- **Taille de la grille** : Paramètres › Couvertures › colonnes (2-4) et rangées (1-4), pour la Bibliothèque et Parcourir.
- **Mode liste** : Paramètres › Couvertures › « Mode liste », pour la Bibliothèque et Parcourir (réglages séparés). Une ligne par œuvre avec miniature, source, nombre de chapitres et progression de téléchargement, au lieu de la grille.
- **Indicateur de page** : « Page N / M » (Bibliothèque, saut direct en touchant) et « Page N » (Parcourir). Désactivable.
- **Recherche dans toutes les sources** : tolère « Sailormoon » → « Sailor Moon », les titres partiels et les fautes légères ; meilleurs résultats en premier. « * » accepté.
- **Recherche par auteur** : bouton « Auteur » dans la recherche globale et par source (recherche dédiée sur Royal Road).
- **Filtre de langue** : « Multilingue » devient une catégorie à part (en fin de liste). Les sources multilingues n'apparaissent plus dans chaque langue, seulement quand « Multilingue » est coché.
- **Lectures récentes** : les œuvres lues sans être en bibliothèque apparaissent dans un historique séparé, sans être ajoutées à la Bibliothèque. Sur ta fiche de profil, tu choisis d'afficher tes lectures récentes ou tes livres favoris (Paramètres › Livres du profil). Le profil des autres joueurs montre aussi leurs lectures récentes.
- **Classement** : 15 joueurs sur la première page puis 20 par page (glisser pour changer de page), ouverture plus rapide.
- **Succès rééquilibrés et remis à zéro** : les succès « Difficiles » rapportent désormais 4 000 à 10 000 XP (après le ×10 ci-dessus). Tous les succès (sauf « Niveau 4 » et « Niveau 12 ») sont remis à zéro et peuvent être refaits : leur progression repart de cette mise à jour. L'XP déjà gagnée est conservée. Les objectifs des succès Difficiles sont aussi relevés (par exemple 2 500 chapitres au lieu de 1 000).
- **Quêtes rééquilibrées** : les objectifs grandissent beaucoup plus longtemps (ils s'arrêtaient au niveau 20), y compris ceux des quêtes du mois (jusqu'à ×2). L'XP des quêtes ne diminue pas avec le niveau.
- **Écran Téléchargements** : onglets Romans / Manga, réglages de téléchargement dans le menu ⋮, ouverture directe sur la page du dernier téléchargement. Il a sa propre entrée dans l'onglet Plus, séparée de « Paramètres ».

### Corrections
- **Royal Road** : les commentaires de chapitre étaient toujours vides (le site utilise désormais l'endpoint `commentsLegacy`).
- **File d'attente des mangas** : les téléchargements de mangas apparaissent maintenant dans la file (progression, pause, réorganisation, annulation) et ne déclenchent plus de popup à chaque nouveau chapitre (notifications discrètes, désactivables dans Téléchargements › Réglages).
- **Téléchargements plus fiables** : une page reçue coupée est retentée au lieu d'être enregistrée comme complète.
- **Stockage plein** : message clair (traduit) quand la liseuse manque de place ; la file s'arrête au lieu de réessayer en boucle. Le message « X / Y chapitres téléchargés, Z échecs » est aussi traduit.
- **« Vider les terminés »** retire aussi les tâches bloquées ou vides de la file.
- **Moins de latence en lisant** : les téléchargements tournent en basse priorité ; quand un lecteur est ouvert, moins d'images en parallèle et une courte pause entre deux chapitres (réglable : « Ralentir pendant la lecture »).
- **Wi-Fi** : une action volontaire (ajout manuel, « Réessayer », « Reprendre ») hors ligne propose d'activer le Wi-Fi. La reprise automatique et le téléchargement d'avance ne le rallument jamais d'eux-mêmes.
- **EPUB exportés** : à la fermeture d'un EPUB exporté par Sefirah, le chapitre atteint est de nouveau reporté dans le plugin (reprise de lecture).
- **Bibliothèque après une mise à jour** : romans et mangas ne se retrouvent plus mélangés sur une seule page quand les sources ne sont pas encore réinstallées (le type est lu dans le catalogue gardé en mémoire, puis mémorisé pour chaque œuvre).
- **Photo de profil** : ouverture de la fiche de profil plus rapide.

## English

### New
- **XP ×10**: all XP is multiplied by 10 for much faster progression. Reading: 50 XP per page and 200 per chapter (manga: 20 and 100). Daily, weekly and monthly quests: 250 to 5,000 XP. Achievements: ×10 too. The level curve is unchanged (250 XP, then +75 per tier). The server's anti-cheat limits are multiplied by 10.
- **Royal Road: chapter comments**: the panel now shows comments (10 per page, "Load more" button). Swipe left/right to change page, swipe down to close.
- **Royal Road: replies (threads)**: replies appear under each comment, indented (3 levels max). New "Comment replies" setting: all, first 3, or none.
- **Download symbol**: downloaded chapters are prefixed with "↓" in the chapter list, so you can see at a glance which ones are available offline. Chapters exported to EPUB keep their "⇩".
- **Check downloaded chapters**: in a manga's actions, detects truncated pages (grey areas) and empty files, then lets you re-download only the damaged chapters. For novels, checks that chapters aren't empty.
- **Brightness and warmth by swipe**: in the readers (novel and manga), swipe up/down along the left edge to adjust brightness, along the right edge for color temperature (otherwise brightness too). The value is shown while you swipe. Can be turned off in Settings.
- **Physical buttons**: page-turn buttons now work in lists and screens, and move on to the next chapter at the end of a chapter. Support to be confirmed on Kobo Libra / Kindle Signature, Voyage, Oasis.
- **Grid size**: Settings › Covers › columns (2-4) and rows (1-4) for Library and Browse.
- **List mode**: Settings › Covers › "List mode", for Library and Browse (separate settings). One row per title with a thumbnail, source, chapter count and download progress, instead of the grid.
- **Page indicator**: "Page N / M" (Library, tap to jump) and "Page N" (Browse). Can be turned off.
- **Search all sources**: matches "Sailormoon" → "Sailor Moon", partial titles and small typos; best matches first. "*" accepted.
- **Search by author**: "Author" button in global and per-source search (dedicated search on Royal Road).
- **Language filter**: "Multilingual" is now a category of its own (last in the list). Multilingual sources no longer show up under every language, only when "Multilingual" is checked.
- **Recent reads**: works read without being in your library appear in a separate history, without being added to the Library. On your profile card you choose to show your recent reads or your favorite books (Settings › Profile books). Other players' profiles also show their recent reads.
- **Ranking**: 10 players per page (swipe to change page), faster to open.
- **Achievements rebalanced and reset**: "Hard" achievements now give 4,000 to 10,000 XP (after the ×10 above). All achievements (except "Level 4" and "Level 12") are reset and can be done again: their progress restarts from this update. XP you already earned is kept. The targets of the Hard achievements are also raised (for example 2,500 chapters instead of 1,000).
- **Quests rebalanced**: goals keep growing much longer (they stopped at level 20), including monthly quests (up to ×2). Quest XP no longer decreases with level.
- **Downloads screen**: Novels / Manga tabs, download settings in the ⋮ menu, opens directly on the page of the latest download. It has its own entry in the More tab, separate from "Settings".

### Fixes
- **Royal Road**: chapter comments were always empty (the site now uses the `commentsLegacy` endpoint).
- **Manga download queue**: manga downloads now appear in the queue (progress, pause, reorder, cancel) and no longer trigger a popup for every new chapter (discreet notifications, can be turned off in Downloads › Settings).
- **More reliable downloads**: a page that arrives cut off is retried instead of being saved as complete.
- **Storage full**: clear (translated) message when the device runs out of space; the queue stops instead of retrying in a loop. The "X / Y chapters downloaded, Z failed" message is also translated.
- **"Clear finished"** now also removes blocked or empty tasks from the queue.
- **Less lag while reading**: downloads run at low priority; while a reader is open, fewer parallel images and a pause between chapters (toggle: "Slow down while reading").
- **Wi-Fi**: a deliberate action (manual add, "Retry", "Resume") while offline offers to turn Wi-Fi on. Auto-resume and read-ahead downloads never turn it on by themselves.
- **Exported EPUBs**: when you close an EPUB exported by Sefirah, the chapter you reached is reported back to the plugin again (reading resume).
- **Library after an update**: novels and manga no longer end up mixed on a single page while sources are not reinstalled yet (the type is read from the cached catalogue, then remembered for each title).
- **Profile picture**: the profile screen opens faster.

---

# Sefirah v1.7

## Français

### Nouveautés
- **Centre de progression** : quatre onglets (Progression, Quêtes, Classement, Succès). Visite guidée à la première ouverture, rejouable avec le bouton « i ». Pseudo public unique (requis pour apparaître dans le classement), photo de profil choisie depuis la liseuse ou en ligne, podium et lectures récentes.
- **Succès** : nombreux nouveaux succès liés à la lecture, au rythme et aux jours de lecture.
- **Réglages de lecture** : nouveau panneau pour la police, la taille, l'interligne, la largeur et les marges (Petites, Moyennes, Grandes). Les réglages sont enregistrés dans KOReader.
- **Filtres du catalogue** : genres inclus et exclus (mode ET ou OU), années de parution, nombre de chapitres minimum et maximum, statut, tags, traduction officielle, adaptation animée et contenu adulte. Tris supplémentaires : plus vus, populaires de la semaine, récemment ajoutés.
- **Messages d'erreur plus précis** : traduction (clé manquante, quota atteint, clé refusée) et sources (MangaBall, 69shu, Cenele).

### Sources
- **Les sources ne sont plus livrées avec le plugin.** Elles s'installent depuis Sefirah Source Hub : onglet Sources › « Actualiser le catalogue » (Wi-Fi requis), puis installer celles voulues. Les sources déjà installées restent utilisables. Sur une liseuse neuve ou hors ligne, la liste reste vide tant que le catalogue n'a pas été actualisé.

### Corrections
- **Beast Novels** : les chapitres Premium (marqués « ★ 🪙 prix » sur le site) ne sont plus listés. Les libellés « Chapitre N » sont traduits.
- **Gel lors du changement de chapitre** : la traduction automatique ne tourne plus pendant la lecture. Elle se fait pendant le téléchargement, ou en arrière-plan à l'ouverture. Sans tâche de fond sur l'appareil, le texte original s'affiche avec un message au lieu de geler la liseuse.
- **Téléchargement par lot des mangas** : les chapitres sont enregistrés en pages d'images (CBZ), comme à la lecture. Avant, la barre avançait sans rien enregistrer.
- **Export** : correction de l'export avec avis (version 1.6.2, incluse).
- **Traductions** : messages manquants ajoutés dans toutes les langues.

## English

### New
- **Progress centre**: four tabs (Progression, Quests, Ranking, Achievements). Guided tour on first opening, replayable with the "i" button. Unique public username (required to appear in the ranking), profile picture chosen from your e-reader or online, podium and recent reads.
- **Achievements**: many new achievements for reading, pace and reading days.
- **Reading settings**: new panel for font, size, line spacing, width and margins (Small, Medium, Large). Settings are saved in KOReader.
- **Catalogue filters**: included and excluded genres (AND or OR mode), publication years, minimum and maximum chapter count, status, tags, official translation, anime adaptation and adult content. Extra sorts: most viewed, popular this week, recently added.
- **Clearer error messages**: translation (missing key, quota reached, key rejected) and sources (MangaBall, 69shu, Cenele).

### Sources
- **Sources are no longer bundled with the plugin.** Install them from Sefirah Source Hub: Sources tab › "Refresh catalogue" (Wi-Fi required), then install the ones you want. Sources already installed keep working. On a new or offline e-reader, the list stays empty until the catalogue has been refreshed.

### Fixes
- **Beast Novels**: Premium chapters (marked "★ 🪙 price" on the site) are no longer listed. "Chapter N" labels are translated.
- **Freezes when changing chapter**: automatic translation no longer runs while reading. It happens during download, or in the background when a chapter is opened. Without background tasks on the device, the original text is shown with a message instead of freezing.
- **Manga batch download**: chapters are saved as page images (CBZ), as when reading. Before, the progress bar moved without saving anything.
- **Export**: fixed export with reviews (version 1.6.2, included).
- **Translations**: missing messages added in all languages.

---

# Sefirah v1.6.2

## Français

### Corrections
- **Export avec avis** : correction d'une erreur (`current_api_sort`) qui pouvait survenir au chargement des avis depuis l'export.

### Changements
- Release allégée : 2 images inutilisées retirées.

## English

### Fixes
- **Export with reviews**: fixed an error (`current_api_sort`) that could occur when loading reviews from the export screen.

### Changes
- Lighter release: 2 unused images removed.

---

# Sefirah v1.6.1

## Français

### Corrections
- **Bibliothèque** : les mangas lus ou téléchargés apparaissent maintenant dans l'onglet Mangas, sans avoir à les mettre en favori. Ceux déjà commencés sont retrouvés à la première ouverture de la bibliothèque (le titre exact revient quand on ouvre la fiche).
- **Veille** : après une mise en veille de la liseuse, plus besoin de la redémarrer pour rouvrir le plugin.

### Nouveautés
- Option « Manga · Ajout auto à la bibliothèque » dans Paramètres, pour désactiver cet ajout automatique.

## English

### Fixes
- **Library**: manga you've read or downloaded now show up in the Manga tab, no need to add them to favourites. Ones you'd already started are picked up the first time you open the library (the exact title comes back when you open the manga's page).
- **Sleep**: after your e-reader goes to sleep, you no longer have to restart it to reopen the plugin.

### New
- "Manga · Auto-add to library" option in Settings, to turn this off.

---

# Sefirah v1.6

## Français

### Nouveautés
- **10 nouvelles sources au catalogue** : NovelFull, NovelNinja, BeastNovels, Blume-Verse (anglais) ; Azora Manga, Cenele, RewayahFans, SeaNovel (arabe) ; IxDzs8 (chinois) ; Linovelib (chinois traditionnel).
- **Vitesse de lecture (mots/min)** : mesurée pendant la lecture dans le lecteur intégré, à partir des pages vraiment lues (ni liseuse en veille, ni page survolée). Détail dans le centre de progression, désactivable dans Paramètres.
- **Classement** : tes stats (pages lues, chapitres, série, mots/min) sont visibles dans le classement et dans le menu d'un ami.
- **Lecteur de roman** : option pour masquer le titre du chapitre (la flèche retour et l'engrenage restent, le texte gagne la place). Question posée à la première ouverture, modifiable dans Paramètres et dans les réglages de lecture.
- **Liste des chapitres** : s'ouvre sur la page du chapitre en cours de lecture (option dans Paramètres).
- **Sources** : nouveau bouton « Supprimer la source » qui efface le fichier ; une source du Hub se re-télécharge ensuite à tout moment.

### Changements
- **Plus aucune source dans le plugin** : toutes se téléchargent depuis Sefirah Source Hub (onglet Sources › « Actualiser le catalogue », Wi-Fi requis). Le plugin est beaucoup plus léger. Les sources déjà présentes sur ta liseuse continuent de fonctionner. Les icônes du catalogue s'affichent dès l'onglet Sources, et les sources que tu avais installées sont rétablies automatiquement à l'actualisation du catalogue (si un update du plugin les a effacées).
- Traductions : 17 langues complètes, 36 textes inutilisés supprimés.
- Release allégée : captures, dossier `.github`, README de la communauté, `ui/community.lua`, `community_model.lua`, 13 images inutilisées et fichier `.bak` retirés ; icônes des sources déplacées sur le Hub.
- Code mort retiré (MangaBall, quêtes).
- **Correction** : un titre de chapitre long n'est plus coupé à gauche et à droite dans le lecteur de roman.

## English

### New
- **10 new sources in the catalogue**: NovelFull, NovelNinja, BeastNovels, Blume-Verse (English); Azora Manga, Cenele, RewayahFans, SeaNovel (Arabic); IxDzs8 (Chinese); Linovelib (Traditional Chinese).
- **Reading speed (words/min)**: measured while reading in the built-in reader, from pages actually read (not a sleeping device, not a skimmed page). Details in the progress centre, can be turned off in Settings.
- **Leaderboard**: your stats (pages read, chapters, streak, words/min) are shown in the ranking and in a friend's menu.
- **Novel reader**: option to hide the chapter title (the back arrow and the gear stay, the text gets the room). Asked on first opening, changeable in Settings and in the reading settings.
- **Chapter list**: opens on the page of the chapter you are reading (option in Settings).
- **Sources**: new "Delete the source" button that removes the file; a Hub source can be downloaded again at any time.

### Changes
- **No more sources bundled in the plugin**: all of them are downloaded from Sefirah Source Hub (Sources tab › “Refresh the catalogue”, Wi-Fi required). The plugin is much lighter. Sources already on your e-reader keep working. Catalogue icons show up right in the Sources tab, and sources you had installed are restored automatically when the catalogue refreshes (if a plugin update wiped them).
- Translations: 17 languages complete, 36 unused texts removed.
- Lighter release: screenshots, `.github` folder, community README, `ui/community.lua`, `community_model.lua`, 13 unused images and a `.bak` file removed.
- Dead code removed (MangaBall, quests).
- **Fix**: a long chapter title is no longer cut off on the left and right in the novel reader.

---

# Sefirah v1.5

## Français

### Nouveautés
- **Sources** : l'onglet lit le catalogue de Sefirah Source Hub. Un appui sur l'icône d'installation télécharge et installe la source, sans rien copier à la main. L'icône antenne propose « Actualiser le catalogue » ou « Recevoir avec un code ». Un bouton « Mettre à jour » apparaît dans les réglages d'une source du Hub quand une version plus récente existe.
- **Nouvelles extensions** : LNCrawler, MyDramaNovel, WordRain.

### Changements
- **Scribble Hub** retirée.

## English

### New
- **Sources**: the tab reads the Sefirah Source Hub catalogue. Tap the install icon to download and install a source, no manual copying. The antenna icon offers "Refresh the catalogue" or "Receive with a code". An "Update" button shows in the settings of a Hub source when a newer version exists.
- **New extensions**: LNCrawler, MyDramaNovel, WordRain.

### Changes
- **Scribble Hub** removed.

---

# Sefirah v1.4.1

## Français

### Corrections
- **Novelfire** : le site redirige désormais vers novelphoenix.com avec une page JavaScript que KOReader ne peut pas suivre (« Impossible d'extraire le contenu du chapitre »). Sefirah suit maintenant cette redirection, et les chapitres s'ouvrent de nouveau.
- **Novelfire** : les chapitres déjà téléchargés (en erreur) sont supprimés du cache au premier lancement. Les romans de la bibliothèque et la progression sont conservés.
- **Novelfire** : extraction plus robuste si la structure de la page change, et enregistrement de la réponse du site dans `sefirah/novelfire_last_error.txt` en cas d'échec.
- **Ouverture de Sefirah** : correction d'un conflit de nom avec d'autres plugins (« attempt to call method 'get' (a nil value) », `ui/library.lua`).

### Nouveautés
- **TruyenDichAI** : nouvelle extension, avec son icône.

### Changements
- L'onglet **Communauté**, pas terminé, est retiré pour cette version.

## English

### Fixes
- **Novelfire**: the site now redirects to novelphoenix.com through a JavaScript page that KOReader can't follow ("Could not extract chapter content"). Sefirah now follows the redirect, and chapters open again.
- **Novelfire**: already downloaded (broken) chapters are removed from the cache on first launch. Library novels and reading progress are kept.
- **Novelfire**: more robust extraction if the page structure changes, and the site's response is saved to `sefirah/novelfire_last_error.txt` on failure.
- **Opening Sefirah**: fixed a name conflict with other plugins ("attempt to call method 'get' (a nil value)", `ui/library.lua`).

### New
- **TruyenDichAI**: new extension, with its icon.

### Changes
- The unfinished **Community** tab is removed for this release.

---

# Sefirah v1.4

## Français

### Nouveautés
- **Centre de progression** : XP, niveaux, quêtes (quotidiennes, hebdomadaires, du mois) et succès (faciles, moyens, difficiles).
- **Bouton « i »** en haut à droite : explique toutes les façons de gagner de l'XP et le système de niveaux. La fenêtre s'affiche aussi à la première ouverture.
- **XP pour les mangas** : 2 XP par page et 10 XP par chapitre (novels : 5 et 20).
- **Classement communautaire**, **amis** et **photo de profil**.
- **Nouvelle source : MangaBall**.
- **Mode nuit** pour tout le plugin.
- Nouvelles icônes dans les réglages.

### Améliorations
- Ajustements des sources 69shu, Anime-Sama, MangaDex, NovelFrance, Novel Mania, RanobeHub et WEBTOON.
- Améliorations du navigateur, de la bibliothèque, des fiches, du lecteur, de l'export et des téléchargements.
- **Plus fluide et plus rapide** : écritures sur disque regroupées (réglages, bibliothèque, progression de lecture), calcul des quêtes allégé à chaque page tournée, suivi des téléchargements plus réactif.
- Réglages de lecture : on revient à la même page du chapitre (et non plus à la page 1).
- Traductions mises à jour.

### Retiré
- Intégration AniList et ancien écran de statistiques de lecture.

## English

### New
- **Progress center**: XP, levels, quests (daily, weekly, monthly) and achievements (easy, medium, hard).
- **"i" button** (top right): explains every way to earn XP and how levels work. Also shown on first open.
- **XP for manga**: 2 XP per page and 10 XP per chapter (novels: 5 and 20).
- **Community leaderboard**, **friends** and **profile picture**.
- **New source: MangaBall**.
- **Night mode** for the whole plugin.
- New icons in settings.

### Improvements
- Tweaks to the 69shu, Anime-Sama, MangaDex, NovelFrance, Novel Mania, RanobeHub and WEBTOON sources.
- Improvements to browse, library, detail pages, reader, export and downloads.
- **Smoother and faster**: disk writes batched (settings, library, reading progress), lighter quest checks on every page turn, more responsive download tracking.
- Reading settings: you now return to the same page of the chapter (no longer page 1).
- Updated translations.

### Removed
- AniList integration and the old reading statistics screen.
