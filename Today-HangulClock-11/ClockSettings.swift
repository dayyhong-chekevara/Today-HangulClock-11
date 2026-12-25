/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa
import Combine

enum ClockTheme: String, CaseIterable, Identifiable {
    case black
    case white

    var id: String { return rawValue }

    func title(in language: AppLanguage) -> String {
        switch self {
        case .black: return language.text("블랙 한글시계", "Black")
        case .white: return language.text("화이트 한글시계", "White")
        }
    }

    var color: NSColor {
        switch self {
        case .black: return .black
        case .white: return .white
        }
    }
}

enum ClockSize: String, CaseIterable, Identifiable {
    case small = "percent50"
    case medium = "percent75"
    case large = "percent100"

    var id: String { return rawValue }

    var title: String {
        switch self {
        case .small: return "50%"
        case .medium: return "75%"
        case .large: return "100%"
        }
    }

    var scale: CGFloat {
        switch self {
        case .small: return 0.5
        case .medium: return 0.75
        case .large: return 1
        }
    }
}

enum MessagePosition: String, CaseIterable, Identifiable {
    case top
    case bottom
    case left
    case right

    var id: String { return rawValue }

    func title(in language: AppLanguage) -> String {
        switch self {
        case .top: return language.text("위", "Above")
        case .bottom: return language.text("아래", "Below")
        case .left: return language.text("왼쪽", "Left")
        case .right: return language.text("오른쪽", "Right")
        }
    }
}

enum DisplayMode: String {
    case all
    case main
    case selected
}

/// The user's options, saved whenever they change.
final class ClockSettings: ObservableObject {
    private enum Key {
        static let language = "language"
        static let theme = "theme"
        static let size = "clockZoom"
        static let isHidden = "clockHidden"
        static let isBehindIcons = "clockBehindIcons"
        static let messagePosition = "messageDirection"
        static let messageDisabled = "messageDisabled"
        static let customMessage = "customMessage"
        static let displayMode = "displayMode"
        static let selectedDisplays = "selectedDisplays"
    }

    private let defaults: UserDefaults

    @Published var language: AppLanguage {
        didSet {
            // keep following the system unless the user wants the other one
            if language == .system {
                defaults.removeObject(forKey: Key.language)
            } else {
                defaults.set(language.rawValue, forKey: Key.language)
            }
        }
    }

    @Published var theme: ClockTheme {
        didSet { defaults.set(theme.rawValue, forKey: Key.theme) }
    }

    @Published var size: ClockSize {
        didSet { defaults.set(size.rawValue, forKey: Key.size) }
    }

    @Published var isHidden: Bool {
        didSet { defaults.set(isHidden, forKey: Key.isHidden) }
    }

    /// Behind or in front of the icons on the desktop
    @Published var isBehindIcons: Bool {
        didSet { defaults.set(isBehindIcons, forKey: Key.isBehindIcons) }
    }

    @Published var messagePosition: MessagePosition {
        didSet { defaults.set(messagePosition.rawValue, forKey: Key.messagePosition) }
    }

    @Published var showsMessage: Bool {
        didSet {
            defaults.set(showsMessage ? "enabled" : "disabled", forKey: Key.messageDisabled)
        }
    }

    /// Empty for the default message
    @Published var customMessage: String {
        didSet { defaults.set(customMessage, forKey: Key.customMessage) }
    }

    @Published var displayMode: DisplayMode {
        didSet { defaults.set(displayMode.rawValue, forKey: Key.displayMode) }
    }

    /// Names of the displays for `DisplayMode.selected`
    @Published var selectedDisplays: [String] {
        didSet { defaults.set(selectedDisplays, forKey: Key.selectedDisplays) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        language = AppLanguage(
            rawValue: defaults.string(forKey: Key.language) ?? ""
        ) ?? .system
        theme = ClockTheme(rawValue: defaults.string(forKey: Key.theme) ?? "") ?? .white
        size = ClockSize(rawValue: defaults.string(forKey: Key.size) ?? "") ?? .large
        isHidden = defaults.bool(forKey: Key.isHidden)
        isBehindIcons = defaults.object(forKey: Key.isBehindIcons) as? Bool ?? true
        messagePosition = MessagePosition(
            rawValue: defaults.string(forKey: Key.messagePosition) ?? ""
        ) ?? .top
        showsMessage = defaults.string(forKey: Key.messageDisabled) != "disabled"
        let message = defaults.string(forKey: Key.customMessage) ?? ""
        // older versions stored this word for the default message
        customMessage = message == "default" ? "" : message
        displayMode = DisplayMode(
            rawValue: defaults.string(forKey: Key.displayMode) ?? ""
        ) ?? .all
        selectedDisplays = defaults.stringArray(forKey: Key.selectedDisplays) ?? []
    }

    /// The text to show, or nil when there is none
    var message: String? {
        guard showsMessage else { return nil }

        let custom = customMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty {
            return custom.replacingOccurrences(of: "\\n", with: "\n")
        }

        // next to the clock there is only room for short lines
        let isBeside = messagePosition == .left || messagePosition == .right
        return [NSFullUserName(), "오늘도 수고한 당신에게"]
            .filter { !$0.isEmpty }
            .joined(separator: isBeside ? "\n" : " ")
    }

    func toggleDisplay(_ name: String) {
        var names = displayMode == .selected ? selectedDisplays : []
        if let index = names.firstIndex(of: name) {
            names.remove(at: index)
        } else {
            names.append(name)
        }
        selectedDisplays = names
        displayMode = names.isEmpty ? .all : .selected
    }
}
