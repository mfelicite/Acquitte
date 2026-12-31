# Fiche App Store : Acquitté

Le nom public est « Acquitté ». Les identifiants (`fr.acquitte…`) restent sans accent.

Textes prêts à coller dans App Store Connect (langue principale : français). `python3 Design/AppStore/verifier.py` contrôle les longueurs.

## Informations de l'app

| Champ | Valeur |
| --- | --- |
| Nom | Acquitté : quittance de loyer |
| Sous-titre | Reçu PDF signé pour bailleur |
| Identifiant | `fr.acquitte.app` |
| Catégorie principale | Finance |
| Classification par âge | 4+ : répondre « Non » ou « Aucun » partout |
| Prix de l'app | Gratuit, avec achats intégrés |
| Disponibilité | France : les documents suivent le droit français |
| Copyright | 2026 Matthieu Felicite |
| URL d'assistance | https://claude.ai/artifact/1c6uzC3NeB5us3wXcrg4JM#assistance |
| URL de confidentialité | https://claude.ai/artifact/1c6uzC3NeB5us3wXcrg4JM |

## Mots-clés

```
propriétaire,locataire,location,bail,charges,gratuit,appartement,meublé,studio,gestion,locative,sci
```

## Texte promotionnel

```
Le loyer est arrivé ? Touchez « Loyer reçu » : la quittance est prête, à envoyer ou à imprimer.
```

## Description

```
Votre locataire veut sa quittance ? Elle est déjà prête.

Acquitté fait une seule chose : la quittance de loyer. Vous touchez « Loyer reçu », le PDF signé est prêt à partir.

LA QUITTANCE EN QUELQUES SECONDES
• Saisissez votre logement une fois : adresse, locataires, loyer, charges, jour du loyer.
• Chaque mois, touchez « Loyer reçu ». Le document est rempli et signé.
• Envoyez-le par e-mail depuis votre app Mail, imprimez-le ou partagez-le.

DES DOCUMENTS JUSTES
• Une page A4 sobre, lisible en noir et blanc.
• Loyer et charges séparés, total en chiffres et en lettres.
• Loyer payé en partie ? Acquitté crée un reçu de paiement partiel, jamais une quittance. Quand le reste arrive, la quittance annule le reçu.
• Aide au logement : la part versée directement au bailleur est indiquée.
• Entrée ou sortie en cours de mois : le loyer est calculé au nombre de jours.
• Une erreur ? Le nouveau document annule et remplace l'ancien, qui reste dans l'historique.
• L'envoi par e-mail demande la date de l'accord du locataire. Sans accord, vous imprimez.

LE RAPPEL DU JOUR DU LOYER
• À 18 h : « Loyer de janvier reçu ? » Répondez « Oui, en entier », « Une partie » ou « Pas encore ».
• Un widget montre les loyers reçus ce mois-ci.

L'ANNÉE D'UN COUP D'ŒIL
• Le total encaissé par logement et par année.
• Le récapitulatif en PDF, ou en CSV pour votre tableur.

VOS DONNÉES RESTENT CHEZ VOUS
• Aucun compte à créer, aucune publicité, aucun suivi.
• Tout est sur votre iPhone et, si vous l'activez, dans votre iCloud privé.
• Verrouillage par Face ID, si vous le souhaitez.

GRATUIT, PUIS À VOTRE CHOIX
• Vos 3 premiers documents sont gratuits et complets. Corriger un document ne compte pas.
• Ensuite, 9,99 € par an ou 24,99 € une seule fois : documents et logements illimités, et partage du récapitulatif annuel.
• Votre historique reste lisible sans payer.

L'abonnement dure un an et se renouvelle automatiquement, sauf résiliation au moins 24 heures avant la fin de la période, dans les réglages de votre compte Apple.

Acquitté ne remplace pas un conseil juridique.

Conditions d'utilisation : https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
```

## Nouveautés de la version 1.0

```
Première version d'Acquitté.
```

## Couvertures

Visibles à partir d'iOS 27, dans l'emplacement des « creative assets » d'App Store Connect. L'aperçu d'App Store Connect montre le recadrage sur chaque appareil : le regarder avant d'envoyer.

| Emplacement | Fichier | Taille |
| --- | --- | --- |
| En-tête de la fiche | `Couvertures/en-tete.png` | 3840 × 1646 |
| Résultats de recherche | `Couvertures/recherche.png` | 3840 × 2560 |

## Captures d'écran

Dans `Images/`, à déposer dans cet ordre. `iPhone-6.3` (1206 × 2622) est la taille exigée par Apple pour une app iPhone, `iPhone-6.9` (1320 × 2868) est facultative. Voir `CAPTURES.md`.

## Achats intégrés

À créer à l'identique dans App Store Connect : l'app les cherche par leur identifiant.

| Champ | Abonnement | Achat unique |
| --- | --- | --- |
| Type | Abonnement auto-renouvelable | Non consommable |
| Identifiant | `fr.acquitte.abonnement.annuel` | `fr.acquitte.avie` |
| Nom de référence | Acquitté annuel | Acquitté à vie |
| Groupe d'abonnements | Acquitté | |
| Durée | 1 an | |
| Prix (France) | 9,99 € | 24,99 € |
| Nom affiché | Acquitté annuel | Acquitté à vie |
| Description | Documents illimités et récapitulatif annuel | Documents et logements illimités à vie |
| Image promotionnelle (1024 × 1024) | `Achats/annuel.png` | `Achats/a-vie.png` |
| Capture pour la validation | `Captures/achat.png` | la même |

## Confidentialité de l'app

À « Collectez-vous des données à partir de cette app ? », répondre **Non**.

- Les données sont sur l'iPhone et dans la base iCloud **privée** de la personne. Vous n'y avez pas accès.
- Aucun outil tiers, aucune mesure d'audience, aucune publicité.
- Les e-mails partent de l'app Mail de la personne, et les achats passent par l'App Store.

## Avant d'envoyer la version

1. Synchronisation iCloud vérifiée sur un vrai iPhone, puis schéma CloudKit déployé en production (`PLAN.md`).
2. Accord « Paid Apps », coordonnées bancaires et fiscales remplis dans App Store Connect : sans eux, les achats ne se chargent pas.
3. Pages de confidentialité et d'assistance en ligne.
4. Achat, restauration et remboursement essayés avec un compte Sandbox.
