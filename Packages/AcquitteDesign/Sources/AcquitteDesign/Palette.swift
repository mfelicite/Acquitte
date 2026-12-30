import SwiftUI

/// Une couleur du design system, avec sa valeur claire et sa valeur sombre.
struct ColorToken: Sendable {
    let light: UInt32
    let dark: UInt32

    var color: Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
}

/// Les couleurs du design system, issues de l'icône : bleu, rose, jaune et blanc.
/// Le bleu est ce que le bailleur fait. Le rose et le jaune marquent une étape.
enum Palette {
    static let paper = ColorToken(light: 0xFAFAFD, dark: 0x10112A)
    static let card = ColorToken(light: 0xFFFFFF, dark: 0x1B1D3F)
    static let well = ColorToken(light: 0xECECF5, dark: 0x2A2C55)
    static let rule = ColorToken(light: 0xD9D9E8, dark: 0x3A3D6B)
    static let edge = ColorToken(light: 0x7E7F96, dark: 0x8488BA)
    static let graphite = ColorToken(light: 0x2A2A2A, dark: 0xF3F3FB)
    static let graphiteSoft = ColorToken(light: 0x5A5B6E, dark: 0xB3B5D3)
    static let ink = ColorToken(light: 0x1F22D6, dark: 0xB0B4FF)
    static let action = ColorToken(light: 0x1F22D6, dark: 0x5C5FFF)
    static let onAction = ColorToken(light: 0xFFFFFF, dark: 0xFFFFFF)
    static let inkWash = ColorToken(light: 0xE6E6FC, dark: 0x2B2E6B)
    static let cobalt = ColorToken(light: 0x1F22D6, dark: 0x1F22D6)
    static let pink = ColorToken(light: 0xFFB1CC, dark: 0xFFB1CC)
    static let yellow = ColorToken(light: 0xFFE35A, dark: 0xFFE35A)
    static let onBright = ColorToken(light: 0x2A2A2A, dark: 0x2A2A2A)
    static let attention = ColorToken(light: 0x7F4E00, dark: 0xF5C261)
    static let attentionWash = ColorToken(light: 0xFBEBD2, dark: 0x40321F)
    static let sheet = ColorToken(light: 0xFFFFFF, dark: 0xFFFFFF)
    static let sheetInk = ColorToken(light: 0x2A2A2A, dark: 0x2A2A2A)
    static let sheetSoft = ColorToken(light: 0x5A5B6E, dark: 0x5A5B6E)
    static let sheetRule = ColorToken(light: 0xB9BACB, dark: 0xB9BACB)
    static let sheetPen = ColorToken(light: 0x1F22D6, dark: 0x1F22D6)
}

public extension Color {
    /// Fond de l'app.
    static let paper = Palette.paper.color

    /// Surfaces posées sur le fond : cartes de loyer, groupes de formulaire, offres.
    static let card = Palette.card.color

    /// Zones en creux : bouton désactivé, partie non choisie, piste de progression.
    static let well = Palette.well.color

    /// Filets et perforations décoratifs. Jamais le seul bord d'un contrôle.
    static let rule = Palette.rule.color

    /// Bords qui ont un sens : option non choisie, contour de champ, statut vide.
    static let edge = Palette.edge.color

    /// Texte principal.
    static let graphite = Palette.graphite.color

    /// Texte secondaire.
    static let graphiteSoft = Palette.graphiteSoft.color

    /// Liens, boutons discrets, icônes à toucher, anneau de focus.
    static let ink = Palette.ink.color

    /// Fond du bouton principal, du choix sélectionné et des interrupteurs.
    static let action = Palette.action.color

    /// Texte et icônes sur `action`.
    static let onAction = Palette.onAction.color

    /// Fond du bouton secondaire et des lignes sélectionnées.
    static let inkWash = Palette.inkWash.color

    /// Le bleu de l'icône, identique dans les deux thèmes : boutons posés sur `brightPink` ou `brightYellow`.
    static let cobalt = Palette.cobalt.color

    /// Le rose de l'icône. Grandes surfaces seulement.
    static let brightPink = Palette.pink.color

    /// Le jaune de l'icône. Grandes surfaces seulement.
    static let brightYellow = Palette.yellow.color

    /// Texte sur `brightPink` ou `brightYellow`.
    static let onBright = Palette.onBright.color

    /// Ce qui manque ou se corrige. Toujours avec une icône et des mots.
    static let attention = Palette.attention.color

    /// Fond d'un avis.
    static let attentionWash = Palette.attentionWash.color

    /// La feuille A4, blanche dans les deux thèmes.
    static let sheet = Palette.sheet.color

    /// Texte d'un document.
    static let sheetInk = Palette.sheetInk.color

    /// Texte secondaire d'un document.
    static let sheetSoft = Palette.sheetSoft.color

    /// Filets du tableau d'un document.
    static let sheetRule = Palette.sheetRule.color

    /// La signature du bailleur.
    static let sheetPen = Palette.sheetPen.color
}

private extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1
        )
    }
}
