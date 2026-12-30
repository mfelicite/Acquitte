import AcquitteDesign
import SwiftUI

extension View {
    /// Le fond d'une liste posée sur la page : une carte et son filet.
    func groupSurface() -> some View {
        background(Color.card, in: .rect(cornerRadius: Radius.card))
            .overlay { RoundedRectangle(cornerRadius: Radius.card).stroke(Color.rule) }
    }
}
