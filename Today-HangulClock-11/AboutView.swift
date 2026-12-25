/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import SwiftUI

/// Details about this build and its authors, and the language choice.
struct AboutView: View {
    private static let downloadPage = URL(
        string: "https://github.com/dayyhong-chekevara/Today-HangulClock-11/releases/latest"
    )!

    @ObservedObject var settings: ClockSettings

    var body: some View {
        let language = settings.language

        VStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 80, height: 80)
            Text("Today Hangul Clock")
                .font(.headline)

            VStack(spacing: 4) {
                Text(language.text("버전", "Version") + " " + BuildInfo.version)
                Text(language.text("최종 빌드", "Built") + ": " + BuildInfo.build)
            }
            .font(.subheadline)

            VStack(spacing: 4) {
                Text(language.text("수정 작성자", "Modified by") + ": chekevara")
                Link(
                    language.text("GitHub 다운로드", "Download on GitHub"),
                    destination: AboutView.downloadPage
                )
            }
            .font(.subheadline)

            Text(language.text("원작자", "Original author") + ": MR.LEE (LEE SANG HUN)")
                .font(.subheadline)

            Text(BuildInfo.copyright)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            Picker("", selection: $settings.language) {
                ForEach(AppLanguage.allCases) { choice in
                    Text(choice.name).tag(choice)
                }
            }
            .pickerStyle(RadioGroupPickerStyle())
            .horizontalRadioGroupLayout()
            .labelsHidden()
        }
        .padding(20)
        .frame(width: 320)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private enum BuildInfo {
    static var version: String {
        return info("CFBundleShortVersionString") ?? "-"
    }

    static var copyright: String {
        return info("NSHumanReadableCopyright") ?? ""
    }

    /// Date and commit are passed in by build.sh and the GitHub workflow. For
    /// builds from Xcode, the date of the executable is the build date.
    static var build: String {
        let date = info("HCBuildDate") ?? executableDate() ?? "-"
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
