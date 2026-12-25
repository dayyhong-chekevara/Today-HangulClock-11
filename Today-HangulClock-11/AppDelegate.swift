/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa
import Combine
import SwiftUI

@main
enum TodayHangulClock {
    // NSApplication doesn't retain its delegate
    @MainActor private static let delegate = AppDelegate()

    @MainActor static func main() {
        let app = NSApplication.shared
        app.delegate = delegate
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = ClockSettings()
    private var clocks: ClockWindows?
    private var statusMenu: StatusMenu?
    private var aboutWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private var settingsObserver: AnyCancellable?
    private var minuteTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        quitOtherCopies()
        NSApp.mainMenu = makeMainMenu()

        clocks = ClockWindows(settings: settings)
        statusMenu = StatusMenu(
            settings: settings,
            showAbout: { [weak self] in self?.showAbout() },
            showSettings: { [weak self] in self?.showSettings() }
        )

        // objectWillChange fires before the change, so handle it a bit later
        settingsObserver = settings.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.clocks?.update()
                self?.updateTitles()
            }

        observeSystem()
        displaysChanged()
        timeChanged()
    }

    /// Another copy (or the app under its old name) would draw a second clock.
    private func quitOtherCopies() {
        let current = NSRunningApplication.current
        let identifiers = [Bundle.main.bundleIdentifier, "me.sangs.hangul.coding.mac"]
        for identifier in identifiers.compactMap({ $0 }) {
            let copies = NSRunningApplication.runningApplications(
                withBundleIdentifier: identifier
            )
            for copy in copies where copy != current {
                copy.terminate()
            }
        }
    }

    private func observeSystem() {
        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(displaysChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(timeChanged),
            name: .NSSystemClockDidChange,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(timeChanged),
            name: .NSSystemTimeZoneDidChange,
            object: nil
        )
        // macOS may slow the timer down while the clock is completely covered
        center.addObserver(
            self,
            selector: #selector(minutePassed),
            name: NSWindow.didChangeOcclusionStateNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(timeChanged),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    @objc private func displaysChanged() {
        clocks?.update()
    }

    /// Redraws now and then at the start of every minute.
    @objc private func timeChanged() {
        minuteTimer?.invalidate()

        let now = Date().timeIntervalSinceReferenceDate
        let nextMinute = Date(timeIntervalSinceReferenceDate: (now / 60).rounded(.down) * 60 + 60)
        let timer = Timer(
            fireAt: nextMinute,
            interval: 60,
            target: self,
            selector: #selector(minutePassed),
            userInfo: nil,
            repeats: true
        )
        // also while a menu is open
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer

        clocks?.redraw()
    }

    @objc private func minutePassed() {
        clocks?.redraw()
    }

    private func showAbout() {
        let window = aboutWindow ?? makeWindow(AboutView(settings: settings))
        aboutWindow = window
        show(window)
    }

    private func showSettings() {
        let window = settingsWindow ?? makeWindow(
            SettingsView(settings: settings) { [weak self] in
                self?.settingsWindow?.close()
            }
        )
        settingsWindow = window
        show(window)
    }

    private func makeWindow<Content: View>(_ content: Content) -> NSWindow {
        let window = NSWindow(
            contentViewController: NSHostingController(rootView: content)
        )
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    private func show(_ window: NSWindow) {
        updateTitles()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func updateTitles() {
        let language = settings.language
        aboutWindow?.title = language.text("한글시계 정보", "About")
        settingsWindow?.title = language.text("환경설정", "Settings")
    }

    /// Never visible (the app only has a menu bar item), but it provides the
    /// keyboard shortcuts for the settings window.
    private func makeMainMenu() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        let main = NSMenu()
        // the first item is always the application menu
        for submenu in [NSMenu(), edit] {
            let item = NSMenuItem()
            item.submenu = submenu
            main.addItem(item)
        }
        return main
    }
}
