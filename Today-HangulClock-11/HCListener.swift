/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation

/// Calls back for `{type, payload}` events coming from the widget server.
@objc(HCListener)
final class HCListener: NSObject {
    private var callbacks: [String: [(Any?) -> Void]] = [:]

    @objc override init() {
        super.init()
        HCWebSocket.sharedSocket.listen { [weak self] message in
            self?.handle(message)
        }
    }

    @objc(on:do:)
    func on(_ type: String, do callback: @escaping (Any?) -> Void) {
        callbacks[type, default: []].append(callback)
    }

    private func handle(_ message: String) {
        guard
            let json = try? JSONSerialization.jsonObject(with: Data(message.utf8)),
            let event = json as? [String: Any],
            let type = event["type"] as? String
        else { return }

        for callback in callbacks[type] ?? [] {
            callback(event["payload"])
        }
    }
}
