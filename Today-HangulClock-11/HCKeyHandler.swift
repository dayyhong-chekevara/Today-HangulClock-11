/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import Cocoa

@objc protocol HCModifierKeyListener: AnyObject {
    func modifierKeyPressed()
    func modifierKeyReleased()
}

/// Tells its listener when the interaction shortcut (a modifier key) goes up
/// or down, no matter which app is active.
@objc(HCKeyHandler)
final class HCKeyHandler: NSObject {
    private let preferences: HCPreferencesController
    private weak var listener: HCModifierKeyListener?
    private var eventTap: CFMachPort?

    @objc init(
        preferences: HCPreferencesController,
        listener: HCModifierKeyListener
    ) {
        self.preferences = preferences
        self.listener = listener
        super.init()
        startListening()
    }

    deinit {
        if let eventTap = eventTap {
            CFMachPortInvalidate(eventTap)
        }
    }

    private func startListening() {
        // Listening to modifier keys globally needs the "Input Monitoring"
        // permission. Without it no event tap can be created.
        if !CGPreflightListenEventAccess() {
            CGRequestListenEventAccess()
        }

        let mask = CGEventMask(1) << CGEventMask(CGEventType.flagsChanged.rawValue)
        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .listenOnly,
            eventsOfInterest: mask,
            callback: { _, type, event, context in
                if let context = context {
                    Unmanaged<HCKeyHandler>
                        .fromOpaque(context)
                        .takeUnretainedValue()
                        .handle(type, event)
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            NSLog("couldn't create event tap, modifier key shortcut disabled")
            return
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .defaultMode)
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        switch type {
        case .flagsChanged:
            if event.flags.isDisjoint(with: preferences.interactionShortcut()) {
                listener?.modifierKeyReleased()
            } else {
                listener?.modifierKeyPressed()
            }
        case .tapDisabledByTimeout:
            // the system switches off a tap that was too slow once
            if let eventTap = eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
        default:
            break
        }
    }
}
