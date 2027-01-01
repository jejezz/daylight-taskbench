# Daylight Taskbench

Flutter 앱을 GitHub에서 만들고 굴리는 도킹형 데스크톱 작업대 (macOS / Windows). 편집기 옆에 세로로 세워 두고
**한 저장소(폴더)** 를 기준으로 Git·GitHub 도구(칸 제목 **Git & GitHub**, 코드 id `branch`)와 실기기 빌드·설치(**Flutter Runner**, id `flutty`)를
사이드바에서 골라 패널 하나로 본다. 이후 Rust runner 등 실행기 칸을 더 꽂을 수 있게 설계한다.
daylight-commander 계열 앱. 처음 작업 이름은 Fig(Flutter in GitHub)였고 어디에도 남기지 않는다.

릴리스·버전·패키징·정보 창·아이콘·라이선스·UI/UX·글꼴·언어·테마는
https://github.com/jejezz/application-release-templates/tree/main/conventions
규약을 따른다. 이 앱에 적용된 규약 버전: conventions-v1

- 아이콘은 연두 카드 + 흰 git 브랜치 + 오른쪽 아래 고양이 발자국 도장이다(2026-12-18, 규약 icons.md의 "도장 방식"). `python3 tool/icon/make_taskbench_icon.py`가 직접 그려 `assets/icon/source_glyph.png`와 macOS·Windows 아이콘을 만든다. 판은 크림색 단색, Windows는 판 없이 모양만. 도장은 모든 앱이 같은 크기(마스터 1024px에서 388px)이고 높이는 약 91%다. 손으로 고치지 않는다. `generate_icons.py`는 공통 파일 사본이라 건드리지 않는다. 고양이 원본·`cat.json`은 쓰지 않는다.

- 표시 이름 `Daylight Taskbench`, 파일 이름 `DaylightTaskbench`, 패키지 `daylight_taskbench`,
  식별자 `art.zoomon.daylighttaskbench` (macOS Debug 빌드는 `.dev`), 저장소 `daylight-taskbench`.
  식별자와 `installer/windows/app.iss`의 `AppId`는 릴리스 후 바꾸지 않는다.
- **앱 이름·식별자·저장소 이름**에 "Flutter"·"GitHub"·"Git"·"Rust"·"Electron"을 넣지 않는다 (상표). 설명 문구와 **칸 제목**(`Git & GitHub`, `Flutter Runner`, `Rust Runner` …)에는 기능을 알리는 용도로 쓴다 — 사용자가 2026-10-31 정했다 (PLAN.md 결정 13).
- 원본 앱 branch-dock-flutter, flutty-dock-flutter는 **수정하지 않는다.** 필요한 코드는 이 프로젝트로 복사해서
  쓴다 (daylight-workbench와 같은 방식). 달라진 곳은 코드에 `[Taskbench에서 달라진 곳]` 주석으로 표시한다.
- **계획과 화면은 [PLAN.md](PLAN.md)가 기준이다.** 이어서 작업할 때 먼저 읽는다 (화면 §1, 합치기 §3, 확장 §4, 단계 §5, 결정 기록 §6).
  넓은 창(왼쪽 패널·에디터/터미널·오른쪽 패널) 설계는 §1.13. 패널은 서로 상관없이 켜고 끄고 에디터와 터미널만 가운데 고정이다 (결정 37). §5의 단계 결과에 나오는 "아코디언"·"도크 열"·"확장 모드"는 사이드바로 바꾸기 전의 구조다 (결정 35). 현재 단계: 0 완료(골격), 1 완료(셸: 시작 화면·공유 영역·설정 창·장식) 2 완료(공통 코어: command_runner 합집합·도구 경로·키 검사) 3 완료(Branch Dock 이식) 4 완료(Flutty Dock 이식) 5 완료(연결) 6 완료(릴리스 준비) — v0.1.x 배포됨. 9 완료(Gradle Runner: 감지·실행·점검, 계획서 docs/GRADLE_RUNNER.md) → 다음 v0.2.0. Avalonia Runner(id `avalonia`, .NET: `dotnet run`·`dotnet test`·NativeAOT 게시 후 실행, docs/AVALONIA_RUNNER.md) 추가됨. 7(Rust runner)·Node Runner(id `node`, Electron 포함 — 결정 26, docs/NODE_RUNNER.md) 8a~8d 구현됨(스크린샷·릴리스 점검 8e 남음). 7(Rust runner)은 계획서만 있고 보류.
- 플랫폼은 macOS + Windows (Linux 없음). 릴리스 워크플로에서도 build-linux 잡을 뺐다.
- **릴리스는 CI 방식이다**: `vX.Y.Z` 태그를 push하면 `release.yml`이 검사·빌드·게시한다. 공개 저장소라서
  Actions가 무료·무제한이기 때문이다 (규약 `workflow.md`: 공개 → CI, 비공개 → 로컬. PLAN.md "CI로 되돌림").
- macOS 샌드박스는 꺼져 있다 (`app-sandbox=false`) — git/gh/flutter를 호출하고 임의 폴더를 연다.
- 화면은 **사이드바 하나 + 따로 켜고 끄는 패널**이다 (PLAN.md 결정 35·37, [docs/SIDEBAR_LAYOUT.md](docs/SIDEBAR_LAYOUT.md)). 기본은 세로 창(488×960, 최소 428×560)이다. 순서는 늘 `왼쪽 | 에디터·터미널 | 오른쪽`이고 같은 자리에 여럿이면 탭이다. 처음에는 탐색기가 왼쪽, Git·Runner·원격 연결·알림이 오른쪽이며 사용자가 옮길 수 있다. 창은 보던 패널이 제자리에 있는 쪽으로 넓어진다. 메인 화면에는 사이드바가 없다. 크기·위치는 모드별로 기억한다.
- 작업은 브랜치 → 커밋 → 사용자 확인 후 `main` 병합. push는 요청받을 때만.

## 테마 규칙

- 색·글꼴·간격 값은 `lib/theme/`에만 둔다. 화면 코드는 `Colors.*`, `AppColors.*`를 직접 쓰지 않고
  `Theme.of(context)`(`colorScheme`, `dividerColor`)에서 읽는다 (settings.md "색을 테마에서 읽기").

- 제목 표시줄 규약(`title-bar.md`)을 적용했다 (2026-12-27, PLAN.md 결정 29. macOS는 **미확인**). 러너 코드와 `lib/window/title_bar_style.dart`는 규약 저장소의 사본이다. 색은 `appBarTheme.backgroundColor` 한곳에서 정한다. 규약과 다른 점: ① 앱 바가 투명이 아니라 `surface` 단색이다 — 창 배경이 그라디언트라 비치면 제목 표시줄과 이음매가 보인다. ② 앱 바에 파일 이름을 두지 않는다 — 파일이 아니라 폴더 기준 앱이라 폴더는 바로 아랫줄에, 브랜치는 상태 막대에 보인다. 창 제목도 파일 대신 `폴더 (브랜치) - 앱 이름`이다.

- 설정 규약은 `settings.md`와 `settings-screen.md`가 어긋난다 — 충돌한 곳은 `settings.md`/`localization.md` 쪽을 따랐다 (PLAN.md "단계 1 결과").
- 새 칸(runner)은 `lib/docks/registry.dart`에 한 줄 + `test/dock_contract_test.dart` 통과로 붙인다.
- 위젯 테스트 함정: 실제 파일 I/O 는 `tester.runAsync` 안에서, 포커스된 TextField 가 있으면 `pumpAndSettle` 대신 `pump` (안 그러면 테스트가 멈춘다).
- README 그림을 다시 찍을 때: 예제 저장소를 쓰고, Developer ID 이름·Team ID(Runner의 베타 설치 파일·iOS 명령), 홈 폴더 경로(Gradle의 `ANDROID_HOME`), 원격 연결의 IP·MAC이 나오지 않는지 확인한다.
