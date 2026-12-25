/**
 * Project. Today-HangulClock-11
 * User: MR.LEE(leeshoon1344@gmail.com)
 * Based on uebersicht
 * License GPLv3
 * Original Copyright (c) 2013 Felix Hageloh.
 */

import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: ClockSettings
    @State private var startsAtLogin = LoginItem.isEnabled
    @State private var loginProblem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if LoginItem.isSupported {
                option(description: loginDescription) {
                    Toggle("Mac을 켜면 자동으로 시작", isOn: startsAtLoginBinding)
                }
                Divider()
            }

            option(description: """
                켜면 시계가 바탕화면 아이콘 뒤에 놓입니다. 끄면 아이콘 앞에 보입니다. \
                어느 쪽이든 클릭은 바탕화면으로 전달됩니다.
                """) {
                Toggle("시계를 바탕화면 아이콘 뒤에 두기", isOn: $settings.isBehindIcons)
            }
            Divider()

            option(description: """
                비워 두면 이름과 기본 문구를 보여 줍니다. 줄을 바꾸려면 \\n 을 입력하세요. \
                위치는 메뉴의 '문구'에서 바꿉니다.
                """) {
                Text("문구")
                TextField("오늘도 수고한 당신에게", text: $settings.customMessage)
            }
        }
        .padding(20)
        .frame(width: 400)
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

    private var loginDescription: String {
        if LoginItem.needsApproval {
            return "시스템 설정 > 일반 > 로그인 항목에서 이 앱을 허용해 주세요."
        }
        if let problem = loginProblem {
            return "설정하지 못했습니다: \(problem)"
        }
        return "로그인하면 시계가 자동으로 나타납니다. 앱을 옮기면 다시 켜야 합니다."
    }

    private func option<Content: View>(
        description: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            content()
            Text(description)
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
