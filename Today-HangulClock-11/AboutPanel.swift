/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

/// The standard about panel, with details about this build.
@MainActor
enum AboutPanel {
    static func show() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: "Today Hangul Clock",
            .credits: credits()
        ])
    }

    private static func credits() -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.lineSpacing = 3

        let lines = [
            "최종 빌드: \(buildDescription())",
            "수정 작성자: chekevara",
            "원작자: MR.LEE (LEE SANG HUN)"
        ]
        return NSAttributedString(
            string: lines.joined(separator: "\n"),
            attributes: [
                .font: NSFont.systemFont(ofSize: NSFont.smallSystemFontSize),
                .foregroundColor: NSColor.labelColor,
                .paragraphStyle: style
            ]
        )
    }

    /// Date and commit are passed in by build.sh and the GitHub workflow. For
    /// builds from Xcode, the date of the executable is the build date.
    private static func buildDescription() -> String {
        let date = info("HCBuildDate") ?? executableDate() ?? "알 수 없음"
        if let commit = info("HCBuildCommit") {
            return "\(date) (\(commit))"
        }
        return date
    }

    private static func info(_ key: String) -> String? {
        let value = Bundle.main.object(forInfoDictionaryKey: key) as? String
        return value?.isEmpty == false ? value : nil
    }

    private static func executableDate() -> String? {
        guard
            let path = Bundle.main.executablePath,
            let attributes = try? FileManager.default.attributesOfItem(atPath: path),
            let date = attributes[.modificationDate] as? Date
        else { return nil }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: date)
    }
}
