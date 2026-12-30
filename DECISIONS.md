# Décisions

## Nom et identifiants

- **Nom affiché : « Acquitte »**, sans accent, comme demandé. `PourAcquitCore` devient `AcquitteCore`.
- **Fiche App Store** : « Acquitte : quittance loyer » (26 caractères sur 30).
- **Identifiants proposés**, à partir du bundle déjà présent dans le projet : `com.matthieufelicite.Acquitte`, `group.com.matthieufelicite.Acquitte`, `iCloud.com.matthieufelicite.Acquitte`. Ils remplacent les `fr.pouracquit…` de la spécification et restent à confirmer avant la phase 2.

## Projet Xcode

- Cible minimale ramenée de 27.3 à 18.0, langage Swift 6 et langue de développement française, comme le demande la section 9.

## Règles métier

- **Numéro** : `2027-01-001` reprend le mois du loyer, pas celui de l'émission. Le compteur est commun à tous les logements et repart à 1 chaque mois. Quittances et reçus partagent la même suite.
- **Prorata** : loyer et charges sont arrondis séparément au centime, puis additionnés. Le jour d'entrée et le jour de sortie comptent.
- **Jour de paiement** : le 31 devient le dernier jour des mois courts. Le mois d'entrée ou de sortie, il reste dans les jours d'occupation.
- **Trop-perçu** : la quittance atteste le loyer dû, pas l'avance. L'avance s'affiche seulement dans l'app.
- **Versement daté du futur** : aucun document ne peut être émis avant cette date. Un accord d'envoi par e-mail daté du futur ne compte pas non plus.
- **Reçus partiels** : la phrase « Cette quittance annule les reçus partiels… » figure sur toutes les quittances, comme dans la section 5, même s'il n'y a pas eu de reçu.
- **Textes du document** : toujours en français, même si l'app passe un jour en anglais. « 1er » est écrit par l'app, car les formateurs système donnent « 1 ».
- **Générateur aléatoire** : aucune règle n'en a besoin pour l'instant, donc aucun paramètre n'existe pour lui.
