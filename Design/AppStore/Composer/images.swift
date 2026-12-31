// Compose les images de la fiche App Store à partir des captures.
//     swift Design/AppStore/Composer/images.swift
// Lit `Design/AppStore/Captures`, écrit `Design/AppStore/Images` (PNG sans transparence).
import AppKit
import CoreText

struct Page { let capture: String, title: [String], back: UInt32, text: UInt32, sheets: [UInt32] }
let cobalt: UInt32 = 0x1F22D6, pink: UInt32 = 0xFFB1CC, yellow: UInt32 = 0xFFE35A, white: UInt32 = 0xFFFFFF, graphite: UInt32 = 0x2A2A2A
// L'ordre de la fiche : les trois premières se voient dans les résultats de recherche.
let pages = [
    Page(capture: "1-ce-mois-ci", title: ["Loyer reçu ?", "Quittance prête."], back: cobalt, text: white, sheets: [yellow, pink]),
    Page(capture: "2-quittance", title: ["Signée, prête", "à envoyer."], back: pink, text: graphite, sheets: [yellow, cobalt]),
    Page(capture: "3-rappel", title: ["Un rappel", "le jour du loyer."], back: yellow, text: graphite, sheets: [pink, cobalt]),
    Page(capture: "4-recu-partiel", title: ["Payé en partie ?", "Reçu partiel."], back: cobalt, text: white, sheets: [yellow, pink]),
    Page(capture: "5-annee", title: ["Votre année,", "déjà comptée."], back: pink, text: graphite, sheets: [yellow, cobalt])
]

let here = URL(filePath: #filePath).deletingLastPathComponent(), root = here.deletingLastPathComponent()
let fontURL = here.appending(path: "BricolageGrotesque-CondensedExtraBold.ttf")
guard let descriptor = (CTFontManagerCreateFontDescriptorsFromURL(fontURL as CFURL) as? [CTFontDescriptor])?.first else { fatalError("Police introuvable") }
let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32) -> CGColor {
    CGColor(colorSpace: space, components: [16, 8, 0].map { CGFloat(hex >> $0 & 0xFF) / 255 } + [1])!
}

for device in ["iPhone-6.3", "iPhone-6.9"] {
    let output = root.appending(path: "Images/\(device)")
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    for page in pages {
        let source = root.appending(path: "Captures/\(device)/\(page.capture).png")
        guard let shot = NSImage(contentsOf: source)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("Capture absente : \(source.path)") }
        let w = CGFloat(shot.width), h = CGFloat(shot.height)
        let context = CGContext(data: nil, width: shot.width, height: shot.height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        context.interpolationQuality = .high
        context.setFillColor(color(page.back))
        context.fill(CGRect(x: 0, y: 0, width: w, height: h))

        // Le titre, sur deux lignes, à la même taille partout.
        let font = CTFontCreateWithFontDescriptor(descriptor, w * 0.142, nil)
        for (index, line) in page.title.enumerated() {
            let text = CTLineCreateWithAttributedString(NSAttributedString(string: line, attributes: [
                .init(kCTFontAttributeName as String): font, .init(kCTForegroundColorAttributeName as String): color(page.text)
            ]))
            let width = CTLineGetTypographicBounds(text, nil, nil, nil)
            guard width < w * 0.92 else { fatalError("Titre trop large : \(line)") }
            context.textPosition = CGPoint(x: (w - width) / 2, y: h - w * (0.23 + 0.145 * CGFloat(index)))
            CTLineDraw(text, context)
        }

        // L'iPhone, avec les copies rose et jaune qui dépassent. Le bas sort de l'image.
        let scale: CGFloat = 0.8, bezel = w * 0.022
        let screen = CGRect(x: w * (1 - scale) / 2, y: h - w * 0.49 - h * scale, width: w * scale, height: h * scale)
        let body = screen.insetBy(dx: -bezel, dy: -bezel), radius = w * 0.115
        for (sheet, degrees) in zip(page.sheets, [5.0, 2.5]) {
            context.saveGState()
            context.translateBy(x: body.midX, y: body.midY)
            context.rotate(by: -degrees * .pi / 180)
            context.addPath(CGPath(roundedRect: CGRect(x: -body.width / 2, y: -body.height / 2, width: body.width, height: body.height), cornerWidth: radius + bezel, cornerHeight: radius + bezel, transform: nil))
            context.setFillColor(color(sheet))
            context.fillPath()
            context.restoreGState()
        }
        context.addPath(CGPath(roundedRect: body, cornerWidth: radius + bezel, cornerHeight: radius + bezel, transform: nil))
        context.setFillColor(color(0x15151C))
        context.fillPath()
        context.saveGState()
        context.addPath(CGPath(roundedRect: screen, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.clip()
        context.draw(shot, in: screen)
        context.restoreGState()

        let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
        try png.write(to: output.appending(path: "\(page.capture).png"))
    }
    print("\(device) : \(pages.count) images")
}
