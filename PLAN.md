# Acquitte : plan

La spécification de référence est « 05-pour-acquit ». Le nom de l'app y est remplacé par **Acquitte**. Le tampon garde la mention « POUR ACQUIT », qui est la formule française d'un document payé.

## Arborescence

```
Acquitte.xcodeproj
Acquitte/                    cible de l'app, dossier synchronisé par Xcode
  App/                       point d'entrée, navigation, mode tournage
  Features/
    CeMoisCi/  Emettre/  Logement/  Historique/  Moi/  Reglages/
  Services/                  SwiftData, PDF, envoi, rappels, Face ID, Entitlements
  Resources/                 Localizable.xcstrings, PrivacyInfo.xcprivacy, son du tampon
AcquitteCore/                package Swift local : règles métier, sans SwiftUI ni SwiftData
AcquitteWidget/              cible du widget (phase 5)
AcquitteUITests/             parcours complet (phase 4)
```

## Modèles

Les modèles SwiftData suivent la section 4 de la spécification. Chaque propriété a une valeur par défaut et chaque relation est optionnelle, comme CloudKit l'impose.

| Enregistré (SwiftData) | Calculé (`AcquitteCore`) |
| --- | --- |
| `Landlord` | `LandlordDetails`, copié dans chaque document |
| `Property`, `Lease` | `LeaseTerms` : montant dû par mois, prorata, jour attendu |
| `Payment` | `PaymentEntry`, puis `Settlement` : reçu, reste dû, avance |
| `IssuedDocument` | `RentDocument` : contenu figé, numéro, textes imprimés |

L'app ne choisit jamais « quittance » ou « reçu partiel » : `RentDocument.issue` le déduit des versements. Une quittance pour un loyer incomplet est donc impossible à produire.

## Écrans

- **Ce mois-ci** : une carte par logement avec le mois, le montant et l'état écrit en toutes lettres. « Loyer reçu » est le seul bouton plein de la carte.
- **Émettre** : le document occupe l'écran, comme une feuille posée. Montants et date se corrigent au-dessus. Les actions d'envoi restent en bas, à portée de pouce.
- **Le tampon** est le seul moment expressif. Le reste utilise les composants système : listes, formulaires, barres d'outils.
- **Historique**, **Moi**, **Logement**, **Réglages** : listes et formulaires standard.

La recherche de références sur Mobbin n'a pas pu se faire : l'accès demande un abonnement payant. Ces choix viennent de la spécification seule et sont à revoir si l'accès s'ouvre.

## Risques

| Risque | Réponse |
| --- | --- |
| Deux appareils hors ligne émettent le même numéro | CloudKit interdit l'unicité. À la synchronisation, l'app signale le doublon et propose une correction ; elle ne renumérote jamais un document remis. |
| Schéma CloudKit figé une fois en production | `VersionedSchema` dès la phase 2, déploiement seulement avant TestFlight. |
| Identifiants définitifs (bundle, conteneur iCloud) | À confirmer avant de créer les capacités, en phase 2. |
| Objectif de 3 appuis et 10 secondes | La feuille Mail d'iOS impose un appui sur « Envoyer ». Le parcours est mesuré par un test d'interface. |
| Fichiers `complete` illisibles quand l'iPhone est verrouillé | Le widget et les rappels ne lisent ni PDF ni signature. |
| iPhone réel, sandbox StoreKit, TestFlight | Ces essais demandent votre compte et votre iPhone. |

## Phases

L'ordre est celui de la section 11. Chaque phase se termine par une compilation sans avertissement, les tests, une capture et votre accord.

1. `AcquitteCore` : calculs, montants en lettres, tests.
2. Bailleur, logement, locataire, signature.
3. Le PDF, à valider avant d'aller plus loin.
4. Émission, reçu partiel, envoi, historique, correction.
5. Rappels, widget, Face ID, achats, accessibilité, mode tournage.
6. Fiche App Store, captures, notes pour la validation.
