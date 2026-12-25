// Checks that the running app shows a clock that isn't cut off.
// Usage: swift tests/check-clock.swift <app name> <label>
import AppKit

let arguments = CommandLine.arguments
let appName = arguments[1]
let label = arguments[2]

func fail(_ reason: String) -> Never {
    print("::error::\(label): \(reason)")
    exit(1)
}

let windows = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
let clocks = windows.filter {
    $0[kCGWindowOwnerName as String] as? String == appName
        && ($0[kCGWindowLayer as String] as? Int ?? 0) < 0
}
guard
    let clock = clocks.first,
    let id = clock[kCGWindowNumber as String] as? Int,
    let boundsInfo = clock[kCGWindowBounds as String] as? NSDictionary,
    let bounds = CGRect(dictionaryRepresentation: boundsInfo)
else { fail("no clock window") }

// a picture of just this window, with transparency
let file = NSTemporaryDirectory() + "clock-\(id).png"
let capture = Process()
capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
capture.arguments = ["-x", "-o", "-l\(id)", file]
try capture.run()
capture.waitUntilExit()
guard
    let data = FileManager.default.contents(atPath: file),
    let image = NSBitmapImageRep(data: data)
else { fail("couldn't capture the clock") }

var minX = image.pixelsWide, maxX = -1, minY = image.pixelsHigh, maxY = -1
for y in 0..<image.pixelsHigh {
    for x in 0..<image.pixelsWide where (image.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.05 {
        minX = min(minX, x)
        maxX = max(maxX, x)
        minY = min(minY, y)
        maxY = max(maxY, y)
    }
}

let screen = NSScreen.main?.frame.size ?? .zero
print("\(label): screen \(Int(screen.width))x\(Int(screen.height)), window \(bounds), "
    + "image \(image.pixelsWide)x\(image.pixelsHigh), drawn x \(minX)...\(maxX), y \(minY)...\(maxY)")
if maxX < 0 { fail("nothing is drawn") }
if minX == 0 || minY == 0 || maxX == image.pixelsWide - 1 || maxY == image.pixelsHigh - 1 {
    fail("the clock is cut off")
}
