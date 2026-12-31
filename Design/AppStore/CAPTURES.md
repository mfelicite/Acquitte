# Captures et images de la fiche

1. **Captures** : l'app avec l'argument `-captures` montre des données fictives, au 5 janvier 2027. Rien n'est écrit dans les vraies données. Les images vont dans `Captures/`.
2. **Images** : le titre, le fond et l'iPhone sont ajoutés autour des captures. Elles vont dans `Images/`.

```sh
# Une fois : les deux simulateurs, en français, puis redémarrés
xcrun simctl create "Acquitte captures 6.3" "iPhone 18 Pro"
xcrun simctl create "Acquitte captures 6.9" "iPhone 18 Pro Max"
xcrun simctl spawn <identifiant> defaults write -g AppleLanguages -array fr-FR
xcrun simctl spawn <identifiant> defaults write -g AppleLocale fr_FR

# À chaque démarrage : 9:41, batterie pleine
xcrun simctl status_bar <identifiant> override --time "9:41" --batteryState discharging --batteryLevel 100 --cellularMode active --cellularBars 4 --wifiBars 3 --operatorName ""

# Les captures, puis les images
TEST_RUNNER_CAPTURES=1 xcodebuild test -project Acquitte.xcodeproj -scheme Acquitte \
  -destination "name=Acquitte captures 6.3" -destination "name=Acquitte captures 6.9" -only-testing:AcquitteUITests/StoreCapturesTests
swift Design/AppStore/Composer/images.swift
swift Design/AppStore/Composer/covers.swift
```

Dans le Simulateur, cocher I/O > Keyboard > Connect Hardware Keyboard, sinon le clavier couvre le rappel.

Les titres et leur ordre se changent en haut de `Composer/images.swift`. Police des titres : Bricolage Grotesque, licence libre OFL, jointe.

Apple exige la taille 6,3 pouces (1206 × 2622), et pas de captures iPad pour une app iPhone. À partir d'avril 2027, il demandera aussi des captures d'iPhone Duo.
