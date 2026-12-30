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

    /// D'une app vide à la quittance partagée, puis relue dans l'historique.
    func testFirstReceipt() throws {
        launch("-empty")
        try tap(app.buttons["Ajouter mon logement"])
        try fill("Nom", "Studio des Lilas")
        try fill("Adresse", "12 rue des Lilas")
        try fill("Ville", "69007 Lyon")
        try fill("Nom", "Hugo Lemaire", index: 1)
        try fill("Loyer hors charges", "650")
        try fill("Charges", "70")
        try tap(app.buttons["Continuer"])

        let landlord = app.navigationBars["Vous"]
        try require(landlord.waitForExistence(timeout: 5), "« Vous » ne s'ouvre pas")
        try fill("Nom", "Claire Vasseur")
        try fill("Adresse", "8 rue du Moulin")
        try fill("Ville", "69003 Lyon")
        try tap(app.buttons["Ajouter ma signature"])
        try sign()
        try tap(app.buttons["Enregistrer"])
        try tap(landlord.buttons["Terminer"])

        try tap(app.buttons["Loyer reçu"])
        XCTAssert(app.staticTexts["Vous allez créer une quittance de loyer."].waitForExistence(timeout: 5))
        // Sans accord du locataire, on ne peut qu'imprimer.
        XCTAssert(!app.buttons["Partager"].exists)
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

    private func tap(_ element: XCUIElement) throws {
        try require(element.waitForExistence(timeout: 10), "\(element) introuvable")
        element.tap()
    }

    private func fill(_ label: String, _ text: String, index: Int = 0) throws {
        let field = app.textFields.matching(identifier: label).element(boundBy: index)
        _ = field.waitForExistence(timeout: 2)
        // Le bas du formulaire n'existe qu'une fois atteint, et le clavier peut le couvrir.
        for _ in 0..<5 where !isReachable(field) {
            let form = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45))
            form.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.25)))
        }
        try require(field.exists, "\(label) introuvable")
        field.tap()
        field.typeText(text)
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
