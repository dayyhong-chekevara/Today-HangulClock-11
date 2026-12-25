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
    }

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

    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }

        let transform = NSAffineTransform()
        transform.translateX(by: bounds.midX, yBy: bounds.midY)
        transform.scale(by: settings.size.scale)
        transform.concat()

        let message = settings.message
        let center = faceCenter(hasMessage: message != nil)
        let face = NSRect(
            x: center.x - Layout.faceSize / 2,
            y: center.y - Layout.faceSize / 2,
            width: Layout.faceSize,
            height: Layout.faceSize
        )

        drawCorners(of: face)
        drawLetters(in: face)
        if let message = message {
            drawMessage(message, around: face)
        }
    }

    private func faceCenter(hasMessage: Bool) -> NSPoint {
        guard hasMessage else { return .zero }

        switch settings.messagePosition {
        case .top: return NSPoint(x: 0, y: 77.5)
        case .bottom: return NSPoint(x: 0, y: -92.5)
        case .left: return NSPoint(x: 230, y: 0)
        case .right: return NSPoint(x: -230, y: 0)
        }
    }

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
        let font = ClockView.font("AppleSDGothicNeo-Light", weight: .light)
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 1, height: -1)
        shadow.shadowBlurRadius = 0
        shadow.shadowColor = NSColor(white: 105 / 255, alpha: 0.4)

        let dim: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: settings.theme.color.withAlphaComponent(0.2)
        ]
        let bright: [NSAttributedString.Key: Any] = [
            .font: font,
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

    private func drawMessage(_ message: String, around face: NSRect) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let text = NSAttributedString(string: message, attributes: [
            .font: ClockView.font("AppleSDGothicNeo-Thin", weight: .ultraLight),
            .foregroundColor: settings.theme.color,
            .paragraphStyle: style
        ])

        let isBeside = settings.messagePosition == .left
            || settings.messagePosition == .right
        let width = isBeside
            ? Layout.sideMessageWidth
            : max(Layout.faceSize, bounds.width / settings.size.scale - 80)
        let options: NSString.DrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]
        let height = ceil(text.boundingRect(
            with: NSSize(width: width, height: .greatestFiniteMagnitude),
            options: options,
            context: nil
        ).height)

        let origin: NSPoint
        switch settings.messagePosition {
        case .top:
            origin = NSPoint(
                x: -width / 2,
                y: face.minY - Layout.spaceBelowTopMessage - height
            )
        case .bottom:
            origin = NSPoint(
                x: -width / 2,
                y: face.maxY + Layout.spaceAboveBottomMessage
            )
        case .left:
            origin = NSPoint(x: -Layout.sideMessageOffset - width / 2, y: -height / 2)
        case .right:
            origin = NSPoint(x: Layout.sideMessageOffset - width / 2, y: -height / 2)
        }

        text.draw(
            with: NSRect(origin: origin, size: NSSize(width: width, height: height)),
            options: options,
            context: nil
        )
    }

    private static func font(_ name: String, weight: NSFont.Weight) -> NSFont {
        return NSFont(name: name, size: Layout.fontSize)
            ?? NSFont.systemFont(ofSize: Layout.fontSize, weight: weight)
    }
}
