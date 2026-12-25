# Today Hangul Clock

한글 글자로 시각을 알려 주는 macOS 바탕화면 시계입니다.

![열두 시 오십이 분을 가리키는 한글 시계](docs/clock.png)

바탕화면에 조용히 놓여 있다가, 매 분 해당하는 글자에 불이 켜집니다. 위 화면은 "열두 시 오십이 분"입니다. 자정과 정오에는 "자정", "정오"가 켜집니다.

## 설치

1. [Releases](https://github.com/dayyhong-chekevara/Today-HangulClock-11/releases/latest)에서 `Today-HangulClock-11.dmg`를 내려받아 엽니다.
2. 앱을 `Applications` 폴더로 끌어다 놓고 실행합니다.
3. 처음 실행할 때 macOS가 막으면 **시스템 설정 > 개인정보 보호 및 보안**으로 가서 아래쪽의 **그래도 열기**를 누릅니다. Apple의 공증을 받지 않은 앱이라 처음 한 번 필요합니다.

macOS 11 이상에서 실행됩니다. Intel과 Apple Silicon을 모두 지원하도록 빌드하며, 실제 동작은 Intel Mac(macOS 26)에서 확인했습니다. 권한이나 인터넷 연결은 필요 없습니다.

## 사용 방법

메뉴 막대의 "오늘도 화이팅" 아이콘을 누르세요. 바꾼 내용은 바로 적용됩니다.

| 메뉴 | 하는 일 |
| --- | --- |
| Today Hangul Clock | 버전, 빌드 정보, 제작자 보기, 언어 선택(한글 / English) |
| 시계 테마 | 블랙 또는 화이트 선택, 시계 숨기기 |
| 시계 크기 | 50%, 75%, 100% |
| 문구 | 위치(위, 아래, 왼쪽, 오른쪽) 또는 사용 안 함 |
| 디스플레이 | 시계를 보여 줄 화면 선택 |
| 환경설정 | Mac 부팅 시 자동 시작(macOS 13 이상), 아이콘과 시계의 앞뒤 순서, 문구 내용 |

메뉴는 Mac의 언어가 한국어면 한글로, 그 밖에는 영어로 나옵니다. 정보 창 아래에서 직접 바꿀 수도 있습니다.

## English

A desktop clock for macOS that tells the time by lighting up Korean letters. The picture above reads "twelve fifty-two".

1. Download `Today-HangulClock-11.dmg` from [Releases](https://github.com/dayyhong-chekevara/Today-HangulClock-11/releases/latest) and drag the app to `Applications`.
2. The app isn't notarized by Apple. If macOS blocks it the first time, go to **System Settings > Privacy & Security** and click **Open Anyway**.
3. Click the icon in the menu bar to change the theme, size, message, and displays. The menus are in English unless your Mac is set to Korean.

Requires macOS 11 or later. Built for Intel and Apple Silicon; tested on an Intel Mac.

## 직접 빌드하기

Xcode가 필요합니다. 외부 라이브러리나 개발자 계정은 필요 없습니다.

```
git clone https://github.com/dayyhong-chekevara/Today-HangulClock-11.git
cd Today-HangulClock-11
./build.sh            # 빌드하고 실행
./build.sh install    # /Applications에도 설치
```

## 새 버전 배포하기

1. [Actions > Build](https://github.com/dayyhong-chekevara/Today-HangulClock-11/actions/workflows/build.yml)에서 **Run workflow**를 누릅니다.
2. `version`에 `3.0.1`처럼 버전을 적고 실행합니다.
3. 빌드가 끝나면 Releases에 DMG가 올라갑니다. 릴리스 설명은 `RELEASE_NOTES.md`의 내용입니다.

`version`을 비우면 배포하지 않고 빌드만 합니다. 결과물은 실행 기록의 Artifacts에서 받습니다.

## 라이선스와 제작자

GPLv3 (GNU General Public License v3)

- **chekevara** - 수정 작성자 (https://github.com/dayyhong-chekevara)
- **MR.LEE / LEE SANG HUN** - [원작](https://github.com/dsa28s/mac-hanguldesktop-clock) 개발자
- **kattergil** - 일부 시계 디자인

원작은 [Übersicht](https://github.com/felixhageloh/uebersicht)(Felix Hageloh)를 바탕으로 만들어졌습니다.
