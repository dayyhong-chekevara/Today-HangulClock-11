# Today Hangul Clock

[한국어](README.md) | **English**

A desktop clock for macOS that tells the time in Korean letters.

![A grid of Korean letters, lit up to read "twelve fifty-two"](docs/clock.png)

It sits quietly on your desktop, and every minute the matching letters light up. The picture above reads "열두 시 오십이 분", which means 12:52. At midnight and noon it lights up "자정" (midnight) and "정오" (noon).

## Install

1. Download `Today-HangulClock-11.dmg` from [Releases](https://github.com/dayyhong-chekevara/Today-HangulClock-11/releases/latest) and open it.
2. Drag the app to the `Applications` folder and open it.
3. If macOS blocks the app the first time, go to **System Settings > Privacy & Security**, scroll down, and click **Open Anyway**. You only need to do this once. It happens because the app isn't notarized by Apple.

The app requires macOS 11 or later. It is built for both Intel and Apple Silicon, and has been tested on an Intel Mac running macOS 26. It needs no permissions and no internet connection.

## Use

Click the "오늘도 화이팅" icon in the menu bar. Changes apply right away.

| Menu | What it does |
| --- | --- |
| Today Hangul Clock | Shows the version, build, and authors, and lets you choose the language (한글 / English) |
| Clock Theme | Black or white, or hide the clock |
| Clock Size | 50%, 75%, or 100% |
| Message | Places the message above, below, left, or right of the clock, or turns it off |
| Displays | Chooses which displays show the clock |
| Settings | Open at login (macOS 13 or later), icons in front of or behind the clock, and the message text |

The menus are in Korean if your Mac is set to Korean, and in English otherwise. You can also choose the language at the bottom of the About window. This requires version 3.0.2 or later.

The clock itself is always in Korean. So is the default message, "오늘도 수고한 당신에게" ("To you, who worked hard again today"), but you can replace it with your own.

## Build it yourself

You need Xcode. No other libraries or developer account are required.

```
git clone https://github.com/dayyhong-chekevara/Today-HangulClock-11.git
cd Today-HangulClock-11
./build.sh            # build and run
./build.sh install    # also install to /Applications
```

## Publish a new version

1. Open [Actions > Build](https://github.com/dayyhong-chekevara/Today-HangulClock-11/actions/workflows/build.yml) and click **Run workflow**.
2. Enter a `version` such as `3.0.1` and run it.
3. When the build finishes, the DMG appears in Releases. The text comes from `RELEASE_NOTES.md`.

Leave `version` empty to build without publishing. The result is under Artifacts on the run's page.

## License and credits

GPLv3 (GNU General Public License v3)

- **chekevara** - author of this version (https://github.com/dayyhong-chekevara)
- **MR.LEE / LEE SANG HUN** - developer of the [original](https://github.com/dsa28s/mac-hanguldesktop-clock)
- **kattergil** - some of the clock designs

The original is based on [Übersicht](https://github.com/felixhageloh/uebersicht) by Felix Hageloh.
