/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation

/// The language of the menus and windows. The clock itself is always Korean.
enum AppLanguage: String, CaseIterable, Identifiable {
    case korean = "ko"
    case english = "en"

    /// Korean on a Korean Mac, English everywhere else
    static var system: AppLanguage {
        let preferred = Locale.preferredLanguages.first ?? ""
        return preferred.hasPrefix("ko") ? .korean : .english
    }

    var id: String { return rawValue }

    var name: String {
        switch self {
        case .korean: return "한글"
        case .english: return "English"
        }
    }

    /// Picks the text for this language
    func text(_ korean: String, _ english: String) -> String {
        switch self {
        case .korean: return korean
        case .english: return english
        }
    }
}
