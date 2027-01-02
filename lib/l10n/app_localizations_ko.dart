// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get aboutTooltip => '정보';

  @override
  String aboutVersion(String version, String build) {
    return '버전 $version (빌드 $build)';
  }

  @override
  String get aboutOpenSourceLicenses => '오픈소스 라이선스';

  @override
  String get aboutRepository => 'GitHub';

  @override
  String get commonClose => '닫기';

  @override
  String get coverBack => '작업 화면으로 돌아가기 (Esc)';

  @override
  String aboutMenuItem(String appName) {
    return '$appName 정보';
  }

  @override
  String get themeMenuTooltip => '테마';

  @override
  String get themeSystem => '시스템 설정 따르기';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get languageMenuTooltip => '언어';

  @override
  String get languageSystem => '시스템 설정 따르기 / System';

  @override
  String get languageSystemShort => '시스템';

  @override
  String get settingsTooltip => '설정';

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsSectionAppearance => '외형';

  @override
  String get settingsMode => '모드';

  @override
  String get settingsModeSystem => '시스템';

  @override
  String get settingsPalette => '색 구성';

  @override
  String get settingsPaletteSaturn => '새턴';

  @override
  String get settingsPaletteTeal => '청록';

  @override
  String get settingsPaletteAmber => '호박';

  @override
  String get settingsPaletteRose => '장미';

  @override
  String get settingsPaletteSlate => '슬레이트';

  @override
  String get settingsPaletteHighContrast => '고대비';

  @override
  String get aboutTagline => 'Flutter 앱을 GitHub에서 만들고 굴리는 작업대';

  @override
  String get aboutDescription =>
      '편집기 옆에 세워 두는 도킹형 작업대입니다. 같은 폴더를 보며 Git·GitHub(Git & GitHub)와 Flutter 앱의 실기기 빌드·설치(Flutter Runner)를 한 창에서 다룹니다.';

  @override
  String get homeEmptyTitle => '저장소 폴더를 끌어다 놓아 시작하세요';

  @override
  String get homeEmptyAction => '폴더 열기';

  @override
  String get updateCheckMenuItem => '업데이트 확인';

  @override
  String get updateChecking => '업데이트를 확인하는 중…';

  @override
  String get updateAvailableTitle => '새 버전이 있습니다';

  @override
  String updateAvailableBody(String appName, String current, String latest) {
    return '$appName $latest 버전이 나왔습니다. (현재 $current)';
  }

  @override
  String get updateReleaseNotes => '변경 내용';

  @override
  String updateMoreChanges(int count) {
    return '외 $count건';
  }

  @override
  String get updateViewReleaseNotes => '릴리스 노트 보기';

  @override
  String get updateNow => '지금 업데이트';

  @override
  String get updateLater => '나중에';

  @override
  String get updateSkipVersion => '이 버전 건너뛰기';

  @override
  String get updateDownloading => '내려받는 중…';

  @override
  String get updateVerifying => '파일을 확인하는 중…';

  @override
  String updateDownloadProgress(String received, String total) {
    return '$received / $total';
  }

  @override
  String get updateCancel => '취소';

  @override
  String get updateFailedTitle => '업데이트하지 못했습니다';

  @override
  String get updateCheckFailedTitle => '업데이트를 확인하지 못했습니다';

  @override
  String get updateErrorNetwork =>
      '업데이트 서버에 연결하지 못했습니다. 인터넷 연결을 확인한 뒤 다시 시도해 주세요.';

  @override
  String get updateErrorChecksum =>
      '내려받은 파일이 올바르지 않아 설치하지 않았습니다. 잠시 뒤에 다시 시도해 주세요.';

  @override
  String get updateErrorInstall => '설치를 시작하지 못했습니다.';

  @override
  String get updateErrorGeneric =>
      '업데이트 서버에서 예상하지 못한 응답을 받았습니다. 잠시 뒤에 다시 시도해 주세요.';

  @override
  String get updateUpToDateTitle => '최신 버전입니다';

  @override
  String updateUpToDateBody(String version) {
    return '$version 버전을 사용 중입니다.';
  }

  @override
  String get updateUnavailableTitle => '직접 설치해 주세요';

  @override
  String updateUnavailableBody(String latest) {
    return '$latest 버전이 있지만 앱에서 자동으로 설치할 수 없습니다. 릴리스 페이지에서 받아 주세요.';
  }

  @override
  String get updateOpenReleasePage => '릴리스 페이지 열기';

  @override
  String get updateBrowserDownloadTitle => '브라우저에서 내려받습니다';

  @override
  String updateBrowserDownloadBody(String appName) {
    return '브라우저가 새 버전 내려받기를 시작합니다. 받은 DMG를 열어 $appName 을(를) Applications 폴더로 끌어다 놓아 주세요. 실행 중이면 종료한 뒤 덮어쓰세요.';
  }

  @override
  String get updateMacosOpenedTitle => '설치 창이 열렸습니다';

  @override
  String updateMacosOpenedBody(String appName) {
    return '열린 창에서 $appName 을(를) Applications 폴더로 끌어다 놓아 주세요. 실행 중이면 종료한 뒤 덮어쓰세요.';
  }

  @override
  String get updateWindowsInstallTitle => '설치 프로그램을 열었습니다';

  @override
  String updateWindowsInstallBody(String appName) {
    return '설치하려면 $appName 을(를) 종료해야 합니다. 설치 프로그램의 안내를 따라 주세요.';
  }

  @override
  String updateQuitApp(String appName) {
    return '$appName 종료';
  }

  @override
  String get updateLinuxInstallTitle => '설치를 준비했습니다';

  @override
  String updateLinuxInstallBody(String appName) {
    return '$appName 을(를) 종료하고 설치합니다. 설치가 끝나면 자동으로 다시 시작됩니다.';
  }

  @override
  String get updateQuitAndInstall => '종료하고 설치';

  @override
  String get updateBusyTitle => '지금은 업데이트할 수 없습니다';

  @override
  String get updateBusyBody => '작업이 진행 중입니다. 끝난 뒤에 다시 시도해 주세요.';

  @override
  String get commonCancel => '취소';

  @override
  String get commonRetry => '다시 확인';

  @override
  String get startTitle => '저장소를 열어 시작하세요';

  @override
  String get startDropHint => '폴더를 끌어다 놓아도 됩니다. 저장소가 아닌 폴더는 git init을 권해 드려요.';

  @override
  String get startRecent => '최근 저장소';

  @override
  String get startRemoveRecent => '목록에서 지우기';

  @override
  String startNotARepository(String path) {
    return '\"$path\"는 git 저장소가 아닙니다.';
  }

  @override
  String startNotFound(String path) {
    return '\"$path\" 폴더를 찾을 수 없습니다.';
  }

  @override
  String get startInitRepository => 'git init으로 저장소 만들기';

  @override
  String get startOpening => '저장소를 여는 중…';

  @override
  String get dropOverlayTitle => '여기에 놓아 저장소 열기';

  @override
  String get dropMultiple => '폴더 여러 개 중 첫 번째만 열었습니다';

  @override
  String get dropFilesOnly => '폴더를 놓아 주세요';

  @override
  String get homeTooltip => '메인 화면으로';

  @override
  String get homeBusyBody => '메인 화면으로 돌아가면 실행 중인 작업이 중지됩니다.';

  @override
  String get homeStopAndGo => '중지하고 돌아가기';

  @override
  String get dropBusyTitle => '실행 중인 작업이 있습니다';

  @override
  String get dropBusyBody => '다른 저장소를 열면 실행 중인 작업이 중지됩니다.';

  @override
  String get dropStopAndOpen => '중지하고 열기';

  @override
  String dropSelectedDir(String name) {
    return '선택한 폴더를 \"$name\"(으)로 바꿨습니다';
  }

  @override
  String get workspaceOpenFolder => '다른 폴더 열기…';

  @override
  String get workspaceCloseRepo => '저장소 닫기';

  @override
  String get workspaceRecent => '최근 저장소';

  @override
  String get refreshTooltip => '새로 고침';

  @override
  String get refreshDone => '새로 고쳤습니다';

  @override
  String get refreshDoneRemote => '원격까지 새로 고쳤습니다';

  @override
  String branchReturnTooltip(String branch) {
    return '$branch 브랜치로 돌아가기';
  }

  @override
  String branchChipTooltip(String branch) {
    return '브랜치 $branch';
  }

  @override
  String get branchDetached => '분리된 HEAD';

  @override
  String get branchNoUpstream => '원격에 없음';

  @override
  String stateMerging(int count) {
    return '병합 중 · 충돌 $count';
  }

  @override
  String stateRebasing(int count) {
    return 'rebase 중 · 충돌 $count';
  }

  @override
  String get stateOperation => '진행 중인 작업';

  @override
  String stateChanges(int count) {
    return '변경 $count';
  }

  @override
  String get stateUpToDate => '최신';

  @override
  String get editorOpenNoEditor =>
      '편집기를 찾지 못했습니다. VS Code를 설치하거나 설정에서 편집기 명령을 정하세요.';

  @override
  String get editorOpenFailed => '편집기를 열지 못했습니다';

  @override
  String get dockBranchTitle => 'Git & GitHub';

  @override
  String get dockFluttyTitle => 'Flutter Runner';

  @override
  String get dockRunTitle => 'Run';

  @override
  String get dockPlaceholderBranch => 'Git·GitHub 도구가 이 칸에 들어옵니다 (단계 3).';

  @override
  String get dockPlaceholderFlutty => 'Flutter 실기기 빌드·설치가 이 칸에 들어옵니다 (단계 4).';

  @override
  String get dockGradleTitle => 'Gradle Runner';

  @override
  String get grShapeAndroid => 'Android 앱';

  @override
  String get grShapeJvm => 'JVM 프로젝트';

  @override
  String get grModules => '모듈';

  @override
  String get grModuleAndroidApp => 'Android 앱';

  @override
  String get grModuleAndroidLib => 'Android 라이브러리';

  @override
  String get grModuleJvmApp => '실행 가능';

  @override
  String get grModuleSpring => 'Spring Boot';

  @override
  String get grModuleOther => '모듈';

  @override
  String get grWrapperFound => 'Gradle 래퍼';

  @override
  String get grWrapperMissing => 'Gradle 래퍼 없음';

  @override
  String get grNoModules => '모듈을 찾지 못했습니다. 이 앱이 아직 읽지 못하는 빌드 파일 구성일 수 있습니다.';

  @override
  String grReadFailed(String reason) {
    return 'Gradle 파일을 읽지 못했습니다: $reason';
  }

  @override
  String get grTabRun => '실행';

  @override
  String get grTabDevices => '기기';

  @override
  String get grTabLog => '기록';

  @override
  String get grModuleLabel => '모듈';

  @override
  String get grVariantLabel => '변형';

  @override
  String get grActionLabel => '동작';

  @override
  String get grActionInstallRun => '설치하고 실행';

  @override
  String get grActionInstall => '설치';

  @override
  String get grActionAssemble => 'APK 만들기';

  @override
  String get grActionBundle => '번들(AAB) 만들기';

  @override
  String get grActionTest => '테스트';

  @override
  String get grActionLint => '린트';

  @override
  String get grActionClean => '정리';

  @override
  String get grActionBuild => '빌드';

  @override
  String get grActionCheck => '검사';

  @override
  String get grActionRun => '실행';

  @override
  String get grActionBootRun => '실행 (Spring Boot)';

  @override
  String get grActionTask => '다른 작업…';

  @override
  String get grActionTaskShort => '기타…';

  @override
  String get grOptionsTitle => '옵션';

  @override
  String get grOptOffline => '오프라인 (--offline)';

  @override
  String get grOptStacktrace => '스택 트레이스 (--stacktrace)';

  @override
  String get grOptNoDaemon => '데몬 없이 (--no-daemon)';

  @override
  String get grOptContinue => '실패해도 계속 (--continue)';

  @override
  String get grExtraArgs => '추가 인자';

  @override
  String get grCommandsTitle => '실행할 명령';

  @override
  String get grStart => '시작';

  @override
  String get grStop => '중지';

  @override
  String get grCancel => '취소';

  @override
  String get grStepGradle => 'Gradle';

  @override
  String get grStepLaunch => '앱 열기';

  @override
  String get grLoadVariants => '정확한 변형 불러오기';

  @override
  String get grLoadVariantsHint =>
      'Gradle 을 한 번 실행해 변형 목록을 읽습니다. 처음에는 몇 분 걸릴 수 있습니다.';

  @override
  String get grLoadingVariants => '변형을 불러오는 중…';

  @override
  String get grTaskField => '작업 이름';

  @override
  String get grLoadTasks => '작업 목록 불러오기';

  @override
  String get grLoadingTasks => '작업을 불러오는 중…';

  @override
  String get grTaskSearch => '작업 검색';

  @override
  String get grTaskNone => '아직 작업 목록이 없습니다. 불러오거나 위에 작업 이름을 직접 입력하세요.';

  @override
  String get grStopDaemons => 'Gradle 데몬 끄기';

  @override
  String get grStopDaemonsHint =>
      '중지는 이 명령만 끝냅니다. Gradle 데몬은 여기서 끄기 전까지 백그라운드에서 계속 돕니다.';

  @override
  String get grOpenOutput => '산출물 폴더 보기';

  @override
  String get grBlockNoModule => '이 프로젝트에서 실행할 수 있는 모듈을 찾지 못했습니다.';

  @override
  String get grBlockNoVariant => '변형을 고르세요.';

  @override
  String get grBlockNoTask => '작업 이름을 입력하세요.';

  @override
  String get grBlockNoDevice => '기기를 연결하거나 에뮬레이터를 켜고 목록을 새로 고치세요.';

  @override
  String get grBlockUnauthorized => '기기에서 USB 디버깅을 허용한 뒤 목록을 새로 고치세요.';

  @override
  String get grLaunchSkipped => '앱은 설치하지만 열지는 않습니다: 빌드 파일에서 패키지 이름을 읽지 못했습니다.';

  @override
  String get grHintSdkLocation =>
      'Gradle 이 Android SDK 를 찾지 못합니다. ANDROID_HOME 이나 local.properties 의 sdk.dir 를 설정하세요.';

  @override
  String get grHintLicenses =>
      'Android SDK 라이선스에 동의하지 않았습니다. 다음을 실행하세요: sdkmanager --licenses';

  @override
  String get grHintJdk =>
      'Gradle 이 쓰는 JDK 버전이 이 프로젝트와 맞지 않습니다. JAVA_HOME 을 확인하세요.';

  @override
  String get grHintResolve =>
      'Gradle 이 의존성을 내려받지 못했습니다. 네트워크를 확인하거나 --offline 을 끄고 다시 해 보세요.';

  @override
  String get grHintKeystore => '서명 키스토어 파일을 찾지 못했습니다. 이 빌드 타입의 서명 설정을 확인하세요.';

  @override
  String get grHintNoDevice => '연결된 기기가 없습니다.';

  @override
  String grBranchChangedWhileRunning(String branch) {
    return '실행 중에 브랜치가 $branch(으)로 바뀌었습니다. 결과가 두 브랜치의 내용을 섞었을 수 있습니다.';
  }

  @override
  String grHintInstallFailed(String code) {
    return '기기가 설치를 거부했습니다 ($code).';
  }

  @override
  String grHintMissingCommand(String name) {
    return '“$name”을(를) 찾지 못했습니다. 설치되어 있는지 확인하세요.';
  }

  @override
  String get grTabDoctor => '점검';

  @override
  String get grDoctorRun => '다시 점검';

  @override
  String get grDoctorRunning => '점검 중…';

  @override
  String get grDoctorNever => '아직 점검하지 않았습니다';

  @override
  String grDoctorCollected(String time) {
    return '$time에 점검했습니다';
  }

  @override
  String get grDoctorStale => '마지막 점검 뒤에 브랜치가 바뀌었습니다. 다시 점검하세요.';

  @override
  String get grDoctorAllGood => '모두 정상입니다.';

  @override
  String get grToolPathsOpen => '도구 경로 지정…';

  @override
  String get grDoctorOpen => '점검 열기';

  @override
  String grCheckProjectOk(String count) {
    return '빌드 파일을 읽었습니다 (모듈 $count개)';
  }

  @override
  String get grCheckProjectWarn => '빌드 파일에서 모듈을 찾지 못했습니다';

  @override
  String grCheckProjectFail(String reason) {
    return '빌드 파일을 읽지 못했습니다: $reason';
  }

  @override
  String get grCheckWrapperOk => 'Gradle 래퍼가 있습니다';

  @override
  String grCheckWrapperWarn(String gradle) {
    return 'Gradle 래퍼가 없습니다. $gradle 의 gradle 을 씁니다';
  }

  @override
  String get grCheckWrapperFail => 'Gradle 래퍼도 없고 PATH 에 gradle 도 없습니다';

  @override
  String grCheckJdkOk(String version, String source) {
    return 'JDK $version ($source에서 찾음)';
  }

  @override
  String grCheckJdkOld(String version, String required, String agp) {
    return 'JDK $version 이 Android Gradle 플러그인 $agp 이 요구하는 JDK $required 보다 낮습니다 (대략적인 힌트)';
  }

  @override
  String get grCheckJdkFail => 'JDK 를 찾지 못했습니다';

  @override
  String grCheckSdkOk(String dir, String source) {
    return 'Android SDK: $dir ($source)';
  }

  @override
  String get grCheckSdkFail => 'Android SDK 를 찾지 못했습니다';

  @override
  String get grCheckPlatformOk => 'SDK 플랫폼과 빌드 도구가 설치되어 있습니다';

  @override
  String grCheckPlatformOkApi(String api) {
    return 'SDK 플랫폼 android-$api 와 빌드 도구가 설치되어 있습니다';
  }

  @override
  String grCheckPlatformFail(String api) {
    return 'SDK 플랫폼 android-$api 가 없습니다';
  }

  @override
  String get grCheckPlatformWarn => 'SDK 에 빌드 도구가 설치되어 있지 않습니다';

  @override
  String get grCheckLicensesOk => 'SDK 라이선스에 동의했습니다';

  @override
  String get grCheckLicensesWarn => 'SDK 라이선스에 아직 동의하지 않았을 수 있습니다';

  @override
  String grCheckAdbOk(String version) {
    return 'adb $version';
  }

  @override
  String grCheckAdbWarn(String path) {
    return 'adb 는 SDK 에 있지만 PATH 에 없습니다 ($path)';
  }

  @override
  String get grCheckAdbFail => 'adb 를 찾지 못했습니다';

  @override
  String get grCheckSigningOk => '릴리스 서명이 설정되어 있습니다';

  @override
  String get grCheckSigningWarn => '릴리스 빌드의 서명 설정을 찾지 못했습니다';

  @override
  String get grCheckSigningFail => '서명 키스토어 파일을 찾지 못했습니다';

  @override
  String get grStepsJdkFail =>
      '1. JDK(17 이상)를 설치하세요.\n2. JAVA_HOME 을 지정하거나 도구 경로에서 java 를 고르세요.\n3. 다시 점검을 누르세요.';

  @override
  String get grStepsJdkOld =>
      'JAVA_HOME 이나 gradle.properties 의 org.gradle.java.home 이 더 높은 버전의 JDK 를 가리키게 하세요. 그다음 다시 점검하세요.';

  @override
  String get grStepsSdkFail =>
      '1. Android SDK 를 설치하세요 (Android Studio 가 설치해 줍니다).\n2. ANDROID_HOME 을 지정하거나 local.properties 에 sdk.dir=<경로> 를 적으세요.\n3. 다시 점검을 누르세요.';

  @override
  String grStepsPlatformFail(String api) {
    return 'sdkmanager \"platforms;android-$api\"';
  }

  @override
  String get grStepsPlatformWarn => 'sdkmanager \"build-tools;34.0.0\"';

  @override
  String get grStepsLicenses => 'sdkmanager --licenses';

  @override
  String get grStepsAdb =>
      'Android SDK Platform-Tools 를 설치해 PATH 에 넣거나, 도구 경로에서 adb 를 고르세요.';

  @override
  String get grStepsWrapper =>
      '프로젝트 폴더에서 `gradle wrapper` 를 실행하거나 Gradle 을 설치하세요.';

  @override
  String get grStepsSigning =>
      'signingConfigs 를 추가해 release 빌드 타입에서 쓰거나, storeFile 이 있는 키스토어를 가리키게 하세요.';

  @override
  String grSummaryRunning(String action) {
    return '$action 중…';
  }

  @override
  String grSummaryFailed(String action) {
    return '$action 실패';
  }

  @override
  String grSummaryDone(String action) {
    return '$action 완료';
  }

  @override
  String get dockNoProject => '실행할 프로젝트 없음';

  @override
  String get dockNoProjectBody =>
      '이 폴더와 한 단계 아래 폴더에서 Flutter·Gradle·Avalonia·Node 프로젝트를 찾지 못했습니다. 폴더를 바꾸거나 프로젝트가 있는 폴더를 선택하세요.';

  @override
  String dockProjects(int count) {
    return '프로젝트 $count개';
  }

  @override
  String dockLastChange(String text) {
    return '마지막 변화: $text';
  }

  @override
  String dockChangeBranch(String from, String to) {
    return '브랜치 $from → $to';
  }

  @override
  String get dockChangeCommit => '커밋 이동';

  @override
  String get dockChangeOperation => '병합/rebase 상태 변화';

  @override
  String get dockNone => '없음';

  @override
  String get settingsSectionLanguage => '언어';

  @override
  String get settingsFontSize => '글자 크기';

  @override
  String get fontScaleSmall => '작게';

  @override
  String get fontScaleNormal => '보통';

  @override
  String get fontScaleLarge => '크게';

  @override
  String get settingsLanguage => '언어';

  @override
  String get settingsStateTint => '상태색 배경';

  @override
  String get settingsStateTintHelp => '빌드 중·실패·성공에 따라 배경 색이 은은하게 바뀝니다.';

  @override
  String summaryPush(int count) {
    return 'Push ↑$count 가능';
  }

  @override
  String summaryPull(int count) {
    return 'Pull ↓$count 필요';
  }

  @override
  String get settingsSectionTools => '도구';

  @override
  String get toolsAfterInstall =>
      '설치가 끝나면 \"다시 확인\"을 누르세요. 그래도 못 찾으면 앱을 다시 시작하세요.';

  @override
  String get fdBetaOpenTools => '도구 설치·찾기';

  @override
  String get toolsInstallGuide => '설치 방법';

  @override
  String get toolsIntro =>
      '앱이 실행하는 외부 도구의 위치입니다. 비워 두면 PATH에서 찾습니다. 직접 지정하면 그 파일을 씁니다.';

  @override
  String toolsFound(String path) {
    return '찾음: $path';
  }

  @override
  String get toolsNotFound => '찾지 못했습니다';

  @override
  String get toolsCustom => '직접 지정';

  @override
  String get toolsBrowse => '찾아보기…';

  @override
  String get toolsClear => '지정 지우기';

  @override
  String get toolsPathHint => '실행 파일 경로';

  @override
  String get bdAboutTagline => 'Git과 GitHub CLI를 위한 데스크톱 도우미';

  @override
  String get bdAboutDescription =>
      '편집기 옆에 세워 두고 브랜치, 태그, 병합, Pull/Push, 원격, 릴리스를 버튼으로 다룹니다. 버튼마다 실제로 실행되는 git·gh 명령을 보여 줍니다.';

  @override
  String get bdHomeEmptyTitle => '시작하려면 저장소를 선택하세요';

  @override
  String get bdHomeEmptyAction => '저장소 열기';

  @override
  String get bdAppBarRefresh => '새로 고침';

  @override
  String get bdAppBarPin => '항상 위에 표시';

  @override
  String get bdAppBarUnpin => '항상 위에 표시 끄기';

  @override
  String get bdMenuOpenFolder => '다른 폴더 열기…';

  @override
  String get bdMenuEditor => '파일을 열 편집기…';

  @override
  String get bdMenuEnvironment => '환경 점검';

  @override
  String get bdMenuCloseRepo => '저장소 닫기';

  @override
  String get bdHostOther => '기타 git 서버';

  @override
  String get bdCommonCopy => '복사';

  @override
  String get bdCommonCopied => '복사했습니다';

  @override
  String get bdCommonMore => '더 보기';

  @override
  String get bdCommonSave => '저장';

  @override
  String get bdCommandPreviewLabel => '실행될 명령';

  @override
  String get bdStartDropHint => 'git 저장소 폴더를 창에 끌어다 놓아도 됩니다.';

  @override
  String get bdStartRemoveRecent => '목록에서 빼기';

  @override
  String bdStartNotARepository(String path) {
    return '이 폴더는 git 저장소가 아닙니다: $path';
  }

  @override
  String bdStartNotFound(String path) {
    return '폴더를 찾을 수 없습니다: $path';
  }

  @override
  String get bdEnvTitle => '환경 점검';

  @override
  String get bdEnvGitRequired =>
      'Daylight Taskbench는 설치된 git을 실행합니다. git을 먼저 설치하세요.';

  @override
  String get bdEnvGitOnlyNote =>
      'gh가 없거나 로그인하지 않아도 브랜치·태그·Pull·Push는 쓸 수 있습니다. GitHub에 올리기, PR, 릴리스에는 gh 로그인이 필요합니다.';

  @override
  String bdEnvVersion(String version) {
    return '버전 $version';
  }

  @override
  String get bdEnvNotInstalled => '설치되지 않았거나 찾을 수 없습니다';

  @override
  String get bdEnvLogin => 'GitHub 로그인';

  @override
  String bdEnvLoggedInAs(String login) {
    return '$login 계정으로 로그인됨';
  }

  @override
  String get bdEnvNotLoggedIn => '로그인하지 않았습니다. 터미널에서 아래 명령을 실행하세요.';

  @override
  String get bdEnvRecheck => '다시 확인';

  @override
  String get bdEnvGhMissing =>
      'GitHub CLI(gh)가 설치되지 않아 쓸 수 없습니다. 메뉴의 환경 점검을 확인하세요.';

  @override
  String get bdEnvGhLoggedOut =>
      'gh에 로그인해야 쓸 수 있습니다. 터미널에서 gh auth login을 실행하세요.';

  @override
  String get bdHeaderOpenFolder => '편집기에서 이 폴더 열기';

  @override
  String get bdVscodeMissingTitle => 'VS Code를 찾지 못했습니다';

  @override
  String get bdVscodeMissingMessage =>
      'VS Code를 설치하면 이 버튼으로 현재 브랜치가 체크아웃된 폴더를 바로 열 수 있습니다. 다른 편집기를 쓰려면 저장소 메뉴의 ‘파일을 열 편집기…’에 명령(cursor, zed 등)을 적으세요.';

  @override
  String get bdVscodeDownload => 'VS Code 받기';

  @override
  String get bdHeaderBranchTooltip => '브랜치 목록 보기';

  @override
  String get bdHeaderDetached => '분리된 HEAD';

  @override
  String get bdHeaderNoUpstream => '원격에 없음';

  @override
  String get bdHeaderNoUpstreamTooltip =>
      '이 브랜치는 아직 원격에 올라가지 않았습니다. 게시(Publish)하면 올라갑니다.';

  @override
  String bdHeaderAheadTooltip(int count) {
    return '원격에 아직 없는 내 커밋 $count개';
  }

  @override
  String bdHeaderBehindTooltip(int count) {
    return '내 컴퓨터에 아직 없는 원격 커밋 $count개';
  }

  @override
  String bdHeaderChanges(int count) {
    return '변경 $count';
  }

  @override
  String get bdHeaderUpToDate => '최신';

  @override
  String get bdHeaderNoCommits => '아직 커밋 없음';

  @override
  String bdHeaderMerging(int count) {
    return '병합 중 · 충돌 $count';
  }

  @override
  String bdHeaderRebasing(int count) {
    return 'rebase 중 · 충돌 $count';
  }

  @override
  String get bdHeaderFetch => 'Fetch';

  @override
  String get bdHeaderPull => 'Pull';

  @override
  String get bdHeaderPush => 'Push';

  @override
  String get bdHeaderPublish => '게시';

  @override
  String get bdPullModeTooltip => 'Pull 방식';

  @override
  String get bdPullModeTitle => 'Pull 방식';

  @override
  String get bdPullModeMerge => '병합 (기본)';

  @override
  String get bdPullModeMergeWhen => '양쪽에 새 커밋이 있으면 병합 커밋으로 합칩니다. 가장 안전합니다.';

  @override
  String get bdPullModeRebase => 'Rebase';

  @override
  String get bdPullModeRebaseWhen => '내 커밋을 받아온 커밋 뒤로 옮겨 기록을 한 줄로 유지합니다.';

  @override
  String get bdPullModeFastForward => 'Fast-forward만';

  @override
  String get bdPullModeFastForwardWhen =>
      '내 커밋이 없을 때만 받아옵니다. 갈라졌으면 멈추고 알려 줍니다.';

  @override
  String get bdOperationAbort => '중단';

  @override
  String get bdOperationContinue => '계속';

  @override
  String get bdOperationContinueBlocked => '충돌을 모두 해결해야 계속할 수 있습니다';

  @override
  String get bdOperationAbortTitle => '진행 중인 작업을 중단할까요?';

  @override
  String get bdOperationAbortMergeMessage =>
      '병합을 시작하기 전 상태로 되돌립니다. 충돌을 해결하던 내용은 사라집니다.';

  @override
  String get bdOperationAbortRebaseMessage =>
      'rebase를 시작하기 전 상태로 되돌립니다. 충돌을 해결하던 내용은 사라집니다.';

  @override
  String bdBannerConflicts(int count) {
    return '충돌 파일 $count개를 해결해야 합니다';
  }

  @override
  String bdBannerPull(int count) {
    return '원격에 새 커밋 $count개가 있습니다';
  }

  @override
  String get bdBannerPublish => '이 브랜치는 아직 원격에 없습니다';

  @override
  String bdBannerPush(int count) {
    return '커밋 $count개가 아직 원격에 없습니다';
  }

  @override
  String get bdBannerNoRemote => '이 저장소는 아직 GitHub에 없습니다';

  @override
  String get bdBannerShow => '보기';

  @override
  String bdBannerNotGitHub(String host) {
    return '$host 저장소입니다. 브랜치·Pull·Push는 모두 쓸 수 있고, PR·릴리스·Actions는 GitHub 저장소에서만 쓸 수 있습니다.';
  }

  @override
  String get bdTabChanges => '변경';

  @override
  String get bdTabBranches => '브랜치';

  @override
  String get bdTabRemotes => '원격';

  @override
  String get bdChangesMessageHint => '커밋 메시지';

  @override
  String get bdChangesPrefixTooltip => '커밋 종류 접두어';

  @override
  String bdChangesFirstLineLong(int length) {
    return '첫 줄이 $length자입니다. 72자 안으로 줄이면 목록에서 잘리지 않습니다.';
  }

  @override
  String bdChangesCommitStaged(int count) {
    return '커밋 (스테이징 $count)';
  }

  @override
  String get bdChangesCommitAll => '모두 스테이징하고 커밋';

  @override
  String get bdChangesConflicts => '충돌';

  @override
  String get bdChangesStaged => '스테이징됨';

  @override
  String get bdChangesUnstaged => '변경됨';

  @override
  String get bdChangesUntracked => '추적 안 됨';

  @override
  String get bdChangesStageAll => '모두 스테이징';

  @override
  String get bdChangesUnstageAll => '모두 해제';

  @override
  String get bdChangesStage => '스테이징';

  @override
  String get bdChangesUnstage => '스테이징 해제';

  @override
  String get bdChangesOpenInEditor => '편집기로 열기';

  @override
  String get bdChangesMarkResolved => '해결됨 표시';

  @override
  String get bdChangesCleanTitle => '커밋할 변경이 없습니다';

  @override
  String get bdChangesCleanMessage => '편집기에서 파일을 저장하면 여기에 바로 나타납니다.';

  @override
  String get bdBranchesTitle => '브랜치';

  @override
  String get bdBranchesNew => '새 브랜치';

  @override
  String get bdBranchesCreate => '만들기';

  @override
  String get bdBranchesSearchHint => '브랜치 찾기';

  @override
  String get bdBranchesLocal => '로컬';

  @override
  String get bdBranchesRemote => '원격';

  @override
  String get bdBranchesSwitch => '전환';

  @override
  String get bdBranchesRename => '이름 바꾸기';

  @override
  String get bdBranchesDelete => '삭제';

  @override
  String get bdBranchesDeleteRemote => '원격에서 삭제';

  @override
  String get bdBranchesUpstreamGone => '원격 삭제됨';

  @override
  String get bdBranchesUnbornTitle => '아직 커밋이 없습니다';

  @override
  String get bdBranchesUnbornMessage => '첫 커밋을 만들면 브랜치를 만들 수 있습니다.';

  @override
  String get bdBranchesForceDeleteTitle => '병합되지 않은 브랜치입니다';

  @override
  String bdBranchesForceDeleteMessage(String name) {
    return '$name에는 다른 브랜치에 병합되지 않은 커밋이 있습니다. 삭제하면 그 커밋을 찾기 어려워집니다.';
  }

  @override
  String get bdBranchesDeleteRemoteTitle => '원격 브랜치를 삭제할까요?';

  @override
  String bdBranchesDeleteRemoteMessage(String branch, String target) {
    return '$target에서 $branch 브랜치를 삭제합니다. 다른 사람도 더 이상 이 브랜치를 받을 수 없습니다.';
  }

  @override
  String get bdBranchNameLabel => '브랜치 이름';

  @override
  String get bdBranchNameExists => '같은 이름의 브랜치가 이미 있습니다';

  @override
  String get bdBranchNameEmpty => '이름을 입력하세요';

  @override
  String get bdBranchNameInvalidCharacter => '공백과 ~ ^ : ? * [ \\ 는 쓸 수 없습니다';

  @override
  String get bdBranchNameStartsWithDash => '-로 시작할 수 없습니다';

  @override
  String get bdBranchNameInvalidSequence =>
      '.. 이나 //, .으로 시작하는 부분, .lock으로 끝나는 부분은 쓸 수 없습니다';

  @override
  String get bdBranchNameInvalidEdge => '/ 로 시작하거나 / 또는 . 으로 끝날 수 없습니다';

  @override
  String get bdBranchBaseLabel => '어디서 시작할까요';

  @override
  String bdBranchBaseCurrent(String name) {
    return '현재 브랜치 ($name)';
  }

  @override
  String get bdBranchSwitchAfter => '만든 뒤 바로 전환';

  @override
  String bdBranchRenameUpstreamNote(String upstream) {
    return '원격의 $upstream은 그대로 남습니다. 새 이름으로 다시 게시하세요.';
  }

  @override
  String get bdRemotesTitle => '원격';

  @override
  String get bdRemotesAdd => '원격 추가';

  @override
  String get bdRemotesRename => '이름 바꾸기';

  @override
  String get bdRemotesSetUrl => 'URL 바꾸기';

  @override
  String get bdRemotesRemove => '원격 삭제';

  @override
  String get bdRemotesRemoveTitle => '원격을 삭제할까요?';

  @override
  String bdRemotesRemoveMessage(String name) {
    return '이 저장소에서 $name 연결만 지웁니다. 서버의 저장소는 그대로 남습니다.';
  }

  @override
  String get bdRemotesEmptyTitle => '이 저장소는 아직 GitHub에 없습니다';

  @override
  String get bdRemotesEmptyMessage => 'GitHub에 새 저장소를 만들고 지금 브랜치를 올립니다.';

  @override
  String get bdRemotesPublishToGitHub => 'GitHub에 올리기';

  @override
  String get bdRemotesPublishAlsoToGitHub => 'GitHub에도 올리기 (원격 추가)';

  @override
  String get bdRemotesPublishConfirm => '만들고 올리기';

  @override
  String get bdRemotesNotGitHubNote =>
      'GitHub 저장소가 아니라서 PR·릴리스·Actions는 쓸 수 없습니다 (gh는 GitHub 전용).';

  @override
  String get bdRemotesNameLabel => '원격 이름';

  @override
  String get bdRemotesNameTaken => '같은 이름의 원격이 이미 있습니다';

  @override
  String get bdRemotesNameInvalid => '공백과 특수 문자는 쓸 수 없습니다';

  @override
  String get bdRemotesUrlLabel => 'URL';

  @override
  String get bdRemotesUseHttps => 'HTTPS 주소로 바꾸기';

  @override
  String get bdRemotesUseSsh => 'SSH 주소로 바꾸기';

  @override
  String get bdPublishNameLabel => '저장소 이름';

  @override
  String get bdPublishNameHelper => '조직에 만들려면 조직/이름';

  @override
  String get bdPublishNameInvalid => '영문, 숫자, - _ . 만 쓸 수 있습니다';

  @override
  String get bdPublishDescriptionLabel => '설명 (선택)';

  @override
  String get bdPublishPrivate => '비공개';

  @override
  String get bdPublishPublic => '공개';

  @override
  String get bdPublishNoCommitsNote => '아직 커밋이 없어서 저장소만 만듭니다. 첫 커밋 뒤에 Push하세요.';

  @override
  String get bdEditorTitle => '파일을 열 편집기';

  @override
  String get bdEditorMessage =>
      '편집기 명령을 적으면 파일을 그 편집기로 엽니다. 비워 두면 VS Code로 엽니다.';

  @override
  String get bdEditorLabel => '편집기 명령';

  @override
  String get bdLogTitle => '명령 기록';

  @override
  String get bdLogClear => '지우기';

  @override
  String get bdLogEmpty => '아직 실행한 명령이 없습니다';

  @override
  String get bdLogToggleTooltip => '명령 기록 펼치기/접기';

  @override
  String get bdDoneFetch => '원격 정보를 가져왔습니다';

  @override
  String get bdDonePull => 'Pull을 마쳤습니다';

  @override
  String get bdDonePush => 'Push를 마쳤습니다';

  @override
  String bdDonePublish(String branch) {
    return '$branch 브랜치를 게시했습니다';
  }

  @override
  String get bdDoneCommit => '커밋했습니다';

  @override
  String bdDoneSwitch(String name) {
    return '$name(으)로 전환했습니다';
  }

  @override
  String bdDoneCreateBranch(String name) {
    return '$name 브랜치를 만들었습니다';
  }

  @override
  String bdDoneRenameBranch(String name) {
    return '이름을 $name(으)로 바꿨습니다';
  }

  @override
  String bdDoneDeleteBranch(String name) {
    return '$name 브랜치를 삭제했습니다';
  }

  @override
  String bdDoneAddRemote(String name) {
    return '$name 원격을 추가했습니다';
  }

  @override
  String bdDoneRenameRemote(String name) {
    return '원격 이름을 $name(으)로 바꿨습니다';
  }

  @override
  String bdDoneSetRemoteUrl(String name) {
    return '$name의 URL을 바꿨습니다';
  }

  @override
  String bdDoneRemoveRemote(String name) {
    return '$name 원격을 삭제했습니다';
  }

  @override
  String bdDonePublishToGitHub(String name) {
    return 'GitHub에 $name 저장소를 만들었습니다';
  }

  @override
  String get bdDoneAbort => '중단했습니다';

  @override
  String get bdDoneContinue => '계속 진행했습니다';

  @override
  String get bdErrorGeneric => '명령이 실패했습니다. 아래 원문을 확인하세요.';

  @override
  String get bdErrorPushRejected =>
      'Push가 거부됐습니다. 원격에 내게 없는 커밋이 있어서입니다. 먼저 Pull 하세요.';

  @override
  String get bdErrorAuthFailed =>
      '인증에 실패했습니다. gh auth login으로 로그인했는지, SSH 키가 등록됐는지 확인하세요.';

  @override
  String get bdErrorConflict =>
      '충돌이 났습니다. 변경 탭에서 충돌 파일을 편집기로 열어 고친 뒤 해결됨을 누르세요.';

  @override
  String get bdErrorLocalChanges => '커밋하지 않은 변경이 덮어써질 수 있어서 멈췄습니다. 먼저 커밋하세요.';

  @override
  String get bdErrorNotFastForward =>
      '기록이 갈라져서 fast-forward로 받을 수 없습니다. Pull 방식을 병합이나 rebase로 바꾸세요.';

  @override
  String get bdErrorProtectedBranch =>
      '보호된 브랜치라서 직접 Push할 수 없습니다. 새 브랜치로 올리고 PR을 만드세요.';

  @override
  String get bdErrorBranchNotMerged => '병합되지 않은 커밋이 있는 브랜치입니다.';

  @override
  String get bdErrorNoUpstream => '추적 브랜치가 없습니다. 먼저 게시(Publish)하세요.';

  @override
  String get bdErrorAlreadyExists => '같은 이름이 이미 있습니다.';

  @override
  String get bdErrorRepositoryNotFound =>
      '원격 저장소를 찾을 수 없습니다. URL과 접근 권한을 확인하세요.';

  @override
  String get bdErrorNetwork => '서버에 연결할 수 없습니다. 네트워크를 확인하세요.';

  @override
  String get bdErrorNotInstalled => '프로그램을 찾을 수 없습니다. 메뉴의 환경 점검을 확인하세요.';

  @override
  String bdErrorBranchInOtherWorktree(String path) {
    return '이 브랜치는 다른 worktree($path)에 체크아웃되어 있습니다. git은 한 브랜치를 한 번에 한 worktree에서만 체크아웃할 수 있습니다.';
  }

  @override
  String get bdOpenWorktreeFolder => '그 폴더 열기';

  @override
  String get bdTimeJustNow => '방금';

  @override
  String bdTimeMinutesAgo(int n) {
    return '$n분 전';
  }

  @override
  String bdTimeHoursAgo(int n) {
    return '$n시간 전';
  }

  @override
  String bdTimeDaysAgo(int n) {
    return '$n일 전';
  }

  @override
  String get bdHelpTooltip => '이게 뭔가요?';

  @override
  String get bdHelpSectionWord => '낱말 뜻';

  @override
  String get bdHelpSectionInGit => 'git에서는';

  @override
  String get bdHelpSectionWhy => '왜 · 언제 쓰나';

  @override
  String get bdHelpSectionLinks => '더 알아보기';

  @override
  String get bdHelpCaptionBefore => '전';

  @override
  String get bdHelpCaptionAfter => '후';

  @override
  String get bdHelpCaptionAfterFetch => 'Fetch 후 — 내 main은 그대로';

  @override
  String get bdHelpCaptionAfterPull => 'Pull 후 — 내 main도 따라감';

  @override
  String get bdHelpCaptionAheadOne => 'feature가 origin/feature보다 커밋 하나 앞섬 (↑1)';

  @override
  String get bdHelpLinkBranchingBasics => 'Pro Git — 브랜치와 Merge의 기초';

  @override
  String get bdHelpLinkRemoteBranches => 'Pro Git — 리모트 브랜치';

  @override
  String get bdHelpLinkRebasing => 'Pro Git — Rebase 하기';

  @override
  String get bdHelpFetchVsPullTitle => 'Fetch와 Pull';

  @override
  String get bdHelpFetchVsPullWord => 'fetch는 \'가서 가져오다\', pull은 \'끌어당기다\'.';

  @override
  String get bdHelpFetchVsPullInGit =>
      'Fetch는 원격(GitHub)에 새로 생긴 커밋을 내 컴퓨터로 가져와 origin/main 같은 \'원격 이름표\'만 옮깁니다. 내 브랜치와 파일은 건드리지 않습니다. Pull은 Fetch를 한 뒤, 가져온 커밋을 내 브랜치에 합칩니다.';

  @override
  String get bdHelpFetchVsPullWhy =>
      '무엇이 바뀌었는지 먼저 보고 싶으면 Fetch — 안전하고 언제 해도 됩니다. 바로 최신으로 맞추려면 Pull. 커밋하지 않은 변경이 있으면 Pull이 멈출 수 있으니 먼저 커밋하세요.';

  @override
  String get bdHelpUpstreamTitle => '추적 브랜치 (upstream)와 origin';

  @override
  String get bdHelpUpstreamWord =>
      'upstream은 \'상류\'. 물이 흘러오는 쪽입니다. origin은 \'출처, 기원\'.';

  @override
  String get bdHelpUpstreamInGit =>
      'origin은 저장소를 받아 온 원격(대개 GitHub)에 붙는 기본 이름입니다. 내 브랜치가 짝지어 둔 원격 브랜치(예: origin/feature)를 추적 브랜치, 곧 upstream이라고 합니다. ↑↓ 숫자는 이 짝과 비교한 것입니다.';

  @override
  String get bdHelpUpstreamWhy =>
      '짝이 있어야 그냥 Push, Pull만 눌러도 어디로 보내고 어디서 받을지 압니다. 새 브랜치에는 짝이 없어서 처음 한 번은 \'게시\'(git push -u)로 짝을 지어 줍니다.';

  @override
  String get bdHelpFastForwardTitle => 'Fast-forward (빨리 감기)';

  @override
  String get bdHelpFastForwardWord => '테이프나 영상을 앞으로 빨리 감는 것.';

  @override
  String get bdHelpFastForwardInGit =>
      '내 브랜치가 갈라진 적 없이 뒤처져 있기만 할 때, 새 커밋을 만들지 않고 브랜치 이름표를 최신 커밋 위치로 앞으로 옮기기만 합니다. 이미 있는 커밋을 따라 \'앞으로 감기\'만 하므로 이렇게 부릅니다.';

  @override
  String get bdHelpFastForwardWhy =>
      '기록이 한 줄로 깔끔하고 합칠 것이 없으니 충돌도 없습니다. 양쪽에 서로 다른 새 커밋이 있으면(갈라졌으면) 빨리 감을 수 없어서, \'Fast-forward만\'은 멈추고 병합이나 rebase가 필요합니다. Push가 non-fast-forward로 거부되는 것도 같은 이유입니다.';

  @override
  String get bdHelpMergeCommitTitle => '병합 커밋 (merge commit)';

  @override
  String get bdHelpMergeCommitWord => 'merge는 \'합치다\', 두 길이 하나로 합류하는 것.';

  @override
  String get bdHelpMergeCommitInGit =>
      '갈라진 두 기록을 그대로 두고, 둘을 부모로 가진 새 커밋(병합 커밋)을 하나 만들어 합칩니다. 누가 언제 무엇을 합쳤는지 기록에 그대로 남습니다.';

  @override
  String get bdHelpMergeCommitWhy =>
      '이미 올린 커밋을 바꾸지 않아 가장 안전합니다. 다른 사람과 같이 쓰는 브랜치에 알맞습니다. 대신 기록에 병합 커밋이 늘어 조금 복잡해 보입니다.';

  @override
  String get bdHelpRebaseTitle => 'Rebase';

  @override
  String get bdHelpRebaseWord => 'base는 \'밑받침\', rebase는 \'밑받침을 다시 놓다\'.';

  @override
  String get bdHelpRebaseInGit =>
      '내 커밋들을 떼어 내서, 새로 받아온 커밋 뒤에 차례로 다시 붙입니다. 내용은 같지만 새 커밋(C\', D\')으로 다시 만들어지고, 기록은 한 줄이 됩니다.';

  @override
  String get bdHelpRebaseWhy =>
      '병합 커밋 없이 기록이 깔끔합니다. 아직 Push하지 않은 내 커밋에만 쓰세요. 이미 올린 커밋을 rebase하면 다른 사람의 기록과 어긋나서 강제 Push가 필요해집니다.';

  @override
  String get bdTabTags => '태그';

  @override
  String get bdTabRelease => '릴리스';

  @override
  String get bdTabPr => 'PR';

  @override
  String bdBranchesMergeInto(String head) {
    return '$head(으)로 병합해 오기';
  }

  @override
  String bdMergeTitle(String source, String into) {
    return '$source → $into 병합';
  }

  @override
  String bdMergeNothing(String source, String into) {
    return '$source에는 $into에 없는 커밋이 없습니다';
  }

  @override
  String bdMergeIncoming(int count) {
    return '들어올 커밋 $count개';
  }

  @override
  String get bdMergeFastForward => 'Fast-forward';

  @override
  String get bdMergeFastForwardWhen => '새 커밋 없이 이름표만 앞으로 옮깁니다. 기록이 한 줄로 남습니다.';

  @override
  String get bdMergeFastForwardDisabled => '현재 브랜치에도 새 커밋이 있어서(갈라져서) 쓸 수 없습니다.';

  @override
  String get bdMergeMergeCommit => '병합 커밋';

  @override
  String get bdMergeMergeCommitWhen => '두 기록을 그대로 두고 병합 커밋으로 합칩니다. 가장 안전합니다.';

  @override
  String get bdMergeSquash => 'Squash';

  @override
  String get bdMergeSquashWhen => '브랜치의 커밋을 하나로 눌러 합칩니다. 기능 하나 = 커밋 하나.';

  @override
  String bdMergeSquashNote(String source) {
    return 'squash 뒤 $source를 계속 쓰면 같은 변경이 다시 충돌할 수 있습니다. 병합 후 브랜치를 지우는 것을 권합니다.';
  }

  @override
  String get bdMergeMessageLabel => '커밋 메시지';

  @override
  String get bdMergeConfirm => '병합';

  @override
  String bdDoneMerge(String source, String into) {
    return '$source을(를) $into(으)로 병합했습니다';
  }

  @override
  String get bdTagsTitle => '태그';

  @override
  String get bdTagsNew => '새 태그';

  @override
  String get bdTagsCreate => '만들기';

  @override
  String get bdTagsCreateAndPush => '만들고 push';

  @override
  String bdTagsPushAll(int count) {
    return '원격에 없는 태그 $count개 push';
  }

  @override
  String get bdTagsPushed => '원격에 있음';

  @override
  String get bdTagsLocalOnly => '내 컴퓨터에만 있음';

  @override
  String get bdTagsLightweight => '가벼운 태그';

  @override
  String get bdTagsAnnotated => '주석 태그';

  @override
  String get bdTagsPush => 'Push';

  @override
  String get bdTagsDelete => '삭제';

  @override
  String get bdTagsDeleteRemote => '원격에서 삭제';

  @override
  String get bdTagsDeleteRemoteTitle => '원격 태그를 삭제할까요?';

  @override
  String bdTagsDeleteRemoteMessage(String tag, String target) {
    return '$target에서 $tag 태그를 삭제합니다. 이미 받아 간 사람이 있을 수 있으니, 같은 이름을 다시 쓰기보다 다음 번호를 쓰세요.';
  }

  @override
  String get bdTagsEmptyTitle => '아직 태그가 없습니다';

  @override
  String get bdTagsEmptyMessage =>
      '태그는 특정 커밋에 붙이는 이름표입니다. 보통 v1.0.0처럼 릴리스 버전에 씁니다.';

  @override
  String bdTagsPushAfter(String remote) {
    return '만든 뒤 $remote에 push';
  }

  @override
  String get bdTagNameLabel => '태그 이름';

  @override
  String get bdTagNameExists => '같은 이름의 태그가 이미 있습니다';

  @override
  String get bdTagNameInvalid => '공백, .., ~ ^ : ? * [ \\ 는 쓸 수 없습니다';

  @override
  String get bdTagNameNotSemVer =>
      '버전 형식(v1.2.3)이 아닙니다. 만들 수는 있지만 릴리스에는 버전 형식을 권합니다.';

  @override
  String get bdTagNameMissingV => '릴리스 태그는 v를 붙이는 것이 관례입니다 (v1.2.3).';

  @override
  String get bdTagMessageLabel => '메시지';

  @override
  String get bdTagTargetLabel => '어느 커밋에 달까요';

  @override
  String bdTagTargetHead(String name) {
    return '현재 위치 ($name)';
  }

  @override
  String bdDoneCreateTag(String name) {
    return '$name 태그를 만들었습니다';
  }

  @override
  String bdDonePushTags(int count) {
    return '태그 $count개를 push했습니다';
  }

  @override
  String bdDoneDeleteTag(String name) {
    return '$name 태그를 삭제했습니다';
  }

  @override
  String bdDoneDeleteRemoteTag(String name) {
    return '원격에서 $name 태그를 삭제했습니다';
  }

  @override
  String get bdPrTitle => 'Pull Request';

  @override
  String get bdPrCreate => 'PR 만들기';

  @override
  String get bdPrPublishAndCreate => '게시하고 PR 만들기';

  @override
  String get bdPrTitleLabel => '제목';

  @override
  String get bdPrBodyLabel => '본문';

  @override
  String get bdPrBodyChanges => '변경 내용';

  @override
  String get bdPrDraft => '초안으로 만들기';

  @override
  String get bdPrNotGitHubTitle => 'GitHub 저장소가 아닙니다';

  @override
  String get bdPrNotGitHubMessage =>
      'Pull Request는 GitHub 저장소에서만 쓸 수 있습니다 — gh는 GitHub 전용 도구입니다.';

  @override
  String get bdPrGhRequiredTitle => 'gh가 필요합니다';

  @override
  String get bdPrDetached => '브랜치에 있지 않습니다';

  @override
  String get bdPrOnDefaultTitle => '기본 브랜치에 있습니다';

  @override
  String get bdPrOnDefaultMessage => 'PR은 작업 브랜치에서 만듭니다. 브랜치 탭에서 새 브랜치를 만드세요.';

  @override
  String bdPrNoneTitle(String head) {
    return '$head에는 아직 PR이 없습니다';
  }

  @override
  String bdPrNoneMessage(String base) {
    return '$base(으)로 합칠 PR을 만들면 GitHub에서 검토와 검사를 거쳐 병합합니다.';
  }

  @override
  String get bdPrOpenOnGitHub => 'GitHub에서 보기';

  @override
  String get bdPrStateOpen => '열림';

  @override
  String get bdPrStateDraft => '초안';

  @override
  String get bdPrStateMerged => '병합됨';

  @override
  String get bdPrStateClosed => '닫힘';

  @override
  String get bdPrNoChecks => '검사 없음';

  @override
  String bdPrChecksPassed(int n) {
    return '통과 $n';
  }

  @override
  String bdPrChecksFailed(int n) {
    return '실패 $n';
  }

  @override
  String bdPrChecksPending(int n) {
    return '진행 중 $n';
  }

  @override
  String get bdPrApproved => '승인됨';

  @override
  String get bdPrReviewRequired => '리뷰 필요';

  @override
  String get bdPrBlockedDraft =>
      '초안 PR은 병합할 수 없습니다. GitHub에서 \'검토 준비 완료\'로 바꾸세요.';

  @override
  String get bdPrBlockedConflict =>
      '기준 브랜치와 충돌이 있습니다. 기준 브랜치를 병합해 와서 충돌을 해결하세요.';

  @override
  String bdPrBlockedChecks(String names) {
    return '실패한 검사가 있습니다: $names';
  }

  @override
  String bdPrBlockedPending(int count) {
    return '검사 $count개가 아직 진행 중입니다.';
  }

  @override
  String get bdPrBlockedReview => '리뷰 승인이 필요할 수 있습니다. 병합이 거부되면 GitHub에서 확인하세요.';

  @override
  String get bdPrMethodMerge => '병합 커밋 (merge)';

  @override
  String get bdPrMethodSquash => 'Squash 후 병합';

  @override
  String get bdPrMethodRebase => 'Rebase 후 병합';

  @override
  String get bdPrDeleteBranch => '병합 후 브랜치 삭제';

  @override
  String get bdPrMerge => '병합하기';

  @override
  String get bdPrMerging => '병합하는 중…';

  @override
  String get bdDonePrCreated => 'PR을 만들었습니다';

  @override
  String bdDonePrMerged(int number) {
    return 'PR #$number을(를) 병합했습니다';
  }

  @override
  String get bdReleaseTitle => '릴리스';

  @override
  String bdReleaseLatest(String tag) {
    return '마지막 릴리스 $tag';
  }

  @override
  String get bdReleaseNoTags => '아직 릴리스가 없습니다';

  @override
  String get bdReleaseIntro => '버전 올리기 → PR → 병합 → 태그 → CI 확인을 차례로 안내합니다.';

  @override
  String get bdReleaseNeedsGitHub =>
      '릴리스 마법사는 GitHub 저장소에서 쓸 수 있습니다. 태그는 태그 탭에서 만들 수 있습니다.';

  @override
  String get bdReleaseStart => '새 릴리스';

  @override
  String get bdReleaseNew => '새 릴리스';

  @override
  String bdReleaseNewVersion(String tag) {
    return '새 릴리스 $tag';
  }

  @override
  String get bdReleaseCancel => '그만두기';

  @override
  String get bdReleaseCancelTitle => '릴리스를 그만둘까요?';

  @override
  String bdReleaseCancelMessage(String branch) {
    return '지금까지 만든 $branch 브랜치와 PR은 그대로 남습니다. 필요 없으면 직접 지우세요.';
  }

  @override
  String get bdReleaseCancelAfterTag =>
      '태그는 이미 push되었습니다. 마법사만 닫고, CI와 릴리스는 GitHub에서 확인하세요.';

  @override
  String bdReleaseDone(String tag) {
    return '$tag 릴리스를 마쳤습니다';
  }

  @override
  String get bdReleasePrerelease => '프리릴리스';

  @override
  String get bdReleasePushAndPr => 'push하고 PR 만들기';

  @override
  String get bdStepCheck => '점검';

  @override
  String get bdStepVersion => '버전';

  @override
  String get bdStepPr => 'PR';

  @override
  String get bdStepMerge => '병합';

  @override
  String get bdStepTag => '태그';

  @override
  String get bdStepNotes => '릴리스 노트';

  @override
  String get bdStepNotesCi => '노트 (CI 릴리스 후)';

  @override
  String get bdStepNotesCiSummary => 'CI가 릴리스를 만듭니다';

  @override
  String get bdStepCi => 'CI 확인';

  @override
  String get bdStepNext => '다음';

  @override
  String get bdStepCheckDone => '모두 통과';

  @override
  String bdStepMergeDone(int number) {
    return 'PR #$number 병합됨';
  }

  @override
  String get bdCheckCleanTree => '커밋하지 않은 변경이 없다';

  @override
  String get bdCheckShowChanges => '변경 보기';

  @override
  String bdCheckOnDefault(String branch) {
    return '기본 브랜치($branch)에 있다';
  }

  @override
  String get bdCheckSynced => '받을 커밋도 보낼 커밋도 없다';

  @override
  String get bdCheckGitHub => 'GitHub 원격과 gh 로그인';

  @override
  String get bdCheckGitBash => 'Git for Windows의 bash (버전 올림 스크립트용)';

  @override
  String bdCheckChangesSince(int count, String tag) {
    return '$tag 이후 커밋 $count개';
  }

  @override
  String get bdCheckFirstRelease => '첫 릴리스입니다';

  @override
  String bdCheckWorkflowCi(String file) {
    return '$file이(가) 태그 push로 릴리스를 만듭니다. 앱은 태그까지 달고 CI를 지켜봅니다.';
  }

  @override
  String get bdManualBuildTitle => '태그 전 수동 빌드 (권장)';

  @override
  String get bdManualBuildWhy =>
      '지난 릴리스 이후 빌드에 영향을 주는 파일이 바뀌었습니다. 태그 전에 모든 플랫폼이 빌드되는지 확인하세요. 수동 실행은 릴리스를 만들지 않습니다.';

  @override
  String get bdManualBuildStart => '빌드만 확인';

  @override
  String bdManualBuildShort(String state) {
    return '수동 빌드 $state';
  }

  @override
  String get bdDoneManualBuildStarted => '수동 빌드를 시작했습니다';

  @override
  String bdVersionCurrent(String version, String source) {
    return '현재 $version ($source)';
  }

  @override
  String get bdVersionFromTag => '마지막 태그';

  @override
  String get bdVersionRecommended => '추천';

  @override
  String bdVersionReason(int feats, int fixes, int breaking) {
    return '새 기능 $feats · 버그 수정 $fixes · 호환 깨짐 $breaking';
  }

  @override
  String get bdVersionCustom => '직접 입력';

  @override
  String get bdVersionFiles => '바뀌는 파일';

  @override
  String get bdVersionNoFiles => '버전 파일이 없어서 태그만 만듭니다.';

  @override
  String get bdVersionCommit => '릴리스 브랜치 만들고 커밋';

  @override
  String get bdBumpFinal => '정식';

  @override
  String bdDoneReleaseCommit(String tag) {
    return '$tag 버전 올림을 커밋했습니다';
  }

  @override
  String bdMergeWaiting(int number) {
    return 'PR #$number 병합을 기다리는 중 — GitHub에서 병합해도 알아챕니다';
  }

  @override
  String bdTagCheckPrMerged(int number) {
    return 'PR #$number이(가) 병합됐다';
  }

  @override
  String bdTagCheckSynced(String branch) {
    return '$branch에 있고 받을 커밋도 보낼 커밋도 없다';
  }

  @override
  String bdTagCheckVersion(String tag) {
    return '버전 파일이 $tag와 같다';
  }

  @override
  String bdTagCheckVersionWrong(String version) {
    return '지금 버전은 $version입니다. 버전 올림 PR이 아직 병합되지 않았을 수 있습니다.';
  }

  @override
  String bdTagCheckFree(String tag) {
    return '$tag 태그가 아직 없다';
  }

  @override
  String bdTagConfirmTitle(String tag) {
    return '$tag 태그를 push할까요?';
  }

  @override
  String bdTagConfirmMessage(String tag, String branch) {
    return '$branch의 병합 커밋에 $tag를 답니다. push하면 릴리스가 공개되고, 태그는 옮기거나 지우지 않는 것이 규칙입니다.';
  }

  @override
  String get bdTagConfirmPush => '태그 달고 push';

  @override
  String bdDoneTagPushed(String tag) {
    return '$tag 태그를 push했습니다';
  }

  @override
  String get bdNotesLabel => '릴리스 노트 (마크다운)';

  @override
  String get bdNotesFeatures => '새 기능';

  @override
  String get bdNotesFixes => '버그 수정';

  @override
  String get bdNotesOther => '기타';

  @override
  String get bdNotesCreateRelease => 'GitHub 릴리스 만들기';

  @override
  String get bdNotesEdit => '노트 고치기';

  @override
  String get bdDoneReleaseCreated => 'GitHub 릴리스를 만들었습니다';

  @override
  String get bdDoneNotesSaved => '릴리스 노트를 저장했습니다';

  @override
  String bdCiWaitingForRun(String tag) {
    return '$tag(으)로 시작된 워크플로를 찾는 중';
  }

  @override
  String get bdCiOpenInBrowser => '브라우저에서 보기';

  @override
  String get bdCiRerunFailed => '실패한 잡 다시 실행';

  @override
  String get bdDoneRerun => '실패한 잡을 다시 실행했습니다';

  @override
  String get bdRunQueued => '대기 중';

  @override
  String get bdRunRunning => '진행 중';

  @override
  String get bdRunSuccess => '성공';

  @override
  String get bdRunFailure => '실패';

  @override
  String get bdRunCancelled => '취소됨';

  @override
  String get bdRunSkipped => '건너뜀';

  @override
  String get bdHelpCaptionAfterSquash => 'squash 병합 후 — main에 새 커밋 S 하나';

  @override
  String get bdHelpCaptionTag =>
      'v1.0.0과 v1.1.0은 옮겨지지 않는 이름표, main은 앞으로 나아가는 이름표';

  @override
  String get bdHelpLinkGitHubMergeMethods => 'GitHub — 병합 방법 정보';

  @override
  String get bdHelpLinkTagging => 'Pro Git — 태그';

  @override
  String get bdHelpSquashTitle => 'Squash (눌러 합치기)';

  @override
  String get bdHelpSquashWord => '눌러서 납작하게 만들다, 찌그러뜨리다.';

  @override
  String get bdHelpSquashInGit =>
      '브랜치의 여러 커밋을 눌러 커밋 하나로 합친 뒤 대상 브랜치에 올립니다. 변경 내용은 그대로이고 커밋 개수만 하나가 됩니다.';

  @override
  String get bdHelpSquashWhy =>
      '\'오타 수정\', \'다시 시도\' 같은 작업 중 커밋을 기본 브랜치 기록에 남기지 않고, 기능 하나 = 커밋 하나로 정리합니다. PR을 병합할 때 많이 씁니다. 원래 커밋들은 기본 브랜치에 남지 않으니, 병합한 브랜치를 계속 쓰지 말고 지우세요.';

  @override
  String get bdHelpTagTitle => '태그 (주석 태그와 가벼운 태그)';

  @override
  String get bdHelpTagWord => 'tag는 \'꼬리표, 이름표\'.';

  @override
  String get bdHelpTagInGit =>
      '특정 커밋에 붙이는 이름표입니다. 브랜치 이름표는 새 커밋을 따라 앞으로 가지만, 태그는 한 번 붙이면 그 커밋에 머뭅니다. 주석 태그는 만든 사람·날짜·메시지를 함께 저장하고, 가벼운 태그는 이름만 저장합니다.';

  @override
  String get bdHelpTagWhy =>
      '릴리스 버전(v1.2.0)에는 주석 태그를 씁니다 — 릴리스 기록이 남고, GitHub 릴리스와 CI가 태그를 기준으로 돕니다. 이미 push한 태그는 옮기거나 지우지 말고, 잘못됐으면 다음 번호로 새로 다세요.';

  @override
  String get bdHeaderMergedAndGone => '병합됨 · 원격 삭제됨';

  @override
  String get bdHeaderMergedAndGoneTooltip =>
      '이 브랜치는 이미 기본 브랜치에 병합되었고 원격에서 삭제되었습니다. 다시 게시하면 지운 브랜치가 되살아납니다.';

  @override
  String bdBannerMergedAndGone(String branch) {
    return '이 브랜치는 병합되어 원격에서 삭제되었습니다. $branch(으)로 돌아가세요';
  }

  @override
  String bdBannerSwitchTo(String branch) {
    return '$branch(으)로 전환';
  }

  @override
  String bdBannerCreatePr(String branch) {
    return '$branch을(를) 올렸지만 아직 PR이 없습니다';
  }

  @override
  String get bdPrBaseLabel => '기준 브랜치';

  @override
  String bdPrBaseNotDefault(String base) {
    return '기본 브랜치($base)가 아닌 곳으로 합칩니다. 다른 기능 브랜치 위에 쌓는 PR일 때 씁니다.';
  }

  @override
  String get bdTabCi => 'CI';

  @override
  String get bdCiTitle => 'CI 실행';

  @override
  String get bdCiNotGitHubMessage =>
      'Actions는 GitHub 저장소에서만 쓸 수 있습니다 — gh는 GitHub 전용 도구입니다.';

  @override
  String bdCiEmptyTitle(String branch) {
    return '$branch에는 아직 실행이 없습니다';
  }

  @override
  String get bdCiEmptyMessage => 'push나 PR, 태그로 워크플로가 돌면 여기에 나옵니다.';

  @override
  String get bdCiRerun => '다시 실행';

  @override
  String get bdCiCancel => '취소';

  @override
  String get bdCiDispatch => '수동 실행';

  @override
  String get bdCiDispatchNeedsPush =>
      '수동 실행은 원격에 있는 브랜치에서만 할 수 있습니다. 먼저 게시하세요.';

  @override
  String bdCiDispatchTitle(String file) {
    return '$file 수동 실행';
  }

  @override
  String bdCiDispatchMessage(String branch) {
    return '$branch 브랜치로 워크플로를 실행합니다. 입력이 필요한 워크플로는 브라우저에서 실행하세요.';
  }

  @override
  String get bdCiDispatchConfirm => '실행';

  @override
  String bdDoneDispatched(String file) {
    return '$file을(를) 실행했습니다';
  }

  @override
  String get bdDoneRunCancelled => '실행을 취소했습니다';

  @override
  String bdNotifyRunTitle(String name, String state) {
    return '$name $state';
  }

  @override
  String bdNotifyReleaseRun(String tag, String state) {
    return '$tag 릴리스 CI $state';
  }

  @override
  String bdNotifyManualBuild(String state) {
    return '태그 전 수동 빌드 $state';
  }

  @override
  String get bdPrFilterMine => '내 PR';

  @override
  String get bdPrFilterReview => '리뷰 요청';

  @override
  String get bdPrFilterOpen => '전체';

  @override
  String get bdPrListEmpty => '열린 PR이 없습니다';

  @override
  String get bdPrCurrentBranch => '현재 브랜치';

  @override
  String get bdPrCheckout => '이 PR 브랜치로 체크아웃';

  @override
  String get bdPrCheckoutWhy =>
      'PR 브랜치를 내 컴퓨터로 가져와 전환합니다. 직접 실행해 보거나 고칠 때 씁니다.';

  @override
  String bdDonePrCheckout(int number, String branch) {
    return 'PR #$number의 $branch(으)로 전환했습니다';
  }

  @override
  String get bdReleasesTitle => '릴리스';

  @override
  String get bdReleasesEmpty => 'GitHub 릴리스가 없습니다';

  @override
  String get bdReleasesLoadFailed => '릴리스 목록을 불러오지 못했습니다';

  @override
  String get bdReleaseLatestPill => '최신';

  @override
  String get bdReleaseDraft => '초안';

  @override
  String get bdReleaseMakeFinal => '정식 릴리스로 바꾸기';

  @override
  String get bdReleaseMakePrerelease => '프리릴리스로 바꾸기';

  @override
  String get bdReleasePublishDraft => '초안 게시';

  @override
  String get bdReleaseDelete => '릴리스 삭제';

  @override
  String bdReleaseDeleteTitle(String tag) {
    return '$tag 릴리스를 삭제할까요?';
  }

  @override
  String get bdReleaseDeleteMessage =>
      'GitHub 릴리스와 올라간 파일이 사라집니다. 이미 받아 간 사람이 있을 수 있습니다.';

  @override
  String bdReleaseDeleteTagToo(String tag) {
    return 'GitHub의 $tag 태그도 삭제 (로컬 태그는 남음)';
  }

  @override
  String bdDoneReleaseDeleted(String tag) {
    return '$tag 릴리스를 삭제했습니다';
  }

  @override
  String bdDoneReleaseMadeFinal(String tag) {
    return '$tag을(를) 정식 릴리스로 바꿨습니다';
  }

  @override
  String bdDoneReleaseMadePrerelease(String tag) {
    return '$tag을(를) 프리릴리스로 바꿨습니다';
  }

  @override
  String bdDoneReleasePublished(String tag) {
    return '$tag 초안을 게시했습니다';
  }

  @override
  String get bdNotesEditTab => '편집';

  @override
  String get bdNotesPreviewTab => '미리 보기';

  @override
  String get bdNotesEmpty => '내용이 없습니다';

  @override
  String bdTagVersionMismatch(String file, String version, String tag) {
    return '$file의 버전은 $version인데 태그는 $tag입니다.';
  }

  @override
  String get bdTagVersionMismatchWhy =>
      '릴리스 태그는 버전을 먼저 올린 커밋에 달아야 합니다 — 릴리스 마법사가 버전 올림 PR부터 태그까지 차례로 합니다.';

  @override
  String get bdTagVersionMismatchCi =>
      '이 저장소는 태그를 push하면 CI가 릴리스를 만드는데, 버전이 다르면 CI가 멈춥니다.';

  @override
  String get bdTagVersionMismatchBlocked =>
      '그래서 push는 막았습니다. 로컬에만 만들려면 push를 끄세요.';

  @override
  String get bdTagOpenReleaseWizard => '릴리스 마법사 열기';

  @override
  String get bdTabHistory => '기록';

  @override
  String get bdMenuAutoFetch => '자동 fetch (5분마다·돌아올 때)';

  @override
  String get bdChangesAmendToggle => '직전 커밋 고치기';

  @override
  String get bdChangesAmend => '직전 커밋 고치기';

  @override
  String get bdChangesAmendPushedWarning =>
      '이미 원격에 올린 커밋입니다. 고치면 기록이 갈라져 강제 push(force-with-lease)가 필요합니다.';

  @override
  String get bdDoneAmend => '직전 커밋을 고쳤습니다';

  @override
  String get bdChangesDiscard => '변경 취소';

  @override
  String bdChangesDiscardMessage(String path) {
    return '$path의 커밋하지 않은 변경을 버리고 마지막으로 스테이징(또는 커밋)한 상태로 되돌립니다. 되돌릴 수 없습니다.';
  }

  @override
  String get bdChangesDeleteUntracked => '파일 삭제';

  @override
  String bdChangesDeleteUntrackedMessage(String path) {
    return 'git이 추적하지 않는 $path을(를) 지웁니다. 휴지통으로 가지 않습니다.';
  }

  @override
  String get bdConflictUseMine => '내 것 사용';

  @override
  String get bdConflictUseIncoming => '들어오는 것 사용';

  @override
  String get bdConflictByBlock => '구간별로 해결';

  @override
  String bdConflictSheetTitle(String name) {
    return '$name 충돌 해결';
  }

  @override
  String bdConflictBlockTitle(int index, int total) {
    return '충돌 $index/$total';
  }

  @override
  String get bdConflictSideMine => '내 것';

  @override
  String get bdConflictSideIncoming => '들어오는 것';

  @override
  String get bdConflictKeepBoth => '둘 다 유지 (위, 아래 순서)';

  @override
  String get bdConflictEmptySide => '(비어 있음)';

  @override
  String bdConflictPickHint(int left) {
    return '구간마다 어느 쪽을 쓸지 골라 주세요. $left개 남았습니다.';
  }

  @override
  String get bdConflictApply => '적용하고 해결됨 표시';

  @override
  String get bdConflictApplyNote =>
      '고른 대로 파일을 다시 쓰고 git add 합니다. 직접 고쳐 쓰려면 편집기로 여세요.';

  @override
  String get bdConflictBroken =>
      '충돌 표시가 온전하지 않아 앱에서 읽을 수 없습니다. 편집기에서 직접 고쳐 주세요.';

  @override
  String get bdConflictNone =>
      '이 파일에는 충돌 표시가 없습니다. 이미 고쳤다면 \'해결됨 표시\'만 누르면 됩니다.';

  @override
  String get bdConflictUnreadable =>
      '파일을 읽을 수 없습니다 (이진 파일이거나 삭제된 파일일 수 있습니다). \'내 것 사용\' 또는 \'들어오는 것 사용\'으로 해결하세요.';

  @override
  String bdDoneConflictResolved(String name) {
    return '$name: 충돌 해결됨';
  }

  @override
  String get bdChangesOperationTitle => '아직 작업이 끝나지 않았습니다';

  @override
  String get bdChangesOperationMessage =>
      '충돌은 모두 해결됐습니다. 위의 \'계속\'으로 마무리하거나 \'중단\'으로 시작하기 전 상태로 되돌리세요.';

  @override
  String get bdConflictReopen => '다시 충돌 상태로';

  @override
  String bdConflictReopenMessage(String path) {
    return '$path을(를) 충돌이 난 직후의 모습으로 되돌립니다. 지금까지 해결한 내용은 사라지고, 충돌 표시가 다시 들어갑니다.';
  }

  @override
  String get bdConflictReopenConfirm => '다시 충돌';

  @override
  String get bdConflictMarkersLeftTitle => '충돌 표시가 남아 있습니다';

  @override
  String bdConflictMarkersLeftMessage(String path, int count) {
    return '$path에 아직 `<<<<<<<` 표시가 $count군데 남아 있습니다. 이대로 해결됨으로 표시하면 표시가 그대로 커밋됩니다. 먼저 \'구간별로 해결\'이나 편집기로 정리하세요.';
  }

  @override
  String get bdConflictMarkersLeftConfirm => '그래도 해결됨 표시';

  @override
  String bdDoneFileAction(String name) {
    return '$name: 완료';
  }

  @override
  String get bdStashTitle => '임시 저장 (stash)';

  @override
  String get bdStashSave => '임시 저장';

  @override
  String get bdStashSaveFile => '이 파일만 임시 저장';

  @override
  String get bdStashFileToStage => '스테이징으로 꺼내기';

  @override
  String bdStashFileOverwriteMessage(String path) {
    return '$path에 이미 변경이 있습니다. 임시 저장한 내용으로 덮어씁니다.';
  }

  @override
  String get bdStashEmpty => '파일 목록을 불러오지 못했습니다.';

  @override
  String bdStashWhy(int count) {
    return '변경 $count개를 커밋하지 않고 따로 치워 둡니다. 추적하지 않는 파일도 함께 저장합니다. 나중에 \'다시 적용\'으로 되살립니다.';
  }

  @override
  String get bdStashMessageLabel => '메모 (선택)';

  @override
  String get bdStashPop => '적용하고 지우기 (pop)';

  @override
  String get bdStashApply => '적용만 하기 (apply)';

  @override
  String get bdStashDrop => '삭제';

  @override
  String get bdStashDropTitle => '임시 저장을 삭제할까요?';

  @override
  String bdStashDropMessage(String text) {
    return '\'$text\'에 저장한 변경이 사라집니다.';
  }

  @override
  String get bdStashAndRetry => '임시 저장하고 다시';

  @override
  String get bdStashAutoMessage => 'Branch Dock: 자동 임시 저장';

  @override
  String get bdDoneStashSaved => '임시 저장했습니다';

  @override
  String get bdDoneStashApplied => '임시 저장을 적용했습니다';

  @override
  String get bdDoneStashDropped => '임시 저장을 삭제했습니다';

  @override
  String get bdDoneStashAndRetry =>
      '변경을 임시 저장하고 다시 실행했습니다. 변경 탭의 임시 저장에서 되살릴 수 있습니다.';

  @override
  String get bdPushOptionsTooltip => 'Push 옵션';

  @override
  String get bdPushOptionsTitle => 'Push 옵션';

  @override
  String get bdPushFollowTags => '태그도 함께 push (--follow-tags)';

  @override
  String get bdPushFollowTagsWhy => '올리는 커밋에 달린 주석 태그를 함께 올립니다. 이 저장소에만 적용됩니다.';

  @override
  String get bdPushForceTitle => '강제 push (force-with-lease)';

  @override
  String get bdPushForceWhy =>
      'amend나 rebase로 이미 올린 커밋을 고쳤을 때만 씁니다. 내가 모르는 원격 커밋이 있으면 git이 거부해서 다른 사람의 작업을 덮어쓰지 않습니다.';

  @override
  String bdPushForceBlockedDefault(String branch) {
    return '기본 브랜치($branch)에서는 강제 push를 막았습니다 — 다른 사람의 기록을 덮어쓸 수 있습니다.';
  }

  @override
  String get bdPushForce => '강제 push';

  @override
  String bdPushForceConfirmTitle(String branch) {
    return '$branch을(를) 강제 push할까요?';
  }

  @override
  String bdPushForceConfirmMessage(String branch, String upstream) {
    return '$upstream의 기록을 내 $branch로 바꿉니다. 내가 fetch한 뒤 누가 push했다면 git이 거부합니다.';
  }

  @override
  String get bdOperationSkip => '건너뛰기';

  @override
  String get bdOperationSkipTooltip => '충돌 난 이 커밋을 빼고 rebase를 계속합니다';

  @override
  String get bdDoneSkip => '커밋을 건너뛰었습니다';

  @override
  String get bdBranchesSetUpstream => '추적 브랜치 설정';

  @override
  String bdBranchesSetUpstreamWhy(String branch) {
    return '$branch이(가) Push·Pull할 원격 브랜치를 정합니다.';
  }

  @override
  String get bdBranchesUpstreamLabel => '원격 브랜치';

  @override
  String bdDoneSetUpstream(String branch, String upstream) {
    return '$branch의 추적 브랜치를 $upstream(으)로 정했습니다';
  }

  @override
  String get bdBranchesCleanup => '병합된 브랜치 정리';

  @override
  String bdCleanupWhy(String base) {
    return '$base에 이미 병합됐거나 원격에서 지워진 로컬 브랜치입니다. 원격 브랜치는 건드리지 않습니다.';
  }

  @override
  String get bdCleanupMerged => '병합됨';

  @override
  String get bdCleanupGoneNotMerged => '원격에서 삭제됨 · 병합 안 됨 — 지우면 커밋을 찾기 어려워집니다';

  @override
  String bdCleanupConfirm(int count) {
    return '$count개 삭제';
  }

  @override
  String bdCleanupNothing(String base) {
    return '정리할 브랜치가 없습니다 ($base에 병합된 브랜치 없음)';
  }

  @override
  String bdDoneCleanup(int count) {
    return '브랜치 $count개를 정리했습니다';
  }

  @override
  String get bdTagsCommitsSince => '이전 태그 이후 커밋';

  @override
  String bdTagsCommitsBetween(String from, String to) {
    return '$from → $to';
  }

  @override
  String bdTagsCommitsUpTo(String tag) {
    return '$tag까지';
  }

  @override
  String bdTagsCommitsCount(int count) {
    return '커밋 $count개';
  }

  @override
  String get bdTagsCheckout => '이 태그로 이동';

  @override
  String bdTagsCheckoutTitle(String tag) {
    return '$tag(으)로 이동할까요?';
  }

  @override
  String get bdTagsCheckoutMessage =>
      '태그 위치의 파일을 그대로 볼 수 있습니다. 이때는 어느 브랜치에도 있지 않은 \'분리된 HEAD\' 상태라, 여기서 커밋하려면 먼저 브랜치를 만드세요.';

  @override
  String bdDoneCheckoutTag(String tag) {
    return '$tag(으)로 이동했습니다';
  }

  @override
  String get bdBannerDetached => '어느 브랜치에도 있지 않습니다. 여기서 커밋하려면 브랜치를 만드세요';

  @override
  String get bdHistoryTitle => '기록';

  @override
  String bdHistoryUnpushed(int count) {
    return '↑ 올리지 않은 커밋 $count';
  }

  @override
  String get bdHistoryNotPushed => '아직 올리지 않음';

  @override
  String get bdHistoryCopyHash => '해시 복사';

  @override
  String get bdHistoryBranchHere => '여기서 브랜치 만들기';

  @override
  String get bdHistoryTagHere => '여기에 태그 달기';

  @override
  String get bdHelpLinkStashing => 'Pro Git — Stashing과 Cleaning';

  @override
  String get bdHelpCaptionStash =>
      '커밋하지 않은 변경 W를 stash 목록 맨 위에 치워 둠 — main은 그대로';

  @override
  String get bdHelpStashTitle => 'Stash (임시 저장)';

  @override
  String get bdHelpStashWord => 'stash는 \'넣어 두다, 숨겨 두다\'. 잠깐 서랍에 치워 두는 것.';

  @override
  String get bdHelpStashInGit =>
      '커밋하지 않은 변경을 브랜치 기록에 남기지 않고 따로 저장한 뒤, 작업 트리를 깨끗하게 되돌립니다. 저장한 변경은 목록에 쌓이고(가장 최근 것이 맨 위), 나중에 어느 브랜치에서든 다시 적용할 수 있습니다.';

  @override
  String get bdHelpStashWhy =>
      '하던 일을 커밋하기엔 이른데 브랜치를 바꾸거나 Pull해야 할 때 씁니다. \'pop\'은 적용하고 목록에서 지우고, \'apply\'는 목록에 남겨 둡니다. 오래 두면 무엇이었는지 잊기 쉬우니 메모를 남기세요.';

  @override
  String get bdHelpCaptionDetached => 'HEAD가 브랜치가 아니라 v1.0.0 커밋을 직접 가리킴';

  @override
  String get bdHelpDetachedTitle => '분리된 HEAD (detached HEAD)';

  @override
  String get bdHelpDetachedWord =>
      'detached는 \'떨어진, 분리된\'. HEAD는 \'지금 보고 있는 곳\'.';

  @override
  String get bdHelpDetachedInGit =>
      '보통 HEAD는 브랜치 이름표를 가리키고, 커밋하면 그 이름표가 앞으로 갑니다. 태그나 커밋으로 직접 이동하면 HEAD가 브랜치에서 떨어져 커밋을 직접 가리킵니다.';

  @override
  String get bdHelpDetachedWhy =>
      '옛 버전을 실행해 보거나 비교할 때 안전하게 쓸 수 있습니다. 여기서 커밋하면 어느 브랜치에도 속하지 않아 다른 곳으로 옮기면 찾기 어려워지니, 커밋하려면 먼저 \'여기서 브랜치 만들기\'를 하세요.';

  @override
  String get bdHelpForceTitle => '강제 push (force-with-lease)';

  @override
  String get bdHelpForceWord =>
      'force는 \'억지로\', lease는 \'임대 계약\' — 내가 본 상태 그대로일 때만 바꾼다는 조건.';

  @override
  String get bdHelpForceInGit =>
      'amend나 rebase로 이미 올린 커밋을 고치면 원격 기록과 갈라져 보통 push가 거부됩니다. 강제 push는 원격 브랜치를 내 기록으로 바꿉니다. --force-with-lease는 원격이 내가 마지막으로 fetch한 상태 그대로일 때만 바꾸고, 그 사이 누가 push했으면 거부합니다.';

  @override
  String get bdHelpForceWhy =>
      '혼자 쓰는 작업 브랜치에서 기록을 정리했을 때만 씁니다. 여러 사람이 쓰는 브랜치, 특히 main에서는 쓰지 않습니다. 이 앱은 --force(무조건)는 제공하지 않고, 기본 브랜치에서는 막습니다.';

  @override
  String get bdMenuBrowse => '브라우저에서 저장소 열기';

  @override
  String get bdMenuSnapRight => '화면 오른쪽에 붙이기';

  @override
  String get bdMenuSnapLeft => '화면 왼쪽에 붙이기';

  @override
  String get bdStartInitRepository => '이 폴더를 git 저장소로 만들기';

  @override
  String get bdCloneTitle => 'GitHub에서 복제';

  @override
  String get bdCloneSearch => '내 저장소 찾기';

  @override
  String get bdCloneEmpty => '저장소가 없습니다';

  @override
  String get bdCloneNoFolder => '아직 고르지 않았습니다';

  @override
  String get bdCloneChooseFolder => '폴더 고르기';

  @override
  String bdCloneExists(String path) {
    return '같은 이름의 폴더가 이미 있습니다. 다른 상위 폴더를 고르세요: $path';
  }

  @override
  String get bdCloneParentLabel => '상위 폴더 (이 안에 새 폴더가 생깁니다)';

  @override
  String get bdCloneParentHint =>
      '저장소 이름으로 새 폴더를 만들어 복제합니다. 폴더를 미리 만들 필요는 없습니다.';

  @override
  String bdCloneTarget(String path) {
    return '새로 만들 폴더: $path';
  }

  @override
  String get bdClonePickConfirm => '이 폴더 안에 복제';

  @override
  String get bdCloneListFailed => '저장소 목록을 불러오지 못했습니다';

  @override
  String get bdCloneReload => '다시 불러오기';

  @override
  String get bdCloneFailed => '복제하지 못했습니다';

  @override
  String get bdCloneConfirm => '복제하고 열기';

  @override
  String get bdCloneRunning => '복제하는 중…';

  @override
  String get bdLoginTitle => 'GitHub 로그인';

  @override
  String get bdLoginSsh => 'SSH';

  @override
  String get bdLoginHttps => 'HTTPS';

  @override
  String get bdLoginSshRecommended => 'SSH 권장';

  @override
  String get bdLoginSshWhy =>
      'SSH 주소의 원격이나 SSH로 접속한 환경에서는 HTTPS로 로그인하면 push 때 인증이 따로 놀 수 있습니다.';

  @override
  String get bdLoginStepKey => 'SSH 키 확인';

  @override
  String get bdLoginStepKeyFound => '이 키를 GitHub에 올립니다';

  @override
  String get bdLoginStepKeyMissing =>
      '키가 없습니다. 터미널에서 아래 명령으로 만드세요 (암호 문구 권장). 앱은 키와 암호 문구를 받지 않습니다.';

  @override
  String get bdLoginStepLogin => '로그인';

  @override
  String get bdLoginStepLoginWhy => '브라우저에서 GitHub에 로그인하고 일회용 코드를 넣습니다.';

  @override
  String get bdLoginLoggedIn => '로그인되어 있습니다';

  @override
  String get bdLoginStart => '브라우저로 로그인';

  @override
  String get bdLoginDeviceHowTo =>
      '브라우저가 열리지 않거나 원격 서버라면, 다른 기기의 브라우저에서 아래 주소를 열고 이 코드를 넣으세요.';

  @override
  String get bdLoginStepUpload => '공개 키 올리기';

  @override
  String get bdLoginStepUploadWhy =>
      '골라 둔 공개 키를 내 GitHub 계정에 등록합니다. 이미 등록돼 있으면 건너뜁니다.';

  @override
  String get bdLoginUploadKey => '공개 키 올리기';

  @override
  String get bdLoginNeedsKeyScope =>
      '키를 올릴 권한이 없습니다. 터미널에서 아래 명령으로 권한을 더한 뒤 다시 시도하세요.';

  @override
  String get bdLoginStepTest => '연결 확인';

  @override
  String get bdLoginStepTestWhy =>
      'GitHub에 SSH로 접속해 봅니다. 처음이면 github.com 호스트 키를 known_hosts에 더합니다.';

  @override
  String get bdLoginSshFailed =>
      '연결하지 못했습니다. 키가 등록됐는지, ssh-agent에 키가 올라가 있는지 확인하세요.';

  @override
  String get bdLoginTest => '연결 확인';

  @override
  String get bdLoginChecking => '확인하는 중…';

  @override
  String get bdLoginStepProtocol => 'git 프로토콜을 SSH로';

  @override
  String get bdLoginStepProtocolWhy =>
      'gh가 앞으로 만드는 원격 주소를 SSH로 씁니다. 이미 있는 HTTPS 원격은 원격 탭의 URL 바꾸기에서 SSH로 바꿀 수 있습니다.';

  @override
  String get bdLoginUseSshProtocol => 'SSH로 설정';

  @override
  String get bdLoginAgentTip =>
      '암호 문구를 매번 묻지 않게 하려면 macOS는 ssh-add --apple-use-keychain, 그 밖에는 ssh-agent를 쓰세요.';

  @override
  String get bdDoneProtocolSsh => 'gh의 git 프로토콜을 SSH로 바꿨습니다';

  @override
  String bdForkTitle(String parent) {
    return '$parent의 fork입니다';
  }

  @override
  String get bdForkAddWhy => '원본 저장소를 upstream 원격으로 추가하면 원본의 새 커밋을 가져올 수 있습니다.';

  @override
  String get bdForkSyncWhy => '원본(upstream)의 새 커밋을 가져와 현재 브랜치로 병합합니다.';

  @override
  String get bdForkAddUpstream => 'upstream 추가';

  @override
  String get bdForkSync => 'upstream에서 가져오기';

  @override
  String get bdRemotesGhDefault => 'gh가 쓰는 저장소 (PR·릴리스·CI)';

  @override
  String get bdRemotesGhDefaultNone => '정해지지 않음';

  @override
  String bdDoneGhDefault(String repo) {
    return 'gh가 $repo을(를) 쓰도록 정했습니다';
  }

  @override
  String get bdReleaseNeedsRemote => '원격이 없어 릴리스할 수 없습니다. 원격 탭에서 먼저 올리세요.';

  @override
  String bdReleaseNeedsFiles(String files) {
    return '릴리스 워크플로가 쓰는 파일이 없어 릴리스할 수 없습니다: $files. 태그를 달아도 CI가 패키지를 만들지 못합니다.';
  }

  @override
  String get bdReleaseDirectOnlyNotGitHub =>
      'GitHub 저장소가 아니라서 바로 커밋 방식(점검 → 버전 → 태그)으로 진행합니다. PR·릴리스 노트·CI는 호스팅 웹에서 하세요.';

  @override
  String get bdReleaseDirectOnly => 'gh를 쓸 수 없어 바로 커밋 방식만 됩니다.';

  @override
  String get bdReleaseDirectMode => '바로 커밋 방식';

  @override
  String bdReleaseDirectModeWhy(String branch) {
    return 'PR 없이 $branch에 버전 올림을 커밋하고 커밋과 태그를 함께 push합니다. 혼자 쓰는 저장소에서만 쓰세요 — 보호된 브랜치면 push가 거부됩니다.';
  }

  @override
  String bdTagCheckSyncedDirect(String branch) {
    return '$branch에 있고 원격에 내게 없는 커밋이 없다';
  }

  @override
  String get bdVersionUsesScript =>
      '저장소의 scripts/bump-version.sh로 버전을 올립니다 (lock 파일 포함, 규약과 같은 결과).';

  @override
  String bdVersionLockFiles(String files) {
    return '함께 맞출 lock 파일: $files';
  }

  @override
  String get bdVersionFileChoose => '버전 파일 바꾸기';

  @override
  String bdVersionFileCustom(String path) {
    return '버전 파일: $path (직접 지정)';
  }

  @override
  String get bdVersionFileTitle => '버전 파일 지정';

  @override
  String get bdVersionFileWhy =>
      '자동으로 찾지 못하거나 다른 파일을 쓸 때 정합니다. 정규식의 첫 번째 괄호가 버전입니다. 이 저장소에만 적용됩니다.';

  @override
  String get bdVersionFilePath => '파일 (저장소 기준 경로)';

  @override
  String get bdVersionFilePattern => '버전 줄 정규식';

  @override
  String bdVersionFileFound(String version) {
    return '찾았습니다: $version';
  }

  @override
  String get bdVersionFileNotFound => '파일이 없거나 패턴에 맞는 버전이 없습니다';

  @override
  String get bdVersionFileAuto => '자동 감지로 되돌리기';

  @override
  String get bdRollbackTitle => '릴리스 되돌리기';

  @override
  String bdRollbackConfirmTitle(String tag) {
    return '$tag 릴리스를 되돌릴까요?';
  }

  @override
  String bdRollbackMessage(String next) {
    return 'GitHub 릴리스, 원격 태그, 로컬 태그를 지웁니다. 이미 받아 간 사람이 있을 수 있으니 같은 번호를 다시 쓰지 말고 다음 번호($next)로 새로 릴리스하세요.';
  }

  @override
  String bdDoneRollback(String tag) {
    return '$tag을(를) 되돌렸습니다';
  }

  @override
  String get bdDiffBinary => '바이너리 파일이라 내용을 비교할 수 없습니다';

  @override
  String get bdDiffEmpty => '차이가 없습니다';

  @override
  String bdDiffTruncated(int count) {
    return '너무 길어 처음 $count줄만 보여 줍니다. 전체는 편집기에서 보세요.';
  }

  @override
  String bdHeaderCherryPicking(int count) {
    return 'cherry-pick 중 · 충돌 $count';
  }

  @override
  String bdHeaderReverting(int count) {
    return '되돌리는 중 · 충돌 $count';
  }

  @override
  String get bdOperationAbortPickMessage =>
      '시작하기 전 상태로 되돌립니다. 충돌을 해결하던 내용은 사라집니다.';

  @override
  String get bdHistoryBranchLabel => '볼 브랜치';

  @override
  String bdHistoryOtherBranchHint(String head) {
    return '다른 브랜치의 기록입니다. 커밋 메뉴의 \'가져오기\'로 $head에 복사할 수 있습니다.';
  }

  @override
  String get bdHistoryViewChanges => '변경 내용 보기';

  @override
  String bdHistoryFilesChanged(int count) {
    return '바뀐 파일 $count개';
  }

  @override
  String get bdHistoryMergeNote => '병합 커밋 — 병합으로 들어온 변경';

  @override
  String get bdHistoryRevert => '이 커밋 되돌리기 (revert)';

  @override
  String bdHistoryRevertTitle(String hash) {
    return '$hash을(를) 되돌릴까요?';
  }

  @override
  String get bdHistoryRevertMessage =>
      '이 커밋의 변경을 거꾸로 적용한 새 커밋을 만듭니다. 기록을 지우지 않으므로 이미 올린 커밋에도 안전합니다.';

  @override
  String get bdHistoryRevertUnpushed =>
      '이 커밋의 변경을 거꾸로 적용한 새 커밋을 만듭니다. 아직 올리지 않은 커밋이라면 \'직전 커밋 고치기\'나 새 커밋으로 고쳐도 됩니다.';

  @override
  String get bdHistoryCherryPick => '가져오기';

  @override
  String bdHistoryCherryPickMenu(String head) {
    return '$head(으)로 가져오기 (cherry-pick)';
  }

  @override
  String bdHistoryCherryPickTitle(String hash, String head) {
    return '$hash을(를) $head(으)로 가져올까요?';
  }

  @override
  String get bdHistoryCherryPickMessage =>
      '이 커밋과 같은 변경을 현재 브랜치에 새 커밋으로 복사합니다. 브랜치 전체를 병합하지 않고 필요한 커밋 하나만 가져올 때 씁니다.';

  @override
  String bdDoneRevert(String hash) {
    return '$hash을(를) 되돌리는 커밋을 만들었습니다';
  }

  @override
  String bdDoneCherryPick(String hash) {
    return '$hash을(를) 가져왔습니다';
  }

  @override
  String get bdMenuPalette => '명령 팔레트';

  @override
  String get bdPaletteHint => '무엇을 할까요? (예: push, 브랜치, 태그)';

  @override
  String get bdPaletteEmpty => '맞는 명령이 없습니다';

  @override
  String get bdPaletteGroupActions => '동작';

  @override
  String get bdPaletteGroupTabs => '탭';

  @override
  String get bdPaletteGroupBranches => '브랜치';

  @override
  String get bdPaletteGroupRepos => '저장소';

  @override
  String bdPaletteGoToTab(String name) {
    return '$name 탭으로';
  }

  @override
  String bdPaletteSwitchTo(String branch) {
    return '$branch(으)로 전환';
  }

  @override
  String get bdHelpCaptionAfterRevert => 'C를 지우지 않고, C를 거꾸로 적용한 새 커밋 C⁻를 더함';

  @override
  String get bdHelpCaptionAfterCherryPick =>
      'feature의 D와 같은 변경이 main에 새 커밋 D\'로 복사됨';

  @override
  String get bdHelpRevertTitle => 'Revert (되돌리기)';

  @override
  String get bdHelpRevertWord => 'revert는 \'원래 상태로 되돌리다\'.';

  @override
  String get bdHelpRevertInGit =>
      '커밋을 지우지 않고, 그 커밋의 변경을 거꾸로 적용한 새 커밋을 만듭니다. 기록에는 원래 커밋과 되돌린 커밋이 모두 남습니다.';

  @override
  String get bdHelpRevertWhy =>
      '이미 올린 커밋이 문제를 일으켰을 때 씁니다. 기록을 고치지 않아 다른 사람과 어긋나지 않고 강제 push도 필요 없습니다. 아직 올리지 않은 커밋은 amend로 고치는 편이 깔끔합니다.';

  @override
  String get bdHelpCaptionBeforeReset => '전: main이 D를 가리킴';

  @override
  String get bdHelpCaptionAfterReset =>
      '후: main이 B로 옮겨짐. C·D는 사라진 것 같지만 reflog에 남아 있음';

  @override
  String get bdHelpCaptionReflog => 'HEAD가 지나온 자리가 순서대로 적혀 있어, D로 다시 돌아갈 수 있음';

  @override
  String get bdHelpResetTitle => 'Reset (브랜치 옮기기)';

  @override
  String get bdHelpResetWord => 'reset은 \'처음 자리로 되돌려 놓다\'.';

  @override
  String get bdHelpResetInGit =>
      '브랜치가 가리키는 커밋을 뒤로 옮깁니다. 커밋이 지워진 것처럼 보이지만 reflog에 남아 있어 한동안 되살릴 수 있습니다. --soft는 변경을 스테이징한 채 남기고, --keep은 작업 중인 변경을 지키며, --hard는 작업 중인 변경까지 버립니다.';

  @override
  String get bdHelpResetWhy =>
      '아직 올리지 않은 커밋을 취소할 때 씁니다. 이미 올린 커밋에는 쓰지 마세요. 다른 사람의 기록과 어긋나니 revert를 쓰세요. 이 앱은 안전한 --soft와 --keep만 씁니다.';

  @override
  String get bdHelpReflogTitle => 'Reflog (실수 복구 기록)';

  @override
  String get bdHelpReflogWord => 'reflog는 \'reference log\', 가리키던 자리의 기록.';

  @override
  String get bdHelpReflogInGit =>
      'HEAD와 브랜치가 어디를 가리켰는지 이 컴퓨터에만 적어 둔 기록입니다. 커밋을 취소하거나 브랜치를 지워도 보통 90일 동안은 그 시점을 찾아 되돌아갈 수 있습니다.';

  @override
  String get bdHelpReflogWhy =>
      '\'실수했다\' 싶으면 먼저 reflog를 보세요. 이 컴퓨터에만 있는 기록이라 다른 컴퓨터나 원격에서는 볼 수 없고, 오래된 항목은 git이 정리합니다.';

  @override
  String get bdHistoryGraph => '그래프';

  @override
  String get bdHistoryAllBranches => '모든 브랜치';

  @override
  String get bdHelpCaptionGraphMerged =>
      'main과 feature가 갈라졌다가 M에서 합쳐진 기록 (속이 빈 점이 병합 커밋)';

  @override
  String get bdHelpCommitGraphTitle => '커밋 그래프 읽는 법';

  @override
  String get bdHelpCommitGraphWord => 'graph는 \'점과 선으로 그린 그림\'.';

  @override
  String get bdHelpCommitGraphInGit =>
      '점은 커밋, 선은 부모와의 이음입니다. 위가 최신입니다. 선이 둘로 갈라지면 브랜치가 갈라진 곳, 두 선이 하나로 합쳐지면 병합입니다. 속이 빈 점은 병합 커밋, 고리가 둘러진 점은 지금 있는 자리(HEAD)입니다.';

  @override
  String get bdHelpCommitGraphWhy =>
      '\'내 브랜치가 main과 어디서 갈라졌는지\', \'병합이 어디서 일어났는지\'를 한눈에 봅니다. 좁은 창에서는 선을 6줄까지만 그립니다. 그보다 많으면 맨 오른쪽 줄에 겹쳐 보입니다.';

  @override
  String get bdRecoveryTitle => '실수 복구';

  @override
  String get bdRecoveryIntro => '실수했어도 대부분 되돌릴 수 있습니다. 상황에 맞는 것을 고르세요.';

  @override
  String get bdRecoveryUndoCommit => '마지막 커밋 취소';

  @override
  String bdRecoveryUndoCommitWhy(String subject) {
    return '\'$subject\' 커밋만 취소합니다. 바꾼 내용은 스테이징된 채 남습니다.';
  }

  @override
  String bdRecoveryUndoCommitMessage(String subject) {
    return '\'$subject\' 커밋을 취소합니다. 그 커밋에서 바꾼 내용은 지워지지 않고 스테이징된 채 남아, 고쳐서 다시 커밋할 수 있습니다.';
  }

  @override
  String get bdRecoveryUndoCommitPushed =>
      '이 커밋은 이미 원격에 올라가 있습니다. 취소해도 원격에는 남아 있어 다시 올리려면 강제 push가 필요하고, 다른 사람의 기록과 어긋납니다. 올린 커밋은 기록 탭의 \'되돌리기(revert)\'가 더 안전합니다.';

  @override
  String get bdRecoveryUndoCommitConfirm => '커밋 취소';

  @override
  String get bdRecoveryNoParent => '첫 커밋은 취소할 수 없습니다.';

  @override
  String get bdRecoveryStash => '작업 중인 변경을 잠시 치우기';

  @override
  String get bdRecoveryStashWhy => '임시 저장(stash)에 보관했다가 나중에 다시 꺼냅니다.';

  @override
  String get bdRecoveryHistory => '이전 상태로 돌아가기';

  @override
  String get bdRecoveryHistoryHint =>
      'HEAD가 지나온 자리입니다. 커밋을 취소하거나 브랜치를 지운 뒤에도 보통 90일 동안 남아 있습니다.';

  @override
  String get bdRecoveryNow => '지금';

  @override
  String get bdRecoveryEmpty => '아직 기록이 없습니다.';

  @override
  String get bdRecoveryKindCommit => '커밋';

  @override
  String get bdRecoveryKindAmend => '커밋 고침';

  @override
  String get bdRecoveryKindCheckout => '전환';

  @override
  String get bdRecoveryKindReset => '되돌림';

  @override
  String get bdRecoveryKindMerge => '병합';

  @override
  String get bdRecoveryKindPull => 'pull';

  @override
  String get bdRecoveryKindRebase => 'rebase';

  @override
  String get bdRecoveryKindCherryPick => 'cherry-pick';

  @override
  String get bdRecoveryKindRevert => 'revert';

  @override
  String get bdRecoveryKindOther => '기타';

  @override
  String get bdRecoveryGoBack => '여기로 되돌리기';

  @override
  String bdRecoveryGoBackMessage(String branch, String target) {
    return '$branch를 $target 시점으로 되돌립니다. 그 뒤의 커밋은 브랜치에서 빠지지만 reflog에 남아 있습니다. 작업 중인 변경은 그대로 두며, 겹치는 파일이 있으면 아무것도 바꾸지 않고 멈춥니다.';
  }

  @override
  String get bdRecoveryGoBackConfirm => '되돌리기';

  @override
  String get bdRecoveryRescue => '여기서 새 브랜치 만들기';

  @override
  String get bdDoneUndoCommit => '마지막 커밋을 취소했습니다 (변경은 스테이징된 채 남음)';

  @override
  String bdDoneGoBack(String target) {
    return '$target 시점으로 되돌렸습니다';
  }

  @override
  String bdDoneRescue(String name) {
    return '브랜치 $name을 만들었습니다';
  }

  @override
  String get bdHelpCherryPickTitle => 'Cherry-pick (골라 가져오기)';

  @override
  String get bdHelpCherryPickWord =>
      'cherry-pick은 \'체리를 하나씩 골라 따다\' — 좋은 것만 골라 가져오기.';

  @override
  String get bdHelpCherryPickInGit =>
      '다른 브랜치의 커밋 하나와 같은 변경을 현재 브랜치에 새 커밋으로 복사합니다. 내용은 같지만 새 커밋(D\')이라 해시가 다릅니다.';

  @override
  String get bdHelpCherryPickWhy =>
      '다른 브랜치의 버그 수정 하나만 급히 가져올 때 씁니다. 브랜치를 나중에 병합하면 같은 변경이 두 번 들어와 충돌할 수 있으니, 자주 쓰기보다 병합이 기본입니다.';

  @override
  String bdConfirmTypeToContinue(String text) {
    return '되돌릴 수 없습니다. 계속하려면 $text을(를) 그대로 입력하세요.';
  }

  @override
  String bdTagsDeleteRemoteReleaseDraft(String tag) {
    return '⚠️ $tag에는 GitHub 릴리스가 있습니다. 태그를 지우면 GitHub가 그 릴리스를 초안(비공개)으로 바꿉니다 — 파일은 남지만 사람들이 볼 수 없게 됩니다. 릴리스까지 정리하려면 태그 메뉴의 \'릴리스 되돌리기\'를 쓰세요.';
  }

  @override
  String bdTagsPushCiTitle(int count) {
    return '태그 $count개를 push하면 릴리스가 새로 만들어집니다';
  }

  @override
  String bdTagsPushCiMessage(String workflow, String tags) {
    return '이 저장소는 태그를 push하면 $workflow이(가) 태그마다 빌드하고 GitHub 릴리스를 만듭니다: $tags. 일부러 지운 옛 릴리스라면 다시 생깁니다. 로컬에서만 지우려면 태그 메뉴의 \'삭제\'를 쓰세요.';
  }

  @override
  String get bdTagsPushAnyway => '그래도 push';

  @override
  String bdTagsPushMismatchTitle(int count) {
    return '태그 $count개의 버전이 버전 파일과 다릅니다';
  }

  @override
  String bdTagsPushMismatchMessage(String file, String tags) {
    return '태그가 가리키는 커밋의 $file 버전이 태그와 다릅니다 (태그 → 파일의 버전): $tags. 버전을 올리기 전의 커밋에 단 태그일 수 있습니다. 이대로 올리면 태그로 릴리스를 만드는 CI가 버전 검사에서 멈춥니다. 릴리스 마법사로 버전 올림부터 하세요.';
  }

  @override
  String bdCiVersionMismatchMessage(String tag) {
    return 'CI가 $tag 태그와 버전 파일의 버전이 다르다며 멈췄습니다. 태그가 버전 올림 커밋보다 앞선 커밋에 달린 것입니다. 다시 실행해도 같은 결과이니, 버전 올림 커밋이 기본 브랜치에 들어갔는지 확인한 뒤 태그를 지우고 다시 다세요.';
  }

  @override
  String get bdCiRetag => '태그 지우고 다시 달기';

  @override
  String get bdCommonDelete => '삭제';

  @override
  String get bdPrReviewTitle => '리뷰와 코멘트';

  @override
  String bdPrReviewShowAll(int count) {
    return '모두 보기 ($count)';
  }

  @override
  String get bdPrReviewShowLess => '접기';

  @override
  String get bdPrReviewApprove => '승인';

  @override
  String get bdPrReviewRequestChanges => '변경 요청';

  @override
  String get bdPrReviewComment => '코멘트';

  @override
  String get bdPrReviewOwnPr =>
      '내가 만든 PR은 스스로 승인하거나 변경을 요청할 수 없습니다. 코멘트는 남길 수 있습니다.';

  @override
  String get bdPrReviewSend => '보내기';

  @override
  String get bdPrReviewBody => '내용 (Markdown)';

  @override
  String get bdPrReviewBodyOptional => '내용 (선택, Markdown)';

  @override
  String bdDonePrReview(int number) {
    return '#$number에 리뷰를 남겼습니다';
  }

  @override
  String bdAssetTitle(int count) {
    return '첨부 파일 $count개';
  }

  @override
  String get bdAssetEmpty => '첨부 파일이 없습니다. CI가 올린 빌드 결과물이 여기에 보입니다.';

  @override
  String bdAssetMeta(String size, int count) {
    return '$size · 받은 횟수 $count';
  }

  @override
  String get bdAssetUpload => '파일 올리기';

  @override
  String get bdAssetDownload => '받기';

  @override
  String get bdAssetReplace => '덮어쓰기';

  @override
  String get bdAssetReplaceTitle => '같은 이름의 파일을 덮어쓸까요?';

  @override
  String bdAssetReplaceMessage(String names) {
    return '$names — 이미 받아 간 사람이 있다면 내용이 서로 달라집니다. 가능하면 새 버전으로 릴리스하세요.';
  }

  @override
  String bdAssetDeleteTitle(String name) {
    return '$name을(를) 삭제할까요?';
  }

  @override
  String get bdAssetDeleteMessage =>
      '릴리스 페이지에서 이 파일을 지웁니다. 되돌릴 수 없고, 이 파일로 연결된 다운로드 주소도 끊깁니다.';

  @override
  String bdDoneAssetDownloaded(String name) {
    return '$name을(를) 받았습니다';
  }

  @override
  String bdDoneAssetUploaded(int count) {
    return '파일 $count개를 올렸습니다';
  }

  @override
  String bdDoneAssetDeleted(String name) {
    return '$name을(를) 삭제했습니다';
  }

  @override
  String bdSyncUpstreamCounts(String upstream, int ahead, int behind) {
    return '$upstream  ↑$ahead ↓$behind';
  }

  @override
  String bdSyncNoUpstream(String branch) {
    return '$branch에 연결된 원격 브랜치가 없습니다';
  }

  @override
  String bdSyncOnOtherBranch(String branch) {
    return '지금은 $branch에 있습니다';
  }

  @override
  String bdSyncBehind(int count) {
    return '원격에 아직 받지 않은 커밋이 $count개 있습니다. Pull 하세요.';
  }

  @override
  String bdSyncAhead(int count) {
    return 'push하지 않은 커밋이 $count개 있습니다.';
  }

  @override
  String bdSyncAheadPr(int count, String branch) {
    return 'push하지 않은 커밋이 $count개 있습니다. 여기서 Push하면 PR 없이 $branch에 바로 올라갑니다.';
  }

  @override
  String bdSyncDiverged(int behind, int ahead) {
    return '원격과 갈라졌습니다. 받을 커밋 $behind개, 보낼 커밋 $ahead개.';
  }

  @override
  String bdSyncSameContent(int count) {
    return '파일 내용은 원격과 같고 커밋만 다릅니다 (로컬 커밋 $count개). PR을 squash나 rebase로 병합하면 로컬에 옛 커밋이 남아 이렇게 됩니다.';
  }

  @override
  String get bdSyncMatchRemote => '원격에 맞추기';

  @override
  String bdSyncMatchRemoteTitle(String branch) {
    return '$branch를 원격에 맞출까요?';
  }

  @override
  String bdSyncMatchRemoteMessage(int count, String branch, String upstream) {
    return '로컬 커밋 $count개를 버리고 $branch를 $upstream으로 옮깁니다. 파일 내용은 그대로이고 커밋하지 않은 변경도 지킵니다. 버린 커밋은 git reflog로 되찾을 수 있습니다.';
  }

  @override
  String bdDoneMatchRemote(String branch) {
    return '$branch를 원격에 맞췄습니다';
  }

  @override
  String bdSyncPushNoPrTitle(String branch) {
    return 'PR 없이 $branch에 push할까요?';
  }

  @override
  String bdSyncPushNoPrMessage(int count, String branch) {
    return 'push하지 않은 커밋 $count개가 PR을 거치지 않고 $branch에 바로 올라갑니다. 보호된 브랜치면 거부됩니다. 작업 브랜치로 옮겨 PR을 올리는 편이 안전합니다.';
  }

  @override
  String get bdWorktreesTitle => 'Worktree';

  @override
  String get bdWorktreePill => 'worktree';

  @override
  String bdWorktreeHeldTooltip(String path) {
    return '$path에 체크아웃되어 있습니다';
  }

  @override
  String get bdWorktreeDetachedHead => '분리된 HEAD';

  @override
  String get bdWorktreeMainPill => '기본 폴더';

  @override
  String get bdWorktreeOpenPill => '지금 연 폴더';

  @override
  String bdWorktreeChangesPill(int count) {
    return '변경 $count';
  }

  @override
  String get bdWorktreeMissingPill => '폴더 없음';

  @override
  String get bdWorktreeLockedPill => '잠김';

  @override
  String get bdWorktreeOpen => '열기';

  @override
  String get bdWorktreeDetach => '브랜치 풀기';

  @override
  String get bdWorktreeRemove => '지우기';

  @override
  String get bdWorktreeClaudeWarning =>
      'Claude Code 세션이 쓰는 폴더일 수 있습니다. 세션이 끝났는지 먼저 확인하세요.';

  @override
  String bdWorktreeHeldTitle(String branch) {
    return '$branch는 다른 worktree에 있습니다';
  }

  @override
  String bdWorktreeHeldMessage(String path) {
    return 'git은 한 브랜치를 한 worktree에서만 체크아웃하게 합니다. $path에서 이 브랜치를 쓰고 있어 여기서는 전환할 수 없습니다. 그 폴더를 열어 작업하거나, 그 폴더의 브랜치를 풀고(분리된 HEAD) 여기로 전환하세요.';
  }

  @override
  String get bdWorktreeDetachAndSwitch => '풀고 여기로 전환';

  @override
  String bdWorktreeDetachTitle(String name) {
    return '$name의 브랜치를 풀까요?';
  }

  @override
  String bdWorktreeDetachMessage(String path, String branch) {
    return '$path를 $branch에서 분리된 HEAD로 바꿉니다. 파일과 커밋은 그대로이고, $branch를 다른 곳에서 체크아웃하거나 지울 수 있게 됩니다.';
  }

  @override
  String bdWorktreeRemoveTitle(String name) {
    return '$name worktree를 지울까요?';
  }

  @override
  String bdWorktreeRemoveMessage(String path) {
    return '폴더 $path를 지웁니다. 브랜치와 커밋은 저장소에 남습니다.';
  }

  @override
  String get bdWorktreeRemoveForceTitle => '커밋하지 않은 변경까지 지울까요?';

  @override
  String bdWorktreeRemoveForceMessage(String path, int count) {
    return '$path에 커밋하지 않은 변경이 $count개 있습니다. 지우면 되찾을 수 없습니다.';
  }

  @override
  String bdWorktreeLockedMessage(String path) {
    return '$path는 잠겨 있어 지울 수 없습니다. 먼저 git worktree unlock으로 잠금을 푸세요.';
  }

  @override
  String get bdWorktreeDeleteBranchTitle => 'worktree도 지우고 브랜치를 삭제할까요?';

  @override
  String bdWorktreeDeleteBranchMessage(String branch, String path) {
    return '$branch는 $path에 체크아웃되어 있어 그대로는 지울 수 없습니다. 그 worktree 폴더를 먼저 지우고 브랜치를 삭제합니다.';
  }

  @override
  String bdWorktreeDeleteBranchDirty(String branch, String path, int count) {
    return '$branch는 $path에 체크아웃되어 있고, 그 폴더에 커밋하지 않은 변경이 $count개 있습니다. 그 폴더를 열어 정리한 뒤 다시 지우세요.';
  }

  @override
  String get bdWorktreePrune => '사라진 폴더 기록 정리';

  @override
  String bdDoneWorktreeRemoved(String name) {
    return '$name worktree를 지웠습니다';
  }

  @override
  String bdDoneWorktreeDetached(String name) {
    return '$name의 브랜치를 풀었습니다';
  }

  @override
  String get bdDoneWorktreePruned => 'worktree 기록을 정리했습니다';

  @override
  String bdCleanupWorktree(String name) {
    return 'worktree $name도 함께 지웁니다';
  }

  @override
  String bdCleanupWorktreeBlocked(String name) {
    return 'worktree $name에 커밋하지 않은 변경이 있거나 잠겨 있어 지울 수 없습니다';
  }

  @override
  String get bdEnvCustomPath => '직접 지정';

  @override
  String get bdEnvSetPath => '경로 지정';

  @override
  String bdEnvGitTooOld(String min) {
    return 'git $min 이상이 필요합니다. 일부 명령이 실패하거나 결과를 잘못 읽을 수 있습니다.';
  }

  @override
  String bdEnvGhTooOld(String min) {
    return 'gh $min 이상이 필요합니다. 더 낮으면 로그인 확인(gh auth status --json)이 안 돼 로그인했어도 \"로그인 안 됨\"으로 보입니다.';
  }

  @override
  String get bdEnvCopyDiagnostics => '진단 정보 복사';

  @override
  String get bdEnvDiagnosticsCopied => '진단 정보를 복사했습니다. 문제를 알릴 때 붙여 넣으세요.';

  @override
  String get bdEnvSearchPath => '앱이 쓰는 PATH';

  @override
  String bdDoneToolPath(String tool) {
    return '$tool 경로를 저장했습니다';
  }

  @override
  String bdDoneToolPathReset(String tool) {
    return '$tool을(를) PATH에서 찾습니다';
  }

  @override
  String get fdSecretsTooltip => '릴리스 시크릿';

  @override
  String get fdSecretsTitle => '릴리스 시크릿 등록';

  @override
  String get fdSecretsIntro =>
      'macOS 릴리스 워크플로가 서명·공증에 쓰는 GitHub Actions 시크릿을 gh로 등록합니다. 값은 이 앱에 저장되지 않습니다.';

  @override
  String get fdSecretsRepoLabel => '저장소 (owner/repo)';

  @override
  String get fdSecretsPickFolder => '프로젝트 폴더에서 읽기';

  @override
  String get fdSecretsRefresh => '등록 상태 새로 고침';

  @override
  String get fdSecretsRepoInvalid => 'owner/repo 형식으로 입력하세요';

  @override
  String get fdSecretsFolderNoRemote => '이 폴더에서 GitHub 원격(origin)을 찾지 못했습니다';

  @override
  String get fdSecretsGhMissing => 'GitHub CLI(gh)가 없습니다. 터미널에서 이 명령으로 설치하세요:';

  @override
  String get fdSecretsGhNotLoggedIn => 'gh에 로그인하지 않았습니다. 터미널에서 이 명령을 실행하세요:';

  @override
  String get fdSecretsListFailed => '등록 상태를 읽지 못했습니다. 저장소 이름과 권한을 확인하세요';

  @override
  String fdSecretStatusRegistered(String date) {
    return '등록됨 · $date';
  }

  @override
  String get fdSecretStatusMissing => '미등록';

  @override
  String get fdSecretStatusUnknown => '확인 안 됨';

  @override
  String get fdSecretSet => '등록';

  @override
  String get fdSecretOverwrite => '덮어쓰기';

  @override
  String get fdSecretPickFile => '파일 선택…';

  @override
  String get fdSecretNoFile => '선택한 파일 없음';

  @override
  String fdSecretFileLoaded(String name, int bytes) {
    return '$name · $bytes바이트';
  }

  @override
  String get fdSecretGenerate => '무작위 생성';

  @override
  String get fdSecretGenerated => '무작위 값을 만들었습니다 (화면에 표시하지 않음)';

  @override
  String get fdSecretViaStdin => '값은 명령 인자가 아니라 표준 입력으로 전달되어 명령 기록에 남지 않습니다.';

  @override
  String get fdSecretIssueEmpty => '값을 입력하세요';

  @override
  String get fdSecretIssueEmail => '이메일 형식이 아닙니다';

  @override
  String get fdSecretIssueTeamId => 'Team ID는 영문 대문자·숫자 10자입니다';

  @override
  String fdSecretSaved(String name) {
    return '$name 등록했습니다';
  }

  @override
  String fdSecretFailed(String name) {
    return '$name 등록에 실패했습니다';
  }

  @override
  String fdSecretOverwriteTitle(String name) {
    return '$name을(를) 덮어쓸까요?';
  }

  @override
  String get fdSecretOverwriteBody => '이미 등록된 값을 새 값으로 바꿉니다. 되돌릴 수 없습니다.';

  @override
  String get fdSecretHelpP12 =>
      '키체인 접근에서 \'Developer ID Application\' 인증서를 .p12로 내보낸 파일을 고르세요. 앱이 base64로 바꿔 등록합니다.';

  @override
  String get fdSecretHelpP12Password => '.p12를 내보낼 때 지정한 암호입니다.';

  @override
  String get fdSecretHelpKeychain =>
      'CI가 빌드 중에만 쓰는 임시 키체인 암호입니다. 아무 값이나 괜찮아서 무작위로 만들어 드립니다.';

  @override
  String get fdSecretHelpAppleId => '공증(notarization)에 쓰는 Apple ID 이메일입니다.';

  @override
  String get fdSecretHelpApplePassword =>
      '앱 암호(app-specific password)입니다. 계정 비밀번호가 아닙니다.';

  @override
  String get fdSecretHelpTeamId =>
      'developer.apple.com/account의 Membership details에 있는 10자리 Team ID입니다.';

  @override
  String get fdSecretOpenAppleId => 'appleid.apple.com 열기';

  @override
  String get fdSecretOpenDeveloper => 'developer.apple.com/account 열기';

  @override
  String get fdCommandBarEmpty => '아직 실행한 명령이 없습니다';

  @override
  String get fdHomeProjectTitle => '프로젝트';

  @override
  String get fdHomeProjectOpen => '프로젝트 열기';

  @override
  String get fdHomeProjectReload => '이 프로젝트 다시 읽기';

  @override
  String get fdHomeProjectDrop =>
      'Flutter 프로젝트 폴더를 여기로 끌어다 놓거나 [프로젝트 열기]를 누르세요';

  @override
  String fdHomeProjectNotFlutter(String path) {
    return 'Flutter 프로젝트가 아닙니다: $path';
  }

  @override
  String get fdHomePlatformIos => 'iOS';

  @override
  String get fdHomePlatformAndroid => 'Android';

  @override
  String get fdHomeDevicesTitle => '기기';

  @override
  String get fdHomeDevicesRefresh => '기기 새로 고침';

  @override
  String get fdHomeDevicesNone =>
      'USB로 연결된 기기가 없습니다. 폰을 USB로 연결하고 잠금을 푼 뒤 새로 고치세요';

  @override
  String get fdHomeLinkUsb => 'USB';

  @override
  String get fdHomeLinkWireless => '무선';

  @override
  String get fdHomeBuildTitle => '빌드';

  @override
  String get fdHomeModeDebug => 'Debug';

  @override
  String get fdHomeModeRelease => 'Release';

  @override
  String get fdHomeTeamLabel => 'Apple Team ID';

  @override
  String get fdHomeTeamHelp =>
      '프로젝트를 고치지 않고 빌드 인자로만 넘깁니다. developer.apple.com/account → Membership에서 확인하세요';

  @override
  String get fdHomeStepsTitle => '실행할 명령';

  @override
  String get fdHomeStepPrepare => '준비';

  @override
  String get fdHomeStepBuild => '빌드';

  @override
  String get fdHomeStepInstall => '설치';

  @override
  String get fdHomeStepLaunch => '실행';

  @override
  String get fdHomeStepRun => '실행 (핫 리로드)';

  @override
  String get fdHomeActionInstall => '빌드 & 설치';

  @override
  String get fdHomeActionBuildRun => '빌드 & 실행';

  @override
  String get fdHomeActionInstallOnly => '설치만';

  @override
  String get fdHomeActionClean => '정리 후 패키지 다시 받기';

  @override
  String get fdHomeCleanHelp =>
      'flutter clean → flutter pub get. 이유 없이 빌드가 실패할 때 해 볼 만합니다.';

  @override
  String get fdOptTitle => '빌드 옵션';

  @override
  String get fdOptDefault => '기본값';

  @override
  String get fdOptFlavor => 'Flavor';

  @override
  String get fdOptFlavorHelp =>
      '--flavor. 프로젝트에 flavor가 있을 때만 입력하세요 (Windows는 Flutter 3.47 이상)';

  @override
  String get fdOptFlavorInvalid => '영문자로 시작하고 영문자·숫자·_·-만 쓸 수 있습니다';

  @override
  String get fdOptHelp => '도움말';

  @override
  String get fdOptHelpLink =>
      '선택한 대상(Android·iOS·Windows …)에 맞는 Flutter 문서의 flavor 설정 방법을 브라우저로 엽니다';

  @override
  String get fdOptTarget => '진입 파일';

  @override
  String get fdOptTargetHelp => '-t. 비우면 lib/main.dart';

  @override
  String get fdOptDefineFile => 'dart-define 파일';

  @override
  String get fdOptDefineFileHelp =>
      '--dart-define-from-file. 경로만 저장하고 파일 내용은 읽거나 저장하지 않습니다';

  @override
  String get fdOptFileMissing => '파일을 찾을 수 없습니다';

  @override
  String get fdOptAppId => '앱 ID (선택)';

  @override
  String get fdOptAppIdHelp =>
      'flavor가 앱 ID를 바꿀 때, 설치 뒤 실행에 쓸 ID (예: art.zoomon.app.dev)';

  @override
  String get fdOptExtra => '추가 인자';

  @override
  String get fdOptExtraHelp =>
      '예: --obfuscate --split-debug-info=build/symbols';

  @override
  String get fdOptPick => '파일 고르기';

  @override
  String get fdOptClear => '옵션 지우기';

  @override
  String get fdHomeCleanDone => '정리했고 패키지를 다시 받았습니다. 이제 빌드해 보세요.';

  @override
  String get fdHomeCleanFailed => '정리에 실패했습니다. 기록 탭에서 출력을 확인하세요.';

  @override
  String get fdHomeActionRun => '디버그 실행';

  @override
  String get fdHomeActionCancel => '취소';

  @override
  String get fdHomeActionStop => '중지';

  @override
  String get fdHomeHotReload => '핫 리로드';

  @override
  String get fdHomeHotRestart => '핫 리스타트';

  @override
  String get fdHomeOutputTitle => '출력';

  @override
  String get fdHomeCopyCommand => '명령 복사';

  @override
  String get fdBlockerNoProject => '먼저 Flutter 프로젝트를 여세요';

  @override
  String get fdBlockerNoDevice => '기기를 연결하고 선택하세요';

  @override
  String get fdBlockerPlatformMissing =>
      '이 프로젝트에는 선택한 기기의 플랫폼 폴더(ios/ 또는 android/)가 없습니다';

  @override
  String get fdBlockerIosNeedsMac => 'iPhone에 설치하려면 macOS와 Xcode가 필요합니다';

  @override
  String get fdBlockerWireless =>
      '무선으로 잡힌 기기입니다. USB 케이블로 연결하세요 (무선에서는 설치가 끊깁니다)';

  @override
  String get fdBlockerDeveloperModeOff =>
      'iPhone의 개발자 모드가 꺼져 있습니다. 설정 → 개인정보 보호 및 보안 → 개발자 모드를 켜고 재시동하세요';

  @override
  String get fdBlockerAndroidUnauthorized =>
      '폰 화면의 \'USB 디버깅 허용\' 창에서 이 컴퓨터를 승인하세요';

  @override
  String get fdBlockerNeedsTeamId => 'iOS 서명에 쓸 Apple Team ID를 입력하세요';

  @override
  String get fdHintUseUsb => '연결이 끊겼습니다. 무선이 아니라 USB 케이블로 연결했는지 확인하세요';

  @override
  String get fdHintUnlockDevice => 'iPhone이 잠겨 있습니다. 잠금을 풀고 다시 시도하세요';

  @override
  String get fdHintDeveloperMode =>
      'iPhone의 개발자 모드를 켜세요: 설정 → 개인정보 보호 및 보안 → 개발자 모드';

  @override
  String get fdHintSigning =>
      '서명 프로파일 문제입니다. Team ID가 맞는지, Xcode에 Apple 계정이 로그인되어 있는지 확인하세요';

  @override
  String get fdHintTrustComputer => 'iPhone에서 \'이 컴퓨터를 신뢰\'를 누르세요';

  @override
  String get fdHintNoAdb =>
      'adb를 찾지 못했습니다. Android SDK platform-tools를 설치하고 PATH에 추가하세요';

  @override
  String fdHintMissingCommand(String command) {
    return '$command 명령을 찾지 못했습니다. 설치하고 PATH에 있는지 확인하세요';
  }

  @override
  String get fdTabInstall => '실행';

  @override
  String get fdTabDevices => '기기';

  @override
  String get fdTabSigning => '서명';

  @override
  String get fdTabDoctor => '점검';

  @override
  String get fdTabLog => '기록';

  @override
  String get fdBannerNextStep => '지금 할 일';

  @override
  String get fdBannerShowSteps => '해결 방법 보기';

  @override
  String get fdDoctorRun => '다시 점검';

  @override
  String get fdDoctorRunning => '점검 중…';

  @override
  String get fdDoctorNever => '아직 점검하지 않았습니다';

  @override
  String fdDoctorCollected(String time) {
    return '$time에 점검함';
  }

  @override
  String get fdDoctorAllGood => '문제가 없습니다';

  @override
  String get fdSigningTeams => '서명 Team';

  @override
  String get fdSigningTeamsHelp =>
      '키체인에 개인 키가 있는 인증서의 Team입니다. 누르면 이 Team으로 서명합니다';

  @override
  String get fdSigningNoTeams => '사용할 수 있는 개발 인증서가 없습니다';

  @override
  String get fdSigningCerts => '개발 인증서';

  @override
  String get fdSigningProfiles => '이 프로젝트의 프로파일';

  @override
  String get fdSigningNoProfiles => '아직 없습니다 — 첫 빌드에서 Xcode가 자동으로 만듭니다';

  @override
  String get fdSigningShortLived => '7일 프로파일';

  @override
  String get fdSigningNoKey => '개인 키 없음';

  @override
  String fdSigningDaysLeft(String days) {
    return '$days일 남음';
  }

  @override
  String get fdSigningExpired => '만료됨';

  @override
  String get fdSigningAndroid => 'Android 릴리스 서명';

  @override
  String get fdSigningMacOnly => 'iOS 서명 점검은 macOS에서만 합니다';

  @override
  String get fdElevatedTitle => '관리자 권한으로 실행 중입니다';

  @override
  String get fdElevatedBody =>
      '관리자 권한으로 실행하면 flutter 빌드(CMake)가 실패할 수 있습니다. 앱을 종료하고 일반 권한으로 다시 엽니다.';

  @override
  String get fdElevatedQuit => '종료 후 다시 열기';

  @override
  String get fdLogClear => '기록 지우기';

  @override
  String get fdOutputCopyAll => '출력 전체 복사';

  @override
  String get fdOutputCopied => '출력을 복사했습니다';

  @override
  String get fdOutputViewer => '뷰어로 보기';

  @override
  String get fdViewerPause => '갱신 멈추기 (텍스트 선택용)';

  @override
  String get fdViewerResume => '실시간 갱신 다시 켜기';

  @override
  String fdViewerLines(Object count) {
    return '$count줄';
  }

  @override
  String get fdLogEmpty => '아직 실행한 명령이 없습니다';

  @override
  String get fdLogRunning => '실행 중';

  @override
  String fdLogExit(String code) {
    return '종료 코드 $code';
  }

  @override
  String fdCheckFlutterOk(String version) {
    return 'Flutter $version';
  }

  @override
  String fdCheckFlutterRunFail(String error) {
    return 'flutter를 실행했지만 실패했습니다: $error';
  }

  @override
  String get fdCheckFlutterFail => 'flutter를 찾지 못했습니다';

  @override
  String fdCheckXcodeOk(String version) {
    return 'Xcode $version';
  }

  @override
  String get fdCheckXcodeFail => 'Xcode를 찾지 못했습니다';

  @override
  String fdCheckAdbOk(String version) {
    return 'adb $version';
  }

  @override
  String get fdCheckAdbWarn => 'adb를 찾지 못했습니다 (Android 설치에 필요)';

  @override
  String fdCheckConnectionOk(String name) {
    return '$name: USB로 연결됨';
  }

  @override
  String fdCheckConnectionFail(String name) {
    return '$name: USB가 아니라 무선으로 연결됨';
  }

  @override
  String get fdCheckDeveloperModeOk => 'iPhone 개발자 모드 켜짐';

  @override
  String get fdCheckDeveloperModeFail => 'iPhone 개발자 모드가 꺼져 있음';

  @override
  String get fdCheckAndroidAuthOk => 'USB 디버깅 승인됨';

  @override
  String get fdCheckAndroidAuthFail => 'USB 디버깅을 승인하지 않음';

  @override
  String fdCheckCertificateOk(String count) {
    return '개발 인증서 $count개 (개인 키 있음)';
  }

  @override
  String get fdCheckCertificateFail => '사용할 수 있는 Apple Development 인증서가 없음';

  @override
  String fdCheckCertExpiryOk(String name, String days) {
    return '$name · $days일 남음';
  }

  @override
  String fdCheckCertExpiryWarn(String name, String days) {
    return '$name · $days일 뒤 만료';
  }

  @override
  String fdCheckCertExpiryFail(String name) {
    return '$name · 만료됨';
  }

  @override
  String fdCheckTeamOk(String team) {
    return '서명 Team $team';
  }

  @override
  String get fdCheckTeamFail => '서명할 Team ID가 정해지지 않음';

  @override
  String fdCheckTeamWarn(String team) {
    return 'Team $team의 인증서가 이 Mac에 없음';
  }

  @override
  String fdCheckProfileOk(String bundle, String days) {
    return '$bundle 프로파일 · $days일 남음';
  }

  @override
  String fdCheckProfileWarn(String bundle, String days) {
    return '$bundle 프로파일이 곧 만료됨 ($days일 남음)';
  }

  @override
  String fdCheckProfileFail(String bundle) {
    return '$bundle 프로파일이 만료됨';
  }

  @override
  String fdCheckProfileInfo(String bundle) {
    return '$bundle 프로파일 없음 — 첫 빌드에서 자동으로 만들어짐';
  }

  @override
  String get fdCheckProfileShort => '무료 계정의 7일 프로파일입니다. 만료되면 다시 빌드해서 설치하세요';

  @override
  String get fdCheckAndroidSigningDebugKey =>
      '키스토어 설정 없음 — debug 키로 서명 (개인 기기 설치용으로 충분)';

  @override
  String get fdCheckAndroidSigningKeystore => '릴리스 키스토어로 서명';

  @override
  String get fdCheckAndroidSigningMissing => 'key.properties가 가리키는 키스토어 파일이 없음';

  @override
  String get fdStepsWireless =>
      '1. iPhone을 USB 케이블로 Mac에 연결합니다\n2. 잠금을 풀고 \'이 컴퓨터를 신뢰\'를 누릅니다\n3. 기기 새로 고침을 누르고 USB 표시가 뜨는지 확인합니다';

  @override
  String get fdStepsDeveloperMode =>
      '1. iPhone: 설정 → 개인정보 보호 및 보안 → 개발자 모드\n2. 켜고 재시동합니다\n3. 재시동 후 나오는 확인 창에서 \'켜기\'를 누릅니다';

  @override
  String get fdStepsAndroidAuth =>
      '1. 폰을 USB로 연결하고 잠금을 풉니다\n2. \'USB 디버깅 허용\' 창에서 이 컴퓨터를 허용합니다\n3. 창이 안 뜨면 개발자 옵션에서 USB 디버깅을 켭니다';

  @override
  String get fdStepsTeamId =>
      '1. developer.apple.com/account → Membership details에서 Team ID(10자)를 확인합니다\n2. 빌드 영역의 Apple Team ID에 입력합니다\n3. 서명 탭에서 인증서의 Team을 눌러 고를 수도 있습니다';

  @override
  String get fdStepsCertificate =>
      '1. Xcode → Settings → Accounts에서 Apple ID로 로그인합니다\n2. Manage Certificates → + → Apple Development을 추가합니다\n3. 다시 점검을 누릅니다';

  @override
  String get fdStepsFlutterMissing =>
      '1. flutter.dev에서 Flutter SDK를 설치합니다\n2. flutter/bin을 PATH에 추가합니다 (~/.zshrc)\n3. 앱을 다시 열고 점검을 누릅니다';

  @override
  String get fdStepsFlutterMissingWindows =>
      '1. flutter.dev에서 Flutter SDK를 설치합니다\n2. flutter\\bin 폴더를 PATH에 추가하거나, 위의 \'도구 경로 지정\'에서 flutter.bat을 직접 고릅니다\n3. 다시 점검을 누릅니다';

  @override
  String get fdStepsXcodeMissing =>
      '1. App Store에서 Xcode를 설치합니다\n2. 터미널에서 sudo xcode-select -s /Applications/Xcode.app 를 실행합니다\n3. Xcode를 한 번 열어 라이선스에 동의합니다';

  @override
  String get fdStepsAdbMissing =>
      '1. Android SDK platform-tools를 설치합니다 (Android Studio SDK Manager)\n2. platform-tools 폴더를 PATH에 추가합니다\n3. 다시 점검을 누릅니다';

  @override
  String get fdStepsAndroidKeystore =>
      '1. android/key.properties의 storeFile 경로를 확인합니다\n2. 파일이 없으면 키스토어를 다시 만들거나 경로를 고칩니다\n3. 개인 설치만 한다면 key.properties를 쓰지 않아도 debug 키로 서명됩니다';

  @override
  String get fdStepsCertExpiry =>
      '1. Xcode → Settings → Accounts → Manage Certificates에서 새 Apple Development 인증서를 만듭니다\n2. 다시 점검을 누릅니다';

  @override
  String get fdHomeOpenVsCode => 'VS Code로 열기';

  @override
  String get fdVscodeNotFound => 'VS Code를 찾지 못했습니다';

  @override
  String get fdVscodeDownload => '받기';

  @override
  String get fdVscodeOpenFailed => 'VS Code를 열지 못했습니다';

  @override
  String get fdSecretFileTitle => '파일에서 한 번에 등록';

  @override
  String get fdSecretFileHelp =>
      'NAME=값 형식(.env) 파일의 모든 항목을 gh secret set -f로 등록합니다. 이 앱은 값을 읽어 두지 않고 이름만 보여 줍니다. 파일은 gh가 직접 읽습니다.';

  @override
  String get fdSecretFileEmpty => 'NAME=값 형식의 항목이 없습니다';

  @override
  String fdSecretFileUnknown(String names) {
    return '릴리스 시크릿이 아닌 항목도 함께 등록됩니다: $names';
  }

  @override
  String fdSecretFileMissing(String names) {
    return '파일에 없는 릴리스 시크릿: $names';
  }

  @override
  String get fdSecretFileRegister => '파일로 등록';

  @override
  String fdSecretFileConfirmTitle(int count) {
    return '$count개 시크릿을 등록할까요?';
  }

  @override
  String fdSecretFileSaved(int count) {
    return '$count개 시크릿을 등록했습니다';
  }

  @override
  String get fdSecretFileFailed => '파일로 등록하지 못했습니다';

  @override
  String get fdToolPathsOpen => '도구 경로 지정…';

  @override
  String get fdToolPathsTitle => '도구 경로';

  @override
  String get fdToolPathsHelp =>
      'PATH에서 찾지 못하는 도구는 직접 지정할 수 있습니다. 한 번 지정하면 저장되고 다음 실행에도 쓰입니다. 폴더가 아니라 실행 파일을 고르세요.';

  @override
  String get fdToolPathNotFound => '찾지 못함';

  @override
  String get fdToolPathChoose => '찾아서 지정…';

  @override
  String get fdToolPathAuto => '자동으로';

  @override
  String get fdToolPathCustom => '직접 지정';

  @override
  String get fdToolPathFlutter => 'flutter';

  @override
  String get fdToolPathAdb => 'adb (Android SDK platform-tools)';

  @override
  String get fdHomeDevicesCauses => '기기가 안 보이는 이유일 수 있는 것';

  @override
  String get fdStepsNoDevice =>
      '1. USB 케이블로 폰을 연결합니다 (충전 전용 케이블은 안 됩니다)\n2. 잠금을 풀고, iPhone은 \'이 컴퓨터를 신뢰\', Android는 \'USB 디버깅 허용\'을 누릅니다\n3. 위의 새로 고침을 누릅니다';

  @override
  String get fdHomeThisMac => '이 Mac';

  @override
  String get fdHomeThisPc => '이 PC';

  @override
  String get fdHomeLinkLocal => '이 컴퓨터';

  @override
  String get fdHomePlatformMacos => 'macOS';

  @override
  String get fdHomePlatformWindows => 'Windows';

  @override
  String get fdHintCocoapods => 'CocoaPods가 없어 macOS 앱을 빌드하지 못했습니다';

  @override
  String get fdHintVisualStudio =>
      'Visual Studio의 C++ 데스크톱 개발 구성 요소가 없어 Windows 앱을 빌드하지 못했습니다';

  @override
  String get fdHintRestartApp =>
      '빌드 환경이 아직 준비되지 않아 실패했습니다 (플러그인 링크를 찾지 못함). 앱을 종료하고 다시 실행하면 해결됩니다';

  @override
  String get fdHintStaleBuildCache =>
      '이전 버전의 Visual Studio로 만든 빌드 캐시가 남아 있어 Windows 빌드가 실패했습니다 (Visual Studio를 새 버전으로 바꾼 뒤에 생깁니다). 정리하면 해결됩니다';

  @override
  String get fdStepsStaleBuildCache =>
      '1. 아래 \'정리 후 패키지 다시 받기\'를 누릅니다 (build 폴더를 지우고 패키지를 다시 받습니다)\n2. 다시 빌드합니다';

  @override
  String get fdRestartAppButton => '종료 후 다시 실행';

  @override
  String get fdHomeActionBuildOnly => '빌드만';

  @override
  String get fdHomeActionRunOnly => '실행만';

  @override
  String get fdHomeRunOnlyNeedsBuild => '실행할 release 결과물이 없습니다. 먼저 빌드하세요';

  @override
  String get fdGitTitle => 'Git';

  @override
  String get fdTabGit => 'Git';

  @override
  String get fdTitleMenuTooltip => '최근 프로젝트 · 폴더 열기 · 창 붙이기';

  @override
  String get fdMenuRecent => '최근 프로젝트';

  @override
  String get fdMenuRecentEmpty => '아직 연 프로젝트가 없습니다';

  @override
  String get fdMenuOpenFolder => '다른 폴더 열기…';

  @override
  String get fdMenuDockRight => '화면 오른쪽에 붙이기';

  @override
  String get fdMenuDockLeft => '화면 왼쪽에 붙이기';

  @override
  String get fdGitNotRepo => '이 프로젝트 폴더는 git 저장소가 아닙니다';

  @override
  String get fdGitChipUpToDate => '✓ 최신';

  @override
  String fdGitChipBehind(int count) {
    return '↓ $count개 받을 수 있음';
  }

  @override
  String fdGitChipAhead(int count) {
    return '↑ $count개 앞섬';
  }

  @override
  String get fdGitChipNoUpstream => '추적 브랜치 없음';

  @override
  String get fdGitChipDirty => '● 변경 있음';

  @override
  String get fdGitWorktree => 'Worktree';

  @override
  String get fdGitWorktreeHelp =>
      '다른 worktree를 고르면 그 폴더의 같은 프로젝트를 엽니다. 파일은 바꾸지 않습니다';

  @override
  String get fdGitDetached => '분리된 HEAD';

  @override
  String get fdGitUpToDate => '원격과 같음';

  @override
  String fdGitAhead(int count) {
    return '로컬이 $count개 앞섬';
  }

  @override
  String fdGitBehind(int count) {
    return '원격이 $count개 앞섬';
  }

  @override
  String get fdGitNoUpstream => '추적하는 원격 브랜치 없음';

  @override
  String get fdGitDirty => '커밋하지 않은 변경 있음';

  @override
  String get fdGitNoRemote => '원격 주소 없음';

  @override
  String get fdGitOpenRemote => '브라우저로 원격 저장소 열기';

  @override
  String get fdGitFetch => '가져오기 (fetch)';

  @override
  String get fdGitPull => '받기 (pull)';

  @override
  String get fdGitPullHelp => 'git pull --ff-only — 충돌 없이 앞으로만 합칩니다';

  @override
  String get fdGitPullBlockedDirty => '커밋하지 않은 변경이 있어 받지 않습니다';

  @override
  String get fdGitPullBlockedDiverged => '로컬과 원격이 갈라졌습니다. 터미널에서 병합하세요';

  @override
  String get fdGitPullBlockedNoUpstream => '추적하는 원격 브랜치가 없습니다';

  @override
  String get fdGitPullBlockedUpToDate => '받을 변경이 없습니다 (먼저 가져오기를 누르세요)';

  @override
  String get fdGitFetchDone => '가져왔습니다';

  @override
  String get fdGitPullDone => '받았습니다';

  @override
  String get fdGitFailed =>
      '실패했습니다. 기록 탭에서 출력을 확인하세요. 자격 증명이 필요하면 터미널에서 한 번 로그인해 두세요';

  @override
  String get fdStepsCocoapods =>
      '1. 터미널에서 brew install cocoapods 를 실행합니다\n2. 다시 빌드합니다';

  @override
  String get fdCheckWindowsDevModeOk => 'Windows 개발자 모드 켜짐 (플러그인 링크를 만들 수 있음)';

  @override
  String get fdCheckWindowsDevModeWarn =>
      'Windows 개발자 모드가 꺼져 있습니다 (플러그인 링크를 만들지 못해 빌드가 실패할 수 있음)';

  @override
  String fdCheckVisualStudioOk(String version) {
    return 'Visual Studio $version (C++ 도구 있음)';
  }

  @override
  String get fdCheckVisualStudioFail =>
      'Visual Studio의 \'C++를 사용한 데스크톱 개발\'이 없습니다 (Windows 앱 빌드에 필요)';

  @override
  String get fdStepsWindowsDevMode =>
      '1. Windows 설정을 열고 \'개발자용\'(개발자 설정)을 검색해 엽니다\n2. \'개발자 모드\'를 켭니다\n3. 다시 점검을 누릅니다';

  @override
  String get fdStepsVisualStudio =>
      '1. Visual Studio 2022(Community 가능)를 설치합니다\n2. 설치 관리자에서 \'C++를 사용한 데스크톱 개발\'을 선택합니다\n3. 다시 빌드합니다';

  @override
  String fdBranchChangedWhileRunning(String branch) {
    return '실행 중인 빌드가 있는 동안 브랜치가 $branch(으)로 바뀌었습니다. 빌드는 이전 파일로 계속됩니다.';
  }

  @override
  String get fdDoctorStale => '브랜치가 바뀌었습니다. 이전 브랜치 기준의 점검 결과이니 다시 점검하세요.';

  @override
  String get fdOperationInProgress =>
      '병합·리베이스 등이 진행 중입니다. 충돌 중에는 빌드 결과를 믿을 수 없습니다.';

  @override
  String get statusRunning => '실행 중';

  @override
  String get statusFailed => '실패';

  @override
  String get statusDone => '완료';

  @override
  String get statusAttention => '확인 필요';

  @override
  String statusUnsaved(int count) {
    return '저장 안 함 $count';
  }

  @override
  String statusLineColumn(int line, int column) {
    return '줄 $line, 칸 $column';
  }

  @override
  String statusTerminals(int count) {
    return '터미널 $count';
  }

  @override
  String get sidebarRunner => 'Runner';

  @override
  String get sidebarMoveRight => '사이드바를 오른쪽으로 옮기기';

  @override
  String get sidebarMoveLeft => '사이드바를 왼쪽으로 옮기기';

  @override
  String get panelMoveLeft => '이 패널을 왼쪽으로 옮기기';

  @override
  String get panelMoveRight => '이 패널을 오른쪽으로 옮기기';

  @override
  String get settingsPanelPlaces => '패널 위치';

  @override
  String get settingsPanelPlacesHelp =>
      '패널 머리줄이나 탭을 끌거나 화살표를 눌러 왼쪽과 오른쪽으로 옮깁니다. 편집기와 터미널은 늘 가운데입니다.';

  @override
  String get settingsPanelPlacesReset => '기본 배치로 되돌리기';

  @override
  String get settingsSidebarSide => '사이드바 위치';

  @override
  String get settingsSidebarLeft => '왼쪽';

  @override
  String get settingsSidebarRight => '오른쪽';

  @override
  String get noticesTitle => '알림';

  @override
  String get noticesClear => '모두 지우기';

  @override
  String get noticesEmpty =>
      '아직 알림이 없습니다.\n실패·경고·완료 메시지가 여기에 쌓이고, 앱을 끄면 지워집니다.';

  @override
  String noticesUnread(int count) {
    return '안 읽은 알림 $count';
  }

  @override
  String get noticeFailure => '실패';

  @override
  String get noticeWarning => '경고';

  @override
  String get noticeDone => '완료';

  @override
  String noticeCount(int count) {
    return '$count번';
  }

  @override
  String get noticeShowDetail => '원문 보기';

  @override
  String get noticeHideDetail => '원문 접기';

  @override
  String get noticeRemove => '이 알림 지우기';

  @override
  String get sidebarEmpty => '사이드바에서 볼 패널을 고르세요';

  @override
  String get panelGit => 'Git';

  @override
  String get panelExplorer => '탐색기';

  @override
  String get panelEditor => '편집기';

  @override
  String get panelTerminal => '터미널';

  @override
  String get settingsSectionEditor => '편집기';

  @override
  String get settingsEditorEmbedded => '내장 편집기 사용';

  @override
  String get settingsEditorEmbeddedHelp => '끄면 편집기 패널이 없고 파일은 외부 VS Code로 엽니다.';

  @override
  String startNotARepositoryHasRepos(String path) {
    return '\"$path\"는 git 저장소가 아닙니다. 안에 있는 저장소를 골라 여세요.';
  }

  @override
  String startInitUnsafe(String path) {
    return '\"$path\"는 저장소로 만들지 않는 편이 안전한 위치입니다(홈·바탕화면·문서·시스템 폴더 등). 프로젝트 폴더를 열어 주세요.';
  }

  @override
  String get initRepoTitle => 'git 저장소로 만들까요?';

  @override
  String initRepoBody(String path) {
    return '이 폴더에 새 저장소를 만듭니다:\n$path';
  }

  @override
  String get initRepoCommand => '실행할 명령';

  @override
  String get initRepoGitignore => 'Flutter용 .gitignore 만들기';

  @override
  String get initRepoNoCommit => '첫 커밋은 만들지 않습니다. 변경은 Git & GitHub 칸에서 커밋하세요.';

  @override
  String get initRepoConfirm => '저장소 만들기';

  @override
  String get chooseRepoTitle => '저장소 고르기';

  @override
  String chooseRepoBody(String path) {
    return '\"$path\" 안에 저장소가 여럿 있습니다.';
  }

  @override
  String get explorerRefresh => '트리 새로 고침';

  @override
  String explorerQuickOpenTooltip(String shortcut) {
    return '파일 이름으로 열기 ($shortcut)';
  }

  @override
  String get quickOpenHint => '파일 이름 일부를 입력하세요';

  @override
  String get quickOpenNoMatch => '맞는 파일이 없습니다';

  @override
  String get quickOpenLoading => '파일 목록을 읽는 중…';

  @override
  String get terminalCloseTooltip => '터미널 닫기';

  @override
  String terminalStartError(String error) {
    return '셸을 시작하지 못했습니다: $error';
  }

  @override
  String terminalExited(String shell, int code) {
    return '$shell 종료됨 (코드 $code)';
  }

  @override
  String get terminalRestart => '다시 시작';

  @override
  String get terminalNoShells => '쓸 수 있는 셸을 찾지 못했습니다';

  @override
  String get terminalNew => '새 터미널';

  @override
  String get terminalEmpty => '열린 터미널이 없습니다';

  @override
  String get terminalEmptyHint => '+ 를 눌러 새 터미널을 엽니다';

  @override
  String get settingsSectionTerminal => '터미널';

  @override
  String get settingsTerminalScheme => '터미널 색상 구성표';

  @override
  String get settingsTerminalFontSize => '글자 크기';

  @override
  String get settingsTerminalScrollback => '스크롤백 줄 수';

  @override
  String get settingsTerminalHelp =>
      '새 터미널 탭부터 적용되는 것은 스크롤백뿐이고, 색상 구성표와 글자 크기는 바로 적용됩니다.';

  @override
  String get panelClose => '패널 닫기';

  @override
  String get findNoResults => '결과 없음';

  @override
  String findCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get findToggleReplace => '바꾸기 보기/숨기기';

  @override
  String get findHint => '찾기';

  @override
  String get findMatchCase => '대소문자 구분';

  @override
  String get findRegex => '정규식';

  @override
  String get findPrevious => '이전 (Shift+Enter)';

  @override
  String get findNext => '다음 (Enter)';

  @override
  String get findClose => '찾기 닫기 (Esc)';

  @override
  String get findReplaceHint => '바꿀 내용';

  @override
  String get findReplaceOne => '바꾸기';

  @override
  String get findReplaceAll => '모두 바꾸기';

  @override
  String get editorFileGone => '이 파일이 디스크에서 사라졌습니다.';

  @override
  String get editorFileChanged => '디스크의 파일이 바뀌었습니다. 저장하면 그쪽 수정을 덮어씁니다.';

  @override
  String get editorCloseTab => '탭 닫기';

  @override
  String get editorLeaveAsIs => '그대로 두기';

  @override
  String get editorReloadDiscard => '다시 읽기 (내 수정 버림)';

  @override
  String get editorKeepMine => '내 수정 유지';

  @override
  String editorSavePromptTitle(String name) {
    return '$name 저장할까요?';
  }

  @override
  String get editorSavePromptBody => '저장하지 않은 수정이 있습니다.';

  @override
  String get editorDontSave => '저장 안 함';

  @override
  String get commonSave => '저장';

  @override
  String get editorZoomHint => 'Ctrl+스크롤 또는 Ctrl +/- 로 글자 크기 조절 · 클릭하면 100%';

  @override
  String get editorFoldAll => '모두 접기';

  @override
  String get editorUnfoldAll => '모두 펴기';

  @override
  String messageFileTooLarge(String name) {
    return '2MB보다 큰 파일은 열지 않습니다: $name';
  }

  @override
  String messageNotUtf8Open(String name) {
    return '글자 파일(UTF-8)이 아니라서 열 수 없습니다: $name';
  }

  @override
  String messageReadFailed(String error) {
    return '파일을 읽지 못했습니다: $error';
  }

  @override
  String messageSaveFailed(String error) {
    return '저장하지 못했습니다: $error';
  }

  @override
  String get messageDiskChangedSaveBlocked =>
      '디스크의 파일이 바뀌었습니다. 저장하기 전에 \"다시 읽기\"나 \"내 수정 유지\"를 먼저 고르세요.';

  @override
  String messageChangedNotUtf8(String name) {
    return '$name이(가) 디스크에서 바뀌었지만 글자 파일(UTF-8)이 아니라서 다시 읽지 못했습니다.';
  }

  @override
  String messageChangedReloaded(String name) {
    return '$name이(가) 디스크에서 바뀌어 다시 읽었습니다.';
  }

  @override
  String messageReloadedFromDisk(String name) {
    return '$name을(를) 디스크 내용으로 다시 읽었습니다.';
  }

  @override
  String get messageNotUtf8Reload => '글자 파일(UTF-8)이 아니라서 다시 읽지 못했습니다.';

  @override
  String get languagePlain => '텍스트';

  @override
  String get editorOpenFromExplorer => '탐색기에서 파일을 열면 여기에 나타납니다';

  @override
  String get editorSaveTooltip => '저장 (⌘/Ctrl+S)';

  @override
  String get messageFormatted => '정렬했습니다';

  @override
  String get messageAlreadyFormatted => '이미 정렬되어 있습니다';

  @override
  String get formatNoDart =>
      'dart 명령을 찾을 수 없습니다. Flutter SDK의 bin 폴더가 PATH에 있는지 확인하세요.';

  @override
  String formatTempWriteFailed(String error) {
    return '임시 파일을 쓰지 못했습니다: $error';
  }

  @override
  String get formatFailed => '정렬하지 못했습니다.';

  @override
  String formatFailedDetail(String detail) {
    return '정렬하지 못했습니다: $detail';
  }

  @override
  String formatJsonInvalid(String detail) {
    return 'JSON 문법 오류라 정렬하지 못했습니다: $detail';
  }

  @override
  String get editorFormat => '정렬 (Ctrl+Alt+L)';

  @override
  String get explorerTabFiles => '파일';

  @override
  String get explorerTabProblems => '문제';

  @override
  String explorerProblemsTooltip(String shortcut) {
    return '문제 목록 ($shortcut)';
  }

  @override
  String problemsSummary(int errors, int warnings) {
    return '오류 $errors · 경고 $warnings';
  }

  @override
  String get problemsAnalyzing => '분석하는 중…';

  @override
  String get problemsAnalyze => '다시 분석 (dart analyze)';

  @override
  String get problemsClear => '목록 비우기';

  @override
  String get problemsEmpty =>
      '문제가 없습니다.\n빌드·실행하거나 Dart 파일을 저장하면 오류와 경고가 여기에 나타납니다.';

  @override
  String quickOpenGoToLine(int line) {
    return '$line번째 줄로 가기';
  }

  @override
  String get quickOpenNoSymbols => '맞는 심볼이 없습니다 (# 뒤에 이름을 입력하세요)';

  @override
  String get quickOpenSymbolHint => '파일 이름 · @ 이 파일의 심볼 · # 프로젝트 심볼 · : 줄 번호';

  @override
  String messageNoDefinition(String word) {
    return '\'$word\'의 정의를 찾지 못했습니다';
  }

  @override
  String get messageNoDefinitionHere => '커서 자리에 찾을 이름이 없습니다';

  @override
  String get messageNoCompanion => '짝 파일이 없습니다 (axaml ↔ cs, 코드 ↔ 테스트, 헤더 ↔ 구현)';

  @override
  String get messageNoChanges => '마지막 커밋 이후 바뀐 곳이 없습니다';

  @override
  String messageRenamed(String name, int count, int files) {
    return '\'$name\'(으)로 바꿨습니다: $count곳, 파일 $files개 (열린 탭은 저장 전)';
  }

  @override
  String get messageRenameUnavailable =>
      '이 자리는 이름을 바꿀 수 없습니다 (언어 서버가 없거나 바꿀 이름이 아닙니다)';

  @override
  String messageRenameFailed(String error) {
    return '이름 바꾸기 중 파일을 쓰지 못했습니다: $error';
  }

  @override
  String get settingsLanguageServers => '언어 서버 사용';

  @override
  String get settingsLanguageServersNote =>
      'Dart·C#·TypeScript 언어 서버로 입력하는 동안 오류 표시, 정의로 이동, 호버, 코드 완성(Ctrl+Space), 이름 바꾸기(F2)를 합니다. 서버는 그 언어의 칸이 보일 때 처음 파일을 열면 뜹니다.';

  @override
  String get renameTitle => '이름 바꾸기';

  @override
  String get renameHint => '새 이름';

  @override
  String get renameGo => '바꾸기';

  @override
  String lspReady(String name) {
    return '$name 언어 서버 준비됨';
  }

  @override
  String lspStarting(String name) {
    return '$name 언어 서버를 띄우는 중…';
  }

  @override
  String lspFailed(String name, String error) {
    return '$name 언어 서버가 멈췄습니다: $error';
  }

  @override
  String lspMissing(String name, String hint) {
    return '$name 언어 서버가 없습니다. 설치: $hint';
  }

  @override
  String lspMissingShort(String name) {
    return '$name 서버 없음';
  }

  @override
  String get settingsSectionLanguageServers => '언어 서버';

  @override
  String get lspSetupIntro =>
      '에디터의 오류 표시·정의로 이동·완성·이름 바꾸기에 쓰는 서버입니다. 지금 열린 프로젝트의 칸이 쓰는 서버만 보입니다. 앱은 직접 설치하지 않습니다 — 명령을 복사하거나 터미널에서 실행하세요.';

  @override
  String get lspSetupNone =>
      '언어 서버를 쓰는 칸이 없습니다. Flutter·Avalonia·Node 프로젝트를 열면 여기에 나옵니다.';

  @override
  String get lspSetupDisabled => '편집기 설정의 \"언어 서버 사용\"이 꺼져 있어 서버를 띄우지 않습니다.';

  @override
  String get lspSetupRecheck => '다시 확인';

  @override
  String get lspSetupRecheckTooltip => '서버를 다시 띄우고 설치 상태를 다시 봅니다';

  @override
  String get lspSetupChecking => '확인하는 중…';

  @override
  String get lspSetupReadyChip => '쓸 수 있음';

  @override
  String get lspSetupMissingChip => '설치 필요';

  @override
  String get lspSetupRunning => '실행 중';

  @override
  String get lspSetupStarting => '띄우는 중';

  @override
  String lspSetupFailed(String error) {
    return '멈춤: $error';
  }

  @override
  String get lspSetupToolMissing => '없음';

  @override
  String get lspSetupToolOptional => '없음 (필요 없음)';

  @override
  String get lspSetupBrowse => '실행 파일 직접 지정';

  @override
  String get lspSetupClearPath => '직접 지정 지우기';

  @override
  String get lspSetupCopy => '복사';

  @override
  String get lspSetupCopied => '명령을 복사했습니다';

  @override
  String get lspSetupRunInTerminal => '설치 (터미널에서 실행)';

  @override
  String get lspSetupTerminalUnavailable => '터미널을 열 수 없습니다. 명령을 복사해 직접 실행하세요.';

  @override
  String get lspSetupAfterInstall => '설치가 끝나면 \"다시 확인\"을 누르세요.';

  @override
  String get lspHintDartWithFlutter =>
      'Dart는 Flutter SDK에 들어 있습니다. Flutter를 설치하거나 Flutter SDK의 bin/dart를 직접 지정하세요.';

  @override
  String get lspHintNeedDotnet =>
      '.NET SDK를 먼저 설치하세요 (dotnet.microsoft.com/download).';

  @override
  String lspHintCsharpPinned(String major) {
    return 'csharp-ls 최신판은 .NET 11 SDK가 있어야 설치됩니다. .NET $major SDK에서 도는 마지막 판으로 고정했습니다.';
  }

  @override
  String lspHintDotnetTooOld(String major) {
    return '.NET $major SDK에서 도는 csharp-ls가 없습니다. .NET 8 이상을 설치하세요.';
  }

  @override
  String get lspHintDotnetPathWarning =>
      '설치할 때 \"도구 디렉터리가 PATH에 없습니다\" 경고가 나와도 괜찮습니다. 앱이 그 폴더를 직접 찾습니다.';

  @override
  String get lspHintNeedNode => 'Node.js를 먼저 설치하세요 (nodejs.org).';

  @override
  String get lspHintTsNative =>
      'TypeScript 7부터는 언어 서버가 들어 있어(tsc --lsp) typescript-language-server가 필요 없습니다.';

  @override
  String get lspHintTsNeedsServer =>
      'TypeScript 6 이하는 typescript-language-server가 따로 있어야 합니다.';

  @override
  String get lspStatusHelp => '눌러서 설치 안내 보기';

  @override
  String get editorCmdDefinition => '정의로 이동';

  @override
  String get editorCmdRename => '이름 바꾸기…';

  @override
  String get editorCmdComplete => '완성 제안';

  @override
  String get editorCmdOutline => '파일 개요…';

  @override
  String get editorCmdCompanion => '짝 파일 열기';

  @override
  String get editorCmdGoToLine => '줄로 가기…';

  @override
  String get editorCmdCut => '잘라내기';

  @override
  String get editorCmdCopy => '복사';

  @override
  String get editorCmdPaste => '붙여넣기';

  @override
  String get editorCmdSelectAll => '모두 선택';

  @override
  String get editorCmdFind => '찾기';

  @override
  String get editorCmdReplace => '바꾸기';

  @override
  String get editorCmdComment => '주석 토글';

  @override
  String get editorCmdDuplicate => '아래로 줄 복제';

  @override
  String get editorCmdDuplicateUp => '위로 줄 복제';

  @override
  String get editorCmdMoveUp => '줄 위로 옮기기';

  @override
  String get editorCmdMoveDown => '줄 아래로 옮기기';

  @override
  String get editorCmdFormat => '파일 정렬';

  @override
  String get editorCmdNextChange => '다음 바뀐 곳';

  @override
  String get editorCmdPreviousChange => '이전 바뀐 곳';

  @override
  String get editorCmdShowChange => '이 줄의 바뀐 내용 보기';

  @override
  String get editorWhySaveFirst => '저장 후 사용';

  @override
  String get editorWhyNoServer => '언어 서버 없음';

  @override
  String get editorWhyNoChanges => '바뀐 곳 없음';

  @override
  String get editorWhyNotChangedLine => '바뀐 줄이 아님';

  @override
  String get editorWhyNoCompanion => '짝 파일 없음';

  @override
  String get editorWhyNoComment => '이 형식은 주석 없음';

  @override
  String get editorWhyNoFormat => 'Dart·JSON만 가능';

  @override
  String editorOutlineTooltip(String shortcut) {
    return '파일 개요 ($shortcut)';
  }

  @override
  String editorCompanionTooltip(String shortcut) {
    return '짝 파일 열기 ($shortcut)';
  }

  @override
  String editorDefinitionsTitle(String word, int count) {
    return '\'$word\' 정의 $count곳';
  }

  @override
  String changePeekTitle(int line, int index, int count) {
    return '$line번째 줄의 바뀐 곳 ($index/$count)';
  }

  @override
  String get changePrev => '이전';

  @override
  String get changeNext => '다음';

  @override
  String get changeRevert => '되돌리기';

  @override
  String get settingsHotReloadOnSave => '저장하면 hot reload';

  @override
  String get settingsHotReloadOnSaveNote =>
      'Flutter Runner에서 flutter run이 도는 동안 그 프로젝트의 Dart 파일을 저장하면 hot reload 합니다.';

  @override
  String get settingsAnalyzeOnSave => '저장하면 분석';

  @override
  String get settingsAnalyzeOnSaveNote =>
      'Dart 파일을 저장하면 그 프로젝트를 dart analyze 해서 문제 목록과 줄 표시를 새로 합니다.';

  @override
  String get editorGoToLineTitle => '줄로 가기';

  @override
  String editorGoToLineHint(int total) {
    return '줄 번호 또는 줄:칸 (1–$total)';
  }

  @override
  String get editorGoToLineGo => '이동';

  @override
  String get editorGoToLineInvalid => '줄 번호를 숫자로 넣으세요 (예: 42 또는 42:7)';

  @override
  String get explorerTabSearch => '검색';

  @override
  String explorerSearchTooltip(String shortcut) {
    return '프로젝트에서 찾기 ($shortcut)';
  }

  @override
  String get searchQueryHint => '프로젝트에서 찾기';

  @override
  String get searchReplaceHint => '바꿀 글';

  @override
  String get searchMatchCase => '대소문자 구분';

  @override
  String get searchWholeWord => '단어 단위';

  @override
  String get searchRegex => '정규식 (\$1로 그룹 참조)';

  @override
  String get searchToggleReplace => '바꾸기 보이기/숨기기';

  @override
  String get searchReplaceAll => '모두 바꾸기';

  @override
  String get searchReplaceConfirmTitle => '모두 바꿀까요?';

  @override
  String searchReplaceConfirmBody(int count, int files, String replacement) {
    return '$files개 파일의 $count곳을 \"$replacement\"(으)로 바꿉니다.\n\n에디터에 열린 파일은 편집기 글만 바뀌고(저장 전, 실행 취소 가능), 열리지 않은 파일은 디스크에 바로 저장됩니다.';
  }

  @override
  String searchReplaceDone(int count, int files) {
    return '$files개 파일에서 $count곳을 바꿨습니다';
  }

  @override
  String searchReplaceSkipped(int n, String names) {
    return '바꾸지 못한 파일 $n개: $names';
  }

  @override
  String get searchSearching => '찾는 중…';

  @override
  String searchInvalidRegex(String error) {
    return '정규식이 올바르지 않습니다: $error';
  }

  @override
  String get searchNoResults => '찾은 것이 없습니다';

  @override
  String searchSummary(int count, int files) {
    return '$files개 파일에서 $count개';
  }

  @override
  String searchTruncated(int count) {
    return '결과가 많아 처음 $count개만 보입니다';
  }

  @override
  String get editorEdit => '편집';

  @override
  String get editorPreview => '보기';

  @override
  String markdownImage(String alt) {
    return '(이미지: $alt)';
  }

  @override
  String get markdownImageUnavailable => '(이미지를 불러올 수 없습니다)';

  @override
  String get settingsFormatOnSave => '저장할 때 자동 정렬';

  @override
  String get settingsFormatOnSaveNote =>
      'Dart, JSON, ARB 파일을 저장하기 직전에 정렬합니다. 문법 오류가 있어 정렬하지 못해도 저장은 그대로 됩니다.';

  @override
  String get settingsIndentGuides => '들여쓰기 선';

  @override
  String get settingsIndentGuidesNote =>
      '들여쓴 줄마다 깊이별로 색이 다른 세로선을 그어 짝을 맞춰 볼 수 있게 합니다. 고정폭 글꼴에서 정확합니다.';

  @override
  String get panelResizeHandle => '패널 너비 조절 (두 번 누르면 기본 너비)';

  @override
  String get messageHeadChangedPrefix => '브랜치가 바뀌어 열린 파일을 정리했습니다';

  @override
  String messageHeadReloaded(int count) {
    return '다시 읽음 $count개';
  }

  @override
  String messageHeadClosed(int count) {
    return '이 브랜치에 없어 닫은 탭 $count개';
  }

  @override
  String messageHeadKept(int count) {
    return '고치던 중이라 그대로 둔 파일 $count개 (탭의 배너에서 고르세요)';
  }

  @override
  String get quitUnsavedTitle => '저장하지 않은 수정이 있습니다';

  @override
  String quitUnsavedBody(int count, String names) {
    return '$count개 파일에 저장하지 않은 수정이 있습니다: $names';
  }

  @override
  String get quitSaveAndExit => '모두 저장하고 종료';

  @override
  String get quitDiscardAndExit => '저장하지 않고 종료';

  @override
  String get quitSaveFailed => '저장하지 못한 파일이 있어 종료를 취소했습니다';

  @override
  String get dockAvaloniaTitle => 'Avalonia Runner';

  @override
  String get avShape => 'Avalonia 앱';

  @override
  String get avNoSolution => '솔루션 없음';

  @override
  String avReadFailed(String reason) {
    return '프로젝트 파일을 읽지 못했습니다: $reason';
  }

  @override
  String get avTabRun => '실행';

  @override
  String get avTabLog => '기록';

  @override
  String get avActionLabel => '동작';

  @override
  String get avAppLabel => '실행 프로젝트';

  @override
  String get avActionRun => '실행';

  @override
  String get avActionBuild => '빌드';

  @override
  String get avActionTest => '테스트';

  @override
  String get avActionPublishAot => 'AOT 게시';

  @override
  String get avActionAotRun => 'AOT 게시 후 실행';

  @override
  String get avActionPublishAotShort => 'AOT';

  @override
  String get avActionAotRunShort => 'AOT 실행';

  @override
  String get avActionClean => '정리';

  @override
  String get avOptionsTitle => '옵션';

  @override
  String get avOptDebug => 'Debug 로 빌드 (끄면 Release)';

  @override
  String get avRidField => '런타임 식별자 (비우면 이 컴퓨터용)';

  @override
  String get avAotDirField => 'AOT 게시 폴더';

  @override
  String get avExtraArgs => '추가 인자';

  @override
  String get avCommandsTitle => '실행할 명령';

  @override
  String get avStepDotnet => 'dotnet';

  @override
  String get avStepLaunch => '앱 실행';

  @override
  String get avStop => '중지';

  @override
  String get avCancel => '취소';

  @override
  String get avPathNote =>
      'AOT 링크가 vswhere 를 찾도록 PATH 에 Visual Studio Installer 폴더를 더해 실행합니다.';

  @override
  String get avBlockNoApp => '이 폴더에서 실행할 Avalonia 앱 프로젝트(csproj)를 찾지 못했습니다.';

  @override
  String get avBlockNoSolution =>
      '테스트는 솔루션 파일(.slnx/.sln)이 있는 폴더에서만 돌릴 수 있습니다.';

  @override
  String get avHintAotLinker =>
      'NativeAOT 링크 도구를 찾지 못했습니다. Visual Studio 의 “C++를 사용한 데스크톱 개발”을 설치하고, vswhere.exe 가 있는 폴더를 PATH 나 도구 경로에 넣으세요.';

  @override
  String get avHintSdk =>
      '설치된 .NET SDK 가 이 프로젝트가 요구하는 버전과 맞지 않습니다. global.json 과 `dotnet --list-sdks` 를 확인하세요.';

  @override
  String get avHintFileLocked =>
      '다른 프로세스가 출력 파일을 쓰고 있습니다. 이미 실행 중인 앱을 닫고 다시 해 보세요.';

  @override
  String get avHintRestore => 'NuGet 패키지를 내려받지 못했습니다. 네트워크를 확인하고 다시 해 보세요.';

  @override
  String get avHintRid =>
      '런타임 식별자(RID)가 맞지 않습니다. 옵션에서 이 컴퓨터에 맞는 값(예: win-x64, osx-arm64)을 지정하세요.';

  @override
  String avHintMissingCommand(String name) {
    return '“$name”을(를) 찾지 못했습니다. .NET SDK 가 설치되어 있는지 확인하거나 도구 경로에서 지정하세요.';
  }

  @override
  String get avChecksTitle => '환경 점검';

  @override
  String get avChecksStale => '브랜치가 바뀌었습니다 — 다시 점검하세요.';

  @override
  String get avRecheck => '다시 점검';

  @override
  String avCheckDotnetOk(String version) {
    return '.NET SDK $version';
  }

  @override
  String get avCheckDotnetFail => '.NET SDK 를 찾지 못했습니다 (dotnet)';

  @override
  String avCheckProjectOk(String count) {
    return 'Avalonia 앱 프로젝트 $count개';
  }

  @override
  String get avCheckProjectFail => 'Avalonia 앱 프로젝트를 찾지 못했습니다';

  @override
  String avCheckSolutionOk(String name) {
    return '솔루션 $name';
  }

  @override
  String get avCheckSolutionWarn => '솔루션 파일이 없어 테스트를 돌릴 수 없습니다';

  @override
  String get avCheckAotOk => 'AOT 링크 도구(vswhere)를 쓸 수 있습니다';

  @override
  String get avCheckAotWarn =>
      'vswhere.exe 를 찾지 못했습니다 — AOT 게시가 링크에서 실패할 수 있습니다';

  @override
  String avSummaryRunning(String action) {
    return '$action 중…';
  }

  @override
  String avSummaryFailed(String action) {
    return '$action 실패';
  }

  @override
  String avSummaryDone(String action) {
    return '$action 완료';
  }

  @override
  String get dockNodeTitle => 'Node Runner';

  @override
  String ndReadFailed(String reason) {
    return 'package.json을 읽지 못했습니다: $reason';
  }

  @override
  String get ndTabRun => '실행';

  @override
  String get ndTabLog => '기록';

  @override
  String ndPmChosen(String pm) {
    return '$pm (직접 고름)';
  }

  @override
  String ndPmLockfile(String pm, String file) {
    return '$pm — $file';
  }

  @override
  String ndPmField(String pm) {
    return '$pm — packageManager 필드';
  }

  @override
  String ndPmDefault(String pm) {
    return '$pm (기본)';
  }

  @override
  String get ndActionRun => '실행';

  @override
  String get ndActionBuild => '빌드';

  @override
  String get ndActionPackage => '패키징';

  @override
  String get ndActionTest => '테스트';

  @override
  String get ndActionLint => '점검';

  @override
  String get ndActionInstall => '설치';

  @override
  String get ndActionLabel => '동작';

  @override
  String ndScriptsTitle(String count) {
    return '스크립트 $count개';
  }

  @override
  String get ndScriptSearch => '스크립트 검색';

  @override
  String get ndRoleGuessed => '명령 내용으로 짐작한 역할입니다';

  @override
  String get ndHooks => 'pre·post 포함';

  @override
  String get ndRunScript => '이 스크립트 실행';

  @override
  String get ndOptionsTitle => '옵션';

  @override
  String get ndPmFieldLabel => '패키지 매니저';

  @override
  String get ndPmAuto => '자동';

  @override
  String get ndExtraArgs => '추가 인자';

  @override
  String get ndCommandsTitle => '실행할 명령';

  @override
  String ndEnvRemoved(String names) {
    return '환경에서 뺀 변수: $names';
  }

  @override
  String get ndStop => '중지';

  @override
  String get ndCancel => '취소';

  @override
  String get ndInstallNeededBanner =>
      '의존성 설치가 필요합니다 (node_modules가 없거나 잠금 파일보다 오래됨). 자동으로 설치하지는 않습니다.';

  @override
  String ndDroppedTarget(String name) {
    return '저장해 둔 스크립트 “$name”이(가) 이 브랜치에 없어 기본 스크립트로 바꿨습니다.';
  }

  @override
  String get ndBlockNoScript => '실행할 스크립트가 없습니다.';

  @override
  String get ndBlockReadFailed => 'package.json을 읽지 못해 실행할 수 없습니다.';

  @override
  String get ndOpenOutputFolder => '산출물 폴더 열기';

  @override
  String ndOpenUrl(String url) {
    return '$url 열기';
  }

  @override
  String get ndHintToolMissing =>
      'npm·pnpm·yarn·bun 또는 node를 찾지 못했습니다. Node.js가 설치되어 있는지 확인하고, 설정의 도구 경로에서 node를 지정하세요.';

  @override
  String get ndHintElectronInstall =>
      'Electron 바이너리가 설치되지 않았습니다. node_modules/electron 폴더를 지우고 설치를 다시 하세요.';

  @override
  String get ndHintMissingModules =>
      'node_modules가 없거나 불완전합니다. 의존성을 설치한 뒤 다시 시도하세요.';

  @override
  String get ndHintPortInUse => '포트가 이미 사용 중입니다. 같은 서버를 끄거나 포트를 바꾸는 인자를 추가하세요.';

  @override
  String get ndHintOpenssl =>
      '오래된 webpack과 새 Node의 조합 문제입니다. Node를 낮추거나 NODE_OPTIONS=--openssl-legacy-provider 로 실행하세요.';

  @override
  String get ndHintEngine =>
      '현재 Node 버전이 package.json의 engines.node와 맞지 않습니다. 점검 탭에서 확인하세요.';

  @override
  String get ndHintSymlink =>
      'Windows에서 심볼릭 링크를 만들 수 없습니다. 개발자 모드를 켜거나 관리자 권한으로 실행하세요.';

  @override
  String get ndHintPermission => '쓰기 권한이 없습니다. 전역 설치를 시도하지 않았는지 확인하세요.';

  @override
  String ndHintMissingCommand(String name) {
    return '“$name”을(를) 찾지 못했습니다. Node.js가 설치되어 있는지 확인하거나 도구 경로에서 지정하세요.';
  }

  @override
  String get ndChecksTitle => '환경 점검';

  @override
  String get ndChecksStale => '브랜치가 바뀌었습니다 — 다시 점검하세요.';

  @override
  String get ndRecheck => '다시 점검';

  @override
  String ndCheckNodeOk(String version) {
    return 'Node $version';
  }

  @override
  String get ndCheckNodeFail => 'Node(node)를 찾지 못했습니다';

  @override
  String ndCheckReqOk(String value, String source) {
    return 'Node 버전이 $source의 요구($value)에 맞습니다';
  }

  @override
  String ndCheckReqWarn(String value, String source) {
    return 'Node 버전이 $source의 요구($value)와 다릅니다 — nvm·fnm·volta를 쓰면 터미널에서 연 앱만 그 버전을 씁니다';
  }

  @override
  String ndCheckManagerOk(String pm, String version) {
    return '$pm $version';
  }

  @override
  String ndCheckManagerFail(String pm) {
    return '$pm을(를) 찾지 못했습니다 (pnpm·yarn은 corepack enable 로 켤 수 있습니다)';
  }

  @override
  String ndCheckFieldOk(String value) {
    return 'packageManager 필드($value)와 같습니다';
  }

  @override
  String ndCheckFieldWarn(String value) {
    return 'packageManager 필드($value)와 쓰는 매니저가 다릅니다';
  }

  @override
  String ndCheckLockfilesWarn(String files) {
    return '잠금 파일이 여러 개입니다: $files';
  }

  @override
  String get ndCheckModulesOk => 'node_modules가 최신입니다';

  @override
  String get ndCheckModulesMissing => 'node_modules가 없습니다 — 설치가 필요합니다';

  @override
  String get ndCheckModulesStale =>
      'node_modules가 잠금 파일보다 오래되었습니다 — 설치가 필요할 수 있습니다';

  @override
  String get ndCheckElectronEnv =>
      'ELECTRON_RUN_AS_NODE가 설정되어 있습니다 — 실행할 때 자식 환경에서 뺍니다';

  @override
  String get ndCheckElectronBinOk => 'Electron 바이너리가 있습니다';

  @override
  String get ndCheckElectronBinWarn =>
      'Electron 바이너리가 없습니다 — node_modules/electron을 지우고 다시 설치하세요';

  @override
  String ndCheckProjectFail(String reason) {
    return 'package.json: $reason';
  }

  @override
  String ndSummaryRunning(String name) {
    return '$name 중…';
  }

  @override
  String ndSummaryFailed(String name) {
    return '$name 실패';
  }

  @override
  String get ndSummaryInstallNeeded => '설치 필요';

  @override
  String get settingsUiFont => '글꼴';

  @override
  String settingsFontDefault(String name) {
    return '$name (기본)';
  }

  @override
  String get settingsFontSearchHint => '글꼴 이름을 입력해 찾기';

  @override
  String get settingsEditorFont => '편집기 글꼴';

  @override
  String get settingsEditorFontHelp =>
      '편집기에 쓰는 글꼴입니다. 줄과 글자 열이 맞도록 고정폭 글꼴만 고를 수 있습니다.';

  @override
  String get settingsEditorScheme => '편집기 색상 구성표';

  @override
  String get settingsEditorSchemeHelp =>
      '편집기의 바탕·글자·문법 색입니다. 앱 테마와 다르게 고를 수 있습니다.';

  @override
  String get settingsEditorSchemeFollow => '앱 테마를 따름';

  @override
  String get settingsTextScale => '화면 글자 크기';

  @override
  String get settingsTextScaleReset => '100%로 되돌리기';

  @override
  String get explorerNewFile => '새 파일';

  @override
  String get explorerNewFileTitle => '새 파일 만들기';

  @override
  String get explorerNewFileHint => '파일 이름 (폴더/이름.확장자 도 가능)';

  @override
  String explorerNewFileBase(String dir) {
    return '만들 위치: $dir';
  }

  @override
  String get explorerNewFileCreate => '만들기';

  @override
  String get explorerNewFileExists => '이미 있는 파일입니다.';

  @override
  String get explorerNewFileInvalid =>
      '이름이 올바르지 않습니다. 저장소 밖이거나 쓸 수 없는 글자가 있습니다.';

  @override
  String explorerNewFileFailed(String error) {
    return '파일을 만들지 못했습니다: $error';
  }

  @override
  String get bdStepPackage => '패키지 올리기';

  @override
  String get bdMethodTitle => '패키지 만드는 곳';

  @override
  String get bdMethodLocal => '이 컴퓨터';

  @override
  String get bdMethodCi => 'GitHub CI';

  @override
  String get bdMethodLocalWhy =>
      '초안 릴리스를 만들고 이 컴퓨터에서 패키지를 만들어 올립니다. macOS와 Windows에서 각각 올린 뒤 게시합니다.';

  @override
  String bdMethodCiManual(String file) {
    return '태그를 push한 뒤 앱이 $file을(를) 실행합니다. CI가 모든 OS의 패키지를 만들어 릴리스를 게시합니다.';
  }

  @override
  String bdMethodNoScript(String file) {
    return '이 폴더에 $file이(가) 없어 \'이 컴퓨터\'에서 패키지를 만들 수 없습니다. CI도 없으면 앱은 GitHub 릴리스만 만듭니다.';
  }

  @override
  String bdMethodTagRunsCi(String file) {
    return '$file은(는) 태그 push로도 돌아 CI가 릴리스를 만듭니다. 로컬 방식을 쓰려면 tags 트리거를 지우세요.';
  }

  @override
  String get bdCiStart => 'CI 시작';

  @override
  String get bdPackageWhy =>
      '서명·빌드까지 몇 분 걸립니다. 다른 OS는 그 컴퓨터의 Taskbench 릴리스 탭에서 \"이 컴퓨터 패키지 올리기\"를 누르세요 — 새 버전 없이 이 태그로 더합니다.';

  @override
  String get bdReleaseOpenPage => '릴리스 페이지 열기';

  @override
  String get bdReleaseRunInstaller => '설치 파일 실행';

  @override
  String get bdPackageRunning => '패키지를 만들어 올리는 중 — 출력은 명령 로그에서 볼 수 있습니다.';

  @override
  String get bdPackageBuild => '만들어 올리기';

  @override
  String get bdPackageKeepDraft => '초안으로 두고 마치기';

  @override
  String get bdPackageMenu => '패키지 만들어 올리기';

  @override
  String bdPackageConfirmTitle(String tag) {
    return '$tag에 이 컴퓨터의 패키지를 올릴까요?';
  }

  @override
  String get bdDonePackageUploaded => '패키지를 올렸습니다';

  @override
  String bdOsOptional(String os) {
    return '$os (선택)';
  }

  @override
  String bdPackageUploadedHere(String os, String missing) {
    return '$os 패키지는 올라갔습니다. 남은 OS: $missing. 초안으로 두고 마친 뒤 그 컴퓨터에서 올리세요.';
  }

  @override
  String get bdPackageAllUploaded => '필수 OS 패키지가 모두 올라갔습니다. 초안을 게시하세요.';

  @override
  String get bdOsUploaded => '올라감';

  @override
  String get bdOsNotUploaded => '아직 없음';

  @override
  String bdAddPackageTitle(String tag) {
    return '$tag — OS별 패키지';
  }

  @override
  String get bdAddPackageWhy =>
      '버전·태그는 이미 있습니다. 다른 OS는 새 버전 없이 이 태그로 패키지만 만들어 더합니다. Linux는 없어도 됩니다.';

  @override
  String bdAddPackageThisOs(String os) {
    return '이 컴퓨터($os) 패키지 올리기';
  }

  @override
  String bdAddPackageAgain(String os) {
    return '$os 패키지 다시 올리기';
  }

  @override
  String bdPackageConfirmInPlace(String tag) {
    return '지금 체크아웃이 $tag와(과) 같아 여기서 바로 만듭니다. 같은 이름의 파일이 이미 있으면 덮어씁니다.';
  }

  @override
  String bdPackageConfirmWorktree(String tag) {
    return '지금 체크아웃이 $tag와(과) 다릅니다. 임시 폴더에 $tag를 꺼내 거기서 만든 뒤 지웁니다 — 지금 브랜치와 변경은 그대로입니다. 처음부터 빌드하므로 더 오래 걸립니다. 같은 이름의 파일이 이미 있으면 덮어씁니다.';
  }

  @override
  String bdPackageTagMissing(String tag) {
    return '태그 $tag를 찾을 수 없습니다. 원격에 올라가 있는지 확인하세요.';
  }

  @override
  String get bdPublishIncompleteTitle => '아직 올라가지 않은 OS가 있습니다';

  @override
  String bdPublishIncompleteMessage(String missing) {
    return '$missing 패키지가 없습니다. 그래도 게시할까요? 게시한 뒤에도 패키지를 더할 수 있습니다.';
  }

  @override
  String get bdToolsTitle => '이 컴퓨터에 필요한 것';

  @override
  String get bdToolsReady => '이 컴퓨터는 패키징 준비가 됐습니다';

  @override
  String get bdToolsChecking => '패키징 준비물을 확인하는 중';

  @override
  String get bdToolFlutter =>
      'Flutter가 PATH에 없습니다. docs.flutter.dev/get-started/install 을 따라 설치하세요.';

  @override
  String get bdToolGh => 'GitHub CLI(gh)가 없습니다.';

  @override
  String get bdToolGhAuth => 'gh에 로그인하지 않았습니다.';

  @override
  String get bdToolPython => 'Python이 없어 README 점검을 건너뜁니다. (선택)';

  @override
  String get bdToolXcode => 'Xcode가 없거나 선택되지 않았습니다. App Store에서 설치한 뒤 실행하세요.';

  @override
  String get bdToolCocoapods => 'CocoaPods가 없습니다.';

  @override
  String get bdToolCreateDmg => 'create-dmg가 없습니다. DMG를 만드는 데 씁니다.';

  @override
  String get bdToolDeveloperId =>
      '키체인에 \"Developer ID Application\" 인증서가 없습니다. Xcode → Settings → Accounts → Manage Certificates에서 만들거나 .p12를 가져오세요.';

  @override
  String get bdToolNotary =>
      '공증 정보가 저장돼 있지 않습니다(또는 네트워크 연결 없음). <...>를 채워 터미널에서 실행하세요. 앱 암호를 물어봅니다.';

  @override
  String get bdToolVisualStudio =>
      'Visual Studio의 \"C++를 사용한 데스크톱 개발\" 구성 요소가 없습니다.';

  @override
  String get bdToolInnoSetup => 'Inno Setup 6이 없습니다. 설치 프로그램을 만드는 데 씁니다.';

  @override
  String get bdToolLinux => 'Linux 데스크톱 빌드 도구가 없습니다.';

  @override
  String get bdMethodPublicRepo =>
      '공개 저장소라 GitHub Actions가 무료입니다. 기본은 GitHub CI입니다.';

  @override
  String get bdMethodPublicNoWorkflow =>
      '공개 저장소지만 릴리스 워크플로가 없어 이 컴퓨터에서 만듭니다. publish 입력이 있는 release.yml을 넣으면 CI를 씁니다.';

  @override
  String get bdMethodPrivateRepo => '비공개 저장소라 Actions 시간이 차감됩니다. 기본은 이 컴퓨터입니다.';

  @override
  String bdNoReleaseTitle(String tag) {
    return '$tag — 릴리스 없음';
  }

  @override
  String get bdNoReleaseLocal =>
      '태그는 있는데 GitHub 릴리스가 없습니다. 패키지를 올리면 초안 릴리스가 만들어집니다. 새 버전은 만들지 않습니다.';

  @override
  String get bdNoReleaseCi =>
      '태그는 있는데 GitHub 릴리스가 없습니다. CI를 실행하면 모든 OS의 패키지를 만들어 게시합니다.';

  @override
  String get bdNoReleaseCiRunning => '이 태그의 CI가 도는 중입니다. 끝나면 릴리스가 게시됩니다.';

  @override
  String bdCiReleaseConfirmTitle(String tag) {
    return '$tag을(를) CI로 릴리스할까요?';
  }

  @override
  String bdCiReleaseConfirmMessage(String file) {
    return '$file을(를) 실행합니다. 모든 빌드가 성공하면 릴리스가 바로 공개됩니다.';
  }

  @override
  String bdDoneCiRelease(String tag) {
    return '$tag CI 릴리스를 시작했습니다';
  }

  @override
  String get bdRetagMenu => '같은 버전으로 다시 릴리스';

  @override
  String bdRetagConfirmTitle(String tag) {
    return '$tag을(를) 현재 커밋으로 다시 태그할까요?';
  }

  @override
  String bdRetagMessage(String from, String to, String ref) {
    return '게시된 적 없는 초안이라 태그를 옮길 수 있습니다.\n\n$from → $to ($ref)\n\n원격·로컬 태그를 지우고 새 커밋에 다시 달아 푸시합니다. 초안 릴리스와 올려 둔 파일은 그대로 둡니다. 원격 태그 삭제와 푸시는 되돌릴 수 없습니다.';
  }

  @override
  String get bdRetagConfirm => '지우고 다시 태그';

  @override
  String bdDoneRetag(String tag) {
    return '$tag을(를) 현재 커밋에 다시 달았습니다';
  }

  @override
  String bdRetagPublished(String tag) {
    return '$tag은(는) 이미 게시된 릴리스라 태그를 옮길 수 없습니다. 다음 번호로 새로 릴리스하세요.';
  }

  @override
  String get bdRetagNoGithub =>
      'GitHub 저장소와 gh 로그인이 있어야 릴리스가 게시된 적 있는지 확인할 수 있습니다.';

  @override
  String bdRetagUnknown(String tag) {
    return '$tag 릴리스 상태를 확인하지 못해 막았습니다. 네트워크와 gh 로그인을 확인하고 다시 해 보세요.';
  }

  @override
  String bdRetagTagMissing(String tag) {
    return '$tag 태그가 로컬에도 원격에도 없습니다.';
  }

  @override
  String bdRetagTargetMissing(String ref) {
    return '옮길 커밋($ref)을 찾지 못했습니다.';
  }

  @override
  String bdRetagAlreadyThere(String tag, String ref) {
    return '$tag은(는) 이미 현재 커밋($ref)에 있어 옮길 필요가 없습니다.';
  }

  @override
  String get bdRetagAssetsHeader => '초안에 남는 파일:';

  @override
  String get bdRetagAssetsNone => '초안에 올려 둔 파일이 없습니다.';

  @override
  String get bdRetagAssetsUnknown =>
      '초안에 올려 둔 파일을 확인하지 못했습니다. 파일은 지워지지 않지만, 어느 OS가 올라가 있고 어느 것을 다시 올려야 하는지는 알 수 없습니다.';

  @override
  String bdRetagAssetsRedo(String os) {
    return '남아 있는 설치 파일은 옛 커밋으로 만든 것일 수 있습니다. $os는 각 컴퓨터에서 새 태그로 다시 패키징해 올리세요 — 같은 이름은 덮어씁니다.';
  }

  @override
  String get bdRetagChecksumNote => '체크섬 파일은 OS별 줄이 다시 올릴 때 갱신됩니다.';

  @override
  String bdDoneRetagRedo(String tag, String os) {
    return '$tag을(를) 현재 커밋에 다시 달았습니다. 다시 올려야 할 OS: $os';
  }

  @override
  String bdPackageTagFetchFailed(String tag, String detail) {
    return '원격의 $tag 태그를 받지 못해 멈췄습니다. 이 컴퓨터의 옛 태그로 만들면 옛 코드가 올라갈 수 있습니다. 네트워크와 원격에 태그가 있는지 확인하세요.\n$detail';
  }

  @override
  String bdPackageTagUpdated(String tag, String from, String to) {
    return '이 컴퓨터의 $tag가 원격과 달라 원격에 맞췄습니다 ($from → $to). 다시 태그된 릴리스입니다.';
  }

  @override
  String get bdRetagAssetsStale =>
      '남아 있는 설치 파일은 옛 커밋으로 만든 것일 수 있습니다. 올릴 OS가 있으면 각 컴퓨터에서 새 태그로 다시 패키징하세요 — 같은 이름은 덮어씁니다.';

  @override
  String editorUntitled(int n) {
    return '제목 없음 $n';
  }

  @override
  String get explorerSaveAsTitle => '새 파일 저장';

  @override
  String get explorerSaveAsHint => '저장할 파일 이름 (폴더/이름.확장자 도 가능)';

  @override
  String get explorerMenuOpen => '열기';

  @override
  String get explorerMenuNewFile => '새 파일…';

  @override
  String get explorerMenuNewFolder => '새 폴더…';

  @override
  String get explorerMenuRename => '이름 바꾸기';

  @override
  String get explorerMenuCopy => '복사';

  @override
  String get explorerMenuCut => '잘라내기';

  @override
  String get explorerMenuPaste => '붙여넣기';

  @override
  String get explorerMenuDelete => '삭제';

  @override
  String get explorerMenuCopyPath => '경로 복사';

  @override
  String get explorerMenuReveal => '파일 관리자에서 보기';

  @override
  String get explorerRenameTitle => '이름 바꾸기';

  @override
  String get explorerRenameConfirm => '바꾸기';

  @override
  String get explorerNewFolderTitle => '새 폴더 만들기';

  @override
  String get explorerNewFolderHint => '폴더 이름 (상위/하위 도 가능)';

  @override
  String get explorerNameInvalid => '이름이 올바르지 않습니다. 비어 있거나 쓸 수 없는 글자가 있습니다.';

  @override
  String get explorerNameExists => '같은 이름이 이미 있습니다.';

  @override
  String explorerDeleteTitle(String name) {
    return '$name 삭제';
  }

  @override
  String get explorerDeleteTrashBody => '휴지통으로 옮깁니다.';

  @override
  String get explorerDeleteForeverBody => '휴지통을 쓸 수 없어 완전히 삭제됩니다. 되돌릴 수 없습니다.';

  @override
  String get explorerDeleteFolderNote => '폴더 안의 모든 파일도 함께 삭제됩니다.';

  @override
  String get explorerDeleteDirtyNote =>
      '열려 있는 파일에 저장하지 않은 수정이 있습니다. 탭은 남고 저장하면 파일이 다시 만들어집니다.';

  @override
  String get explorerDeleteConfirm => '삭제';

  @override
  String get explorerConflictTitle => '같은 이름이 이미 있습니다';

  @override
  String explorerConflictBody(String dir, String name) {
    return '$dir 에 $name 이(가) 이미 있습니다. 어떻게 할까요?';
  }

  @override
  String get explorerConflictReplace => '바꾸기';

  @override
  String get explorerConflictKeepBoth => '둘 다 두기';

  @override
  String get explorerIntoSelf => '폴더를 자기 자신 안으로 옮기거나 복사할 수 없습니다.';

  @override
  String get explorerSourceMissing => '원본을 찾을 수 없습니다.';

  @override
  String explorerOpFailed(String error) {
    return '작업하지 못했습니다: $error';
  }

  @override
  String get ghAdminTitle => 'GitHub 관리';

  @override
  String get ghAdminStorage => '저장 공간';

  @override
  String ghAdminUpdatedAt(String time) {
    return '$time 갱신';
  }

  @override
  String get ghAdminStop => '조회 중단';

  @override
  String get ghAdminNeedLogin => 'GitHub에 로그인해야 합니다';

  @override
  String get ghAdminNeedGh => 'gh (GitHub CLI)를 설치해야 합니다';

  @override
  String get ghAdminLogin => '로그인';

  @override
  String get ghAdminEmpty => '저장소가 없습니다';

  @override
  String get ghAdminListFailed => '저장소 목록을 읽지 못했습니다.';

  @override
  String ghAdminRateLimited(String time) {
    return 'GitHub 호출 한도에 걸려 조회를 멈췄습니다. $time 이후에 다시 시도하세요.';
  }

  @override
  String ghAdminPartial(int n) {
    return '$n개 저장소는 일부를 읽지 못했습니다. — 표시에 마우스를 올리면 이유가 보입니다.';
  }

  @override
  String get ghAdminBilled => '과금 대상';

  @override
  String get ghAdminFree => '과금 안 함';

  @override
  String ghAdminProgress(int done, int total) {
    return '$done/$total 조회 중';
  }

  @override
  String ghAdminExcluded(int n) {
    return '$n개 저장소는 합계에 일부가 빠져 있습니다';
  }

  @override
  String get ghAdminFilterAll => '전체';

  @override
  String get ghAdminPrivate => '비공개';

  @override
  String get ghAdminPublic => '공개';

  @override
  String get ghAdminArchived => 'archive';

  @override
  String get ghAdminBilledOnly => '과금 대상만';

  @override
  String get ghAdminSearch => '저장소 검색';

  @override
  String get ghAdminColRepo => '저장소';

  @override
  String get ghAdminColVisibility => '공개';

  @override
  String get ghAdminColPushed => '마지막 push';

  @override
  String get ghAdminColArtifacts => 'artifact';

  @override
  String get ghAdminColAssets => '릴리스 asset';

  @override
  String get ghAdminColCache => '캐시';

  @override
  String get ghAdminNoMatch => '조건에 맞는 저장소가 없습니다';

  @override
  String get ghAdminFootnote =>
      '● 과금 대상 (비공개 저장소의 artifact). 크기는 지금 저장된 양이며 청구 금액이 아닙니다. Packages는 포함하지 않습니다.';

  @override
  String get ghAdminCacheOver => '포함분 10 GB를 넘었습니다. 캐시 한도를 올려 두었다면 초과분이 과금됩니다.';

  @override
  String ghAdminOpenOnGithub(String repo) {
    return '$repo — GitHub에서 열기';
  }

  @override
  String ghAdminLine(String total) {
    return '저장 공간 $total';
  }

  @override
  String ghAdminLineBilled(String total, String billed) {
    return '저장 공간 $total · 과금 대상 $billed';
  }

  @override
  String get ghAdminManage => '관리';

  @override
  String get ghAdminNotOwned => '이 저장소는 내 저장소 목록에 없습니다 (조직 저장소는 아직 지원하지 않습니다)';

  @override
  String get ghAdminShowAll => '전체 보기';

  @override
  String ghAdminPicked(int n) {
    return '$n개 선택';
  }

  @override
  String get ghAdminCleanArtifacts => 'artifact 정리';

  @override
  String get ghAdminCleanAssets => '릴리스 asset 정리';

  @override
  String get ghAdminMakeList => '지울 목록 보기';

  @override
  String get ghAdminBack => '옵션 다시';

  @override
  String ghAdminDelete(int n, String size) {
    return '삭제 $n개 · $size';
  }

  @override
  String get ghAdminStopDelete => '중단';

  @override
  String ghAdminRepoCount(int n) {
    return '저장소 $n개';
  }

  @override
  String get ghAdminAllArtifacts => '전부';

  @override
  String get ghAdminOldArtifacts => '오래된 것만';

  @override
  String get ghAdminDays => '며칠 지난 것';

  @override
  String get ghAdminKeepReleases => '남길 최신 릴리스 수';

  @override
  String get ghAdminKeepLess => '줄이기';

  @override
  String get ghAdminKeepMore => '늘리기';

  @override
  String get ghAdminKeepNote =>
      'GitHub의 Latest 릴리스와 초안은 항상 남깁니다. 릴리스·태그·노트는 지우지 않습니다.';

  @override
  String ghAdminPlanFailed(String repo, String error) {
    return '$repo: 목록을 만들지 못해 건너뜁니다. $error';
  }

  @override
  String ghAdminSkippedRunning(int n) {
    return '실행 중인 워크플로의 artifact $n개는 뺐습니다.';
  }

  @override
  String ghAdminSkippedArchived(String repos) {
    return 'archive된 저장소는 asset을 지울 수 없어 뺐습니다: $repos';
  }

  @override
  String get ghAdminNothing => '지울 것이 없습니다';

  @override
  String get ghAdminIrreversible => '되돌릴 수 없습니다.';

  @override
  String ghAdminBilledRemoved(String size) {
    return '과금 대상이 $size 줄어듭니다.';
  }

  @override
  String get ghAdminAccrued => '이번 결제 주기에 이미 쌓인 요금은 그대로 청구됩니다.';

  @override
  String get ghAdminLinksBreak =>
      '옛 버전 다운로드 링크(README, 패키지 관리자, 업데이트 피드)가 깨집니다.';

  @override
  String ghAdminDeleted(int n, String size) {
    return '$n개 삭제 · $size';
  }

  @override
  String ghAdminGone(int n) {
    return '$n개는 이미 없었습니다';
  }

  @override
  String ghAdminRemaining(int n) {
    return '$n개는 지우지 않고 남았습니다';
  }

  @override
  String ghAdminFailedCount(int n) {
    return '$n개는 지우지 못했습니다';
  }

  @override
  String get ghAdminAllowUnarchive => 'archive를 잠시 해제하고 정리한 뒤 다시 archive';

  @override
  String ghAdminWillUnarchive(String repos) {
    return 'archive를 해제했다가 다시 겁니다: $repos';
  }

  @override
  String ghAdminRearchiveFailed(String repos) {
    return '다시 archive하지 못했습니다. 지금 해제된 상태입니다: $repos';
  }

  @override
  String get ghAdminRepos => '저장소';

  @override
  String get ghAdminArchive => 'archive';

  @override
  String get ghAdminUnarchive => 'archive 해제';

  @override
  String get ghAdminArchiveNote =>
      'archive하면 릴리스를 포함해 읽기 전용이 됩니다. 정리할 것이 있으면 먼저 정리하세요.';

  @override
  String get ghAdminRearchiveTitle => '다시 archive';

  @override
  String get ghAdminRearchiveNote => '정리하려고 archive를 해제한 저장소가 그대로 남아 있습니다.';

  @override
  String get ghAdminLeave => '그대로 두기';

  @override
  String get ghAdminMakePublic => '공개로 전환';

  @override
  String ghAdminMakePublicTitle(String repo) {
    return '$repo 공개로 전환';
  }

  @override
  String get ghAdminPublicCode =>
      '코드와 전체 커밋 기록을 누구나 보고 fork할 수 있습니다 (과거에 커밋한 키·비밀번호 포함)';

  @override
  String get ghAdminPublicLogs => 'Actions 실행 기록과 로그가 공개됩니다';

  @override
  String get ghAdminPublicRules => 'push 규칙 세트가 꺼집니다';

  @override
  String get ghAdminPublicStars => 'star와 watcher가 지워집니다';

  @override
  String get ghAdminPublicForks => '비공개 fork는 분리되어 비공개 저장소로 남습니다';

  @override
  String get ghAdminPublicNoRecall => '나중에 비공개로 돌려도 이미 복제된 것은 회수할 수 없습니다.';

  @override
  String ghAdminTypeName(String name) {
    return '확인하려면 $name 입력';
  }

  @override
  String ghAdminChecking(String repo) {
    return '$repo 검사 중…';
  }

  @override
  String get ghAdminCheckingRuns => '실행 중인 워크플로 확인';

  @override
  String get ghAdminReadingArtifacts => 'artifact 목록 읽기';

  @override
  String get ghAdminReadingReleases => '릴리스 목록 읽기';

  @override
  String ghAdminCheckProgress(int n, int total, int found) {
    return '저장소 $n / $total · 지울 항목 $found개';
  }

  @override
  String ghAdminDeleting(String repo, String name) {
    return '$repo · $name 삭제 중…';
  }

  @override
  String get fdBetaTitle => '베타 설치 파일';

  @override
  String get fdBetaHelp =>
      '버전 올림·커밋·태그 없이 지금 코드로 이 컴퓨터용 설치 파일이나 Android APK를 만듭니다. 결과는 build/beta 폴더에 생깁니다.';

  @override
  String fdBetaVersion(String version) {
    return '버전 $version';
  }

  @override
  String get fdBetaReading => '버전과 서명 정보를 읽는 중…';

  @override
  String get fdBetaNoVersion => 'pubspec.yaml의 버전을 읽을 수 없습니다.';

  @override
  String fdBetaSignedWith(String identity) {
    return '서명: $identity';
  }

  @override
  String get fdBetaUnsigned =>
      'Developer ID 인증서가 없어 따로 서명하지 않습니다. 다른 Mac에서는 처음 열 때 시스템 설정 → 개인정보 보호 및 보안에서 \'그래도 열기\'를 눌러야 합니다.';

  @override
  String get fdBetaNotarize => '공증하기 (몇 분 걸림 — 다른 Mac에서 바로 열림)';

  @override
  String get fdBetaZipNote =>
      'installer/windows/app.iss가 없어 설치 프로그램 대신 zip으로 묶습니다.';

  @override
  String get fdBetaNoInno =>
      'Inno Setup이 없습니다. 설정의 \"도구\"에서 설치하거나 ISCC.exe를 지정하세요.';

  @override
  String get fdBetaNoAppName =>
      '앱 이름을 읽을 수 없습니다 (macos/Runner/Configs/AppInfo.xcconfig의 PRODUCT_NAME, windows/CMakeLists.txt의 BINARY_NAME).';

  @override
  String get fdBetaAction => '베타 설치 파일 만들기';

  @override
  String get fdBetaRefresh => '다시 읽기';

  @override
  String get fdBetaDone => '만들었습니다';

  @override
  String get fdBetaReveal => '폴더에서 보기';

  @override
  String get fdBetaFailed => '만들지 못했습니다. 기록 탭에서 출력을 확인하세요.';

  @override
  String get fdBetaNotaryFailed =>
      '공증에 실패했습니다. 설치 파일은 만들어져 있습니다. 공증 프로필이 없으면 터미널에서 한 번 등록하세요: xcrun notarytool store-credentials daylight-notary --apple-id <Apple ID> --team-id <Team ID>';

  @override
  String get fdBetaStepBuild => 'release 빌드';

  @override
  String get fdBetaStepSign => 'Developer ID로 서명';

  @override
  String get fdBetaStepCopy => 'DMG에 담을 앱 복사';

  @override
  String get fdBetaStepImage => 'DMG 만들기';

  @override
  String get fdBetaStepNotarize => '공증';

  @override
  String get fdBetaStepStaple => '공증 결과 붙이기';

  @override
  String get fdBetaStepInstaller => '설치 프로그램 만들기';

  @override
  String get fdBetaStepZip => 'zip으로 묶기';

  @override
  String get fdBetaTargetMac => 'macOS';

  @override
  String get fdBetaTargetWindows => 'Windows';

  @override
  String get fdBetaTargetAndroid => 'Android APK';

  @override
  String get fdBetaApkDebugSigned =>
      'release 서명 설정이 없어 debug 키로 서명됩니다. 테스터 폰에 설치는 되지만, 나중에 정식 서명판으로 바꿀 때는 지우고 다시 설치해야 합니다.';

  @override
  String get pcPageCheckup => '1 점검';

  @override
  String pcPageCheckupMissing(int count) {
    return '1 점검 · 할 일 $count';
  }

  @override
  String get pcCheckupRun => '다시 검사';

  @override
  String pcCheckupMissing(int count) {
    return '꼭 해야 할 일이 $count개 있습니다';
  }

  @override
  String get pcCheckupReady => '여기서 볼 수 있는 필수 조건은 모두 갖췄습니다. ⓘ 항목은 직접 확인하세요.';

  @override
  String get pcNeedsRemoteHelp =>
      '필요한 것: 64비트 Windows 10·11, 하드웨어 인코더가 있는 그래픽 카드, 유선 LAN, 원격 화면을 보내는 프로그램';

  @override
  String get pcNeedsLocalHelp => '필요한 것: 원격 화면을 보는 앱, PC에 닿는 네트워크';

  @override
  String pcCkHostOk(String host) {
    return 'PC 주소: $host';
  }

  @override
  String get pcCkHostFail => 'PC 주소를 등록하지 않았습니다';

  @override
  String get pcCkHostSteps =>
      'PC가 켜져 있으면 PC 등록 → 집 네트워크에서 찾기로 IP와 MAC을 채울 수 있습니다. 공유기에 WOL로 등록했어도 여기에 한 번 더 등록해야 합니다. 주소가 바뀌지 않게 공유기에서 이 PC의 IP를 고정해 두세요.';

  @override
  String pcCkMacOk(String mac) {
    return '켜기용 MAC 주소: $mac';
  }

  @override
  String get pcCkMacFail => 'MAC 주소가 없어 켜기를 쓸 수 없습니다';

  @override
  String get pcCkMacSteps =>
      '설정에 PC의 유선 LAN MAC 주소를 적으세요. 무선 LAN의 MAC으로는 켜지지 않는 PC가 많습니다.';

  @override
  String get pcCkOnOk => 'PC가 켜져 있고 이 컴퓨터에서 닿습니다';

  @override
  String get pcCkOnInfo => 'PC가 응답하지 않아 PC 쪽을 다 검사하지 못했습니다';

  @override
  String get pcCkOnSteps =>
      'PC를 켠 뒤 다시 검사하세요. 켜져 있는데도 응답이 없으면 Windows의 네트워크 유형을 개인 네트워크로 바꾸세요.';

  @override
  String get pcCkStreamOk => 'Vibepollo가 실행 중입니다';

  @override
  String get pcCkStreamFail => 'Vibepollo가 없거나 실행되고 있지 않습니다';

  @override
  String get pcCkStreamOptional => 'Vibepollo (선택): \'PC 화면\' 탭을 쓸 때만 필요합니다';

  @override
  String get pcCkStreamUnknown => 'Vibepollo: PC가 켜져 있을 때 검사할 수 있습니다';

  @override
  String get pcCkStreamSteps =>
      '1. PC에서 다운로드 페이지를 열고 VibepolloSetup-….exe를 받아 설치합니다.\n2. PC의 브라우저로 https://localhost:47990 을 열어 관리자 이름과 비밀번호를 만듭니다. 인증서 경고는 PC가 스스로 만든 인증서라서 나옵니다.\n\n공유기에서 47990 포트를 외부로 열지 마세요.';

  @override
  String get pcCkParsecHost => 'PC의 Parsec: 여기서는 볼 수 없으니 직접 확인하세요';

  @override
  String get pcCkParsecHostSteps =>
      '1. PC에 Parsec을 설치하고 접속하는 컴퓨터와 같은 계정으로 로그인합니다.\n2. Parsec 설정에서 호스팅(Hosting)이 켜져 있는지 봅니다.\n3. 모니터는 그래픽 카드에 직접 연결돼 있어야 합니다. 모니터가 꺼진 뒤에도 접속되는지 한 번 시험해 보세요.';

  @override
  String get pcCkWake => '켜기(WOL) 설정: PC에서 직접 확인하세요';

  @override
  String get pcCkWakeSteps =>
      'PC의 PowerShell에 검사 명령을 붙여 넣으면 결과가 나옵니다. 설정을 읽기만 하고 바꾸지 않습니다. [ !! ]로 나온 것을 고치세요.\n\n• BIOS/UEFI: Wake on LAN을 켭니다. 이것은 명령으로 검사할 수 없습니다.\n• Wake on Magic Packet: 장치 관리자 → 네트워크 어댑터 → 속성 → 고급에서 켭니다.\n• Allow this device to wake the computer: 같은 창의 전원 관리에서 \'이 장치를 사용하여 컴퓨터의 대기 모드를 종료할 수 있음\'을 켭니다.\n• Fast Startup: 완전히 끈 PC가 켜지지 않으면 제어판 → 전원 옵션 → 전원 단추 작동 설정에서 \'빠른 시작 켜기\'를 끕니다.';

  @override
  String get pcCkCopyScript => 'PC 검사 명령 복사';

  @override
  String get pcCkCopied => '복사했습니다. PC의 PowerShell에 붙여 넣으세요.';

  @override
  String pcCkAppOk(String app) {
    return '$app 설치됨';
  }

  @override
  String pcCkAppFail(String app) {
    return '$app: 설치가 필요합니다';
  }

  @override
  String pcCkAppOptional(String app) {
    return '$app (선택): 지금은 접속할 앱으로 고르지 않았습니다';
  }

  @override
  String get pcCkAppSteps =>
      '아래 명령을 터미널에서 실행하거나, 다운로드 페이지에서 받아 설치한 뒤 다시 검사하세요.';

  @override
  String get pcCkDownload => '다운로드 페이지';

  @override
  String get pcCkOpenApp => '접속할 앱 바꾸기';

  @override
  String get pcCkNetOk => 'PC와 같은 네트워크이거나 PC에 닿습니다';

  @override
  String get pcCkNetWarn => 'PC와 다른 네트워크에 있습니다';

  @override
  String get pcCkNetInfo => 'PC와 같은 네트워크인지 알 수 없습니다';

  @override
  String get pcCkNetSteps =>
      '집 밖이라면 VPN을 켜야 Moonlight와 \'PC 화면\'으로 접속할 수 있습니다. 설정 방법은 위의 VPN 항목에 있습니다.\n이 화면의 켜기 신호는 VPN을 켜도 PC에 닿지 않습니다. 공유기(외부) 화면에서 켜세요.\nParsec은 VPN 없이도 집 밖에서 접속할 수 있습니다.';

  @override
  String get pcCkPermOk => '로컬 네트워크 접근이 허용돼 있습니다';

  @override
  String get pcCkPermFail => '로컬 네트워크 접근이 막힌 것 같습니다 (공유기도 응답하지 않음)';

  @override
  String get pcCkOpenPermission => '로컬 네트워크 설정 열기';

  @override
  String get pcCkPermInfo => '로컬 네트워크 권한: 아직 확인되지 않았습니다';

  @override
  String get pcCkPermSteps =>
      '이 권한이 없으면 PC가 켜져 있어도 \'응답 없음\'으로 보이고 켜기도 되지 않습니다. 시스템 설정 → 개인정보 보호 및 보안 → 로컬 네트워크에서 Daylight Taskbench를 켠 뒤 다시 검사하세요. 이미 켜져 있으면 껐다 켜고 앱을 다시 여세요.';

  @override
  String get pcRegisterNote =>
      '공유기에 WOL로 등록한 것과는 별개입니다. 공유기의 목록은 이 앱이 읽을 수 없어서, 켜기와 상태 확인에 쓸 주소를 여기에도 저장합니다.';

  @override
  String get pcFind => '집 네트워크에서 찾기';

  @override
  String get pcFinding => '찾는 중';

  @override
  String get pcFindPick =>
      '내 PC를 고르면 IP와 MAC이 채워집니다. 파일 공유를 켠 다른 기기도 나올 수 있으니 이름을 확인하세요.';

  @override
  String get pcFindNone =>
      '찾지 못했습니다. PC를 켜고 이 컴퓨터를 같은 공유기에 연결한 뒤 다시 찾으세요. 그래도 없으면 시스템 설정의 로컬 네트워크 권한을 확인하거나, 공유기의 WOL 목록에 있는 MAC 주소를 직접 적으세요.';

  @override
  String get pcNotPaired => '아직 PC와 페어링되지 않았습니다. 점검 단계에서 페어링 시작을 누르세요.';

  @override
  String get pcCkPairOk => 'Moonlight와 PC가 페어링돼 있습니다';

  @override
  String get pcCkPairFail => 'Moonlight와 PC가 페어링되지 않았습니다';

  @override
  String get pcCkPairInfo => 'Moonlight 페어링: 여기서는 알 수 없으니 직접 확인하세요';

  @override
  String get pcCkPairSteps =>
      'Moonlight가 보여 주는 번호(PIN)를 Vibepollo에 똑같이 적으면, PC가 이 컴퓨터의 접속을 허락합니다. 한 번만 하면 됩니다.\n\n1. Moonlight 열기: PC를 누르면 PIN 네 자리가 나옵니다. 창을 닫지 마세요.\n2. PIN 입력 화면 열기: 로그인한 뒤 \'새 기기 연결\' 칸에 그 PIN을, \'기기 이름\' 칸에 알아볼 이름을 적고 보냅니다.\n3. Moonlight에서 PIN 창이 사라지면 끝입니다. 다시 검사를 누르세요.\n\n입력 칸이 안 보이면 Devices → Pair a device를 누르세요.';

  @override
  String get pcCkPairOpenApp => 'Moonlight 열기';

  @override
  String get pcCkPairOpenPin => 'PIN 입력 화면 열기';

  @override
  String get pcCkPairStart =>
      'PC가 이 컴퓨터의 접속을 허락하도록 양쪽에 같은 번호(PIN)를 넣는 일입니다. 한 번만 하면 됩니다.\n\n페어링 시작을 누르면 번호를 Moonlight에 넘기고 Vibepollo 화면에도 채웁니다. 직접 할 일은 로그인하고 보내기를 누르는 것뿐입니다. PC가 켜져 있고 Vibepollo가 실행 중이어야 합니다.';

  @override
  String get pcCkPairStartButton => '페어링 시작';

  @override
  String get pcPairingNow =>
      '아래에서 Vibepollo에 로그인하면 이 번호가 채워집니다. 확인하고 보내기를 누르세요. 채워지지 않으면 직접 적으세요. Moonlight 창은 닫지 마세요.';

  @override
  String get pcPaired =>
      '페어링됐습니다. Moonlight의 완료 창을 닫고 연결 단계에서 Moonlight 접속을 누르면 바로 연결됩니다.';

  @override
  String get pcPairFailed =>
      '페어링하지 못했습니다. Moonlight가 닫혔거나 번호를 보내지 않았습니다. 페어링 시작을 다시 누르세요.';

  @override
  String get pcMoonlightOpen =>
      'Moonlight가 열려 있습니다. 완전히 종료한 뒤 페어링 시작을 다시 누르세요.';

  @override
  String pcSaveFailed(String reason) {
    return '설정을 저장하지 못했습니다. 앱을 닫으면 바꾼 내용이 사라집니다: $reason';
  }

  @override
  String get pcAlreadyOpen =>
      'Moonlight가 이미 열려 있어 새로 띄우지 않았습니다. 열려 있는 창에서 Desktop을 여세요. 바로 접속하려면 Moonlight를 종료하고 다시 누르세요.';

  @override
  String get pcCkPairStartManual =>
      'PC가 이 컴퓨터의 접속을 허락하도록 양쪽에 같은 번호(PIN)를 넣는 일입니다. 한 번만 하면 됩니다.\n\n페어링 시작을 누르면 번호를 만들어 Moonlight에 넘기고 여기에도 보여 줍니다. 브라우저에서 Vibepollo에 로그인해 그 번호를 적고 보내면 끝입니다. PC가 켜져 있고 Vibepollo가 실행 중이어야 합니다.';

  @override
  String get pcPairingManual =>
      'PIN 입력 화면을 열어 로그인하고, 이 번호와 알아볼 기기 이름을 적어 보내세요. Moonlight 창은 닫지 마세요.';

  @override
  String get pcCkOutOk => '집 밖에서 접속: 다른 네트워크에서 PC에 닿습니다';

  @override
  String get pcCkOutInfo => '집 밖에서 접속: VPN을 켜고 휴대폰 핫스팟 같은 다른 네트워크에서 확인하세요';

  @override
  String pcCkOutSteps(String host) {
    return '집 공유기의 VPN(WireGuard)으로 접속합니다. 포트 포워딩은 필요 없고, PC 주소는 집 안과 똑같이 씁니다.\n\n1. 공유기에서 DDNS를 등록하고, PC의 IP($host)를 고정합니다.\n2. 공유기의 WireGuard 서버를 켜고 이 컴퓨터를 피어로 추가해 설정 파일을 받습니다. ipTIME은 VPN 설정 → WireGuard 서버 설정에 있고, \'VPN 내부 통신\'을 NAT 켜짐으로 둡니다.\n3. 이 컴퓨터에 WireGuard를 설치해 그 파일을 불러오고 이렇게 고칩니다.\n   AllowedIPs = $host/32, 공유기의 VPN 주소/32\n   Endpoint = DDNS 주소:포트 (포트는 그대로)\n   DNS 줄은 지웁니다.\n4. VPN을 켜고 다른 네트워크에서 접속해 봅니다.\n\n설정 파일에는 집 네트워크에 들어오는 열쇠가 있으니 다른 사람에게 보내지 마세요. PC를 켜는 신호는 VPN으로 넘어가지 않으므로, 집 밖에서는 공유기 화면에서 켭니다. 원격 PC 설정의 \'공유기 주소 (외부)\'에 http://공유기의 VPN 주소를 적어 열리는지 확인하세요.';
  }

  @override
  String get pcCkWakeOk =>
      '켜기(WOL): Windows 설정은 모두 켜져 있습니다. BIOS의 Wake on LAN만 직접 확인하세요';

  @override
  String pcCkWakeProblems(String items) {
    return '켜기(WOL): 고칠 설정이 있습니다 ($items)';
  }

  @override
  String get pcCkWakeDevice => '컴퓨터 깨우기 허용 꺼짐';

  @override
  String get pcCkWakeWireless => '무선 LAN으로 연결됨';

  @override
  String get pcCkWakeFast => '빠른 시작 켜짐';

  @override
  String get pcCkWakeSelfSteps =>
      '위에 나온 것만 고친 뒤 다시 검사하세요.\n\n• Wake on Magic Packet: 장치 관리자 → 네트워크 어댑터 → 속성 → 고급에서 켭니다.\n• 컴퓨터 깨우기 허용: 같은 창의 전원 관리에서 \'이 장치를 사용하여 컴퓨터의 대기 모드를 종료할 수 있음\'을 켭니다.\n• 무선 LAN: 유선 LAN으로 연결합니다. 무선으로는 켜지지 않는 PC가 많습니다.\n• 빠른 시작: 완전히 끈 PC가 켜지지 않을 수 있습니다. 제어판 → 전원 옵션 → 전원 단추 작동 설정에서 끕니다.\n\nBIOS/UEFI의 Wake on LAN은 여기서 볼 수 없으니 직접 확인하세요.';

  @override
  String get pcStepConnect => '2 연결';

  @override
  String get pcToConnect => '연결로 계속';

  @override
  String get pcRolePick => '이 컴퓨터의 역할을 고르세요';

  @override
  String get pcRoleHost => '원격 PC';

  @override
  String get pcRoleHostHelp =>
      '접속을 받는 Windows PC입니다. 원격 화면을 보낼 준비를 점검하고, 접속할 때 필요한 주소를 보여 줍니다.';

  @override
  String get pcRoleClient => '접속하는 PC';

  @override
  String get pcRoleClientHelp =>
      '원격 PC를 켜고 그 화면에 접속합니다. 접속에 필요한 앱과 네트워크를 점검합니다.';

  @override
  String get pcRoleChange => '역할 바꾸기';

  @override
  String get pcHostNotHere =>
      '원격 PC로는 Windows PC만 쓸 수 있습니다. 이 컴퓨터의 설정을 읽을 수 없어, 등록한 PC를 네트워크로 검사합니다. 그 PC에서 Taskbench를 열면 더 자세히 검사합니다.';

  @override
  String get pcCkHostSelf => '등록한 PC가 이 컴퓨터입니다';

  @override
  String get pcCkHostSelfSteps =>
      '접속할 다른 PC를 등록하세요. 이 컴퓨터가 접속을 받는 쪽이면 역할 바꾸기에서 \'원격 PC\'를 고르세요.';

  @override
  String get pcCkHostNoIp => '이 PC의 IP를 읽지 못했습니다';

  @override
  String get pcCkHostNoIpSteps => 'LAN이 연결돼 있는지 확인한 뒤 다시 검사하세요.';

  @override
  String get pcCkOnClient => 'PC가 응답하지 않습니다. 꺼져 있으면 연결 단계에서 켜세요';

  @override
  String get pcCkReachOk => 'PC의 Vibepollo에 닿습니다';

  @override
  String get pcCkReachFail => 'PC의 Vibepollo가 응답하지 않습니다';

  @override
  String get pcCkReachSteps =>
      'PC에 Vibepollo가 설치돼 실행 중이어야 합니다. PC에서 Taskbench의 원격 연결을 열고 \'원격 PC\' 역할로 점검하면 설치 방법이 나옵니다.';

  @override
  String get pcHostWait => '접속을 기다리는 데 필요한 것';

  @override
  String get pcHostAddress =>
      '1. 접속하는 컴퓨터에서 Taskbench의 원격 연결을 열고 \'접속하는 PC\'를 고른 뒤, 이 주소를 등록하세요.';

  @override
  String get pcHostPin =>
      '2. 접속하는 컴퓨터에서 페어링 시작을 누르면 PIN 네 자리가 나옵니다. PIN 입력 화면에 로그인해 그 번호를 보내세요. 접속하는 컴퓨터에서 이미 보냈으면 건너뛰세요. 한 번만 하면 됩니다.';

  @override
  String get pcHostParsec => '2. 원격 PC와 접속하는 컴퓨터의 Parsec에 같은 계정으로 로그인하세요.';

  @override
  String get pcHostReady =>
      '3. 접속하는 컴퓨터의 연결 단계에서 접속하세요. 원격 PC가 꺼져 있으면 거기서 켤 수 있습니다.';

  @override
  String get pcConnectHelp =>
      'PC가 꺼져 있으면 켜기를, 켜져 있으면 접속을 누르세요.\n집 밖에서는 VPN을 켜고 접속하며, 켜기는 공유기 화면에서 합니다. 원격 PC 설정에 공유기 주소를 적으면 그 화면을 여기서 열 수 있습니다.';

  @override
  String get pcCkChange => '바꾸기';

  @override
  String pcCkHostOther(String host) {
    return 'PC 주소: $host (Moonlight에 연결된 PC와 다릅니다)';
  }

  @override
  String get pcCkHostOtherSteps =>
      '주소를 잘못 등록했을 수 있습니다. Moonlight로 접속하던 PC라면 아래에서 고르세요. 새 PC라면 그대로 두고 페어링하세요.';

  @override
  String pcCkUseKnown(String pc) {
    return '이 PC로 등록: $pc';
  }

  @override
  String get pcFindStreams => '원격 화면 프로그램 실행 중';

  @override
  String get pcCkVpnOk => 'VPN으로 PC에 닿습니다 (집 안팎에서 같은 주소)';

  @override
  String get pcCkVpnNoAnswer => 'VPN: 켜져 있지만 PC의 원격 화면까지는 닿지 않습니다';

  @override
  String get pcCkVpnOff =>
      'VPN: PC로 가는 길이 VPN을 거치지 않습니다. 켜 두면 집 밖에서도 같은 주소로 접속합니다';

  @override
  String get pcFindNoMac => 'MAC을 읽지 못함 (직접 적으세요)';

  @override
  String get pcMoonlightSettings => 'Moonlight 설정';

  @override
  String get pcMoonlightSettingsHelp =>
      '접속하지 않고 Moonlight만 엽니다. 해상도, 프레임, 비트레이트 등을 바꿀 때 쓰세요.';

  @override
  String get pcMoonlightSettingsOpen =>
      'Moonlight를 열었습니다. 오른쪽 위 톱니바퀴에서 해상도 등을 바꾼 뒤, 그 창에서 PC와 Desktop을 차례로 누르면 바꾼 설정으로 접속합니다.';

  @override
  String get pcTitle => '원격 연결';

  @override
  String get pcSettingsTitle => '원격 PC 설정';

  @override
  String get pcEmpty => 'Windows PC를 등록하세요';

  @override
  String get pcEmptyHelp => '여기서 PC를 켜고 원격 화면으로 접속할 수 있습니다.';

  @override
  String get pcSetUp => 'PC 등록';

  @override
  String get pcHost => 'PC의 IP 또는 이름';

  @override
  String get pcHostInvalid => 'IP나 이름만 적으세요 (예: 192.168.0.10)';

  @override
  String get pcMac => 'MAC 주소 (켜기에 필요)';

  @override
  String get pcMacInvalid => 'MAC 주소는 16진수 12자리입니다';

  @override
  String get pcRouterLan => '공유기 주소 (집 안)';

  @override
  String get pcRouterWan => '공유기 주소 (외부)';

  @override
  String get pcAddressInvalid => '웹 주소가 아닙니다';

  @override
  String get pcApp => '접속할 앱';

  @override
  String get pcPasswordNote => '비밀번호는 저장하지 않습니다. 공유기 화면에서 직접 로그인하세요.';

  @override
  String get pcOn => '켜짐';

  @override
  String get pcWaking => '켜지는 중';

  @override
  String get pcChecking => '확인 중';

  @override
  String get pcNoAnswer => '응답 없음';

  @override
  String get pcNoAnswerHelp => '꺼져 있거나, 이 네트워크에서 닿지 않거나, 방화벽이 막고 있습니다.';

  @override
  String get pcUnknown => '상태 모름';

  @override
  String get pcCheck => '상태 다시 확인';

  @override
  String get pcWake => '켜기';

  @override
  String get pcWakeHelp => 'WOL 신호를 보냅니다. PC와 같은 네트워크에 있어야 합니다.';

  @override
  String get pcWakeNeedsMac => '설정에 MAC 주소를 먼저 적으세요';

  @override
  String get pcStopWaiting => '그만 기다리기';

  @override
  String pcConnectWith(String app) {
    return '$app 접속';
  }

  @override
  String get pcConnectWhenOn => '켜지면 바로 접속';

  @override
  String get pcWakeSent => '켜기 신호를 보냈습니다.';

  @override
  String pcWakeFailed(String reason) {
    return '켜기 신호를 보내지 못했습니다: $reason. macOS 설정의 로컬 네트워크 권한도 확인하세요.';
  }

  @override
  String get pcWakeTimeout => '아직 응답이 없습니다. 집 밖이라면 아래 공유기 화면에서 켜세요.';

  @override
  String pcAppMissing(String app) {
    return '$app을(를) 열 수 없습니다. 점검 단계에서 설치 방법을 확인하세요.';
  }

  @override
  String get pcPageRouterLan => '공유기 (집 안)';

  @override
  String get pcPageRouterWan => '공유기 (외부)';

  @override
  String get pcPageScreen => 'PC 화면 (Vibepollo)';

  @override
  String get pcPlainHttp => '암호화 안 됨';

  @override
  String get pcPlainHttpWarning =>
      '암호화되지 않은 외부 주소입니다. 입력한 비밀번호가 중간에서 노출될 수 있으니 VPN이나 https를 권합니다.';

  @override
  String get pcOpenInBrowser => '브라우저로 열기';

  @override
  String get pcPageFailed => '화면을 열지 못했습니다';

  @override
  String get pcBack => '뒤로';

  @override
  String get pcReload => '다시 읽기';

  @override
  String get pcConfirm => '확인';

  @override
  String pcLoginTo(String host) {
    return '$host 로그인';
  }

  @override
  String get pcUser => '사용자 이름';

  @override
  String get pcPassword => '비밀번호';

  @override
  String pcCertificateNew(String address) {
    return '$address의 인증서를 확인할 수 없습니다. 공유기나 Vibepollo는 보통 스스로 서명한 인증서를 씁니다. 내 장치가 맞으면 이 인증서를 기억합니다.';
  }

  @override
  String pcCertificateChanged(String address) {
    return '$address의 인증서가 전에 믿은 것과 다릅니다. 장치를 초기화했거나 다시 설치한 적이 없다면 다른 장치일 수 있으니 취소하세요.';
  }

  @override
  String get pcCertificateTrust => '내 장치입니다';

  @override
  String get fdBetaSign => 'Developer ID로 서명';

  @override
  String get fdBetaSignSkipped =>
      '서명과 공증을 건너뜁니다. 다른 Mac에서는 처음 열 때 시스템 설정 → 개인정보 보호 및 보안에서 \'그래도 열기\'를 눌러야 합니다.';

  @override
  String get fdBetaNotNotarized =>
      '공증하지 않은 파일입니다. 다른 Mac에서는 처음 열 때 시스템 설정 → 개인정보 보호 및 보안에서 \'그래도 열기\'를 눌러야 합니다.';

  @override
  String get fdBetaNotarizeOnly => '공증만 하기';

  @override
  String get fdBetaSkipNotarize => '공증 건너뛰기';

  @override
  String get fdBetaZipInstead => '설치 프로그램 대신 zip으로 묶기 (Inno Setup이 필요 없음)';

  @override
  String get fdBetaUseZip => 'zip으로 만들기';

  @override
  String get fdBetaOpenPubspec => 'pubspec.yaml 열기';

  @override
  String get fdBetaUseFallbackVersion => '0.0.0-beta로 만들기';

  @override
  String get fdBetaUnsupportedMac =>
      '이 프로젝트에는 macos/와 android/ 폴더가 없어 이 Mac에서 만들 수 있는 베타 설치 파일이 없습니다. iPhone에는 위에서 기기를 골라 바로 설치하세요.';

  @override
  String get fdBetaUnsupportedWindows =>
      '이 프로젝트에는 windows/와 android/ 폴더가 없어 이 PC에서 만들 수 있는 베타 설치 파일이 없습니다.';

  @override
  String get fdBusyBuild => '다른 빌드·실행이나 정리가 도는 중이라 시작할 수 없습니다.';

  @override
  String get fdBusyBeta => '베타 설치 파일을 만드는 중이라 시작할 수 없습니다.';

  @override
  String get fdBusyCleaning => '프로젝트를 정리하는 중이라 시작할 수 없습니다.';

  @override
  String fdStepsPlatformMissing(String platform) {
    return '1. 프로젝트 폴더에서 실행합니다: flutter create --platforms=$platform .\n2. 생긴 폴더를 확인하고 커밋합니다\n3. 또는 이 프로젝트가 지원하는 다른 기기를 고릅니다';
  }

  @override
  String get bdReleaseGhWhy =>
      'PR을 거치는 릴리스에는 gh가 필요합니다. 지금 시작하면 PR 없이 기본 브랜치에 바로 커밋합니다.';

  @override
  String get bdReleaseGhLogin => 'GitHub 로그인';

  @override
  String get bdReleaseStartDirect => 'PR 없이 시작';

  @override
  String get bdCheckGitBashWhy => '버전 올림·패키징 스크립트를 실행하는 데 씁니다. 설치한 뒤 다시 확인하세요.';

  @override
  String get bdCheckGitBashGet => 'Git for Windows 받기';

  @override
  String bdCheckNoChanges(String branch) {
    return '원격 $branch에 새 커밋이 없습니다. 병합되지 않은 다른 브랜치도 찾지 못했습니다.';
  }

  @override
  String bdCheckWaiting(String name, int count, String base) {
    return '$name의 커밋 $count개가 아직 $base에 없습니다. 릴리스는 $base에서 만드니 먼저 병합한 뒤 다시 확인하세요.';
  }

  @override
  String bdCheckWaitingPr(String name, int count, String base, int number) {
    return '$name의 커밋 $count개가 아직 $base에 없습니다. PR #$number을(를) 병합한 뒤 다시 확인하세요.';
  }

  @override
  String get bdMergeShowPrTab => 'PR 탭에서 보기';

  @override
  String get bdTagTakenRemote =>
      '원격에 이미 있는 태그입니다. 공개된 태그는 다시 쓰지 말고 다음 버전으로 만드세요.';

  @override
  String get bdTagTakenLocal => '이 컴퓨터에 이미 있는 태그입니다. 전에 만들다 멈췄을 수 있습니다.';

  @override
  String get bdTagNextVersion => '다음 버전으로';

  @override
  String get bdTagDeleteLocal => '이 컴퓨터의 태그 지우기';

  @override
  String bdTagDeleteLocalTitle(String tag) {
    return '$tag 태그를 지울까요?';
  }

  @override
  String get bdTagDeleteLocalMessage => '이 컴퓨터의 태그만 지웁니다. 커밋과 원격은 그대로입니다.';

  @override
  String bdTagDeleteLocalDone(String tag) {
    return '$tag 태그를 지웠습니다';
  }

  @override
  String bdCiNotStarted(String file) {
    return '2분이 지나도 워크플로가 시작되지 않았습니다. 저장소의 Actions가 꺼져 있거나, 태그가 달린 커밋에 $file이(가) 없거나, GitHub가 늦는 중일 수 있습니다.';
  }

  @override
  String get bdCiOpenActions => 'Actions 열기';

  @override
  String get bdCiOpenSecrets => '비밀 값 설정 열기';

  @override
  String get bdCiFailNotary =>
      'Apple 공증에서 실패한 것으로 보입니다. 비밀 값 APPLE_ID, APPLE_ID_PASSWORD(앱 암호), APPLE_TEAM_ID를 확인한 뒤 다시 실행하세요.';

  @override
  String get bdCiFailSigning =>
      'macOS 서명 인증서를 쓰지 못한 것으로 보입니다. 비밀 값 MACOS_CERTIFICATE_P12_BASE64와 MACOS_CERTIFICATE_PASSWORD를 확인한 뒤 다시 실행하세요.';

  @override
  String get bdCiFailUntranslated =>
      '번역이 빠진 문구가 있어 멈췄습니다. 번역을 채워 커밋한 뒤 새 버전으로 다시 릴리스하세요. 다시 실행해도 같은 결과입니다.';

  @override
  String fdBetaNumberLast(int number, int count) {
    return '지난번 beta.$number, 그 뒤 커밋 $count개';
  }

  @override
  String fdBetaNumberSame(int number) {
    return '지난번과 같은 커밋이라 번호가 그대로입니다 (beta.$number)';
  }

  @override
  String fdBetaNumberLastOnly(int number) {
    return '지난번 beta.$number';
  }

  @override
  String get fdBetaNumberEdit => '베타 번호 고치기';

  @override
  String get fdBetaNumberHelp =>
      '다른 컴퓨터에서 만든 베타와 번호를 맞출 때 씁니다. 다음 베타는 이 번호부터 이어집니다.';

  @override
  String get fdBetaNumberInvalid => '1 이상의 숫자를 적으세요.';

  @override
  String get fdBetaDirty => '커밋하지 않은 변경도 들어갑니다. 버전 끝에 .dirty가 붙습니다.';

  @override
  String get fdBetaPresetQuick => '빠르게';

  @override
  String get fdBetaPresetShare => '다른 사람에게';

  @override
  String get fdBetaReuse => '지난 빌드 다시 쓰기 (같은 커밋·같은 옵션이라 빌드를 건너뜀)';

  @override
  String fdBuildOptionsUsed(String options) {
    return '빌드 옵션: $options';
  }

  @override
  String get makeTitle => '만들기';

  @override
  String get makeStepWhat => '무엇을';

  @override
  String get makeStepTarget => '대상';

  @override
  String get makeStepCheck => '확인';

  @override
  String get makeStepRun => '실행';

  @override
  String get makeStepMake => '만들기';

  @override
  String get makeProject => '프로젝트';

  @override
  String get makeBranch => '브랜치';

  @override
  String makeBranchCurrent(String branch) {
    return '$branch (지금 브랜치)';
  }

  @override
  String makeBranchDetached(String sha) {
    return '브랜치 없음 ($sha)';
  }

  @override
  String makeLastCommit(String subject, String when) {
    return '마지막 커밋: $subject · $when';
  }

  @override
  String makeChanges(int count) {
    return '커밋하지 않은 변경 $count개';
  }

  @override
  String makeWillSwitch(String branch) {
    return '[다음]을 누르면 $branch 브랜치로 전환합니다.';
  }

  @override
  String makeCarryChanges(int count) {
    return '커밋하지 않은 변경 $count개는 그대로 가져갑니다. 겹쳐서 전환할 수 없으면 보관(stash)할지 묻습니다.';
  }

  @override
  String get makeKind => '종류';

  @override
  String get makeLocal => '로컬';

  @override
  String get makeLocalHelp => '이 컴퓨터나 연결한 기기에서 실행합니다. 아무것도 올라가지 않습니다.';

  @override
  String get makeBeta => '베타';

  @override
  String get makeBetaHelp => '테스터에게 건넬 파일을 만듭니다. 버전 올림·태그·업로드가 없습니다.';

  @override
  String get makeRelease => '정식';

  @override
  String makeReleaseHelp(String branch) {
    return '버전을 올리고 태그를 달아 공개합니다. 프리릴리스도 됩니다. $branch에서만 만듭니다.';
  }

  @override
  String get makeBetaFlutterOnly => '베타는 아직 Flutter 프로젝트만 됩니다.';

  @override
  String get makeNoProject => '이 폴더에서 빌드할 프로젝트를 찾지 못했습니다.';

  @override
  String makeBusy(String dock) {
    return '$dock에서 만드는 중이라 브랜치와 종류를 바꿀 수 없습니다.';
  }

  @override
  String get makeShowProgress => '진행 보기';

  @override
  String get makeNextTarget => '다음: 대상';

  @override
  String get makeNextCheck => '다음: 확인';

  @override
  String get makeBack => '처음으로';

  @override
  String get makeThenBeta => '이어서 베타 만들기';

  @override
  String get makeThenRelease => '이어서 정식 릴리스';

  @override
  String get bdBumpNext => '다음 번호';

  @override
  String get bdChannelStable => '정식';

  @override
  String get bdChannelBeta => '베타';

  @override
  String get bdChannelPreWhy =>
      'GitHub에 프리릴리스로 공개합니다. \'최신 릴리스\'로 보이지 않고, 나중에 정식으로 올릴 수 있습니다.';

  @override
  String get bdChannelPromoteOnly => '마지막 프리릴리스 뒤로 새 커밋이 없어 정식으로만 올릴 수 있습니다.';

  @override
  String bdCheckPromote(String tag) {
    return '새 커밋은 없지만 $tag를 정식으로 올릴 수 있습니다.';
  }

  @override
  String bdVersionLower(String version) {
    return '지금 버전 $version보다 낮습니다.';
  }

  @override
  String bdTagConfirmPreMessage(String tag, String branch) {
    return '$branch의 병합 커밋에 $tag를 답니다. push하면 프리릴리스로 공개되고, 태그는 옮기거나 지우지 않는 것이 규칙입니다.';
  }

  @override
  String get bdPublishedAsStable =>
      '프리릴리스 버전인데 정식 릴리스로 올라갔습니다. 모두에게 \'최신\'으로 보입니다.';

  @override
  String get makeStepPrepare => '점검 · 버전 · 태그';

  @override
  String get makeNextRelease => '다음: 점검';

  @override
  String makeReleaseOn(String base) {
    return '정식은 $base에서 만듭니다. [다음]을 누르면 $base 브랜치로 전환합니다.';
  }

  @override
  String makeReleaseGap(String branch, int count, String base) {
    return '$branch의 커밋 $count개가 아직 $base에 없습니다. 지금 [다음]을 누르면 $base에 있는 것만 릴리스합니다.';
  }

  @override
  String makeReleaseGapNone(String branch, String base) {
    return '$branch의 커밋은 모두 $base에 있습니다.';
  }

  @override
  String makeReleaseGapPr(String branch, String base) {
    return '$branch → $base PR 만들기';
  }

  @override
  String get makeReleaseGapMerge => '먼저 이 PR을 병합하세요.';

  @override
  String makeReleaseGapNoGh(String base) {
    return '먼저 $base에 병합하세요. GitHub 저장소가 아니거나 gh가 준비되지 않아 여기서 PR을 만들 수 없습니다.';
  }

  @override
  String makeReleaseUnpushed(int count) {
    return '이 브랜치에 아직 올리지 않은 커밋 $count개는 PR에 들어가지 않습니다.';
  }

  @override
  String get makeReleaseAsBeta => '대신 베타로 만들기';

  @override
  String makeReleaseDirty(int count, String base) {
    return '커밋하지 않은 변경 $count개가 있어 $base 브랜치로 전환하지 않습니다. 먼저 커밋하거나 보관하세요.';
  }

  @override
  String makeReleaseResume(String tag) {
    return '$tag 릴리스가 진행 중입니다.';
  }

  @override
  String get makeReleaseResumeAction => '이어서 하기';

  @override
  String get makeHistoryTried => '실행 확인';

  @override
  String get makeHistoryBeta => '베타';

  @override
  String get makeHistoryRelease => '릴리스';

  @override
  String get makeHistoryNotYet => '아직 안 함';

  @override
  String makeHistoryBehind(int count, String label) {
    return '커밋 $count개 전 ($label)';
  }

  @override
  String makeHistoryElsewhere(String label) {
    return '다른 커밋 ($label)';
  }

  @override
  String makeHistoryDirty(String label) {
    return '커밋하지 않은 변경을 담음 ($label)';
  }

  @override
  String makeHistoryReleased(String tag) {
    return '$tag에 들어 있음';
  }

  @override
  String makeHistorySinceTag(String tag, int count) {
    return '$tag 뒤로 커밋 $count개';
  }

  @override
  String get makeHistoryNoTag => '아직 없음';

  @override
  String get makeConfirm => '확인함';

  @override
  String get makeConfirmAsk => '앱이 잘 되는지 봤으면 이 커밋에 남겨 두세요.';

  @override
  String get makeConfirmAskDirty =>
      '앱이 잘 되는지 봤으면 남겨 두세요. 커밋하지 않은 변경을 담아 실행한 것으로 적습니다.';

  @override
  String get makeConfirmed => '실행 확인을 남겼습니다.';

  @override
  String get makeNextPill => '다음 할 일';

  @override
  String get bdWinBuildTitle => 'Windows 빌드 (GitHub)';

  @override
  String get bdWinBuildWhy =>
      'Windows PC 없이 설치 파일을 만듭니다. GitHub에 올린 커밋만 빌드합니다.';

  @override
  String bdWinBuildTag(String tag) {
    return '태그 $tag';
  }

  @override
  String bdWinBuildAhead(int count) {
    return '아직 올리지 않은 커밋 $count개는 들어가지 않습니다.';
  }

  @override
  String get bdWinBuildStart => 'Windows 빌드';

  @override
  String get bdWinBuildAgain => '다시 빌드';

  @override
  String bdWinBuildConfirmTitle(String ref) {
    return '$ref을(를) Windows용으로 빌드할까요?';
  }

  @override
  String get bdWinBuildConfirmMessage =>
      '비공개 저장소라서 GitHub Actions 사용 시간을 씁니다. 보통 몇 분 걸리고, 태그나 릴리스는 바뀌지 않습니다.';

  @override
  String bdWinBuildStarted(String ref) {
    return '$ref의 Windows 빌드를 시작했습니다';
  }

  @override
  String get bdWinBuildWaiting => 'GitHub가 빌드를 시작하기를 기다리는 중…';

  @override
  String get bdWinBuildDownload => '설치 파일 받기';

  @override
  String get bdWinBuildDownloaded => 'Windows 설치 파일을 받았습니다';

  @override
  String get bdWinBuildUpload => '릴리스에 올리기';

  @override
  String bdWinBuildUploadTitle(String tag) {
    return '$tag 릴리스에 Windows 설치 파일을 올릴까요?';
  }

  @override
  String get bdWinBuildUploadMessage =>
      '빌드한 커밋이 태그와 같은지 확인한 뒤 설치 파일과 SHA256SUMS.txt를 올립니다.';

  @override
  String bdWinBuildNoRelease(String tag) {
    return '$tag 릴리스가 아직 없습니다. macOS 패키지를 먼저 올리면 여기서 더할 수 있습니다.';
  }

  @override
  String bdWinBuildOtherCommit(String tag) {
    return '이 빌드의 커밋이 지금 $tag 태그와 다릅니다. 다시 빌드하세요.';
  }

  @override
  String get bdWinBuildNoInstaller => '빌드 결과에서 이 버전의 Windows 설치 파일을 찾지 못했습니다.';
}
