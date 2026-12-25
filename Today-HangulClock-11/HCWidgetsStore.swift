/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Foundation

/// Where a widget is shown. Mirrors the settings in server/src/reducer.js.
struct HCWidgetSettings {
    var showOnAllScreens = true
    var showOnSelectedScreens = false
    var showOnMainScreen = false
    var hidden = false
    var screens: [NSNumber] = []

    init() {}

    init(json: [String: Any]) {
        showOnAllScreens = json["showOnAllScreens"] as? Bool ?? true
        showOnSelectedScreens = json["showOnSelectedScreens"] as? Bool ?? false
        showOnMainScreen = json["showOnMainScreen"] as? Bool ?? false
        hidden = json["hidden"] as? Bool ?? false
        screens = json["screens"] as? [NSNumber] ?? []
    }
}

/// The app's copy of the widget server's state, kept up to date by its events.
@objc(HCWidgetsStore)
final class HCWidgetsStore: NSObject {
    private(set) var sortedWidgets: [String] = []

    private let listener = HCListener()
    private var widgets: [String: [String: Any]] = [:]
    private var settings: [String: HCWidgetSettings] = [:]
    private var changeHandler: (() -> Void)?

    @objc override init() {
        super.init()
        listenToWidgets()
        listenToSettings()

        HCWebSocket.sharedSocket.onOpen = { [weak self] url in
            self?.fetchState(from: url)
        }
    }

    @objc(onChange:)
    func onChange(_ handler: @escaping () -> Void) {
        changeHandler = handler
    }

    @objc func reset() {
        widgets = [:]
        settings = [:]
        sortedWidgets = []
    }

    func error(of widgetId: String) -> String? {
        return widgets[widgetId]?["error"] as? String
    }

    func settings(of widgetId: String) -> HCWidgetSettings {
        return settings[widgetId] ?? HCWidgetSettings()
    }

    /// Events sent before the socket opened are lost, so start from the
    /// server's current state.
    private func fetchState(from socketUrl: URL) {
        var components = URLComponents()
        components.scheme = "http"
        components.host = socketUrl.host
        components.port = socketUrl.port
        components.path = "/state/"
        guard let url = components.url else { return }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, error in
            guard
                let data = data,
                let json = try? JSONSerialization.jsonObject(with: data),
                let state = json as? [String: Any]
            else {
                NSLog("couldn't load widgets: %@", error?.localizedDescription ?? "bad response")
                return
            }
            DispatchQueue.main.async {
                self?.load(state)
            }
        }.resume()
    }

    private func load(_ state: [String: Any]) {
        widgets = state["widgets"] as? [String: [String: Any]] ?? [:]
        settings = (state["settings"] as? [String: [String: Any]] ?? [:])
            .mapValues { HCWidgetSettings(json: $0) }
        widgetsChanged()
    }

    private func listenToWidgets() {
        listener.on("WIDGET_ADDED") { [weak self] payload in
            guard
                let self = self,
                let widget = payload as? [String: Any],
                let id = widget["id"] as? String
            else { return }
            self.widgets[id] = widget
            self.widgetsChanged()
        }

        listener.on("WIDGET_REMOVED") { [weak self] payload in
            guard
                let self = self,
                let id = payload as? String,
                self.widgets.removeValue(forKey: id) != nil
            else { return }
            self.widgetsChanged()
        }

        listener.on("SCREENS_DID_CHANGE") { [weak self] _ in
            self?.changeHandler?()
        }
    }

    private func listenToSettings() {
        listener.on("WIDGET_SETTINGS_CHANGED") { [weak self] payload in
            guard
                let details = payload as? [String: Any],
                let id = details["id"] as? String,
                let json = details["settings"] as? [String: Any]
            else { return }
            self?.update(id) { $0 = HCWidgetSettings(json: json) }
        }

        onWidget("WIDGET_SET_TO_ALL_SCREENS") { $0 = HCWidgetSettings() }
        onWidget("WIDGET_SET_TO_MAIN_SCREEN") {
            $0 = HCWidgetSettings()
            $0.showOnAllScreens = false
            $0.showOnMainScreen = true
        }
        onWidget("WIDGET_SET_TO_SELECTED_SCREENS") {
            $0.showOnAllScreens = false
            $0.showOnMainScreen = false
            $0.showOnSelectedScreens = true
            $0.hidden = false
        }
        onWidget("WIDGET_SET_TO_HIDE") { $0.hidden = true }
        onWidget("WIDGET_SET_TO_SHOW") { $0.hidden = false }

        onScreen("SCREEN_SELECTED_FOR_WIDGET") { settings, screenId in
            if !settings.screens.contains(screenId) {
                settings.screens.append(screenId)
            }
        }
        onScreen("SCREEN_DESELECTED_FOR_WIDGET") { settings, screenId in
            settings.screens.removeAll { $0 == screenId }
        }
    }

    /// Events whose payload is a widget id
    private func onWidget(
        _ type: String,
        change: @escaping (inout HCWidgetSettings) -> Void
    ) {
        listener.on(type) { [weak self] payload in
            guard let id = payload as? String else { return }
            self?.update(id, change)
        }
    }

    /// Events whose payload is a widget id and a screen id
    private func onScreen(
        _ type: String,
        change: @escaping (inout HCWidgetSettings, NSNumber) -> Void
    ) {
        listener.on(type) { [weak self] payload in
            guard
                let data = payload as? [String: Any],
                let id = data["id"] as? String,
                let screenId = data["screenId"] as? NSNumber
            else { return }
            self?.update(id) { change(&$0, screenId) }
        }
    }

    private func update(_ widgetId: String, _ change: (inout HCWidgetSettings) -> Void) {
        var newSettings = settings(of: widgetId)
        change(&newSettings)
        settings[widgetId] = newSettings
        changeHandler?()
    }

    private func widgetsChanged() {
        sortedWidgets = widgets.keys.sorted()
        changeHandler?()
    }
}
