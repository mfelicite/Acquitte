# Acquitte : décisions

Choix faits sans demander, parce que la solution la plus simple suffit. Chacun peut être remis en cause.

1. **Reprise de Pour Acquit.** Les dates civiles, le prorata, le cumul des versements, la numérotation et les montants en lettres viennent de `PourAcquit/PourAcquitCore`, avec leurs tests. Le contenu des documents est réécrit d'après les nouvelles maquettes. Le dossier `PourAcquit` n'est pas modifié.
2. **Packages.** `AcquitteCore` pour les règles et `AcquitteDesign` pour le design system. `AcquitteData` arrive avec la phase 2. Les écrans restent dans la cible de l'app, comme le demande la spécification.
3. **Réglages du projet.** iOS 18.0 au minimum, Swift 6, français comme langue de développement. Le projet créé par Xcode était en iOS 27.3, Swift 5 et anglais.
4. **iPad.** L'app reste installable sur iPad, avec la mise en page de l'iPhone. Aucun écran n'est dessiné pour l'iPad.
5. **Arrondi.** Au centime le plus proche, moitié vers le haut. Loyer et charges sont arrondis séparément, et le total est la somme des deux.
6. **Prorata.** Jours occupés sur jours réels du mois, entrée et sortie comprises.
7. **Montant en lettres.** Sortie de `NumberFormatter` telle quelle : « vingt-et-un » avec traits d'union, orthographe de 1990.
8. **Numérotation.** `AAAA-MM-NNN`, où `AAAA-MM` est le mois du loyer. Le compteur est commun à tous les logements et à tous les documents.
9. **Le type de document n'est jamais choisi.** `ReceiptBuilder` le déduit des versements : une quittance est impossible s'il manque un centime.
10. **Texte des documents.** Seulement les éléments listés dans la spécification et les maquettes. La phrase d'attestation de Pour Acquit (« déclare avoir reçu… et lui en donne quittance ») disparaît donc. À confirmer en phase 3, avec le PDF.
11. **Mention d'annulation.** « Cette quittance annule les reçus partiels remis pour la même période. » figure sur chaque quittance, mot pour mot comme dans la spécification.
12. **Trop-perçu.** L'app l'affiche comme avance. La quittance atteste le total dû.
13. **Adresse en deux champs**, rue et ville, comme dans les maquettes. « 69003 Lyon » donne « Fait à Lyon ».
14. **Noms de couleurs.** `pink` et `yellow` s'appellent `brightPink` et `brightYellow` dans le code : SwiftUI a déjà `Color.pink` et `Color.yellow`.
15. **Écran d'accueil de la phase 1.** Il montre la phrase de l'écran vide, sans le bouton « Ajouter mon logement » ni la barre d'onglets : ils arrivent en phase 2 avec ce qu'ils ouvrent.
