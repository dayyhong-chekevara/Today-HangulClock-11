// Checks that the clock of the running app stays behind other windows, also
// while the user clicks on the desktop.
// Usage: swift tests/check-order.swift <app name> <label>
import AppKit

let appName = CommandLine.arguments[1]
let label = CommandLine.arguments[2]

func fail(_ reason: String) -> Never {
    print("::error::\(label): \(reason)")
    exit(1)
}

/// The windows on the screen from front to back
func windows() -> [[String: Any]] {
    return CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
}

func wait(_ seconds: TimeInterval) {
    RunLoop.main.run(until: Date().addingTimeInterval(seconds))
}

func click(_ point: CGPoint) {
    for type in [CGEventType.leftMouseDown, .leftMouseUp] {
        CGEvent(
            mouseEventSource: nil, mouseType: type,
            mouseCursorPosition: point, mouseButton: .left
        )?.post(tap: .cghidEventTap)
        wait(0.05)
    }
}

func activeApp() -> String {
    return NSWorkspace.shared.frontmostApplication?.localizedName ?? "none"
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
guard let screen = NSScreen.main?.frame else { fail("no screen") }
let other = NSWindow(
    contentRect: NSRect(x: screen.midX - 200, y: screen.midY - 150, width: 400, height: 300),
    styleMask: [.titled], backing: .buffered, defer: false
)
other.title = "Other app"

for round in 1...3 {
    app.activate(ignoringOtherApps: true)
    other.makeKeyAndOrderFront(nil)
    other.orderFrontRegardless()
    wait(1)
    let before = activeApp()

    // the left edge in the middle: no menu bar, Dock or icons
    click(CGPoint(x: 6, y: screen.height / 2))
    var samples = 0
    let end = Date().addingTimeInterval(1.5)
    while Date() < end {
        let all = windows()
        guard
            let clock = all.firstIndex(where: {
                $0[kCGWindowOwnerName as String] as? String == appName
                    && ($0[kCGWindowLayer as String] as? Int ?? 0) < 0
            })
        else { fail("the clock isn't on the screen") }
        let covered = all[(clock + 1)...].filter {
            ($0[kCGWindowLayer as String] as? Int ?? 0) >= 0
        }
        if !covered.isEmpty { fail("the clock is over other windows") }
        samples += 1
        wait(0.01)
    }
    print("\(label): click \(round), allowed \(CGPreflightPostEventAccess()), "
        + "active before \(before), after \(activeApp()), clock behind in \(samples) looks")
}
