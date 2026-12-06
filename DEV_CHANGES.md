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

# En cours : v1.8

## Nouveautés

### [Nouveauté]
- FR: **Royal Road : commentaires des chapitres** : le panneau affiche enfin les commentaires (10 par page, bouton « Charger plus »). Glisser à gauche/droite change de page, glisser vers le bas ferme le panneau.
- EN: **Royal Road: chapter comments**: the panel now shows comments (10 per page, "Load more" button). Swipe left/right to change page, swipe down to close.
- Origine: issue #8
- Fichiers: ui/readerview.lua + source royalroad.lua (Hub)
- Statut: code vérifié

### [Nouveauté]
- FR: **Royal Road : réponses (fils de discussion)** : les réponses s'affichent sous chaque commentaire, avec un décalage visuel (3 niveaux max). Nouveau réglage « Réponses aux commentaires » : toutes, les 3 premières ou aucune.
- EN: **Royal Road: replies (threads)**: replies appear under each comment, indented (3 levels max). New "Comment replies" setting: all, first 3, or none.
- Origine: issue #9
- Fichiers: ui/readerview.lua, core/reviewthreads.lua, sefirah_settings.lua, ui/settings_dialog.lua + royalroad.lua (Hub)
- Statut: code vérifié

### [Nouveauté]
- FR: **Symbole de téléchargement** : les chapitres téléchargés sont précédés d'un « ↓ » dans la liste, pour voir d'un coup d'œil ceux disponibles hors ligne. Les chapitres exportés en EPUB gardent leur « ⇩ ».
- EN: **Download symbol**: downloaded chapters are prefixed with "↓" in the chapter list, so you can see at a glance which ones are available offline. Chapters exported to EPUB keep their "⇩".
- Origine: issue #10
- Fichiers: ui/detail.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Vérifier les chapitres téléchargés** : dans les actions d'un manga, détecte les pages tronquées (zones grises) et les fichiers vides, puis permet de retélécharger uniquement les chapitres abîmés. Pour les romans, vérifie que les chapitres ne sont pas vides.
- EN: **Check downloaded chapters**: in a manga's actions, detects truncated pages (grey areas) and empty files, then lets you re-download only the damaged chapters. For novels, checks that chapters aren't empty.
- Origine: issue #11
- Fichiers: core/manga.lua, ui/detail.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Luminosité et chaleur au doigt** : dans les lecteurs (roman et manga), glisser vers le haut/bas le long du bord gauche règle la luminosité, le long du bord droit la température de couleur (sinon la luminosité aussi). La valeur s'affiche pendant le geste. Désactivable dans Paramètres.
- EN: **Brightness and warmth by swipe**: in the readers (novel and manga), swipe up/down along the left edge to adjust brightness, along the right edge for color temperature (otherwise brightness too). The value is shown while you swipe. Can be turned off in Settings.
- Origine: issue #14
- Fichiers: core/brightness.lua, ui/readerview.lua, ui/settings_dialog.lua, sefirah_settings.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Boutons physiques** : les boutons de tourne-page fonctionnent dans les listes et les écrans, et passent au chapitre suivant en fin de chapitre. Support à confirmer sur Kobo Libra / Kindle Signature, Voyage, Oasis.
- EN: **Physical buttons**: page-turn buttons now work in lists and screens, and move on to the next chapter at the end of a chapter. Support to be confirmed on Kobo Libra / Kindle Signature, Voyage, Oasis.
- Origine: issue #16
- Fichiers: ui/readerview.lua, ui/imagereader.lua, ui/panel.lua
- Statut: À CONFIRMER sur une liseuse à boutons (non testé)

### [Nouveauté]
- FR: **Taille de la grille** : Paramètres › Couvertures › colonnes (2-4) et rangées (1-4), pour la Bibliothèque et Parcourir.
- EN: **Grid size**: Settings › Covers › columns (2-4) and rows (1-4) for Library and Browse.
- Origine: Reddit (CandleTrick8936)
- Fichiers: ui/panel.lua, ui/library.lua, ui/browse.lua, ui/settings_dialog.lua, sefirah_settings.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Mode liste** : Paramètres › Couvertures › « Mode liste », pour la Bibliothèque et Parcourir (réglages séparés). Une ligne par œuvre avec miniature, source, nombre de chapitres et progression de téléchargement, au lieu de la grille.
- EN: **List mode**: Settings › Covers › "List mode", for Library and Browse (separate settings). One row per title with a thumbnail, source, chapter count and download progress, instead of the grid.
- Origine: Reddit (CandleTrick8936)
- Fichiers: ui/panel.lua, ui/library.lua, ui/browse.lua, ui/settings_dialog.lua, sefirah_settings.lua, locales/en.lua
- Statut: écrit par Claude, NON testé sur liseuse

### [Nouveauté]
- FR: **Indicateur de page** : « Page N / M » (Bibliothèque, saut direct en touchant) et « Page N » (Parcourir). Désactivable.
- EN: **Page indicator**: "Page N / M" (Library, tap to jump) and "Page N" (Browse). Can be turned off.
- Origine: Reddit (CandleTrick8936)
- Fichiers: ui/panel.lua, ui/library.lua, ui/browse.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Recherche dans toutes les sources** : tolère « Sailormoon » → « Sailor Moon », les titres partiels et les fautes légères ; meilleurs résultats en premier. « * » accepté.
- EN: **Search all sources**: matches "Sailormoon" → "Sailor Moon", partial titles and small typos; best matches first. "*" accepted.
- Origine: Reddit (CandleTrick8936)
- Fichiers: ui/browse.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Recherche par auteur** : bouton « Auteur » dans la recherche globale et par source (recherche dédiée sur Royal Road).
- EN: **Search by author**: "Author" button in global and per-source search (dedicated search on Royal Road).
- Origine: Reddit (CandleTrick8936)
- Fichiers: ui/browse.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Filtre de langue** : « Multilingue » devient une catégorie à part (en fin de liste). Les sources multilingues n'apparaissent plus dans chaque langue, seulement quand « Multilingue » est coché.
- EN: **Language filter**: "Multilingual" is now a category of its own (last in the list). Multilingual sources no longer show up under every language, only when "Multilingual" is checked.
- Origine: déduit du code
- Fichiers: core/extmgr.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Lectures récentes** : les œuvres lues sans être en bibliothèque apparaissent dans un historique séparé, sans être ajoutées à la Bibliothèque. Sur ta fiche de profil, tu choisis d'afficher tes lectures récentes ou tes livres favoris (Paramètres › Livres du profil). Le profil des autres joueurs montre aussi leurs lectures récentes.
- EN: **Recent reads**: works read without being in your library appear in a separate history, without being added to the Library. On your profile card you choose to show your recent reads or your favorite books (Settings › Profile books). Other players' profiles also show their recent reads.
- Origine: déduit du code
- Fichiers: core/history.lua, ui/pdp.lua, ui/readerview.lua, ui/mangaopen.lua, core/leaderboard.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Classement** : 10 joueurs par page (glisser pour changer de page), ouverture plus rapide.
- EN: **Ranking**: 10 players per page (swipe to change page), faster to open.
- Origine: déduit du code
- Fichiers: ui/progress.lua, core/leaderboard.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Écran Téléchargements** : onglets Romans / Manga, réglages de téléchargement dans le menu ⋮, ouverture directe sur la page du dernier téléchargement. Il a sa propre entrée dans l'onglet Plus, séparée de « Paramètres ».
- EN: **Downloads screen**: Novels / Manga tabs, download settings in the ⋮ menu, opens directly on the page of the latest download. It has its own entry in the More tab, separate from "Settings".
- Origine: déduit du code
- Fichiers: ui/downloads.lua, core/dlqueue.lua, ui/settings_dialog.lua
- Statut: code vérifié

### [Nouveauté]
- FR: **Succès rééquilibrés et remis à zéro** : les succès « Difficiles » rapportent désormais 400 à 1 000 XP (au lieu de 1 500 à 4 000), soit bien moins d'un niveau pour les joueurs de haut niveau. Tous les succès (sauf « Niveau 4 » et « Niveau 12 ») sont remis à zéro et peuvent être refaits : leur progression repart de cette mise à jour. L'XP déjà gagnée est conservée. Les objectifs des succès Difficiles sont aussi relevés (par exemple 2 500 chapitres au lieu de 1 000).
- EN: **Achievements rebalanced and reset**: "Hard" achievements now give 400 to 1,000 XP (instead of 1,500 to 4,000), well under one level for high-level players. All achievements (except "Level 4" and "Level 12") are reset and can be done again: their progress restarts from this update. XP you already earned is kept. The targets of the Hard achievements are also raised (for example 2,500 chapters instead of 1,000).
- Origine: rapport du développeur (trop d'XP au niveau 45 : un succès Difficile ≈ un niveau entier)
- Fichiers: core/quests.lua
- Statut: logique simulée en Lua (vétéran niveau 45, nouveau joueur), NON testé sur liseuse. Le serveur (Worker) n'a pas été vérifié.

### [Nouveauté]
- FR: **Quêtes rééquilibrées** : à partir du niveau 20, l'XP des quêtes (quotidiennes, hebdomadaires et du mois) diminue progressivement, jusqu'à 20 % de sa valeur dès le niveau 40. Jusqu'au niveau 20, rien ne change. Les objectifs grandissent beaucoup plus longtemps (ils s'arrêtaient au niveau 20), y compris ceux des quêtes du mois (jusqu'à ×2). Au niveau 45, une journée complète de quêtes ne représente plus qu'environ 15 % d'un niveau (contre 76 % avant).
- EN: **Quests rebalanced**: from level 20, quest XP (daily, weekly and monthly) gradually decreases, down to 20% of its value from level 40. Up to level 20 nothing changes. Goals keep growing much longer (they stopped at level 20), including monthly quests (up to ×2). At level 45, a full day of quests is now about 15% of a level (instead of 76%).
- Origine: rapport du développeur (trop d'XP au niveau 45)
- Fichiers: core/quests.lua, core/randomquests.lua (facteur de niveau 2,5 -> 6, pente 0,10 ; plafonds relevés) ; quêtes du mois : objectifs jusqu'à ×2 (core/quests.lua, long_goal), ui/progress.lua, locales/en.lua
- Statut: chiffres comparés v1.7 / v1.8 en simulation Lua (niveaux 1 à 60), NON testé sur liseuse. Réglages : QUEST_XP_FROM / QUEST_XP_TO / QUEST_XP_FLOOR dans core/quests.lua.

## Corrections

### [Correction]
- FR: **Royal Road** : les commentaires de chapitre étaient toujours vides (le site utilise désormais l'endpoint `commentsLegacy`).
- EN: **Royal Road**: chapter comments were always empty (the site now uses the `commentsLegacy` endpoint).
- Origine: issue #8
- Fichiers: source royalroad.lua (Hub)
- Statut: code vérifié

### [Correction]
- FR: **File d'attente des mangas** : les téléchargements de mangas apparaissent maintenant dans la file (progression, pause, réorganisation, annulation) et ne déclenchent plus de popup à chaque nouveau chapitre (notifications discrètes, désactivables dans Téléchargements › Réglages).
- EN: **Manga download queue**: manga downloads now appear in the queue (progress, pause, reorder, cancel) and no longer trigger a popup for every new chapter (discreet notifications, can be turned off in Downloads › Settings).
- Origine: issue #12
- Fichiers: ui/detail.lua, core/dlqueue.lua, ui/downloads.lua
- Statut: code vérifié

### [Correction]
- FR: **Téléchargements plus fiables** : une page reçue coupée est retentée au lieu d'être enregistrée comme complète.
- EN: **More reliable downloads**: a page that arrives cut off is retried instead of being saved as complete.
- Origine: issue #11
- Fichiers: core/manga.lua
- Statut: code vérifié

### [Correction]
- FR: **Stockage plein** : message clair (traduit) quand la liseuse manque de place ; la file s'arrête au lieu de réessayer en boucle. Le message « X / Y chapitres téléchargés, Z échecs » est aussi traduit.
- EN: **Storage full**: clear (translated) message when the device runs out of space; the queue stops instead of retrying in a loop. The "X / Y chapters downloaded, Z failed" message is also translated.
- Origine: issue #13
- Fichiers: core/manga.lua, core/dlqueue.lua, locales/*.lua
- Statut: code vérifié

### [Correction]
- FR: **« Vider les terminés »** retire aussi les tâches bloquées ou vides de la file.
- EN: **"Clear finished"** now also removes blocked or empty tasks from the queue.
- Origine: issue #12
- Fichiers: core/dlqueue.lua
- Statut: code vérifié

### [Correction]
- FR: **Moins de latence en lisant** : les téléchargements tournent en basse priorité ; quand un lecteur est ouvert, moins d'images en parallèle et une courte pause entre deux chapitres (réglable : « Ralentir pendant la lecture »).
- EN: **Less lag while reading**: downloads run at low priority; while a reader is open, fewer parallel images and a pause between chapters (toggle: "Slow down while reading").
- Origine: issue #12
- Fichiers: core/parallel.lua, core/dlqueue.lua
- Statut: code vérifié

### [Correction]
- FR: **Wi-Fi** : une action volontaire (ajout manuel, « Réessayer », « Reprendre ») hors ligne propose d'activer le Wi-Fi. La reprise automatique et le téléchargement d'avance ne le rallument jamais d'eux-mêmes.
- EN: **Wi-Fi**: a deliberate action (manual add, "Retry", "Resume") while offline offers to turn Wi-Fi on. Auto-resume and read-ahead downloads never turn it on by themselves.
- Origine: déduit du code
- Fichiers: core/dlqueue.lua
- Statut: code vérifié

### [Correction]
- FR: **EPUB exportés** : à la fermeture d'un EPUB exporté par Sefirah, le chapitre atteint est de nouveau reporté dans le plugin (reprise de lecture).
- EN: **Exported EPUBs**: when you close an EPUB exported by Sefirah, the chapter you reached is reported back to the plugin again (reading resume).
- Origine: déduit du code
- Fichiers: main.lua
- Statut: code vérifié

### [Correction]
- FR: **Bibliothèque après une mise à jour** : romans et mangas ne se retrouvent plus mélangés sur une seule page quand les sources ne sont pas encore réinstallées (le type est lu dans le catalogue gardé en mémoire, puis mémorisé pour chaque œuvre).
- EN: **Library after an update**: novels and manga no longer end up mixed on a single page while sources are not reinstalled yet (the type is read from the cached catalogue, then remembered for each title).
- Origine: rapport du développeur (mélange romans/mangas)
- Fichiers: core/extmgr.lua, core/db.lua, ui/library.lua
- Statut: écrit par Claude, NON testé sur liseuse

### [Correction]
- FR: **Photo de profil** : ouverture de la fiche de profil plus rapide.
- EN: **Profile picture**: the profile screen opens faster.
- Origine: déduit du code
- Fichiers: ui/pdp.lua
- Statut: code vérifié
- Bugs de la v1.8 de travail jamais publiés, donc sans intérêt pour les utilisateurs : dossier `extensions/` retiré par erreur du zip (corrigé : `.gitkeep` remis, dossier recréé à l'installation d'une source) et version affichée restée à 1.7 (`main.lua`).
