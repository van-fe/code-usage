import AppKit
import CoreText

enum APIStatusIcon {
    private static let label = CTLineCreateWithAttributedString(NSAttributedString(
        string: "API", attributes: [.font: NSFont.systemFont(ofSize: 6, weight: .bold)]
    ))

    static func draw(_ logo: NSImage?, in frame: CGRect) {
        let badge = CGRect(x: frame.midX - 6.5, y: frame.minY + 0.5, width: 13, height: 6.5)
        let size = min(frame.width, 14)
        if let logo, logo.size.width > 0, logo.size.height > 0 {
            let scale = size / max(logo.size.width, logo.size.height)
            let width = logo.size.width * scale
            let height = logo.size.height * scale
            logo.draw(in: CGRect(x: frame.midX - width / 2, y: frame.maxY - 6.5 - height / 2,
                                 width: width, height: height))
        }

        // Knock out the letters so the menu bar shows through the template image.
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.setFillColor(NSColor.black.cgColor)
        context.addPath(CGPath(roundedRect: badge, cornerWidth: 1.5, cornerHeight: 1.5, transform: nil))
        context.fillPath()
        let bounds = CTLineGetBoundsWithOptions(label, .useGlyphPathBounds)
        context.textMatrix = .identity
        context.textPosition = CGPoint(x: badge.midX - bounds.midX, y: badge.midY - bounds.midY)
        context.setBlendMode(.destinationOut)
        CTLineDraw(label, context)
        context.restoreGState()
    }
}
