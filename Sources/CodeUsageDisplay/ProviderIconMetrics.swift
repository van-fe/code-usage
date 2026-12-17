import AppKit

public enum ProviderIconMetrics {
    private static let cache = NSCache<NSURL, NSImage>()

    /// Measure padding once per asset, then draw the original vector at the requested resolution.
    public static func icon(at url: URL) -> NSImage? {
        if let cached = cache.object(forKey: url as NSURL) { return cached }
        guard let source = NSImage(contentsOf: url) else { return nil }
        let size = NSSize(width: 100, height: 100)
        let box = NSRect(origin: .zero, size: size)
        guard source.size.width > 0, source.size.height > 0 else { return nil }
        let fitted = source.size.aspectFit(in: box)
        let bounds = visibleBounds(of: source, in: fitted) ?? fitted
        let scale = box.width * 0.8 / max(bounds.width, bounds.height)
        let target = NSRect(x: box.midX + (fitted.minX - bounds.midX) * scale,
                            y: box.midY + (fitted.minY - bounds.midY) * scale,
                            width: fitted.width * scale, height: fitted.height * scale)
        let icon = NSImage(size: size, flipped: false) { _ in
            source.draw(in: target)
            return true
        }
        icon.isTemplate = true
        cache.setObject(icon, forKey: url as NSURL)
        return icon
    }

    static func visibleBounds(of source: NSImage, in fitted: NSRect) -> NSRect? {
        let density: CGFloat = 4
        let side = Int(100 * density)
        guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: side * 4, bitsPerPixel: 32),
            let pixels = bitmap.bitmapData, let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.cgContext.clear(CGRect(x: 0, y: 0, width: side, height: side))
        context.cgContext.scaleBy(x: density, y: density)
        source.draw(in: fitted)
        NSGraphicsContext.restoreGraphicsState()

        var left = side, top = side, right = 0, bottom = 0
        for row in 0..<side {
            for column in 0..<side where pixels[(row * side + column) * 4 + 3] > 64 {
                left = min(left, column)
                right = max(right, column + 1)
                top = min(top, row)
                bottom = max(bottom, row + 1)
            }
        }
        guard right > left, bottom > top else { return nil }
        // Bitmap rows start at the top, AppKit drawing coordinates at the bottom.
        return NSRect(x: CGFloat(left) / density, y: CGFloat(side - bottom) / density,
                      width: CGFloat(right - left) / density, height: CGFloat(bottom - top) / density)
    }
}

private extension CGSize {
    func aspectFit(in box: CGRect) -> CGRect {
        let factor = min(box.width / width, box.height / height)
        return CGRect(x: box.midX - width * factor / 2, y: box.midY - height * factor / 2,
                      width: width * factor, height: height * factor)
    }
}
