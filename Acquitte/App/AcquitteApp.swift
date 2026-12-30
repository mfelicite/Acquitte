import AcquitteDesign
import SwiftUI

@main
struct AcquitteApp: App {
    @State private var thisMonth = ThisMonthViewModel()

    var body: some Scene {
        WindowGroup {
            ThisMonthView(model: thisMonth)
                .tint(.ink)
        }
    }
}
