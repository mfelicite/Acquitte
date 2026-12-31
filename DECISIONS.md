# Acquitte : décisions

Choix faits sans demander, parce que la solution la plus simple suffit. Chacun peut être remis en cause.

1. **Reprise de Pour Acquit.** Les dates civiles, le prorata, le cumul des versements, la numérotation et les montants en lettres viennent de `PourAcquit/PourAcquitCore`, avec leurs tests. Le contenu des documents est réécrit d'après les nouvelles maquettes. Le dossier `PourAcquit` n'est pas modifié.
2. **Packages.** `AcquitteCore` pour les règles et `AcquitteDesign` pour le design system. `AcquitteData` arrive avec la phase 2. Les écrans restent dans la cible de l'app, comme le demande la spécification.
3. **Réglages du projet.** iOS 18.0 au minimum, Swift 6, français comme langue de développement. Le projet créé par Xcode était en iOS 27.3, Swift 5 et anglais.
4. **iPhone seulement.** Décidé par Matthieu le 30 décembre 2026 : pas de lancement sur iPad. L'app et ses tests ne visent plus que l'iPhone.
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

## Phase 2

16. **Données sur l'iPhone seulement, pour l'instant.** Remplacée par la n° 70.
17. **Deux magasins.** La signature (et plus tard les PDF) est dans un dossier chiffré quand l'iPhone est verrouillé. Le reste garde la protection par défaut, pour les rappels.
18. **Première ouverture.** Logement, puis Vous. Les deux s'enregistrent ensemble avec « Terminer ». Annuler avant n'enregistre rien.
19. **Signature obligatoire.** « Vous » ne s'enregistre pas sans elle, puisqu'elle est posée sur chaque document.
20. **Depuis Réglages**, « Vous » s'ouvre en feuille avec « Annuler », et non « Retour », pour ne pas perdre une modification sans prévenir.
21. **« Terminer » plutôt qu'« Enregistrer »** en haut de Logement : sur iOS 27, « Enregistrer » coupait le titre.
22. **Date d'entrée proposée : le 1er du mois en cours**, pour qu'un locataire déjà en place doive le mois entier.
23. **Ce qui attend.** La carte n'a ni perforation ni « Loyer reçu », l'accueil n'a pas la barre « Ce mois / Historique » (phase 4), et Réglages n'a pas la section App (phase 5). Aucun bouton inactif en attendant.
24. **Bail hors du mois.** La carte reste, avec « Aucun loyer ce mois-ci ».

## Phase 3

25. **Package `AcquitteDocuments`.** Il met en page et produit le PDF. Le texte reste rédigé par `AcquitteCore`.
26. **La feuille est celle de la maquette**, dessinée à 420 points de large puis agrandie en A4. Texte vectoriel, polices intégrées au fichier. Seul écart : la signature est alignée sur la colonne du locataire.
27. **Toujours une page.** Un document très long est réduit par petits pas, jusqu'à 8 points au minimum pour le texte courant. Au-delà, le PDF est refusé plutôt que tronqué.
28. **Pas encore visible dans l'app.** Un document naît de « Loyer reçu », en phase 4. En attendant, des exemples sont fournis à part, et l'app ne montre rien de factice.
29. **Cible `AcquitteTests`**, créée par Matthieu, ramenée à iOS 18 et Swift 6 comme l'app.

## Phase 4

30. **Phrase d'attestation.** « Je soussigné(e), … déclare avoir reçu la somme de … et lui en donne quittance. » figure sur la quittance, à la demande de Matthieu. C'est une exception à la règle de la spécification (aucun autre texte juridique que le sien) et au n° 10. Elle n'est pas sur le reçu partiel. Pour la retirer : `ReceiptContent.attestation` renvoie `nil`.
31. **« Soussigné(e) ».** L'app ne demande pas le genre du bailleur. Une SCI donne « La SCI … déclare », deux bailleurs « Nous soussigné(e)s … déclarons ».
32. **Rien n'est enregistré avant la remise.** Le versement et le document sont enregistrés quand le système confirme : e-mail envoyé ou mis en brouillon, impression lancée, partage terminé. Annuler ne laisse aucune trace. « Envoyée » veut dire remise à Mail, pas reçue par le locataire.
33. **Sans Mail configuré**, « Envoyer par e-mail » ouvre la feuille de partage.
34. **Sans accord du locataire**, on peut seulement imprimer. « Partager » disparaît aussi, puisqu'il permettrait d'envoyer quand même.
35. **Un document émis garde son loyer.** Modifier le loyer ne change ni les documents ni les mois déjà commencés.
36. **Correction.** Seul le dernier document du mois se corrige. Le nouveau l'annule et le remplace, l'ancien reste lisible, barré dans l'historique. Si le logement, le bailleur ou le loyer ont changé, on choisit lesquels reprendre.
37. **Récapitulatif annuel par mois de loyer**, avec la date de réception dans une colonne. Le total compte l'argent reçu, avances comprises.
38. **CSV** : point-virgule, virgule décimale, UTF-8 avec BOM, pour s'ouvrir dans Excel et Numbers en français.
39. **Schéma.** Des champs ont été ajoutés sans migration, puisque l'app n'est pas publiée. Après la publication, tout changement passera par `SchemaV2`.
40. **Une vue PDF neuve par document.** Changer le document d'une `PDFView` affichée figeait l'app après une correction.
41. **Copies d'une carte haute.** En très grand texte, elles pivotent moins, pour ne pas sortir de l'écran.

## Phase 5

42. **Mois précédents.** Un loyer passé, dû en tout ou en partie, reste sur l'accueil sous le mois en cours, du plus ancien au plus récent, jusqu'à ce qu'il soit payé en entier. Ce sont des lignes et non des cartes, pour rester court quand il y en a plusieurs. On ne remonte pas avant l'ajout du logement. Le décompte « 1 loyer sur 2 reçu » ne porte que sur le mois en cours.
43. **Trois documents gratuits.** Quittances et reçus partiels comptent. Une correction est gratuite et ne compte pas : corriger une erreur ne doit rien coûter.
44. **L'offre arrive au moment utile.** Quand les trois documents sont utilisés, « Loyer reçu » ouvre l'offre, puis reprend le loyer demandé dès l'achat. Le total annuel reste toujours lisible ; partager le récapitulatif en PDF ou en CSV demande un achat.
45. **Prix.** Ils viennent toujours de l'App Store. L'achat unique l'emporte sur l'abonnement si les deux existent.
46. **Confidentialité et conditions.** La page Confidentialité est dans l'app en attendant la politique en ligne (phase 6), et parle d'iCloud depuis la n° 70. Les conditions sont le contrat standard d'Apple.
47. **Rappels** à 18 h, le jour du loyer. L'autorisation est demandée après le premier logement, quand elle a un sens. « Pas encore » repousse de trois jours sans ouvrir l'app. iOS n'en garde que 64 : les plus proches passent d'abord.
48. **Réponse à un rappel.** Elle ne ferme jamais une saisie en cours. Si le loyer est déjà payé, elle ouvre son document.
49. **Délégué des notifications à bloc de fin.** La forme `async` annonçait la fin hors du fil principal, et UIKit arrêtait l'app à chaque réponse.
50. **Verrouillage** désactivé au départ, avec le code de l'iPhone en secours. L'app se couvre dès qu'elle n'est plus active, pour ne rien montrer dans le sélecteur d'apps, et se verrouille en quittant l'écran. Le désactiver demande aussi Face ID.
51. **Fenêtre de verrouillage UIKit.** `scenePhase` ne signalait pas le départ de l'app, et une vue SwiftUI resterait sous les feuilles ouvertes. `LockCurtain` écoute donc les annonces de `UIScene`.
52. **Tests d'achat sur iOS 26 et plus.** Le magasin de test d'iOS 18 met une trentaine de secondes par achat et se bloque parfois. Les mêmes tests y passent un par un.
53. **Mode tournage.** Argument `-demo`, en Debug seulement : deux logements fictifs en mémoire et un chronomètre qui s'arrête quand les copies glissent. L'heure et la batterie sont cachées. Les données, rappels et réglages réels ne sont pas touchés.
54. **Écran d'achat en très grands caractères.** Seul le bouton d'achat reste fixe en bas, pour laisser voir les prix.
55. **Widget.** Petit format seulement : un rond par loyer du mois, coché quand il est reçu, et « 1 loyer sur 2 reçu en décembre ». Jaune, puis rose quand tout est reçu, dans les deux thèmes. Les ronds rapetissent au-delà de trois loyers et disparaissent au-delà de dix. Ni nom ni montant, puisque l'écran d'accueil se voit.
56. **Données du widget.** L'app écrit dans le groupe partagé le nombre de loyers dus et reçus, pour le mois en cours et les onze suivants : le widget change donc de mois sans que l'app soit ouverte. Il n'ouvre jamais la base. Un loyer reçu à moitié ne compte pas comme reçu.
57. **Targets créés dans Xcode** alignés sur l'app : iOS 18, iPhone, Swift 6.
58. **Test du parcours complet**, d'une app vide (argument `-empty`, en Debug seulement) à la quittance partagée. Il est en XCTest : avec Swift Testing, les attentes du second test échouaient aussitôt.
59. **« Vous » s'ouvre par un chemin de navigation.** Avec un booléen, iOS 18 refermait l'écran quand le clavier se fermait au même moment. Le test du parcours l'a trouvé.
60. **Toute la ligne d'un champ ouvre le clavier**, pas seulement la partie droite.

## Nouveaux écrans

61. **Boutons en verre d'Apple** (`glassProminent`) à partir d'iOS 26, bouton plein du système (`borderedProminent`) avant, avec les mêmes teintes. Bleu pour ce qui fait avancer, bleu pâle pour Réglages, « Annuler », « Fermer » et le retour, blanc sur l'écran d'accueil bleu.
62. **Segments qui glissent.** L'onglet choisi et les choix à deux options sont un seul verre teinté (`glassEffect`) qui se déplace : un bouton `glassProminent` par segment ne pourrait pas glisser de l'un à l'autre.
63. **Taille des boutons.** Le système ajoute ses propres marges, retirées pour garder 44, 50 et 62 points. Un test le vérifie sur chaque version. iOS 26 n'est pas installé sur ce Mac : vérifié sur iOS 18 et iOS 27.
64. **Première ouverture** : accueil, essai, nom, adresse, signature. Elle s'affiche tant que le bailleur n'est pas enregistré, et tout s'enregistre à la fin. Quitter l'app en route la fait recommencer. La carte d'essai est un exemple annoncé comme tel, jamais enregistré.
65. **La signature peut attendre.** Remise avec « Plus tard », elle est demandée quand on touche « Loyer reçu », puis l'app reprend ce loyer. Aucun document ne peut être créé sans elle. Cela remplace la signature obligatoire de la phase 2.
66. **Un logement s'ajoute en cinq questions** et se modifie en un seul formulaire. Depuis la vérification, « Continuer » et le retour ramènent directement à la vérification.
67. **Accord pour l'e-mail.** L'étape demande l'adresse et la date de l'accord. La date n'est pas proposée d'avance : c'est au bailleur de l'indiquer. Sans accord, il choisit « Imprimées ».
68. **Écran vide** : les onglets restent visibles, sans le bouton « + », puisque l'écran a déjà le sien.
69. **Second iPhone.** Traité par la n° 73.

## iCloud

70. **Synchronisation avec l'iCloud privé**, par SwiftData. Sans compte iCloud, tout marche sur l'iPhone seulement. Les modes de test et de tournage ne se synchronisent jamais.
71. **Deux conteneurs iCloud.** Core Data refuse que deux magasins partagent la base privée d'un conteneur (« Cannot assign the same iCloud Container Identifier to multiple persistent stores »), vérifié sur iOS 18 et iOS 27. Le magasin protégé (signature, PDF) a donc le sien, `iCloud.fr.acquitte.documents`. Un seul conteneur obligerait à affaiblir la protection des PDF.
72. **Changements venus d'iCloud** : l'app relit la base quand le système annonce un changement et au retour dans l'app. Un PDF peut arriver après son document : l'écran le dit et l'affiche dès qu'il est là.
73. **Second iPhone.** L'accueil s'affiche tant que rien n'est arrivé. Dès que le bailleur arrive, l'app s'ouvre et ce qui était saisi dans l'accueil est abandonné. Si l'accueil est terminé avant, le bailleur le plus récent l'emporte et la signature existante est gardée.
74. **Numéro en double.** Deux iPhone hors ligne peuvent attribuer le même. Un document émis ne change jamais : l'historique signale les deux, et « Corriger » en crée un nouveau, même sans autre changement.
75. **Versements d'un mois** : ceux du document en vigueur, pour que deux iPhone hors ligne ne comptent pas deux fois le même loyer. L'autre document reste dans l'historique.
76. **Schéma CloudKit.** Lancer l'app en Debug avec `-cloudkit-schema`, sur un appareil connecté à iCloud, crée le schéma complet en développement, dans les deux conteneurs. Le passage en production est définitif et se fait à la main dans la console, avec l'accord de Matthieu.

## Publication

77. **Icône** au format Icon Composer (`AppIcon.icon`) : une seule source pour les versions claire, sombre et teintée.
78. **Captures sur données fictives**, avec `-captures` : en mémoire, au 5 janvier 2027, en Debug seulement. Le rappel montré est le vrai, déclenché plus tôt. Les captures ne tournent qu'à la demande.
79. **Titres des images** en Bricolage Grotesque (licence OFL). Cette police n'est pas dans l'app.
80. **Nom sur l'App Store** : « Acquitte : quittance de loyer », 29 caractères. Le sous-titre et les mots-clés sont ceux du cahier des charges.
81. **Une seule page web** pour la confidentialité et l'assistance (`Design/Confidentialite/index.html`), sans script ni ressource extérieure.  Hébergée sur une page Claude, au choix de Matthieu ; elle doit être partagée publiquement pour qu'Apple puisse l'ouvrir.
82. **Chiffrement.** `ITSAppUsesNonExemptEncryption` vaut `false` : l'app n'utilise que le chiffrement d'iOS.
83. **Couvertures de la fiche.** Une image pour l'en-tête, avec une seule idée, et une pour la recherche, avec le vrai écran, plutôt qu'une image universelle. Les images des achats n'ont ni texte ni capture, selon les règles d'Apple.
84. **Nom public : « Acquitté »**, avec l'accent, au choix de Matthieu : sous l'icône, dans l'app, sur la fiche et pour les achats. Le projet, les identifiants et les conteneurs restent « acquitte ». La n° 80 devient « Acquitté : quittance de loyer ».
85. **Identifiant de l'abonnement** : `fr.acquitte.abonnement.annuel`. App Store Connect a refusé `fr.acquitte.annuel`, déjà pris par un autre achat, et un identifiant ne se réutilise pas.
