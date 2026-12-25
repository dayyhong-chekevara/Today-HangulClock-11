/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation

/// The single web socket connection to the widget server. Messages sent while
/// it is not open are queued, and a lost connection is reopened.
@objc(HCWebSocket)
final class HCWebSocket: NSObject {
    @objc static let sharedSocket = HCWebSocket()

    private static let reopenDelay: TimeInterval = 0.5

    /// Called with the server's url on every (re)connect
    var onOpen: ((URL) -> Void)?

    private var listeners: [(String) -> Void] = []
    private var queuedMessages: [String] = []
    private var socket: SRWebSocket?
    private var url: URL?
    private var pendingReopen: DispatchWorkItem?

    private var isOpen: Bool {
        // SR_OPEN
        return socket?.readyState.rawValue == 1
    }

    @objc(open:)
    func open(_ newUrl: URL) {
        // the server may come back on another port, so only skip the same url
        if socket != nil && url == newUrl {
            return
        }

        disconnect()
        url = newUrl
        connect(to: newUrl)
    }

    @objc func close() {
        disconnect()
        url = nil
    }

    func send(_ message: String) {
        if isOpen {
            sendNow(message)
        } else {
            queuedMessages.append(message)
        }
    }

    func listen(_ listener: @escaping (String) -> Void) {
        listeners.append(listener)
    }

    private func connect(to url: URL) {
        let newSocket = SRWebSocket(urlRequest: URLRequest(url: url))
        newSocket.delegate = self
        socket = newSocket
        newSocket.open()
    }

    private func disconnect() {
        pendingReopen?.cancel()
        pendingReopen = nil
        socket?.delegate = nil
        socket?.close()
        socket = nil
    }

    private func sendNow(_ message: String) {
        do {
            try socket?.send(string: message)
        } catch {
            NSLog("websocket send failed: %@", error.localizedDescription)
        }
    }

    private func connectionLost(_ lostSocket: SRWebSocket) {
        guard lostSocket === socket else { return }
        disconnect()

        let reopen = DispatchWorkItem { [weak self] in
            guard let self = self, self.socket == nil, let url = self.url else {
                return
            }
            self.connect(to: url)
        }
        pendingReopen = reopen
        DispatchQueue.main.asyncAfter(
            deadline: .now() + HCWebSocket.reopenDelay,
            execute: reopen
        )
    }
}

extension HCWebSocket: SRWebSocketDelegate {
    func webSocketDidOpen(_ webSocket: SRWebSocket) {
        let messages = queuedMessages
        queuedMessages.removeAll()
        messages.forEach { sendNow($0) }

        if let url = url {
            onOpen?(url)
        }
    }

    func webSocket(_ webSocket: SRWebSocket, didReceiveMessage message: Any) {
        guard let text = message as? String else { return }
        listeners.forEach { $0(text) }
    }

    func webSocket(_ webSocket: SRWebSocket, didFailWithError error: Error) {
        connectionLost(webSocket)
    }

    func webSocket(
        _ webSocket: SRWebSocket,
        didCloseWithCode code: Int,
        reason: String?,
        wasClean: Bool
    ) {
        connectionLost(webSocket)
    }
}
