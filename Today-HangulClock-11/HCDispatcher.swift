/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation

/// Sends `{type, payload}` events to the widget server.
@objc(HCDispatcher)
final class HCDispatcher: NSObject {
    @objc(dispatch:withPayload:)
    func dispatch(_ type: String, withPayload payload: Any) {
        let message: [String: Any] = ["type": type, "payload": payload]

        // JSONSerialization raises an (uncatchable) exception for invalid objects
        guard JSONSerialization.isValidJSONObject(message) else {
            NSLog("can't send %@: payload is not valid JSON", type)
            return
        }

        do {
            let data = try JSONSerialization.data(withJSONObject: message)
            HCWebSocket.sharedSocket.send(String(decoding: data, as: UTF8.self))
        } catch {
            NSLog("can't send %@: %@", type, error.localizedDescription)
        }
    }
}
