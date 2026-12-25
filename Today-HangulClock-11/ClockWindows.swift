/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

/// Shows the clock on the desktop of every display it is enabled for.
@MainActor
final class ClockWindows {
    private let settings: ClockSettings
    private var windows: [NSWindow] = []

    init(settings: ClockSettings) {
        self.settings = settings
    }

    /// Display names, the main display comes first. Displays of the same model
    /// are numbered so that each name is unique.
    static func displays() -> [(name: String, screen: NSScreen)] {
        var uses: [String: Int] = [:]
        return NSScreen.screens.map { screen in
            let name = screen.localizedName
            let count = (uses[name] ?? 0) + 1
            uses[name] = count
            return (name: count == 1 ? name : "\(name) (\(count))", screen: screen)
        }
    }

    /// Matches the windows to the current settings and displays.
    func update() {
        let screens = screensWithClock()

        while windows.count > screens.count {
            windows.removeLast().close()
        }
        while windows.count < screens.count {
            windows.append(makeWindow())
        }
        for (window, screen) in zip(windows, screens) {
            // everything below the menu bar
            var frame = screen.frame
            frame.size.height = screen.visibleFrame.maxY - frame.minY
            window.setFrame(frame, display: false)
            window.level = windowLevel()
            window.orderFrontRegardless()
        }
        redraw()
    }

    func redraw() {
        for window in windows {
            window.contentView?.needsDisplay = true
        }
    }

    private func screensWithClock() -> [NSScreen] {
        if settings.isHidden { return [] }

        let displays = ClockWindows.displays()
        let main = displays.prefix(1).map { $0.screen }
        switch settings.displayMode {
        case .all:
            return displays.map { $0.screen }
        case .main:
            return main
        case .selected:
            let selected = displays
                .filter { settings.selectedDisplays.contains($0.name) }
                .map { $0.screen }
            // none of them is connected right now
            return selected.isEmpty ? main : selected
        }
    }

    /// Always above the wallpaper and below the windows of other apps
    private func windowLevel() -> NSWindow.Level {
        let level = settings.isBehindIcons
            ? CGWindowLevelForKey(.desktopWindow) + 2
            : CGWindowLevelForKey(.desktopIconWindow) + 1
        return NSWindow.Level(rawValue: Int(level))
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: .zero,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        // clicks go through to the desktop
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.contentView = ClockView(settings: settings)
        return window
    }
}
