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
    private var settingsWindow: NSWindow?
    private var settingsObserver: AnyCancellable?
    private var minuteTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        quitOtherCopies()
        NSApp.mainMenu = makeMainMenu()

        clocks = ClockWindows(settings: settings)
        statusMenu = StatusMenu(settings: settings) { [weak self] in
            self?.showSettings()
        }

        // objectWillChange fires before the change, so handle it a bit later
        settingsObserver = settings.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.clocks?.update()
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

    private func showSettings() {
        let window = settingsWindow ?? makeSettingsWindow()
        settingsWindow = window
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeSettingsWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(
            rootView: SettingsView(settings: settings) { [weak self] in
                self?.settingsWindow?.close()
            }
        ))
        window.title = "환경설정"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }

    /// Never visible (the app only has a menu bar item), but it provides the
    /// keyboard shortcuts for the settings window.
    private func makeMainMenu() -> NSMenu {
        let edit = NSMenu(title: "편집")
        edit.addItem(withTitle: "오려두기", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "복사하기", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "붙여넣기", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "전체 선택", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "닫기", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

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
