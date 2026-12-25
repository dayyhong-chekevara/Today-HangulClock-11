/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation
import ServiceManagement

/// Starts the app when the user logs in (macOS 13 or newer).
enum LoginItem {
    static var isSupported: Bool {
        if #available(macOS 13.0, *) {
            return true
        }
        return false
    }

    static var isEnabled: Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }

    /// The user switched the app off in the system settings
    static var needsApproval: Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .requiresApproval
        }
        return false
    }

    /// Returns a description of the problem if it didn't work.
    static func setEnabled(_ enabled: Bool) -> String? {
        guard #available(macOS 13.0, *) else { return nil }

        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return nil
        } catch {
            NSLog("couldn't change the login item: %@", error.localizedDescription)
            return error.localizedDescription
        }
    }
}
