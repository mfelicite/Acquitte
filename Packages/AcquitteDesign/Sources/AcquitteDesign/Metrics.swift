import CoreGraphics

/// Les espacements du design system.
public enum Spacing {
    /// Entre un libellé et sa valeur.
    public static let xxs: CGFloat = 4
    /// Entre une icône et son texte.
    public static let xs: CGFloat = 8
    /// Entre les lignes d'une carte.
    public static let s: CGFloat = 12
    /// Marges de l'écran et intérieur des cartes.
    public static let m: CGFloat = 16
    /// Entre deux cartes ou deux groupes.
    public static let l: CGFloat = 24
    /// Au-dessus d'une nouvelle section.
    public static let xl: CGFloat = 32
    /// Autour d'un écran vide.
    public static let xxl: CGFloat = 48
}

/// Les arrondis du design system. Le papier est coupé droit, l'interface est ronde.
public enum Radius {
    public static let sheet: CGFloat = 2
    public static let field: CGFloat = 10
    public static let card: CGFloat = 20
}
