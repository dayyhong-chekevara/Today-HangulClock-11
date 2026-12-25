/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa
import UserNotifications

/// Adds the clock themes and their options to the status bar menu.
@objc(HCWidgetsController)
@MainActor
final class HCWidgetsController: NSObject {
    /// Called after an option that is part of the clock's url changed
    @objc var onSettingsChange: (() -> Void)?

    private static let widgetItemTag = 42
    private static let themes = [
        (id: "블랙", title: "블랙 한글시계"),
        (id: "화이트", title: "화이트 한글시계")
    ]
    private static let messageDirections = [
        (value: "top", title: "위"),
        (value: "bottom", title: "아래"),
        (value: "left", title: "왼쪽"),
        (value: "right", title: "오른쪽")
    ]
    private static let zoomLevels = [
        (value: "percent50", title: "50%"),
        (value: "percent75", title: "75%"),
        (value: "percent100", title: "100%")
    ]

    private let menu: NSMenu
    private let widgets: HCWidgetsStore
    private let screens: HCScreensController
    private let dispatcher = HCDispatcher()
    private let defaults = UserDefaults.standard
    private let firstWidgetIndex: Int
    private let visibleIcon = Bundle.main.image(forResource: "widget-status-visible")
    private let hiddenIcon = Bundle.main.image(forResource: "widget-status-hidden")
    private var reportedErrors: [String: String] = [:]

    @objc init(menu: NSMenu, widgets: HCWidgetsStore, screens: HCScreensController) {
        self.menu = menu
        self.widgets = widgets
        self.screens = screens

        // right below the "about" item
        let header = NSMenuItem(title: "시계 테마", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.insertItem(.separator(), at: 1)
        menu.insertItem(header, at: 2)
        firstWidgetIndex = 3

        super.init()
        visibleIcon?.isTemplate = true
        hiddenIcon?.isTemplate = true
    }

    @objc func render() {
        for item in menu.items where item.tag == HCWidgetsController.widgetItemTag {
            menu.removeItem(item)
        }

        var index = firstWidgetIndex
        for widgetId in widgets.sortedWidgets {
            reportError(of: widgetId)

            guard let theme = HCWidgetsController.themes.first(
                where: { widgetId.contains($0.id) }
            ) else { continue }

            let item = NSMenuItem(title: theme.title, action: nil, keyEquivalent: "")
            item.tag = HCWidgetsController.widgetItemTag
            item.image = isVisible(widgetId) ? visibleIcon : hiddenIcon
            item.submenu = optionsMenu(for: widgetId)
            menu.insertItem(item, at: index)
            index += 1
        }
    }

    private func optionsMenu(for widgetId: String) -> NSMenu {
        let settings = widgets.settings(of: widgetId)
        let options = NSMenu()

        options.addItem(HCMenuItem(
            "이 테마 사용",
            checked: isOnlyVisibleWidget(widgetId)
        ) { [weak self] in
            self?.useOnly(widgetId)
        })
        options.addItem(HCMenuItem("시계 숨기기", checked: settings.hidden) { [weak self] in
            self?.send(settings.hidden ? "WIDGET_SET_TO_SHOW" : "WIDGET_SET_TO_HIDE", widgetId)
        })
        options.addItem(.separator())

        options.addItem(HCMenuItem(
            "모든 화면에서 보이기",
            checked: settings.showOnAllScreens
        ) { [weak self] in
            self?.send("WIDGET_SET_TO_ALL_SCREENS", widgetId)
        })
        options.addItem(HCMenuItem(
            "메인 디스플레이에서만 보이기",
            checked: settings.showOnMainScreen
        ) { [weak self] in
            self?.send("WIDGET_SET_TO_MAIN_SCREEN", widgetId)
        })
        if screens.sortedScreens.count > 1 {
            options.addItem(.separator())
            options.addHeader("선택된 디스플레이에서만 보이기:")
            for screenId in screens.sortedScreens {
                options.addItem(HCMenuItem(
                    screens.screens[screenId] ?? "\(screenId)",
                    checked: settings.showOnSelectedScreens
                        && settings.screens.contains(screenId)
                ) { [weak self] in
                    self?.toggle(screenId, for: widgetId)
                })
            }
        }
        options.addItem(.separator())

        options.addHeader("문구 방향")
        addChoices(
            HCWidgetsController.messageDirections,
            key: "messageDirection",
            defaultValue: "top",
            to: options
        )
        options.addItem(.separator())

        options.addHeader("시계 크기")
        addChoices(
            HCWidgetsController.zoomLevels,
            key: "clockZoom",
            defaultValue: "percent100",
            to: options
        )
        options.addItem(.separator())

        let messageDisabled = defaults.string(forKey: "messageDisabled") == "disabled"
        options.addItem(HCMenuItem("문구 사용자화...") { [weak self] in
            self?.askForCustomMessage()
        })
        options.addItem(HCMenuItem("문구 사용안함", checked: messageDisabled) { [weak self] in
            self?.save(messageDisabled ? "enabled" : "disabled", for: "messageDisabled")
        })

        return options
    }

    private func addChoices(
        _ choices: [(value: String, title: String)],
        key: String,
        defaultValue: String,
        to menu: NSMenu
    ) {
        let current = defaults.string(forKey: key) ?? defaultValue
        for choice in choices {
            menu.addItem(HCMenuItem(
                choice.title,
                checked: choice.value == current
            ) { [weak self] in
                self?.save(choice.value, for: key)
            })
        }
    }

    // MARK: visibility

    private func isVisible(_ widgetId: String) -> Bool {
        let settings = widgets.settings(of: widgetId)
        if settings.hidden { return false }
        if settings.showOnAllScreens || settings.showOnMainScreen { return true }

        return settings.showOnSelectedScreens && isOnConnectedScreen(settings)
    }

    private func isOnConnectedScreen(_ settings: HCWidgetSettings) -> Bool {
        return settings.screens.contains { screens.sortedScreens.contains($0) }
    }

    private func isOnlyVisibleWidget(_ widgetId: String) -> Bool {
        return widgets.sortedWidgets.filter { isVisible($0) } == [widgetId]
    }

    private func useOnly(_ widgetId: String) {
        for otherId in widgets.sortedWidgets where otherId != widgetId {
            send("WIDGET_SET_TO_HIDE", otherId)
        }
        send("WIDGET_SET_TO_SHOW", widgetId)

        // it may be limited to a screen that isn't connected
        let settings = widgets.settings(of: widgetId)
        if
            !settings.showOnAllScreens,
            !settings.showOnMainScreen,
            !isOnConnectedScreen(settings)
        {
            send("WIDGET_SET_TO_ALL_SCREENS", widgetId)
        }
    }

    private func toggle(_ screenId: NSNumber, for widgetId: String) {
        let isSelected = widgets.settings(of: widgetId).screens.contains(screenId)

        send("WIDGET_SET_TO_SELECTED_SCREENS", widgetId)
        dispatcher.dispatch(
            isSelected ? "SCREEN_DESELECTED_FOR_WIDGET" : "SCREEN_SELECTED_FOR_WIDGET",
            withPayload: ["id": widgetId, "screenId": screenId] as [String: Any]
        )
    }

    private func send(_ type: String, _ widgetId: String) {
        dispatcher.dispatch(type, withPayload: widgetId)
    }

    // MARK: message and size

    private func save(_ value: String, for key: String) {
        defaults.set(value, forKey: key)
        render()
        onSettingsChange?()
    }

    private func askForCustomMessage() {
        let alert = NSAlert()
        alert.messageText = "문구 사용자화"
        alert.informativeText = """
            문구를 입력해주세요. 다음 줄로 개행할 경우 \\n를 입력합니다.
            (자동 문구를 사용할 경우 비워 두세요)
            """
        alert.addButton(withTitle: "확인")
        alert.addButton(withTitle: "취소")

        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 400, height: 24))
        let current = defaults.string(forKey: "customMessage") ?? ""
        input.stringValue = current == "default" ? "" : current
        alert.accessoryView = input
        alert.window.initialFirstResponder = input

        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn {
            save(input.stringValue, for: "customMessage")
        }
    }

    // MARK: errors

    private func reportError(of widgetId: String) {
        let error = widgets.error(of: widgetId)
        // render() runs often, tell the user only once
        if let error = error, reportedErrors[widgetId] != error {
            notify(error, title: "Error")
        }
        reportedErrors[widgetId] = error
    }

    private func notify(_ message: String, title: String) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: .alert) { granted, error in
            guard granted else {
                NSLog("notifications not allowed: %@", error?.localizedDescription ?? "denied")
                return
            }

            let content = UNMutableNotificationContent()
            content.title = title
            content.body = message
            UNUserNotificationCenter.current().add(UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: nil
            ))
        }
    }
}
