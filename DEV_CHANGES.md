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

### [Correction]
- FR: **Chaleur de l'éclairage au doigt** : glisser le long du bord droit ne changeait presque rien sur beaucoup de liseuses (Kobo, Kindle), alors que la bulle affichait un pourcentage élevé. La chaleur se règle maintenant correctement et la bulle affiche la valeur réellement appliquée. Sur les anciennes liseuses sans mélangeur, l'éclairage est allumé au besoin.
- EN: **Warmth by swipe**: swiping along the right edge did almost nothing on many e-readers (Kobo, Kindle) while the bubble showed a high percentage. Warmth is now set correctly and the bubble shows the value actually applied. On older e-readers without a light mixer, the light is turned on when needed.
- Origine: issue #14 (maddovr)
- Fichiers: core/brightness.lua
- Statut: cause = mélange de l'échelle native (0-10 / 0-24) et de l'API publique de KOReader (0-100) ; simulé avec un faux PowerD (échelles 10, 24, 100), NON testé sur liseuse.

## Informations (pas des changements de code)
- Boutons physiques confirmés par maddovr sur Kobo Libra 2 et Kindle Voyage (issue #16). La Voyage a besoin du patch KOReader `2-voyage-pagekeys` (hors plugin, à ne pas embarquer : il vit dans `koreader/patches/`).
