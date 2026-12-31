# 테스트 조사 기록

전체를 다시 조사하지 않는다. 아래 커밋 뒤에 바뀐 부분만 보고 이 기록을 고친다.

- **조사한 날짜**: 2026-12-31
- **조사한 커밋**: `8c63c37`
- **결과**: 이 커밋을 Windows에서 돌려 1,161건 통과, 57건 건너뜀, 실패 0. macOS에서는 돌려 보지 않았다.

## 1. OS 의존

방법: `skip`·`Platform.is*`·POSIX 명령과 경로를 `test/` 전체에서 찾아 조건이 맞는지 보았다.

- OS 표시는 `test/os_screen.dart`의 `macOnly`·`macOnlyWidget`·`windowsOnly`를 쓴다. `macOnly`는 Windows가 아닌 모든 OS에서 돌던 것을 macOS로 좁혔다.
- macOS 방식인데 Windows에서도 돌던 2건을 `macOnly`로 제한했다: DMG 폴더 준비(`flutty/beta_test.dart`), 링크로 된 전역 TypeScript(`lsp/lsp_unit_test.dart`). 뒤의 것은 Windows용(`tsc.cmd`)을 새로 넣었다.
- 경로를 비교할 때는 `test/path_support.dart`의 `slashed()`를 쓴다.
- 알려진 빈틈: Gradle 실행·점검 테스트는 대부분 가짜 `gradlew`가 POSIX 셸 스크립트라 Windows에서 건너뛴다.

## 2. 바뀌었거나 없어진 기능

방법: `lib/main.dart`에서 import로 닿지 않는 파일과, `lib/`에서는 선언만 되고 테스트만 부르는 이름을 찾았다. 이름으로 찾은 것이라 모든 테스트의 내용을 하나씩 읽은 것은 아니다.

### 지웠다 (2026-12-31 사용자 결정)

앱에서 부르지 않고 테스트만 부르던 코드와 그 테스트:

- 도구 경로 시트(`tool_path_sheet.dart`)와 그 번역 문구 `bdToolPath*` — 도구 경로는 설정 창에서 정한다
- `showEnvironmentSheet` — `EnvironmentCard`는 시작 화면이 쓰므로 남겼다
- `PullRequest.canMerge`, `TerminalSession.typePaths`, `TerminalSessionsController.closeCurrent`
- `core/vscode.dart`의 Linux 갈래 — 앱은 macOS·Windows만 지원한다

지운 뒤 Windows에서 전체 1,155건 통과, 59건 건너뜀, 실패 0.

### 지울 후보 (사용자 결정 전)

- `EnvironmentStatus.probe`(`docks/branch/repo/environment.dart`)와 `branch/repo_controller_test.dart`의 세 줄: 도구 경로 시트만 쓰던 것이라 이제 앱에서 부르지 않는다.

### 남긴다

- 저장소의 Linux 패키지를 다루는 테스트(`os_package`·`release_logic` 등): 이 앱이 아니라 사용자가 관리하는 저장소의 기능이다.
- `update_test.dart`의 Linux 1건: 업데이트 코드가 규약 저장소의 공통 사본이다.
- `droppedChars`·`isModify`·`unsigned`·`liveRunDir`·`showQuickOpen`·`dockColumnWidth`: 테스트만 읽지만, 지금 쓰는 기능의 상태를 확인하는 용도다.
