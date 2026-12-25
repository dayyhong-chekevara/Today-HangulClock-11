/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

/// Keeps track of the connected screens.
@objc(HCScreensController)
@MainActor
final class HCScreensController: NSObject {
    /// Names by screen id
    @objc private(set) var screens: [NSNumber: String] = [:]
    /// Screen ids, the main screen comes first
    @objc private(set) var sortedScreens: [NSNumber] = []

    private weak var listener: HCScreenChangeListener?
    private let dispatcher = HCDispatcher()

    @objc init(changeListener: HCScreenChangeListener) {
        listener = changeListener
        super.init()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(syncScreens(_:)),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    @objc(syncScreens:)
    func syncScreens(_ sender: Any?) {
        guard updateScreens() else {
            // no display right now, e.g. while waking up
            perform(#selector(syncScreens(_:)), with: nil, afterDelay: 1)
            return
        }
        listener?.screensChanged(screens)
    }

    /// The part of a screen below the menu bar
    @objc(screenRect:)
    func screenRect(_ screenId: NSNumber) -> NSRect {
        let screen = NSScreen.screens.first {
            HCScreensController.id(of: $0) == screenId
        }
        guard var rect = screen?.frame else { return .zero }

        rect.size.height -= NSApp.mainMenu?.menuBarHeight ?? 0
        return rect
    }

    private func updateScreens() -> Bool {
        var names: [NSNumber: String] = [:]
        var ids: [NSNumber] = []
        var uses: [String: Int] = [:]

        for screen in NSScreen.screens {
            guard let id = HCScreensController.id(of: screen) else { continue }

            var name = screen.localizedName
            let count = uses[name, default: 0] + 1
            uses[name] = count
            if count > 1 {
                name += " (\(count))"
            }
            names[id] = name
            ids.append(id)
        }
        if ids.isEmpty { return false }

        screens = names
        sortedScreens = ids
        dispatcher.dispatch("SCREENS_DID_CHANGE", withPayload: ids)
        return true
    }

    private static func id(of screen: NSScreen) -> NSNumber? {
        let key = NSDeviceDescriptionKey("NSScreenNumber")
        return screen.deviceDescription[key] as? NSNumber
    }
}
