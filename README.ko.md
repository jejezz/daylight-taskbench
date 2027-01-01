<!-- From jejezz/application-release-templates common/tool/readme @ conventions-v1.
     tool/readme/init_readme.py가 만든 파일입니다 — conventions/readme-guide.md 참고.
     {{TODO: …}}를 모두 채우십시오. 하나라도 남아 있으면 tool/readme/check_readme.py가 실패합니다. -->

<p align="center">
  <img src="assets/icon/app_icon.png" width="128" alt="Daylight Taskbench 아이콘">
</p>

<h1 align="center">Daylight Taskbench</h1>

<p align="center">
  편집기 옆에 세워 두는 **Flutter 앱용 GitHub 작업대** — Git·GitHub 도구와 실기기 빌드·설치를 한 창에서.
</p>

<p align="center">
  <a href="https://github.com/jejezz/daylight-taskbench/releases/latest"><img src="https://img.shields.io/github/v/release/jejezz/daylight-taskbench?style=flat-square&color=4c9dff" alt="최신 릴리스"></a>
  <a href="https://github.com/jejezz/daylight-taskbench/releases"><img src="https://img.shields.io/github/downloads/jejezz/daylight-taskbench/total?style=flat-square&color=7c5cff" alt="다운로드"></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%C2%B7%20Windows-34d399?style=flat-square" alt="macOS · Windows">
  <img src="https://img.shields.io/badge/built%20with-Flutter-02569b?style=flat-square" alt="Flutter">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/jejezz/daylight-taskbench?style=flat-square" alt="MIT 라이선스"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <b>한국어</b>
</p>

<p align="center">
  <img src="docs/screenshots/demo.gif" width="720" alt="Daylight Taskbench 데모: 탐색기·에디터·Git & GitHub를 나란히 보다가 Git을 왼쪽으로 옮겨 Flutter Runner와 나란히 두고, 사이드바를 오른쪽으로 옮기는 모습">
</p>

## 기능

- **폴더 하나로 모든 도구** — Git 폴더를 한 번 고르거나 끌어다 놓으면 모든 패널이 그 폴더를 씁니다. 앱 안에서든 터미널에서든 브랜치를 바꾸면 함께 갱신됩니다. 홈 단추를 누르면 메인 화면으로 돌아가 다른 저장소를 열 수 있습니다.
- **사이드바 하나, 따로 켜고 끄는 패널** — Git & GitHub, Runner, 탐색기, 에디터, 터미널, 원격 연결, 알림 아이콘이 있습니다. 아이콘마다 자기 패널만 켜고 끕니다. 같은 자리에 여럿이면 탭으로 묶이고, 안 보이는 것도 뒤에서 계속 돕니다. 머리줄을 끌거나 화살표를 누르면 반대쪽으로 옮겨지고, 그 자리를 기억합니다. 사이드바는 왼쪽이나 오른쪽에 둘 수 있습니다. 병합 충돌이나 실행 실패처럼 확인이 필요할 때만 빨간 느낌표가 붙습니다.
- **상태 막대** — 브랜치, 올리고 받을 커밋, 변경 수, 실행 중인 빌드, 문제, 저장하지 않은 파일, 터미널이 늘 맨 아래에 보입니다. 누르면 그곳으로 갑니다.
- **Git & GitHub** — 변경과 커밋 상자, 브랜치, 태그, 원격, 안내식 릴리스 흐름, PR, CI 실행, 기록 그래프, 충돌·임시 저장 복구. 실제 `git`과 `gh`를 실행하고 명령을 그대로 보여 줍니다.
- **Flutter Runner: 실기기 빌드·설치** — 폴더(또는 한 단계 아래)에서 Flutter 프로젝트를 찾아 USB iPhone, Android 폰, 이 컴퓨터에 빌드·설치하고, 실행 중에는 핫 리로드를 보냅니다. 점검 탭이 Flutter, Xcode, adb, 서명 인증서·프로파일을 확인합니다. **베타 설치 파일** 단추는 버전 올림·태그 없이 지금 코드를 `build/beta/`에 DMG(macOS — Developer ID 인증서가 있으면 서명, 공증은 선택)나 setup.exe·zip(Windows), Android APK로 만듭니다.
- **Node Runner: `package.json` 프로젝트** — 폴더(또는 한 단계 아래)에서 Node 프로젝트를 찾아 Electron·웹 프런트엔드·서버·일반 Node 중 무엇인지 알아내고, `scripts`를 실행·빌드·패키징(Electron)·테스트·점검·설치로 묶어 줍니다. 어떤 스크립트든 검색되는 목록에서 골라 돌릴 수 있습니다. 잠금 파일에 맞춰 npm·pnpm·yarn·bun을 고르고, 실행 전에 실제 명령을 그대로 보여 주며, 중지하면 dev 서버의 자식 프로세스까지 끝냅니다. 서버가 출력한 로컬 주소는 링크로 엽니다. 점검 탭이 Node, 패키지 매니저, `engines`, `node_modules`, Electron 바이너리를 확인합니다.
- **Gradle Runner: Android 앱·JVM 프로젝트** — 폴더(또는 한 단계 아래)에서 Gradle 프로젝트를 찾습니다 (Flutter 프로젝트의 `android/` 폴더는 Flutter Runner가 맡습니다). Android 앱은 APK·번들을 만들고 USB 기기나 켜진 에뮬레이터에 설치해 앱을 엽니다. 그 밖의 Gradle 프로젝트는 빌드·테스트·실행과 검색되는 작업 목록을 줍니다. 점검 탭이 JDK, Android SDK, 라이선스, adb, 릴리스 서명을 확인하고, 찾은 JDK·SDK 위치를 Gradle에 `JAVA_HOME`·`ANDROID_HOME`으로 넘깁니다.
- **Avalonia Runner: .NET 데스크톱 앱** — Avalonia 앱 프로젝트를 찾아 `dotnet`으로 빌드·테스트·실행하고, NativeAOT로 게시해 그 결과를 실행합니다.
- **도킹을 위한 창** — 편집기 옆에 세우는 488×960 창(최소 428×560)이고 위치를 기억합니다.
- **넓히면 작업대** — **탐색기**, **에디터**, **터미널**을 켜면 창이 넓어집니다. 가운데에 에디터와 터미널 탭, 그 양쪽에 나머지 패널이 놓이고, 보던 패널은 화면에서 제자리에 있습니다. 끄면 좁은 창으로 돌아옵니다. 너비는 끌어서 바꿀 수 있고, 앱은 항상 좁은 창으로 시작합니다.
- **내장 에디터는 선택** — 구문 강조, 탭, 찾기, 서식(Dart·JSON), Markdown 미리보기, 들여쓰기 안내선, 저장 시 서식. 설정에서 *내장 에디터 사용*을 끄면 파일을 계속 VS Code(또는 설정한 편집기 명령)로 엽니다. 종료할 때와 브랜치를 바꿀 때 저장하지 않은 수정을 지켜 줍니다.
- **빌드 오류에서 코드로** — 명령의 전체 출력에 나오는 파일 위치(`lib/main.dart:12:5`, `package:…`)가 링크가 되어 그 줄로 열립니다.
- **알림** — 실패한 명령, 경고, 끝난 작업이 목록에 쌓여서 사라진 메시지를 다시 볼 수 있습니다. 앱을 끄면 지워지고 파일로 저장하지 않습니다.
- **원격 연결** — 네트워크의 다른 PC를 켜고, 준비됐는지 점검하고, Moonlight나 Parsec으로 접속합니다. 저장소를 열지 않아도 쓸 수 있습니다.
- **단축키** — `⌘/Ctrl+Shift+E` 탐색기, `⌘/Ctrl+Shift+D` 에디터, ``Ctrl+` `` 터미널, `⌘/Ctrl+Shift+O` 파일 이름으로 열기, `⌘/Ctrl+Alt+1` Git & GitHub, `⌘/Ctrl+Alt+2` 실행기.
- **라이트·다크, 한국어·English** — 시스템 설정을 따르거나 설정에서 고릅니다 (색 구성, 글자 크기, 고대비)

> Daylight Taskbench는 따로 배포하던 **Branch Dock**·**Flutty Dock** 앱과 **Daylight Workbench**를 대신합니다(Workbench의 탐색기·에디터·터미널은 필요할 때 켜는 화면으로 들어왔고, 병합 전 검증 관문은 가져오지 않았습니다). 이 앱들은 더 이상 개발하지 않습니다.

<p align="center">
  <img src="docs/screenshots/home.png" width="360" alt="사이드바 옆의 Git & GitHub 패널 (라이트·다크)">
  <img src="docs/screenshots/detail.png" width="360" alt="Flutter Runner: 빌드·실행 옵션과 베타 설치 파일">
  <img src="docs/screenshots/gradle.png" width="360" alt="Gradle Runner: Android 앱의 변형·동작과 실제 실행 명령 (라이트·다크)">
</p>

## 설치

[**Releases**](https://github.com/jejezz/daylight-taskbench/releases/latest)에서 받습니다.

| OS | 파일 |
|---|---|
| macOS 12.0 이상 | `DaylightTaskbench-<버전>-macos-universal.dmg` — 열어서 앱을 Applications 폴더로 끌어다 놓으세요 |
| Windows 10/11 (x64) | `DaylightTaskbench-<버전>-windows-x64-setup.exe` |

**Windows:** 설치 프로그램에 아직 코드 서명이 없어서 SmartScreen이 "Windows의 PC 보호" 창을 띄웁니다. **추가 정보 → 실행**을 누르세요.

## 동작 방식

Daylight Taskbench는 Git이나 Flutter 도구를 다시 만들지 않습니다. 설치된 `git`, `gh`, `flutter`, `gradle`(또는 프로젝트의 래퍼), `adb`를 실행하고 그 출력을 보여 줄 뿐입니다. 하나의 워크스페이스 객체가 저장소의 HEAD를 지켜보다가 브랜치, 커밋, 병합 상태가 바뀌면 보이지 않는 패널까지 모두에게 알립니다. 이미 실행 중인 빌드는 브랜치를 바꿔도 멈추지 않고 알림만 띄웁니다.

## 개발

```bash
flutter pub get
flutter run -d macos
```

Flutter(stable)가 필요하고, `git`과 선택적으로 `gh`, `flutter`, `adb`가 PATH에 있어야 합니다 (경로는 설정 → 도구에서 지정할 수 있습니다). macOS와 Windows만 지원합니다. 설계와 결정: [PLAN.md](PLAN.md).

릴리스: `scripts/bump-version.sh patch` → 병합 → `vX.Y.Z` 태그. CI가 모든 플랫폼을 빌드해서 올립니다. 규칙: [application-release-templates/conventions](https://github.com/jejezz/application-release-templates/tree/main/conventions).

## 크레딧

- 글꼴: [고운돋움](https://github.com/yangheeryu/Gowun-Dodum) (SIL OFL)
- 아이콘: [Icons8](https://icons8.com)

## 라이선스

[MIT](LICENSE) © 2026 Jongyun Ahn
