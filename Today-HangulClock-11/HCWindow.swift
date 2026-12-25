/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

/// A transparent window that shows the clock of one screen, on the desktop or
/// (while the interaction shortcut is held) just below normal windows.
@objc(HCWindow)
final class HCWindow: NSWindow {
    private static let frontLevel = NSWindow.Level(
        rawValue: NSWindow.Level.normal.rawValue - 1
    )

    private let webViewController: HCWebViewController

    @objc init(frame: NSRect) {
        webViewController = HCWebViewController(frame: frame)
        super.init(
            contentRect: frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        backgroundColor = .clear
        isOpaque = false
        collectionBehavior = [.transient, .canJoinAllSpaces, .ignoresCycle]
        isRestorable = false
        disableSnapshotRestoration()
        displaysWhenScreenProfileChanges = true
        isReleasedWhenClosed = false
        contentView = webViewController.webView
        sendToDesktop()
    }

    @objc(loadUrl:)
    func load(_ url: URL) {
        webViewController.load(url)
    }

    @objc func reload() {
        webViewController.reload()
    }

    override func close() {
        webViewController.destroy()
        super.close()
    }

    // MARK: events

    @objc func workspaceChanged() {
        webViewController.redraw(after: 0.016)
        webViewController.redraw(after: 0.032)
    }

    @objc func wallpaperChanged() {
        webViewController.redraw()
    }

    // MARK: window level

    @objc func sendToDesktop() {
        // The wallpaper is drawn by a window at (or just above) the desktop
        // level, so stay one/two steps above it. Desktop icons live far higher
        // and remain on top.
        let compatible = UserDefaults.standard.bool(forKey: "compatibilityMode")
        let desktop = Int(CGWindowLevelForKey(.desktopWindow))
        level = NSWindow.Level(rawValue: desktop + (compatible ? 1 : 2))
        acceptsMouseMovedEvents = false
    }

    @objc func comeToFront() {
        if isInFront { return }

        level = HCWindow.frontLevel
        acceptsMouseMovedEvents = true
        NSApp.activate(ignoringOtherApps: false)
        makeKeyAndOrderFront(self)
    }

    private var isInFront: Bool {
        return level == HCWindow.frontLevel
    }

    override var canBecomeKey: Bool { return isInFront }
    override var canBecomeMain: Bool { return isInFront }
    override var acceptsFirstResponder: Bool { return isInFront }
}
