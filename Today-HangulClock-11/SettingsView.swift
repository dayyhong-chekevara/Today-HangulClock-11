/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import SwiftUI

/// Titles on the left, the options with their explanations on the right.
struct SettingsView: View {
    @ObservedObject var settings: ClockSettings
    let close: () -> Void

    @State private var startsAtLogin = LoginItem.isEnabled
    @State private var loginProblem: String?

    private var language: AppLanguage { return settings.language }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if LoginItem.isSupported {
                row(language.text("Mac 부팅 시", "Startup")) {
                    Toggle(
                        language.text("자동으로 시작할게요!", "Open at login"),
                        isOn: startsAtLoginBinding
                    )
                    explanation(loginExplanation)
                }
                Divider()
            }

            row(language.text("호환성", "Desktop")) {
                Toggle(
                    language.text("바탕화면 아이콘을 가리지 않기", "Keep desktop icons in front"),
                    isOn: $settings.isBehindIcons
                )
                explanation(language.text(
                    """
                    켜면 아이콘이 시계 위로 올라오고, 끄면 시계가 아이콘 위에 보입니다. \
                    어느 쪽이든 아이콘은 그대로 클릭할 수 있습니다.
                    """,
                    """
                    When this is off, the clock is drawn over the icons. \
                    You can click the icons either way.
                    """
                ))
            }
            Divider()

            row(language.text("문구", "Message")) {
                Toggle(
                    language.text("시계 옆에 문구 보이기", "Show a message with the clock"),
                    isOn: $settings.showsMessage
                )
                Group {
                    Picker(language.text("문구 위치", "Position"), selection: $settings.messagePosition) {
                        ForEach(MessagePosition.allCases) { position in
                            Text(position.title(in: language)).tag(position)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .labelsHidden()
                    TextField("오늘도 수고한 당신에게", text: $settings.customMessage)
                }
                .disabled(!settings.showsMessage)
                explanation(language.text(
                    """
                    비워 두면 이름과 기본 문구를 보여 줍니다. \
                    줄을 바꾸려면 \\n 을 입력하세요.
                    """,
                    """
                    Leave this empty to show your name and the default message. \
                    Type \\n to start a new line.
                    """
                ))
            }
            Divider()

            // changes apply right away, so there is nothing left to save
            HStack {
                Spacer()
                Button(language.text("확인", "OK"), action: close)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(
            for: NSApplication.didBecomeActiveNotification
        )) { _ in
            // it can be changed in the system settings, too
            startsAtLogin = LoginItem.isEnabled
        }
    }

    private var startsAtLoginBinding: Binding<Bool> {
        return Binding(
            get: { startsAtLogin },
            set: { enabled in
                loginProblem = LoginItem.setEnabled(enabled)
                startsAtLogin = LoginItem.isEnabled
            }
        )
    }

    private var loginExplanation: String {
        if LoginItem.needsApproval {
            return language.text(
                "시스템 설정 > 일반 > 로그인 항목에서 이 앱을 허용해 주세요.",
                "Allow this app in System Settings > General > Login Items."
            )
        }
        if let problem = loginProblem {
            return language.text("설정하지 못했습니다", "This couldn't be changed") + ": " + problem
        }
        return language.text(
            "로그인하면 시계가 자동으로 나타납니다. 앱을 옮기면 다시 켜야 합니다.",
            "The clock appears when you log in. Turn this on again if you move the app."
        )
    }

    private func row<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .frame(width: 80, alignment: .trailing)
            VStack(alignment: .leading, spacing: 8) {
                content()
            }
        }
    }

    private func explanation(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundColor(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
