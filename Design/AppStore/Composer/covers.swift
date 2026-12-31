// Compose les couvertures de la fiche App Store et les images des achats intégrés.
//     swift Design/AppStore/Composer/covers.swift [dossier de contrôle]
// Écrit `Design/AppStore/Couvertures` et `Design/AppStore/Achats` (PNG sans transparence).
// Avec un dossier de contrôle, y ajoute chaque couverture réduite à sa zone sûre.
import AppKit
import CoreText

let cobalt: UInt32 = 0x1F22D6, pink: UInt32 = 0xFFB1CC, yellow: UInt32 = 0xFFE35A, white: UInt32 = 0xFFFFFF, graphite: UInt32 = 0x2A2A2A
let here = URL(filePath: #filePath).deletingLastPathComponent(), root = here.deletingLastPathComponent()
let descriptor = (CTFontManagerCreateFontDescriptorsFromURL(here.appending(path: "BricolageGrotesque-CondensedExtraBold.ttf") as CFURL) as? [CTFontDescriptor])![0]
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let check = CommandLine.arguments.dropFirst().first.map { URL(filePath: $0) }

func color(_ hex: UInt32) -> CGColor {
    CGColor(colorSpace: space, components: [16, 8, 0].map { CGFloat(hex >> $0 & 0xFF) / 255 } + [1])!
}

/// Un dessin dont l'origine est en haut à gauche, comme dans les gabarits d'Apple.
struct Canvas {
    let context: CGContext, size: CGSize

    init(_ width: Int, _ height: Int, _ back: UInt32) {
        context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        size = CGSize(width: width, height: height)
        context.interpolationQuality = .high
        context.setFillColor(color(back))
        context.fill(CGRect(origin: .zero, size: size))
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
    }

    func fill(_ path: CGPath, _ hex: UInt32) {
        context.addPath(path)
        context.setFillColor(color(hex))
        context.fillPath()
    }

    /// Tourne autour d'un point, en degrés, dans le sens des aiguilles d'une montre.
    func turned(_ degrees: CGFloat, around point: CGPoint, _ draw: () -> Void) {
        context.saveGState()
        context.translateBy(x: point.x, y: point.y)
        context.rotate(by: degrees * .pi / 180)
        context.translateBy(x: -point.x, y: -point.y)
        draw()
        context.restoreGState()
    }

    /// `x` est le bord gauche, ou le milieu si `centered`.
    func text(_ string: String, size: CGFloat, x: CGFloat, baseline: CGFloat, _ hex: UInt32, centered: Bool = false) {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: string, attributes: [
            .init(kCTFontAttributeName as String): CTFontCreateWithFontDescriptor(descriptor, size, nil),
            .init(kCTForegroundColorAttributeName as String): color(hex)
        ]))
        let width = CTLineGetTypographicBounds(line, nil, nil, nil)
        context.saveGState()
        context.translateBy(x: centered ? x - width / 2 : x, y: baseline)
        context.scaleBy(x: 1, y: -1)
        context.textPosition = .zero
        CTLineDraw(line, context)
        context.restoreGState()
    }

    func image(_ image: CGImage, in rect: CGRect) {
        context.saveGState()
        context.translateBy(x: rect.minX, y: rect.maxY)
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: CGRect(origin: .zero, size: rect.size))
        context.restoreGState()
    }

    func write(_ path: String, safe: CGRect? = nil) throws {
        let image = context.makeImage()!, url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!.write(to: url)
        if let check, let safe, let crop = image.cropping(to: safe) {
            try NSBitmapImageRep(cgImage: crop).representation(using: .png, properties: [:])!.write(to: check.appending(path: "sure-" + url.lastPathComponent))
        }
        print(path)
    }
}

/// Un feuillet du carnet : coins ronds en haut, bas déchiré, comme les feuillets de l'icône.
func sheet(_ rect: CGRect, radius: CGFloat, teeth: Int, depth: CGFloat) -> CGPath {
    let path = CGMutablePath(), step = rect.width / CGFloat(teeth)
    path.move(to: CGPoint(x: rect.minX, y: rect.maxY - depth))
    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
    path.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.minY), radius: radius)
    path.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.minY), tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: radius)
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - depth))
    for tooth in (0..<teeth).reversed() {
        path.addLine(to: CGPoint(x: rect.minX + step * (CGFloat(tooth) + 0.5), y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + step * CGFloat(tooth), y: rect.maxY - depth))
    }
    path.closeSubpath()
    return path
}

// MARK: En-tête de la fiche. Zone sûre : 1646 × 661, à partir de (1097, 493).

let header = Canvas(3840, 1646, cobalt)
let paper = CGRect(x: 1000, y: 330, width: 1840, height: 1010), middle = CGPoint(x: paper.midX, y: paper.midY)
for (hex, degrees, shift) in [(yellow, 11.0, 210.0), (pink, 5.5, 105.0)] {
    header.turned(degrees, around: middle) {
        header.fill(sheet(paper.offsetBy(dx: shift, dy: -shift * 0.12), radius: 70, teeth: 23, depth: 62), hex)
    }
}
header.fill(sheet(paper, radius: 70, teeth: 23, depth: 62), white)
header.text("Loyer reçu ?", size: 300, x: middle.x, baseline: 742, graphite, centered: true)
for index in 0..<33 {
    header.fill(CGPath(ellipseIn: CGRect(x: 1048 + CGFloat(index) * 53.6, y: 812, width: 26, height: 26), transform: nil), cobalt)
}
header.text("Quittance prête.", size: 300, x: middle.x, baseline: 1088, cobalt, centered: true)
try header.write("Couvertures/en-tete.png", safe: CGRect(x: 1097, y: 493, width: 1646, height: 661))

// MARK: Résultats de recherche. Zone sûre : 2168 × 1030, à partir de (836, 765).

let search = Canvas(3840, 2560, cobalt)
guard let shot = NSImage(contentsOf: root.appending(path: "Captures/iPhone-6.9/1-ce-mois-ci.png"))?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("Capture absente") }
let screenWidth: CGFloat = 1040, scale = screenWidth / CGFloat(shot.width)
let screen = CGRect(x: 1950, y: 420, width: screenWidth, height: CGFloat(shot.height) * scale)
let body = screen.insetBy(dx: -28, dy: -28), bodyPath = CGPath(roundedRect: body, cornerWidth: 178, cornerHeight: 178, transform: nil)
for (hex, degrees) in [(yellow, 8.0), (pink, 4.0)] {
    search.turned(degrees, around: CGPoint(x: body.midX, y: body.midY)) { search.fill(bodyPath, hex) }
}
search.fill(bodyPath, 0x15151C)
search.context.saveGState()
search.context.addPath(CGPath(roundedRect: screen, cornerWidth: 150, cornerHeight: 150, transform: nil))
search.context.clip()
search.image(shot, in: screen)
search.context.restoreGState()
for (index, line) in ["Quittance", "de loyer,", "déjà prête."].enumerated() {
    search.text(line, size: 262, x: 856, baseline: 1100 + CGFloat(index) * 264, white)
}
try search.write("Couvertures/recherche.png", safe: CGRect(x: 836, y: 765, width: 2168, height: 1030))

// MARK: Achats intégrés : ni texte, ni capture, ni icône de l'app, selon les règles d'Apple.

/// La pastille « loyer reçu » du widget.
func tick(_ canvas: Canvas, center: CGPoint, radius: CGFloat) {
    canvas.fill(CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2), transform: nil), cobalt)
    canvas.context.setStrokeColor(color(white))
    canvas.context.setLineWidth(radius * 0.24)
    canvas.context.setLineCap(.round)
    canvas.context.setLineJoin(.round)
    canvas.context.addLines(between: [(-0.4, 0.05), (-0.1, 0.36), (0.42, -0.32)].map { CGPoint(x: center.x + $0.0 * radius, y: center.y + $0.1 * radius) })
    canvas.context.strokePath()
}

// Un an : douze loyers reçus.
let yearly = Canvas(1024, 1024, pink)
let page = CGRect(x: 192, y: 150, width: 640, height: 730)
yearly.turned(7, around: CGPoint(x: 512, y: 512)) { yearly.fill(sheet(page, radius: 44, teeth: 11, depth: 44), yellow) }
yearly.fill(sheet(page, radius: 44, teeth: 11, depth: 44), white)
for month in 0..<12 {
    tick(yearly, center: CGPoint(x: 320 + CGFloat(month % 3) * 192, y: 252 + CGFloat(month / 3) * 164), radius: 64)
}
try yearly.write("Achats/annuel.png")

// À vie : un ruban sans fin, perforé comme un feuillet.
let lifetime = Canvas(1024, 1024, yellow)
/// Le ruban est une suite de disques : un trait épais laisserait des coutures dans les courbes.
func ribbon(width: CGFloat, offset: CGFloat, disks: Int, _ hex: UInt32) {
    for disk in 0..<disks {
        let t = CGFloat(disk) / CGFloat(disks) * 2 * .pi, k = 330 / (1 + sin(t) * sin(t))
        let x = 512 + offset + k * cos(t), y = 512 + offset + k * sin(t) * cos(t) * 1.32
        lifetime.fill(CGPath(ellipseIn: CGRect(x: x - width / 2, y: y - width / 2, width: width, height: width), transform: nil), hex)
    }
}
for (hex, offset) in [(pink, 34.0), (white, 17.0), (cobalt, 0.0)] { ribbon(width: 132, offset: offset, disks: 3000, hex) }
ribbon(width: 18, offset: 0, disks: 42, white)
try lifetime.write("Achats/a-vie.png")
