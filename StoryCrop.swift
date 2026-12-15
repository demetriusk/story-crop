import AppKit
import ImageIO
import UniformTypeIdentifiers

struct Format: Equatable {
    let label: String
    let suffix: String
    let size: CGSize

    /// Keys 1-5 pick these in order.
    static let all = [
        Format(label: "Story 9:16", suffix: "story", size: CGSize(width: 1080, height: 1920)),
        Format(label: "Post 3:4", suffix: "3x4", size: CGSize(width: 1080, height: 1440)),
        Format(label: "Post 4:5", suffix: "4x5", size: CGSize(width: 1080, height: 1350)),
        Format(label: "Square 1:1", suffix: "1x1", size: CGSize(width: 1080, height: 1080)),
        Format(label: "Wide 16:9", suffix: "16x9", size: CGSize(width: 1920, height: 1080)),
    ]
}

/// A fixed-ratio frame in image pixels, origin top-left, always inside the image.
struct CropFrame {
    let image: CGSize
    let output: CGSize
    private(set) var rect: CGRect

    private var maxWidth: CGFloat { min(image.width, image.height * output.width / output.height) }

    init(image: CGSize, output: CGSize, center: CGPoint? = nil) {
        self.image = image
        self.output = output
        rect = .zero
        setWidth(maxWidth, center: center ?? CGPoint(x: image.width / 2, y: image.height / 2))
    }

    mutating func move(dx: CGFloat, dy: CGFloat) {
        rect.origin.x = min(max(rect.minX + dx, 0), image.width - rect.width)
        rect.origin.y = min(max(rect.minY + dy, 0), image.height - rect.height)
    }

    mutating func scale(_ factor: CGFloat) {
        setWidth(rect.width * factor, center: CGPoint(x: rect.midX, y: rect.midY))
    }

    private mutating func setWidth(_ width: CGFloat, center: CGPoint) {
        let w = min(max(width, maxWidth * 0.2), maxWidth)
        let h = w * output.height / output.width
        rect = CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)
        move(dx: 0, dy: 0)
    }
}

/// Decodes at full size with EXIF rotation applied.
func loadImage(_ url: URL) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
          let w = props[kCGImagePropertyPixelWidth] as? Int,
          let h = props[kCGImagePropertyPixelHeight] as? Int else { return nil }
    return CGImageSourceCreateThumbnailAtIndex(source, 0, [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: max(w, h),
    ] as CFDictionary)
}

/// Writes a JPEG at the format's size next to the source. Never overwrites.
func saveCrop(_ image: CGImage, rect: CGRect, format: Format, source: URL) -> URL? {
    let outputSize = format.size
    guard let ctx = CGContext(
        data: nil, width: Int(outputSize.width), height: Int(outputSize.height),
        bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fill(CGRect(origin: .zero, size: outputSize))
    ctx.interpolationQuality = .high
    let s = outputSize.width / rect.width
    let w = CGFloat(image.width), h = CGFloat(image.height)
    ctx.draw(image, in: CGRect(x: -rect.minX * s, y: -(h - rect.maxY) * s, width: w * s, height: h * s))

    let base = source.deletingPathExtension().path + "-" + format.suffix
    var path = base + ".jpg", n = 2
    while FileManager.default.fileExists(atPath: path) { path = "\(base)-\(n).jpg"; n += 1 }
    let url = URL(fileURLWithPath: path)
    guard let result = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
    else { return nil }
    CGImageDestinationAddImage(dest, result, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
    return CGImageDestinationFinalize(dest) ? url : nil
}

final class CropView: NSView {
    var image: CGImage? {
        didSet {
            guard let image else { return }
            frameInImage = CropFrame(image: CGSize(width: image.width, height: image.height), output: format.size)
        }
    }
    private(set) var format = Format.all[0] {
        didSet {
            let old = frameInImage
            frameInImage = CropFrame(image: old.image, output: format.size,
                                     center: CGPoint(x: old.rect.midX, y: old.rect.midY))
        }
    }
    private(set) var frameInImage = CropFrame(image: CGSize(width: 9, height: 16), output: Format.all[0].size) {
        didSet { needsDisplay = true; onChange() }
    }
    var onChange: () -> Void = {}
    var onSave: () -> Void = {}
    var onSkip: () -> Void = {}

    private let footerHeight: CGFloat = 68
    private let hintHeight: CGFloat = 28
    private let formatPicker = NSSegmentedControl(
        labels: Format.all.enumerated().map { "\($0 + 1)  \($1.label)" },
        trackingMode: .selectOne, target: nil, action: #selector(pickFormat))

    override init(frame: NSRect) {
        super.init(frame: frame)
        formatPicker.target = self
        let saved = UserDefaults.standard.string(forKey: "format")
        formatPicker.selectedSegment = Format.all.firstIndex { $0.suffix == saved } ?? 0
        format = Format.all[formatPicker.selectedSegment]
        formatPicker.refusesFirstResponder = true
        formatPicker.appearance = NSAppearance(named: .darkAqua)
        formatPicker.setAccessibilityLabel("Aspect ratio")
        formatPicker.sizeToFit()
        addSubview(formatPicker)
    }

    required init?(coder: NSCoder) { fatalError("Not used") }

    override func layout() {
        super.layout()
        formatPicker.setFrameOrigin(CGPoint(x: (bounds.width - formatPicker.frame.width) / 2,
                                            y: bounds.height - footerHeight))
    }

    @objc private func pickFormat() {
        format = Format.all[formatPicker.selectedSegment]
        UserDefaults.standard.set(format.suffix, forKey: "format")
    }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }

    /// Points per image pixel.
    private var zoom: CGFloat {
        let size = frameInImage.image
        return min((bounds.width - 32) / size.width, (bounds.height - footerHeight - 32) / size.height)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0.1, alpha: 1).setFill()
        bounds.fill()
        guard let image else { return }

        let z = zoom, size = frameInImage.image
        let origin = CGPoint(x: (bounds.width - size.width * z) / 2,
                             y: (bounds.height - footerHeight - size.height * z) / 2)
        let area = CGRect(origin: origin, size: CGSize(width: size.width * z, height: size.height * z))
        NSImage(cgImage: image, size: size).draw(
            in: area, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)

        let r = frameInImage.rect
        let crop = CGRect(x: origin.x + r.minX * z, y: origin.y + r.minY * z, width: r.width * z, height: r.height * z)
        let shade = NSBezierPath(rect: area)
        shade.appendRect(crop)
        shade.windingRule = .evenOdd
        NSColor(white: 0, alpha: 0.6).setFill()
        shade.fill()
        NSColor.white.setStroke()
        let border = NSBezierPath(rect: crop)
        border.lineWidth = 2
        border.stroke()

        let hint = NSAttributedString(
            string: "1–5: ratio    Drag: move    Scroll: resize    Return: save    Space: skip    Esc: quit",
            attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor(white: 0.8, alpha: 1)])
        hint.draw(at: CGPoint(x: (bounds.width - hint.size().width) / 2, y: bounds.height - hintHeight))
    }

    override func mouseDragged(with event: NSEvent) {
        frameInImage.move(dx: event.deltaX / zoom, dy: event.deltaY / zoom)
    }

    override func scrollWheel(with event: NSEvent) {
        let step: CGFloat = event.hasPreciseScrollingDeltas ? 0.004 : 0.04
        frameInImage.scale(1 + event.scrollingDeltaY * step)
    }

    override func magnify(with event: NSEvent) {
        frameInImage.scale(1 + event.magnification)
    }

    override func keyDown(with event: NSEvent) {
        let nudge = max(frameInImage.image.width, frameInImage.image.height) * 0.005
        switch event.keyCode {
        case 36, 76: if !event.isARepeat { onSave() }
        case 49: if !event.isARepeat { onSkip() }
        case 53: NSApp.terminate(nil)
        case 123: frameInImage.move(dx: -nudge, dy: 0)
        case 124: frameInImage.move(dx: nudge, dy: 0)
        case 125: frameInImage.move(dx: 0, dy: nudge)
        case 126: frameInImage.move(dx: 0, dy: -nudge)
        default:
            switch event.charactersIgnoringModifiers {
            case "+", "=": frameInImage.scale(1.05)
            case "-": frameInImage.scale(0.95)
            case let key?:
                guard let n = Int(key), Format.all.indices.contains(n - 1) else { return super.keyDown(with: event) }
                formatPicker.selectedSegment = n - 1
                pickFormat()
            default: super.keyDown(with: event)
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var queue: [URL] = []
    private var index = 0
    private(set) var view: CropView!
    private(set) var window: NSWindow!
    var onFinish: () -> Void = { NSApp.terminate(nil) }

    func application(_ application: NSApplication, open urls: [URL]) {
        queue += urls
        if window == nil { start() } else { updateTitle() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard window != nil else { return onFinish() }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func start() {
        let screen = NSScreen.main?.visibleFrame.size ?? CGSize(width: 1280, height: 800)
        view = CropView(frame: CGRect(x: 0, y: 0, width: min(screen.width * 0.7, 1200), height: screen.height * 0.85))
        window = NSWindow(contentRect: view.frame, styleMask: [.titled, .closable, .resizable],
                          backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentMinSize = CGSize(width: 600, height: 440)
        window.contentView = view
        window.makeFirstResponder(view)
        window.center()
        view.onChange = { [weak self] in self?.updateTitle() }
        view.onSkip = { [weak self] in self?.advance() }
        view.onSave = { [weak self] in self?.save() }
        showCurrent()
    }

    private func showCurrent() {
        while index < queue.count {
            if let image = loadImage(queue[index]) {
                view.image = image
                return
            }
            alert("Can't open \(queue[index].lastPathComponent)", "The file isn't a readable image. It was skipped.")
            index += 1
        }
        onFinish()
    }

    private func advance() {
        index += 1
        showCurrent()
    }

    private func save() {
        guard let image = view.image else { return }
        if saveCrop(image, rect: view.frameInImage.rect, format: view.format, source: queue[index]) != nil {
            advance()
        } else {
            alert("Can't save the crop", "Check that Story Crop can write to \(queue[index].deletingLastPathComponent().path).")
        }
    }

    private func updateTitle() {
        guard index < queue.count else { return }
        let r = view.frameInImage.rect
        window.title = queue[index].lastPathComponent
        window.subtitle = "\(index + 1) of \(queue.count)  ·  \(Int(r.width)) × \(Int(r.height)) px"
            + (r.width < view.format.size.width ? "  ·  will be upscaled" : "")
    }

    private func alert(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.runModal()
    }
}
