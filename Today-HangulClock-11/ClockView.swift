/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

/// Draws the clock and its message around the center of the view.
final class ClockView: NSView {
    /// Measures at 100%, taken from the original web version of the clock
    private enum Layout {
        static let faceSize: CGFloat = 430
        static let facePadding: CGFloat = 50
        static let fontSize: CGFloat = 50
        static let rowHeight: CGFloat = 55
        static let cornerLength: CGFloat = 70
        static let cornerWidth: CGFloat = 10
        static let spaceBelowTopMessage: CGFloat = 105
        static let spaceAboveBottomMessage: CGFloat = 80
        static let sideMessageWidth: CGFloat = 400
        static let sideMessageOffset: CGFloat = 245
        static let margin: CGFloat = 10
    }

    private static let letterFont = font("AppleSDGothicNeo-Light", weight: .light)
    private static let messageFont = font("AppleSDGothicNeo-Thin", weight: .ultraLight)

    /// The part of the screen that the clock may use
    var availableSize = NSSize.zero

    private let settings: ClockSettings

    init(settings: ClockSettings) {
        self.settings = settings
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used from a nib")
    }

    override var isFlipped: Bool { return true }

    /// The size that just fits the clock and its message. Everything is placed
    /// relative to the center, so there is as much room on opposite sides.
    var fittingClockSize: NSSize {
        var content = faceRect()
        if let message = settings.message {
            content = content.union(messageRect(for: messageText(message)))
        }

        let scale = settings.size.scale
        let halfWidth = max(-content.minX, content.maxX) + Layout.margin
        let halfHeight = max(-content.minY, content.maxY) + Layout.margin
        return NSSize(
            width: min(ceil(halfWidth * scale) * 2, availableSize.width),
            height: min(ceil(halfHeight * scale) * 2, availableSize.height)
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        let transform = NSAffineTransform()
        transform.translateX(by: bounds.midX, yBy: bounds.midY)
        transform.scale(by: settings.size.scale)
        transform.concat()

        let face = faceRect()
        drawCorners(of: face)
        drawLetters(in: face)
        if let message = settings.message {
            let text = messageText(message)
            text.draw(
                with: messageRect(for: text),
                options: ClockView.messageOptions,
                context: nil
            )
        }
    }

    // MARK: layout, at 100% and relative to the center

    private func faceRect() -> NSRect {
        let center = faceCenter()
        return NSRect(
            x: center.x - Layout.faceSize / 2,
            y: center.y - Layout.faceSize / 2,
            width: Layout.faceSize,
            height: Layout.faceSize
        )
    }

    private func faceCenter() -> NSPoint {
        guard settings.message != nil else { return .zero }

        switch settings.messagePosition {
        case .top: return NSPoint(x: 0, y: 77.5)
        case .bottom: return NSPoint(x: 0, y: -92.5)
        case .left: return NSPoint(x: 230, y: 0)
        case .right: return NSPoint(x: -230, y: 0)
        }
    }

    private static let messageOptions: NSString.DrawingOptions = [
        .usesLineFragmentOrigin, .usesFontLeading
    ]

    private func messageText(_ message: String) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        return NSAttributedString(string: message, attributes: [
            .font: ClockView.messageFont,
            .foregroundColor: settings.theme.color,
            .paragraphStyle: style
        ])
    }

    private func messageRect(for text: NSAttributedString) -> NSRect {
        let isBeside = settings.messagePosition == .left
            || settings.messagePosition == .right
        let maxWidth = isBeside
            ? Layout.sideMessageWidth
            : max(Layout.faceSize, availableSize.width / settings.size.scale - 80)
        let textSize = text.boundingRect(
            with: NSSize(width: maxWidth, height: .greatestFiniteMagnitude),
            options: ClockView.messageOptions,
            context: nil
        ).size
        // a bit wider, so that rounding can't break the lines differently
        let size = NSSize(
            width: min(ceil(textSize.width) + 4, maxWidth),
            height: ceil(textSize.height)
        )

        let face = faceRect()
        let center: NSPoint
        switch settings.messagePosition {
        case .top:
            center = NSPoint(
                x: 0,
                y: face.minY - Layout.spaceBelowTopMessage - size.height / 2
            )
        case .bottom:
            center = NSPoint(
                x: 0,
                y: face.maxY + Layout.spaceAboveBottomMessage + size.height / 2
            )
        case .left:
            center = NSPoint(x: -Layout.sideMessageOffset, y: 0)
        case .right:
            center = NSPoint(x: Layout.sideMessageOffset, y: 0)
        }
        return NSRect(
            x: center.x - size.width / 2,
            y: center.y - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    // MARK: drawing

    private func drawCorners(of face: NSRect) {
        let length = Layout.cornerLength
        let width = Layout.cornerWidth

        settings.theme.color.setFill()
        NSRect(x: face.minX, y: face.minY, width: length, height: width).fill()
        NSRect(x: face.minX, y: face.minY + width, width: width, height: length - width).fill()
        NSRect(
            x: face.maxX - length, y: face.maxY - width,
            width: length, height: width
        ).fill()
        NSRect(
            x: face.maxX - width, y: face.maxY - length,
            width: width, height: length - width
        ).fill()
    }

    private func drawLetters(in face: NSRect) {
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 1, height: -1)
        shadow.shadowBlurRadius = 0
        shadow.shadowColor = NSColor(white: 105 / 255, alpha: 0.4)

        let dim: [NSAttributedString.Key: Any] = [
            .font: ClockView.letterFont,
            .foregroundColor: settings.theme.color.withAlphaComponent(0.2)
        ]
        let bright: [NSAttributedString.Key: Any] = [
            .font: ClockView.letterFont,
            .foregroundColor: settings.theme.color,
            .shadow: shadow
        ]

        let time = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let lit = ClockFace.litCells(hour: time.hour ?? 0, minute: time.minute ?? 0)
        let columnWidth = NSAttributedString(string: "한 ", attributes: dim).size().width

        for (row, letters) in ClockFace.letters.enumerated() {
            for (column, letter) in letters.enumerated() {
                let isLit = lit.contains(ClockFace.Cell(row, column))
                let text = NSAttributedString(
                    string: letter,
                    attributes: isLit ? bright : dim
                )
                let rowTop = face.minY + Layout.facePadding
                    + CGFloat(row) * Layout.rowHeight
                text.draw(at: NSPoint(
                    x: face.minX + Layout.facePadding + CGFloat(column) * columnWidth,
                    y: rowTop + (Layout.rowHeight - text.size().height) / 2
                ))
            }
        }
    }

    private static func font(_ name: String, weight: NSFont.Weight) -> NSFont {
        return NSFont(name: name, size: Layout.fontSize)
            ?? NSFont.systemFont(ofSize: Layout.fontSize, weight: weight)
    }
}
