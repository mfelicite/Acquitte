import StoreKitTest
import XCTest

/// Les captures de la fiche App Store, sur les données fictives de `-captures`.
/// Lancées seulement à la demande : voir `Design/AppStore/CAPTURES.md`.
@MainActor
final class StoreCapturesTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURES"] == "1", "Captures à la demande seulement")
        continueAfterFailure = false
        app.launchArguments = ["-captures", "-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
    }

    func testMonthReceiptAndPartialPayment() throws {
        app.launch()
        let open = app.buttons["Ouvrir le document"].firstMatch
        XCTAssert(open.waitForExistence(timeout: 20))
        try capture("1-ce-mois-ci")

        open.tap()
        XCTAssert(app.buttons["Corriger"].waitForExistence(timeout: 5))
        try capture("2-quittance")
        app.buttons["Fermer"].tap()

        app.buttons["Loyer reçu"].firstMatch.tap()
        XCTAssert(app.buttons["Une partie"].waitForExistence(timeout: 5))
        app.buttons["Une partie"].tap()
        let amount = app.textFields["Somme reçue"]
        XCTAssert(amount.waitForExistence(timeout: 5))
        amount.tap()
        amount.typeText("600")
        let done = app.buttons["OK"].firstMatch
        if done.waitForExistence(timeout: 2) { done.tap() }
        try capture("4-recu-partiel")
    }

    func testHistory() throws {
        app.launch()
        XCTAssert(app.buttons["Ouvrir le document"].firstMatch.waitForExistence(timeout: 20))
        app.descendants(matching: .any)["Historique"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label CONTAINS '2027'")).firstMatch.tap()
        let year = app.buttons["2026"].firstMatch
        XCTAssert(year.waitForExistence(timeout: 5))
        year.tap()
        try capture("5-annee")
    }

    /// Le rappel ouvert sur ses trois réponses, par-dessus l'écran d'accueil.
    func testReminder() throws {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        app.launchArguments.append("-captures-reminder")
        app.launch()
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN {'Autoriser', 'Allow'}")).firstMatch
        if allow.waitForExistence(timeout: 8) { allow.tap() }
        XCUIDevice.shared.press(.home)
        // La première page, sans l'app de test.
        Thread.sleep(forTimeInterval: 1)
        XCUIDevice.shared.press(.home)
        let banner = springboard.descendants(matching: .any)["NotificationShortLookView"].firstMatch
        XCTAssert(banner.waitForExistence(timeout: 25), "Le rappel ne s'est pas affiché")
        banner.press(forDuration: 1.5)
        XCTAssert(springboard.buttons["Oui, en entier"].waitForExistence(timeout: 5))
        XCTAssertFalse(springboard.keyboards.firstMatch.exists, "Cocher I/O > Keyboard > Connect Hardware Keyboard")
        try capture("3-rappel")
        XCUIDevice.shared.press(.home)
    }

    /// L'écran d'achat, que demande Apple pour valider les achats intégrés.
    func testOffer() throws {
        let session = try SKTestSession(contentsOf: Self.project.appending(path: "AcquitteTests/Acquitte.storekit"))
        session.disableDialogs = true
        session.clearTransactions()
        app.launchArguments.append("-captures-offer")
        app.launch()
        XCTAssert(app.buttons["Réglages"].firstMatch.waitForExistence(timeout: 20))
        app.buttons["Réglages"].firstMatch.tap()
        let purchase = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mon achat'")).firstMatch
        XCTAssert(purchase.waitForExistence(timeout: 5))
        purchase.tap()
        XCTAssert(app.buttons.matching(NSPredicate(format: "label CONTAINS 'par an'")).firstMatch.waitForExistence(timeout: 10))
        try capture("achat")
    }

    private static let project = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

    /// Une app lancée dans le simulateur peut écrire sur le disque du Mac.
    private func capture(_ name: String) throws {
        Thread.sleep(forTimeInterval: 1.5)
        let screenshot = XCUIScreen.main.screenshot()
        let width = Int(screenshot.image.size.width * screenshot.image.scale)
        let device = switch width {
        case 1320: "iPhone-6.9"
        case 1206: "iPhone-6.3"
        default: "Autre-\(width)"
        }
        let folder = Self.project.appending(path: "Design/AppStore/Captures/\(device)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try screenshot.pngRepresentation.write(to: folder.appending(path: "\(name).png"))
    }
}
