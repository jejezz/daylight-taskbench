// 베타 설치 파일 (PLAN.md "베타 설치 파일") — 버전 올림·커밋·태그 없이 지금 체크아웃을 release로 빌드해
// 이 컴퓨터의 설치 파일(macOS DMG, Windows setup.exe 또는 zip)이나 Android APK를 `build/beta/`에 만든다.
//
// 이 파일은 "무엇을 실행할지"만 정한다 (화면에 보이는 명령과 실제 명령이 같다). 사실 읽기와 실행은 beta_controller.dart.

import '../../../core/command_log.dart';
import '../../../core/run_session.dart' show RunStep;
import '../flutter/flutter_project.dart';
import '../install/build_options.dart';
import 'beta_build_cache.dart';
import 'beta_number.dart';

/// 공증에 쓰는 키체인 프로필. 규약 `desktop/scripts/package.sh`와 같은 이름이다.
const betaNotaryProfile = 'daylight-notary';

/// 베타 버전 문자열.
class BetaVersion {
  const BetaVersion(this.full, this.numeric, {this.series});

  /// 앱 안(`APP_VERSION`)과 파일 이름에 쓰는 값. 예: `1.3.1-beta.2+92d709e`.
  final String full;

  /// 번호를 세는 단위. 예: `1.3.1-beta`. 번호를 붙이지 않는 버전이면 null.
  final String? series;

  /// 숫자만: `--build-name`과 Windows 파일 버전에 쓴다. 예: `1.3.1`.
  final String numeric;
}

/// pubspec 버전으로 베타 버전을 만든다. 읽을 수 없으면 null.
///
/// - 그 버전에 이미 태그가 있으면(출시됨) 다음 patch의 베타다 — 업데이트 확인이 베타를 출시판보다 낮게 보지 않게.
/// - 프리릴리스 버전(`1.4.0-rc.1`)은 그 뒤에 `.beta`를 붙인다(태그가 있을 때만) — 순서상 rc.1보다 높고 1.4.0보다 낮다.
/// - 공개한 베타(`1.4.0-beta.3`) 뒤에는 같은 이름으로 번호만 잇는다 (`beta.4`부터).
/// - [numberOf]가 그 버전의 몇 번째 베타인지 정한다 (`beta.2`). 태그하지 않은 프리릴리스는 사용자가 이미 이름을 정한 것이라 붙이지 않는다.
/// - `+` 뒤에는 커밋을 적는다. 커밋하지 않은 변경이 있으면 `.dirty`.
BetaVersion? betaVersionFor(
  String? pubspecVersion, {
  required bool tagged,
  String? sha,
  bool dirty = false,
  int Function(String series, int atLeast)? numberOf,
}) {
  final m = RegExp(r'^\s*(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+\S*)?\s*$').firstMatch(pubspecVersion ?? '');
  if (m == null) return null;
  final major = int.parse(m[1]!), minor = int.parse(m[2]!);
  var patch = int.parse(m[3]!);
  final pre = m[4];
  String label;
  var atLeast = 1;
  if (pre == null) {
    if (tagged) patch++;
    label = 'beta';
  } else {
    final published = tagged ? RegExp(r'^beta\.(\d+)$').firstMatch(pre) : null;
    if (published != null) atLeast = int.parse(published[1]!) + 1;
    label = published != null ? 'beta' : (tagged ? '$pre.beta' : pre);
  }
  final numeric = '$major.$minor.$patch';
  final meta = [if (sha != null && RegExp(r'^[0-9a-f]+$').hasMatch(sha)) sha, if (dirty) 'dirty'].join('.');
  final series = pre == null || tagged ? '$numeric-$label' : null;
  final number = series == null ? null : numberOf?.call(series, atLeast);
  return BetaVersion(
    '$numeric-$label${number == null ? '' : '.$number'}${meta.isEmpty ? '' : '+$meta'}',
    numeric,
    series: series,
  );
}

/// 버전을 읽을 수 없을 때 사용자가 고르면 쓰는 버전. 어떤 출시판보다도 낮다.
BetaVersion fallbackBetaVersion({String? sha, bool dirty = false, int Function(String series, int atLeast)? numberOf}) =>
    betaVersionFor('0.0.0', tagged: false, sha: sha, dirty: dirty, numberOf: numberOf)!;

/// 파일 이름에 쓰는 앱 이름: 표시 이름에서 글자·숫자만 (`Daylight Taskbench` → `DaylightTaskbench`).
String betaFileName(String displayName) {
  final kept = displayName.replaceAll(RegExp(r'[^0-9A-Za-z]'), '');
  return kept.isEmpty ? 'App' : kept;
}

/// `lib/app_identity.dart`의 `displayName = '…'` (규약 identity.md). 없으면 null.
String? parseIdentityDisplayName(String source) => RegExp(r"displayName\s*=\s*'([^']+)'").firstMatch(source)?[1];

/// `security find-identity -v -p codesigning` 출력에서 첫 "Developer ID Application" 인증서 이름.
String? parseDeveloperIdIdentity(String output) => RegExp(r'"(Developer ID Application:[^"]+)"').firstMatch(output)?[1];

/// Android 앱의 release 빌드가 debug 키로 서명되는지 (Flutter 템플릿 그대로: `signingConfig = signingConfigs.getByName("debug")`).
bool parseAndroidDebugSigned(String gradle) =>
    RegExp(r'signingConfig\s*=?\s*signingConfigs\.(?:getByName\(\s*"debug"\s*\)|debug\b)').hasMatch(gradle);

/// 무엇의 베타를 만드는가: 이 컴퓨터의 데스크톱 앱, 또는 Android APK (어느 OS에서든 만들 수 있다).
enum BetaTarget { desktop, android }

/// 베타를 만들기 전에 읽어 둔 사실 (git·키체인·도구). 계획은 이것만 보고 정한다.
class BetaFacts {
  const BetaFacts({
    required this.version,
    required this.displayName,
    this.signIdentity,
    this.innoScript,
    this.iscc,
    this.androidDebugSigned = false,
    this.commit,
    this.dirty = false,
    this.pristine = false,
    this.number,
    this.last,
    this.commitsSinceLast,
    this.numbersKey,
    this.builds = const [],
  });

  final BetaVersion version;

  /// 지금 커밋 (짧은 이름).
  final String? commit;

  /// 커밋하지 않은 변경이 있다 (새로 만든 파일은 빼고).
  final bool dirty;

  /// 커밋한 그대로다 — 새 파일도 없다. 이때만 지난 빌드를 다시 쓴다.
  final bool pristine;

  /// 이번 베타의 번호. 번호를 붙이지 않는 버전이면 null.
  final int? number;

  /// 이 버전에서 지난번에 만든 베타와 그 뒤로 생긴 커밋 수 (모르면 null).
  final BetaMark? last;
  final int? commitsSinceLast;

  /// 번호를 기억하는 자리 (저장소와 프로젝트).
  final String? numbersKey;

  /// 이 커밋으로 만들어 그대로 남아 있는 빌드들.
  final List<BetaBuild> builds;

  /// 앱 표시 이름 (DMG 볼륨·설치 프로그램 이름).
  final String displayName;

  /// macOS: 키체인의 "Developer ID Application" 인증서. 없으면 Flutter가 해 둔 서명(보통 이 Mac 전용) 그대로.
  final String? signIdentity;

  /// Windows: `installer/windows/app.iss` (프로젝트 폴더 또는 저장소 루트). 없으면 zip을 만든다.
  final String? innoScript;

  /// Windows: Inno Setup의 `ISCC.exe`. [innoScript]가 있는데 이것이 없으면 만들 수 없다.
  final String? iscc;

  /// Android: release 서명 설정이 없어 debug 키로 서명된다.
  final bool androidDebugSigned;
}

enum BetaStepKind { build, sign, copy, image, notarize, staple, installer, zip }

class BetaStep implements RunStep {
  const BetaStep(this.kind, this.args, {this.workingDirectory});

  final BetaStepKind kind;
  @override
  final List<String> args;
  @override
  final String? workingDirectory;
  @override
  Map<String, String> get environment => const {};
  @override
  bool get interactive => false;

  String get commandLine => formatCommandLine(args);
}

/// 만들 수 없는 이유.
enum BetaBlocker { noAppName, noInnoSetup }

class BetaPlan {
  const BetaPlan(
    this.steps,
    this.blockers, {
    this.output,
    this.stageDir,
    this.copyFrom,
    this.buildArgs = const [],
    this.artifact,
    this.reused = false,
  });

  /// 빌드 명령 (건너뛰어도 있다)과 그 결과가 생기는 자리.
  final List<String> buildArgs;
  final String? artifact;

  /// 지난 빌드를 다시 써서 빌드 단계가 없다.
  final bool reused;

  final List<BetaStep> steps;
  final List<BetaBlocker> blockers;

  /// 만들어질 설치 파일.
  final String? output;

  /// macOS: DMG에 담을 폴더 (앱 + `/Applications` 바로가기). 실행 전에 비우고 바로가기를 만든다.
  final String? stageDir;

  /// 단계가 모두 끝난 뒤 [output]으로 복사할 빌드 결과 (Android APK — 이름에 베타 버전을 붙여 `build/beta/`에 둔다).
  final String? copyFrom;

  bool get runnable => blockers.isEmpty && steps.isNotEmpty;

  /// 서명하지 않은 macOS 베타 — 다른 Mac에서는 "확인 없이 열기"가 필요하다.
  bool get unsigned => !steps.any((s) => s.kind == BetaStepKind.sign);

  /// 공증 단계의 번호. 없으면 null.
  int? get notarizeIndex {
    final i = steps.indexWhere((s) => s.kind == BetaStepKind.notarize);
    return i < 0 ? null : i;
  }
}

/// [sign]을 끄면 인증서가 있어도 서명·공증을 건너뛴다. [zip]이면 app.iss가 있어도 설치 프로그램 대신 zip으로 묶는다.
///
/// 이 컴퓨터의 베타 설치 파일 계획. 이 OS의 데스크톱을 프로젝트가 지원하지 않으면 null (칸에 보이지 않는다).
BetaPlan? buildBetaPlan({
  required FlutterProject project,
  required BetaFacts facts,
  required bool hostIsMac,
  required bool hostIsWindows,
  BuildOptions options = const BuildOptions(),
  bool sign = true,
  bool notarize = false,
  bool zip = false,
  String windowsArch = 'x64',
  BetaTarget target = BetaTarget.desktop,
  bool reuse = false,
}) {
  /// 같은 명령으로 만든 빌드가 그대로 남아 있는가. 서명된 채 남은 앱은 서명하지 않는 베타에 쓰지 않는다.
  bool reusable(List<String> args, String artifact, {required bool signing}) =>
      reuse &&
      facts.builds.any((b) => b.artifact == artifact && formatCommandLine(b.args) == formatCommandLine(args) && (signing || !b.signed));

  final dir = project.path;
  final v = facts.version;
  final file = betaFileName(facts.displayName);
  final flavor = options.validFlavor;

  if (target == BetaTarget.android) {
    if (!project.hasAndroid) return null;
    // flavor가 있으면 APK 이름에 들어간다: app-<flavor>-release.apk. Dart 파일 API는 Windows에서도 `/`를 받는다.
    final apk = '$dir/build/app/outputs/flutter-apk/${flavor.isEmpty ? 'app-release' : 'app-$flavor-release'}.apk';
    final args = [
      'flutter',
      'build',
      'apk',
      '--release',
      '--build-name=${v.numeric}',
      '--dart-define=APP_VERSION=${v.full}',
      ...options.flutterArgs(flavorSupported: true),
    ];
    // 명령이 빌드 하나뿐이라 다시 쓰면 할 일이 복사만 남는다 — 그대로 빌드한다 (바뀐 것이 없으면 Gradle 이 금방 끝낸다).
    return BetaPlan(
      [BetaStep(BetaStepKind.build, args, workingDirectory: dir)],
      const [],
      output: '$dir/build/beta/$file-${v.full}-android.apk',
      copyFrom: apk,
    );
  }
  final build = [
    'flutter',
    'build',
    if (hostIsMac) 'macos' else 'windows',
    '--release',
    '--build-name=${v.numeric}',
    '--dart-define=APP_VERSION=${v.full}',
    ...options.flutterArgs(flavorSupported: true),
  ];

  if (hostIsMac) {
    if (!project.hasMacos) return null;
    final appName = project.macosAppName;
    if (appName == null) return const BetaPlan([], [BetaBlocker.noAppName]);
    final out = '$dir/build/beta';
    final stage = '$out/dmg';
    final config = flavor.isEmpty ? 'Release' : 'Release-$flavor';
    final app = '$dir/build/macos/Build/Products/$config/$appName.app';
    final dmg = '$out/$file-${v.full}-macos.dmg';
    final identity = sign ? facts.signIdentity : null;
    final reused = reusable(build, app, signing: identity != null);
    return BetaPlan(
      [
        if (!reused) BetaStep(BetaStepKind.build, build, workingDirectory: dir),
        if (identity != null)
          BetaStep(BetaStepKind.sign, [
            'codesign',
            '--force',
            '--deep',
            '--options',
            'runtime',
            '--timestamp',
            '--entitlements',
            'macos/Runner/Release.entitlements',
            '--sign',
            identity,
            app,
          ], workingDirectory: dir),
        BetaStep(BetaStepKind.copy, ['ditto', app, '$stage/$appName.app']),
        BetaStep(BetaStepKind.image, [
          'hdiutil',
          'create',
          '-volname',
          facts.displayName,
          '-srcfolder',
          stage,
          '-ov',
          '-format',
          'UDZO',
          dmg,
        ]),
        if (identity != null && notarize) ...[
          BetaStep(BetaStepKind.notarize, [
            'xcrun',
            'notarytool',
            'submit',
            dmg,
            '--keychain-profile',
            betaNotaryProfile,
            '--wait',
          ]),
          BetaStep(BetaStepKind.staple, ['xcrun', 'stapler', 'staple', dmg]),
        ],
      ],
      const [],
      output: dmg,
      stageDir: stage,
      buildArgs: build,
      artifact: app,
      reused: reused,
    );
  }

  if (hostIsWindows) {
    if (!project.hasWindows) return null;
    final exe = project.windowsBinaryName;
    if (exe == null) return const BetaPlan([], [BetaBlocker.noAppName]);
    final out = '$dir\\build\\beta';
    final release = flavor.isEmpty
        ? '$dir\\build\\windows\\$windowsArch\\runner\\Release'
        : '$dir\\build\\windows\\$windowsArch\\$flavor\\runner\\Release';
    final reused = reusable(build, release, signing: false);
    final buildStep = BetaStep(BetaStepKind.build, build, workingDirectory: dir);
    final iss = facts.innoScript;
    if (iss == null || zip) {
      final archive = '$out\\$file-${v.full}-windows-$windowsArch.zip';
      return BetaPlan(
        [
          if (!reused) buildStep,
          // Windows 10부터 들어 있는 tar(bsdtar)는 `-a`로 확장자를 보고 zip을 만든다.
          BetaStep(BetaStepKind.zip, ['tar', '-a', '-c', '-f', archive, '-C', release, '.'], workingDirectory: dir),
        ],
        const [],
        output: archive,
        buildArgs: build,
        artifact: release,
        reused: reused,
      );
    }
    final base = '$file-${v.full}-windows-$windowsArch-setup';
    final iscc = facts.iscc;
    return BetaPlan(
      [
        if (!reused) buildStep,
        BetaStep(BetaStepKind.installer, [
          iscc ?? 'ISCC.exe',
          '/DMyAppName=${facts.displayName}',
          '/DMyFileName=$file',
          '/DMyAppVersion=${v.full}',
          '/DMyAppNumericVersion=${v.numeric}',
          '/DMyAppExeName=$exe.exe',
          '/O$out',
          '/F$base',
          iss,
        ], workingDirectory: dir),
      ],
      [if (iscc == null) BetaBlocker.noInnoSetup],
      output: '$out\\$base.exe',
      buildArgs: build,
      artifact: release,
      reused: reused,
    );
  }
  return null;
}
