# Notes pour la validation

À coller dans App Store Connect, champ « Notes » de App Review. En anglais, la langue des équipes d'Apple.

```
Acquitté creates French rent receipts ("quittances de loyer") for private landlords. The app is in French. No account or sign-in is needed.

MAIN FLOW (about 2 minutes)
1. First launch: tap "Commencer". The trial card is only an example. Tap "Continuer", enter any name, then any street and city, then draw a signature and tap "Terminer" (or skip it with "Plus tard").
2. Tap "Ajouter mon logement" and answer the five questions: a home, a tenant, a rent (for example 650) and charges (for example 70), how receipts are delivered (tap "Imprimées" to skip e-mail), then check and tap "Ajouter ce logement".
3. Tap "Loyer reçu". The signed PDF receipt is ready to print or share.
4. "Une partie" records a partial payment. The app then creates a partial payment receipt, never a full receipt, as French law requires.
5. "Historique" lists every document and the yearly total.

E-MAIL
Sending by e-mail opens the system Mail composer. French law requires the tenant's agreement, so the app first asks for the date of that agreement.

IN-APP PURCHASES
The first 3 documents are free. The purchase screen opens when creating a 4th document. It is always available from the settings button (top right), then "Mon achat". Products: fr.acquitte.abonnement.annuel (yearly subscription) and fr.acquitte.avie (one-time purchase). "Restaurer mes achats" is on the same screen. Sharing the yearly summary (PDF or CSV) is part of the purchase.

NOTIFICATIONS
Permission is requested after the first home is added, never at launch. On the rent due day at 18:00, a local notification asks whether the rent was received. To see it, set a home's due day to today before 18:00.

FACE ID
Optional and off by default (settings, "Verrouiller avec Face ID").

DATA
Everything is stored on the device and, when iCloud is on, in the user's private CloudKit database. The developer has no server and collects no data. The remote-notification background mode is used only by CloudKit sync.
```

**Coordonnées** : prénom, nom, téléphone et e-mail, à saisir directement dans App Store Connect.
