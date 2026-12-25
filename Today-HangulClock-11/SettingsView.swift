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

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            GroupBox(label: Text("시계")) {
                VStack(alignment: .leading, spacing: 12) {
                    Picker("테마", selection: $settings.theme) {
                        ForEach(ClockTheme.allCases) { theme in
                            Text(theme.title).tag(theme)
                        }
                    }
                    Picker("크기", selection: $settings.size) {
                        ForEach(ClockSize.allCases) { size in
                            Text(size.title).tag(size)
                        }
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(8)
            }

            GroupBox(label: Text("문구")) {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle("문구 보이기", isOn: $settings.showsMessage)
                    Picker("위치", selection: $settings.messagePosition) {
                        ForEach(MessagePosition.allCases) { position in
                            Text(position.title).tag(position)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    TextField("비워 두면 기본 문구를 보여 줍니다", text: $settings.customMessage)
                    Text("줄을 바꾸려면 \\n 을 입력하세요.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(8)
            }

            if LoginItem.isSupported {
                Toggle("로그인할 때 자동으로 시작", isOn: Binding(
                    get: { startsAtLogin },
                    set: { enabled in
                        LoginItem.setEnabled(enabled)
                        startsAtLogin = LoginItem.isEnabled
                    }
                ))
            }
        }
        .padding(20)
        .frame(width: 420)
    }
}
