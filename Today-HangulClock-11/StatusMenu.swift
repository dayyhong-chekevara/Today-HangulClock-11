/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

/// The menu bar item. Its menu is rebuilt from the settings on every opening.
@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let settings: ClockSettings
    private let showSettings: () -> Void
    private let statusItem = NSStatusBar.system.statusItem(
        withLength: NSStatusItem.squareLength
    )

    init(settings: ClockSettings, showSettings: @escaping () -> Void) {
        self.settings = settings
        self.showSettings = showSettings
        super.init()

        let icon = Bundle.main.image(forResource: "status-icon")
        icon?.isTemplate = true
        statusItem.button?.image = icon

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let settings = self.settings
        menu.removeAllItems()

        menu.addItem(ActionMenuItem("Today-HangulClock-11") {
            AboutPanel.show()
        })
        menu.addItem(.separator())
        menu.addItem(ActionMenuItem("한글시계 정보") {
            AboutPanel.show()
        })
        menu.addItem(.separator())

        menu.addItem(header("시계 테마"))
        for theme in ClockTheme.allCases {
            menu.addItem(ActionMenuItem(
                theme.title,
                checked: !settings.isHidden && settings.theme == theme
            ) {
                settings.theme = theme
                settings.isHidden = false
            })
        }
        menu.addItem(ActionMenuItem("시계 숨기기", checked: settings.isHidden) {
            settings.isHidden.toggle()
        })
        menu.addItem(.separator())

        menu.addItem(submenu("시계 크기", sizeItems()))
        menu.addItem(submenu("문구", messageItems()))
        menu.addItem(submenu("디스플레이", displayItems()))
        menu.addItem(.separator())

        menu.addItem(ActionMenuItem("환경설정...", handler: showSettings))
        menu.addItem(.separator())
        menu.addItem(ActionMenuItem("끝내기") {
            NSApp.terminate(nil)
        })
    }

    private func sizeItems() -> [NSMenuItem] {
        let settings = self.settings
        return ClockSize.allCases.map { size in
            ActionMenuItem(size.title, checked: settings.size == size) {
                settings.size = size
            }
        }
    }

    private func messageItems() -> [NSMenuItem] {
        let settings = self.settings
        var items: [NSMenuItem] = MessagePosition.allCases.map { position in
            ActionMenuItem(
                position.title,
                checked: settings.showsMessage && settings.messagePosition == position
            ) {
                settings.messagePosition = position
                settings.showsMessage = true
            }
        }
        items.append(ActionMenuItem("사용 안 함", checked: !settings.showsMessage) {
            settings.showsMessage = false
        })
        items.append(.separator())
        items.append(ActionMenuItem("문구 바꾸기...", handler: showSettings))
        return items
    }

    private func displayItems() -> [NSMenuItem] {
        let settings = self.settings
        var items: [NSMenuItem] = [
            ActionMenuItem("모든 디스플레이", checked: settings.displayMode == .all) {
                settings.displayMode = .all
            },
            ActionMenuItem("메인 디스플레이만", checked: settings.displayMode == .main) {
                settings.displayMode = .main
            }
        ]

        let names = ClockWindows.displays().map { $0.name }
        if names.count > 1 {
            items.append(.separator())
            for name in names {
                items.append(ActionMenuItem(
                    name,
                    checked: settings.displayMode == .selected
                        && settings.selectedDisplays.contains(name)
                ) {
                    settings.toggleDisplay(name)
                })
            }
        }
        return items
    }

    private func header(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let menu = NSMenu(title: title)
        for item in items {
            menu.addItem(item)
        }
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }
}

/// A menu item that runs a closure.
final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, checked: Bool = false, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(performHandler(_:)), keyEquivalent: "")
        target = self
        state = checked ? .on : .off
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("not used from a nib")
    }

    @objc private func performHandler(_ sender: Any?) {
        handler()
    }
}
