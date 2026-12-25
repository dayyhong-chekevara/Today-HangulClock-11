# Today-HangulClock-11

오늘도 수고한 당신에게 - 한글 시계

한글 글자로 현재 시각을 알려 주는 macOS 바탕화면 시계입니다. 메뉴 막대에 상주하며, 시계는 바탕화면 아이콘과 창 뒤에 깔립니다.

![Today-HangulClock-11](screenshot/Screen%20Shot%202017-09-29%20at%205.23.39%20PM.png)

[dsa28s/mac-hanguldesktop-clock](https://github.com/dsa28s/mac-hanguldesktop-clock)(2017, Objective-C + Node.js)를 순수 Swift로 다시 만든 버전입니다. 외부 라이브러리와 서버를 쓰지 않습니다.

## 요구 사항

- 실행: macOS 11 (Big Sur) 이상, Intel 또는 Apple Silicon Mac
- 빌드: Xcode

## 빌드

```
git clone https://github.com/dayyhong-chekevara/Today-HangulClock-11.git
cd Today-HangulClock-11
./build.sh
```

빌드가 끝나면 앱이 바로 실행됩니다. `./build.sh install`은 앱을 `/Applications`에도 복사합니다. Xcode에서 빌드하려면 `Today-HangulClock-11.xcodeproj`를 열고 실행(⌘R)하세요. 개발자 계정이나 Team 설정은 필요 없습니다.

### GitHub Actions

`master`에 푸시하거나 Pull Request를 만들면 자동으로 빌드합니다. Actions 탭 > Build > **Run workflow**로 직접 실행할 수도 있습니다. 결과물은 실행 기록의 Artifacts에서 `Today-HangulClock-11-macos`로 받습니다. `v3.0.0`처럼 `v`로 시작하는 태그를 푸시하면 GitHub Releases에도 올라갑니다.

공증받지 않은 빌드라서 내려받은 앱이 막히면 `xattr -dr com.apple.quarantine <앱 경로>`를 실행하세요.

## 사용 방법

메뉴 막대의 아이콘을 누르면 메뉴가 나오고, 바꾼 내용은 바로 적용됩니다.

- **시계 테마**: 블랙 / 화이트
- **시계 크기**: 50% / 75% / 100%
- **문구**: 위치(위, 아래, 왼쪽, 오른쪽)와 표시 여부
- **디스플레이**: 시계를 보여 줄 화면
- **환경설정**: Mac 부팅 시 자동 시작(macOS 13 이상), 바탕화면 아이콘을 가리지 않기, 문구 내용과 위치
- **Today Hangul Clock**(맨 위 항목): 버전, 최종 빌드 시각, 제작자

권한은 필요 없습니다.

## 원본과 다른 점

- Node.js 서버와 웹뷰 대신 앱이 시계를 직접 그립니다.
- 정오(12:00)에 "정"만 켜지던 오류를 고쳐 "정오"가 켜집니다.
- 문구 서버가 없어져서 이름과 기본 문구를 보여 줍니다. 문구는 직접 바꿀 수 있습니다.
- `clocks` 폴더에 `.coffee` 위젯을 추가하는 기능은 없습니다.

## 코드 구조

| 파일 | 역할 |
| --- | --- |
| `AppDelegate.swift` | 앱 시작, 매 분 갱신, 화면·시각 변경 감지 |
| `ClockFace.swift` | 글자판과 시각별로 켜질 글자 |
| `ClockView.swift` | 시계와 문구 그리기 |
| `ClockWindows.swift` | 화면마다 바탕화면 창 관리 |
| `ClockSettings.swift` | 설정 값과 저장 |
| `StatusMenu.swift` | 메뉴 막대 메뉴 |
| `SettingsView.swift` | 환경설정 창 |
| `AboutPanel.swift` | 정보 창 |
| `LoginItem.swift` | 로그인할 때 자동 시작 |

## 라이선스와 제작자

GPLv3 (GNU General Public License v3). 원본은 [Übersicht](https://github.com/felixhageloh/uebersicht)를 바탕으로 만들어졌습니다.

- **chekevara** - 수정 작성자 (https://github.com/dayyhong-chekevara)
- **MR.LEE / LEE SANG HUN** - 원 개발자 (https://github.com/dsa28s)
- **kattergil** - DMG 이미지 디자인, 일부 시계 디자인
