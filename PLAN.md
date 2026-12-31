# Acquitte : plan

Référence : `05-pour-acquit.md` (spécification), complétée par les décisions de Matthieu : nom Acquitte, aucun tampon, icône et couleurs du talon « A ». Maquettes : [design system](https://claude.ai/artifact/F6wsrR38kmYUxM59As2mbQ) et [écrans](https://claude.ai/artifact/3rBPdzJPaDshYL5jYr7h7U). Choix détaillés : `DECISIONS.md`. Idées hors périmètre : `IDEES.md`.

## Architecture

MVVM, avec des packages Swift locaux et aucune bibliothèque tierce.

- **Vue** (SwiftUI) : affiche l'état et transmet les gestes. Aucun calcul.
- **ViewModel** (`@Observable`, un par écran) : tient l'état de l'écran, appelle les règles et les données. Il reçoit la date, le calendrier et ses services à la création, pour être testable.
- **Modèle** : règles métier dans `AcquitteCore`, stockage dans `AcquitteData`.

```
Acquitte/
├─ Packages/
│  ├─ AcquitteCore/       règles métier, sans SwiftUI ni données (phase 1)
│  ├─ AcquitteDesign/     couleurs, espacements, composants partagés (phase 1)
│  ├─ AcquitteData/       SwiftData, CloudKit, fichiers protégés (phase 2)
│  └─ AcquitteDocuments/  mise en page et PDF des documents (phase 3)
├─ Acquitte/              dossier synchronisé de l'app
│  ├─ App/                point d'entrée, navigation, mode tournage
│  ├─ Features/<Écran>/   une vue et son ViewModel
│  ├─ Services/           PDF, envoi, rappels, achats, Face ID
│  └─ Resources/          textes, couleurs, confidentialité, StoreKit
├─ AcquitteTests/         tests des ViewModels
├─ AcquitteUITests/       un parcours complet
└─ AcquitteWidget/        petit widget
```

Dépendances : l'app utilise les trois packages, `AcquitteData` utilise `AcquitteCore`, `AcquitteDesign` ne dépend de rien, le widget utilise `AcquitteCore` et `AcquitteDesign`.

## Modèles

En base (`SchemaV1`, phase 2), tout est optionnel ou doté d'une valeur par défaut, sans contrainte d'unicité, comme l'impose CloudKit.

| Modèle | Champs |
| --- | --- |
| `Landlord` | nom, personne ou SCI, adresse, ville, signature |
| `Property` | nom, adresse, ville, baux |
| `Lease` | locataires, e-mail, date de l'accord, loyer, charges, type de charges, jour de paiement, entrée, sortie |
| `Payment` | mois, montant, date de réception, source |
| `IssuedDocument` | type, numéro, mois, date, PDF, contenu figé, envoi, document remplacé |

Dans `AcquitteCore`, des types valeur : `CivilDate`, `Period`, `LeaseTerms`, `AmountDue`, `PaymentEntry`, `PeriodSettlement`, `ReceiptContent`.

## Phases

1. **Projet et règles.** `AcquitteCore`, calculs, montants en lettres, contenu des documents, tests. Socle de `AcquitteDesign`.
2. **Bailleur, logement, locataire, signature.** `AcquitteData`, formulaires, PencilKit.
3. **Le PDF.** Quittance, reçu partiel, correction. À valider avant d'aller plus loin.
4. **Émission et historique.** Cartes de loyer et copies qui glissent, envoi, impression, correction, récapitulatif annuel.
5. **Finitions.** Rappels, widget, Face ID, achats, accessibilité, mode tournage.
6. **Publication.** Fiche App Store, captures, notes pour la validation, icône.

Ajoutés après la phase 5, à la demande de Matthieu : la première ouverture, la création d'un logement en cinq questions et les boutons en verre.

À la fin de chaque phase : compilation sans avertissement, tests, capture, résumé, puis accord de Matthieu.

## Risques

| Risque | Parade |
| --- | --- |
| Identifiants enregistrés chez Apple : difficiles à changer ensuite | Confirmation avant d'activer la moindre capacité |
| Schéma CloudKit absent en production : rien ne se synchronise | Étape explicite avant TestFlight |
| Deux appareils hors ligne peuvent créer le même numéro | Doublon détecté et signalé dans l'historique, un nouveau numéro par « Corriger » |
| Protection complète des PDF et synchronisation en arrière-plan | Stockage séparé, à vérifier sur un vrai iPhone verrouillé |
| La barre d'onglets dessinée par l'app perd les comportements du système | Traits d'accessibilité, retour en haut et très grand texte testés |
| PDF trop long avec trois locataires | Mise en page testée sur le cas le plus chargé |
| Sandbox StoreKit, Mail, Face ID : impossibles à valider entièrement ici | Signalé à chaque phase concernée |

## À faire dans Xcode, par Matthieu

**Avant la phase 2**

1. ~~Confirmer les identifiants ci-dessous.~~ Confirmés par Matthieu le 30 décembre 2026.
2. File > New > Target > Unit Testing Bundle : nom `AcquitteTests`, système de test Swift Testing, cible testée Acquitte.

**Une fois les identifiants confirmés**, cible Acquitte, Signing & Capabilities :

1. Bundle Identifier : `fr.acquitte.app`.
2. iCloud : cocher CloudKit, conteneurs `iCloud.fr.acquitte` et `iCloud.fr.acquitte.documents` (signature et PDF), faits.
3. (Fait) Background Modes : cocher Remote notifications.
4. App Groups : `group.fr.acquitte`.

**Avant la phase 5**

1. (Fait) Target > Widget Extension : nom `AcquitteWidget`, sans Live Activity, Control ni Configuration App Intent. Lui ajouter App Groups `group.fr.acquitte`.
2. (Fait) Target > UI Testing Bundle : nom `AcquitteUITests`.

**Pour essayer l'app depuis Xcode** (Product > Scheme > Edit Scheme > Run)

- Achats : Options > StoreKit Configuration, choisir `Acquitte.storekit`.
- Mode tournage : Arguments, ajouter `-demo`.

| Identifiant | Valeur |
| --- | --- |
| App | `fr.acquitte.app` |
| Groupe | `group.fr.acquitte` |
| Conteneurs iCloud | `iCloud.fr.acquitte`, `iCloud.fr.acquitte.documents` |
| Abonnement annuel | `fr.acquitte.abonnement.annuel` |
| Achat unique | `fr.acquitte.avie` |

**Avant TestFlight : le schéma iCloud**

1. Sur un iPhone connecté à iCloud, lancer l'app depuis Xcode avec l'argument `-cloudkit-schema`, puis retirer l'argument.
2. Dans la console CloudKit, vérifier les deux conteneurs, puis « Deploy Schema Changes » vers la production. C'est définitif.
