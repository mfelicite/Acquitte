import XCTest

/// Les parcours, touchés comme par un bailleur.
/// XCTest et non Swift Testing : dans ce dernier, les attentes d'un second test échouent aussitôt.
@MainActor
final class JourneyTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch(_ mode: String) {
        app.launchArguments = [mode, "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
        app.launch()
    }

    /// De la première ouverture à la quittance partagée, puis relue dans l'historique.
    /// La signature est remise à plus tard, puis demandée avant la quittance.
    func testFirstReceipt() throws {
        launch("-empty")
        try tap(app.buttons["Commencer"])
        try tap(app.buttons["Loyer reçu"])
        XCTAssert(app.staticTexts["Quittance prête"].waitForExistence(timeout: 5))
        try next(to: 2, of: 4)
        try fill("Nom", "Claire Vasseur")
        try next(to: 3, of: 4)
        try fill("Adresse", "8 rue du Moulin")
        try fill("Ville", "69003 Lyon")
        try next(to: 4, of: 4)
        XCTAssert(!app.buttons["Terminer"].isEnabled)
        try tap(app.buttons["Plus tard"])

        try tap(app.buttons["Ajouter mon logement"])
        try require(step(1, of: 5).waitForExistence(timeout: 5), "La création du logement ne s'ouvre pas")
        XCTAssert(!app.buttons["Continuer"].isEnabled)
        try fill("Nom", "Studio des Lilas")
        try fill("Adresse", "12 rue des Lilas")
        try fill("Ville", "69007 Lyon")
        try next(to: 2, of: 5)
        try fill("Nom", "Hugo Lemaire")
        try next(to: 3, of: 5)
        try fill("Loyer hors charges", "650")
        try fill("Charges", "70")
        try next(to: 4, of: 5)
        XCTAssert(!app.buttons["Continuer"].isEnabled)
        try tap(app.buttons["Imprimées"])
        try next(to: 5, of: 5)
        // Une ligne ramène à sa question, et « Continuer » revient à la vérification.
        try tap(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Hugo Lemaire'")).firstMatch)
        try require(step(2, of: 5).waitForExistence(timeout: 5), "La ligne ne ramène pas à sa question")
        try next(to: 5, of: 5)
        try tap(app.buttons["Ajouter ce logement"])

        try tap(app.buttons["Loyer reçu"])
        try sign()
        try tap(app.buttons["Enregistrer"])
        XCTAssert(app.staticTexts["Vous allez créer une quittance de loyer."].waitForExistence(timeout: 5))
        // Sans accord du locataire, on ne peut qu'imprimer.
        XCTAssert(!app.buttons["Partager"].exists)
        // Sur un petit écran, il est sous les boutons fixes.
        scroll()
        try tap(app.buttons["Indiquer la date"])
        try fill("E-mail", "hugo@example.com")
        try tap(app.buttons["Enregistrer l’accord"])
        try tap(app.buttons["Partager"])
        try tap(app.descendants(matching: .any).matching(NSPredicate(format: "label IN {'Copier', 'Copy'}")).firstMatch)

        XCTAssert(app.buttons["Ouvrir le document"].waitForExistence(timeout: 10))
        XCTAssert(!app.buttons["Loyer reçu"].exists)
        try tap(app.descendants(matching: .any)["Historique"].firstMatch)
        XCTAssert(app.staticTexts.matching(NSPredicate(format: "label LIKE '720?€'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssert(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Quittance' AND label CONTAINS 'partagée le'")).count == 1)
    }

    /// Lire le reçu en grand pendant la saisie d'une somme.
    func testReadWhileTyping() throws {
        launch("-demo")
        try tap(app.buttons["Loyer reçu"].firstMatch)
        try tap(app.buttons["Une partie"])
        try fill("Somme reçue", "300")
        try tap(app.buttons["Voir en grand"])
        // Sur iOS 18, un écran ouvert pendant que le clavier se ferme pouvait se refermer aussitôt.
        XCTAssert(app.buttons["Voir en grand"].waitForNonExistence(timeout: 5))
        XCTAssert(!app.buttons["Voir en grand"].waitForExistence(timeout: 2))
    }

    /// Arrête le test ici plutôt que de toucher à l'aveugle.
    private func require(_ condition: Bool, _ message: String) throws {
        if !condition { throw NSError(domain: message, code: 1) }
    }

    private func step(_ step: Int, of count: Int) -> XCUIElement {
        app.descendants(matching: .any)["Étape \(step) sur \(count)"].firstMatch
    }

    private func next(to index: Int, of count: Int) throws {
        try tap(app.buttons["Continuer"])
        try require(step(index, of: count).waitForExistence(timeout: 5), "L'étape \(index) ne s'ouvre pas")
    }

    private func tap(_ element: XCUIElement) throws {
        try require(element.waitForExistence(timeout: 10), "\(element) introuvable")
        element.tap()
    }

    private func fill(_ label: String, _ text: String, index: Int = 0) throws {
        let field = app.textFields.matching(identifier: label).element(boundBy: index)
        _ = field.waitForExistence(timeout: 2)
        // Le bas du formulaire n'existe qu'une fois atteint, et le clavier peut le couvrir.
        for _ in 0..<5 where !isReachable(field) {
            scroll()
        }
        try require(field.exists, "\(label) introuvable")
        field.tap()
        field.typeText(text)
    }

    /// Un cinquième d'écran vers le bas du formulaire.
    private func scroll() {
        let form = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45))
        form.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.25)))
    }

    private func isReachable(_ field: XCUIElement) -> Bool {
        guard field.exists else { return false }
        let keyboard = app.keyboards.firstMatch
        return field.frame.maxY < (keyboard.exists ? keyboard.frame.minY - 60 : app.frame.maxY - 60)
    }

    private func sign() throws {
        let pad = app.descendants(matching: .any)["Zone de signature"].firstMatch
        try require(pad.waitForExistence(timeout: 5), "Pas de zone de signature")
        let start = pad.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.6))
        start.press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.35)))
    }
}
