import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/core/run_session.dart';
import 'package:daylight_taskbench/docks/flutty/beta/beta_controller.dart';
import 'package:daylight_taskbench/docks/flutty/beta/beta_plan.dart';
import 'package:daylight_taskbench/docks/flutty/flutter/flutter_project.dart';
import 'package:daylight_taskbench/docks/flutty/install/build_options.dart';
import 'package:daylight_taskbench/docks/flutty/ui/beta_section.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../os_screen.dart';

const _mac = FlutterProject(
  path: '/p/app',
  name: 'app',
  version: '1.3.0+30',
  hasIos: false,
  hasAndroid: false,
  hasMacos: true,
  hasWindows: true,
  macosAppName: 'Daylight Taskbench',
  windowsBinaryName: 'daylight_taskbench',
);

const _v = BetaVersion('1.3.1-beta+abc1234', '1.3.1');

BetaFacts _facts({String? identity, String? iss, String? iscc}) =>
    BetaFacts(version: _v, displayName: 'Daylight Taskbench', signIdentity: identity, innoScript: iss, iscc: iscc);

/// 명령마다 정해 둔 답을 준다 (첫 낱말 두 개로 고른다). 없으면 실패.
class _Runner extends CommandRunner {
  _Runner(this.answers) : super(log: CommandLog(), path: '/usr/bin');
  final Map<String, CommandResult> answers;
  final ran = <List<String>>[];
  void Function(List<String> args)? onRun;

  @override
  Future<CommandResult> run(
    List<String> args, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool quiet = false,
    String? stdin,
    RunHandle? handle,
    RunHandle? cancel,
    bool keepStdinOpen = false,
    void Function(String chunk)? onOutput,
  }) async {
    ran.add(args);
    onRun?.call(args);
    if (handle?.cancelled ?? false) return const CommandResult(-15, '', '');
    for (var n = args.length; n > 0; n--) {
      final a = answers[args.take(n).join(' ')];
      if (a != null) return a;
    }
    return const CommandResult(0, '', '');
  }
}

void main() {
  group('beta version', () {
    test('a released version becomes the next patch beta with the commit', () {
      final v = betaVersionFor('1.3.0+30', tagged: true, sha: 'abc1234');
      expect(v!.full, '1.3.1-beta+abc1234');
      expect(v.numeric, '1.3.1');
    });

    test('an unreleased version keeps its number; dirty is marked', () {
      expect(betaVersionFor('1.4.0+31', tagged: false, sha: 'abc1234', dirty: true)!.full, '1.4.0-beta+abc1234.dirty');
      expect(betaVersionFor('1.4.0', tagged: false)!.full, '1.4.0-beta');
    });

    test('a pre-release gets .beta only once tagged', () {
      expect(betaVersionFor('1.4.0-rc.1+31', tagged: true, sha: 'abc')!.full, '1.4.0-rc.1.beta+abc');
      expect(betaVersionFor('1.4.0-rc.1+31', tagged: false)!.full, '1.4.0-rc.1');
      expect(betaVersionFor('1.4.0-rc.1+31', tagged: true)!.numeric, '1.4.0');
    });

    test('unreadable versions and odd shas', () {
      expect(betaVersionFor(null, tagged: false), isNull);
      expect(betaVersionFor('next', tagged: false), isNull);
      expect(betaVersionFor('1.0.0', tagged: false, sha: 'not a sha')!.full, '1.0.0-beta');
    });
  });

  test('names and parsing', () {
    expect(betaFileName('Daylight Taskbench'), 'DaylightTaskbench');
    expect(betaFileName('###'), 'App');
    expect(parseIdentityDisplayName("  static const displayName = 'Daylight Taskbench';"), 'Daylight Taskbench');
    expect(
      parseDeveloperIdIdentity(
        '  1) AAAA "Apple Development: Me (X)"\n  2) BBBB "Developer ID Application: Jongyun Ahn (TEAM123456)"\n',
      ),
      'Developer ID Application: Jongyun Ahn (TEAM123456)',
    );
    expect(parseDeveloperIdIdentity('0 valid identities found'), isNull);
  });

  group('macOS plan', () {
    test('unsigned: build, copy, dmg', () {
      final p = buildBetaPlan(project: _mac, facts: _facts(), hostIsMac: true, hostIsWindows: false)!;
      expect(p.runnable, isTrue);
      expect(p.unsigned, isTrue);
      expect(p.steps.map((s) => s.kind), [BetaStepKind.build, BetaStepKind.copy, BetaStepKind.image]);
      expect(p.steps.first.args, [
        'flutter',
        'build',
        'macos',
        '--release',
        '--build-name=1.3.1',
        '--dart-define=APP_VERSION=1.3.1-beta+abc1234',
      ]);
      expect(p.output, '/p/app/build/beta/DaylightTaskbench-1.3.1-beta+abc1234-macos.dmg');
      expect(p.stageDir, '/p/app/build/beta/dmg');
      expect(p.steps[1].args, [
        'ditto',
        '/p/app/build/macos/Build/Products/Release/Daylight Taskbench.app',
        '/p/app/build/beta/dmg/Daylight Taskbench.app',
      ]);
      expect(p.steps[2].args, containsAllInOrder(['hdiutil', 'create', '-volname', 'Daylight Taskbench']));
    });

    test('Developer ID: signs, and notarizes when asked', () {
      const id = 'Developer ID Application: Me (TEAM123456)';
      final signed = buildBetaPlan(
        project: _mac,
        facts: _facts(identity: id),
        hostIsMac: true,
        hostIsWindows: false,
      )!;
      expect(signed.steps.map((s) => s.kind), [
        BetaStepKind.build,
        BetaStepKind.sign,
        BetaStepKind.copy,
        BetaStepKind.image,
      ]);
      expect(signed.steps[1].args, containsAllInOrder(['codesign', '--sign', id]));
      final notarized = buildBetaPlan(
        project: _mac,
        facts: _facts(identity: id),
        hostIsMac: true,
        hostIsWindows: false,
        notarize: true,
      )!;
      expect(notarized.steps.map((s) => s.kind).skip(4), [BetaStepKind.notarize, BetaStepKind.staple]);
      expect(notarized.steps[4].args, contains(betaNotaryProfile));
    });

    test('flavor and build options flow into the build and the app path', () {
      final p = buildBetaPlan(
        project: _mac,
        facts: _facts(),
        hostIsMac: true,
        hostIsWindows: false,
        options: const BuildOptions(flavor: 'dev', target: 'lib/main_dev.dart'),
      )!;
      expect(p.steps.first.args, containsAllInOrder(['--flavor', 'dev', '-t', 'lib/main_dev.dart']));
      expect(p.steps[1].args[1], contains('/Release-dev/'));
    });

    test('no macOS folder: not offered; no app name: blocked', () {
      const noMac = FlutterProject(path: '/p', name: 'p', hasIos: true, hasAndroid: true);
      expect(buildBetaPlan(project: noMac, facts: _facts(), hostIsMac: true, hostIsWindows: false), isNull);
      const noName = FlutterProject(path: '/p', name: 'p', hasIos: false, hasAndroid: false, hasMacos: true);
      final p = buildBetaPlan(project: noName, facts: _facts(), hostIsMac: true, hostIsWindows: false)!;
      expect(p.blockers, [BetaBlocker.noAppName]);
      expect(p.runnable, isFalse);
    });
  });

  group('Windows plan', () {
    test('without app.iss: zip the Release folder', () {
      final p = buildBetaPlan(project: _mac, facts: _facts(), hostIsMac: false, hostIsWindows: true)!;
      expect(p.steps.map((s) => s.kind), [BetaStepKind.build, BetaStepKind.zip]);
      expect(p.steps.first.args[2], 'windows');
      expect(p.output, r'/p/app\build\beta\DaylightTaskbench-1.3.1-beta+abc1234-windows-x64.zip');
      expect(p.steps[1].args, containsAllInOrder(['tar', '-a', '-c', '-f', p.output, '-C']));
    });

    test('with app.iss and Inno Setup: an installer in build/beta', () {
      final p = buildBetaPlan(
        project: _mac,
        facts: _facts(iss: r'C:\r\installer\windows\app.iss', iscc: r'C:\Inno\ISCC.exe'),
        hostIsMac: false,
        hostIsWindows: true,
      )!;
      expect(p.runnable, isTrue);
      expect(p.steps[1].args, [
        r'C:\Inno\ISCC.exe',
        '/DMyAppName=Daylight Taskbench',
        '/DMyFileName=DaylightTaskbench',
        '/DMyAppVersion=1.3.1-beta+abc1234',
        '/DMyAppNumericVersion=1.3.1',
        '/DMyAppExeName=daylight_taskbench.exe',
        r'/O/p/app\build\beta',
        '/FDaylightTaskbench-1.3.1-beta+abc1234-windows-x64-setup',
        r'C:\r\installer\windows\app.iss',
      ]);
      expect(p.output, r'/p/app\build\beta\DaylightTaskbench-1.3.1-beta+abc1234-windows-x64-setup.exe');
    });

    test('app.iss without Inno Setup is blocked', () {
      final p = buildBetaPlan(
        project: _mac,
        facts: _facts(iss: r'C:\r\installer\windows\app.iss'),
        hostIsMac: false,
        hostIsWindows: true,
      )!;
      expect(p.blockers, [BetaBlocker.noInnoSetup]);
    });
  });

  test('Windows: zip skips the installer even without Inno Setup', () {
    final p = buildBetaPlan(
      project: _mac,
      facts: _facts(iss: r'C:\p\app.iss'),
      hostIsMac: false,
      hostIsWindows: true,
      zip: true,
    )!;
    expect(p.runnable, isTrue);
    expect(p.steps.map((s) => s.kind), [BetaStepKind.build, BetaStepKind.zip]);
    expect(p.output, endsWith('.zip'));
  });

  group('Android plan', () {
    const both = FlutterProject(
      path: '/p/app',
      name: 'app',
      hasIos: false,
      hasAndroid: true,
      hasMacos: true,
      macosAppName: 'Daylight Taskbench',
    );

    test('builds a release APK with the beta version and copies it into build/beta', () {
      final p = buildBetaPlan(
        project: both,
        facts: _facts(),
        hostIsMac: true,
        hostIsWindows: false,
        target: BetaTarget.android,
      )!;
      expect(p.runnable, isTrue);
      expect(p.steps.single.args, [
        'flutter',
        'build',
        'apk',
        '--release',
        '--build-name=1.3.1',
        '--dart-define=APP_VERSION=1.3.1-beta+abc1234',
      ]);
      expect(p.copyFrom, '/p/app/build/app/outputs/flutter-apk/app-release.apk');
      expect(p.output, '/p/app/build/beta/DaylightTaskbench-1.3.1-beta+abc1234-android.apk');
    });

    test('works from Windows too, and flavors change the APK name', () {
      final p = buildBetaPlan(
        project: both,
        facts: _facts(),
        hostIsMac: false,
        hostIsWindows: true,
        target: BetaTarget.android,
        options: const BuildOptions(flavor: 'dev'),
      )!;
      expect(p.steps.single.args, containsAllInOrder(['apk', '--flavor', 'dev']));
      expect(p.copyFrom, endsWith('/flutter-apk/app-dev-release.apk'));
    });

    test('no android folder: not offered', () {
      expect(
        buildBetaPlan(
          project: _mac,
          facts: _facts(),
          hostIsMac: true,
          hostIsWindows: false,
          target: BetaTarget.android,
        ),
        isNull,
      );
    });

    test('debug signing is recognised in Kotlin and Groovy build files', () {
      const kts = '''
    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            signingConfig = signingConfigs.getByName("debug")
        }
    }''';
      const groovy = '''
    buildTypes {
        release {
            signingConfig signingConfigs.debug
        }
    }''';
      const signed = '''
    signingConfigs {
        create("release") { storeFile = file(keystoreProperties["storeFile"] as String) }
    }
    buildTypes {
        release { signingConfig = signingConfigs.getByName("release") }
    }''';
      expect(parseAndroidDebugSigned(kts), isTrue);
      expect(parseAndroidDebugSigned(groovy), isTrue);
      expect(parseAndroidDebugSigned(signed), isFalse);
    });
  });

  group('controller', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('reads git and the keychain into facts', () async {
      final runner = _Runner({
        'git rev-parse --short': const CommandResult(0, 'abc1234\n', ''),
        'git status': const CommandResult(0, ' M lib/main.dart\n', ''),
        'git tag': const CommandResult(0, 'v1.3.0\n', ''),
        'security find-identity': const CommandResult(0, '1) X "Developer ID Application: Me (T)"\n', ''),
      });
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false);
      final f = (await c.readFacts(_mac))!;
      expect(f.version.full, '1.3.1-beta.1+abc1234.dirty');
      expect(f.displayName, 'Daylight Taskbench');
      expect(f.signIdentity, 'Developer ID Application: Me (T)');
      expect(runner.ran, anyElement(equals(['git', 'tag', '--list', 'v1.3.0'])));
    });

    test('the version comes from pubspec.yaml on disk, not the one read at detection', () async {
      final dir = await Directory.systemTemp.createTemp('beta_test');
      addTearDown(() => dir.delete(recursive: true));
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: app\nversion: 2.0.0+40\n');
      final project = FlutterProject(
        path: dir.path,
        name: 'app',
        version: '1.3.0+30',
        hasIos: false,
        hasAndroid: false,
        hasMacos: true,
        macosAppName: 'App',
      );
      final runner = _Runner({'git rev-parse --short': const CommandResult(0, 'abc1234\n', '')});
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false);
      expect((await c.readFacts(project))!.version.full, '2.0.0-beta.1+abc1234');
      expect(runner.ran, anyElement(equals(['git', 'tag', '--list', 'v2.0.0'])));
    });

    test('editing pubspec.yaml while the section is shown updates the version', () async {
      final dir = await Directory.systemTemp.createTemp('beta_test');
      addTearDown(() => dir.delete(recursive: true));
      final pubspec = File('${dir.path}/pubspec.yaml')..writeAsStringSync('name: app\nversion: 1.4.0+31\n');
      final project = FlutterProject(
        path: dir.path,
        name: 'app',
        version: '1.4.0+31',
        hasIos: false,
        hasAndroid: false,
        hasMacos: true,
        macosAppName: 'App',
      );
      final c = BetaController(runner: _Runner({}), hostIsMac: true, hostIsWindows: false)
        ..update(project, const BuildOptions());
      addTearDown(c.dispose);
      c.show();
      Future<void> until(String version) async {
        for (var i = 0; i < 50 && c.facts?.version.full != version; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        expect(c.facts?.version.full, version);
      }

      await until('1.4.0-beta.1');
      // 편집기처럼 다른 파일에 쓰고 바꿔치기한다.
      File('${dir.path}/pubspec.tmp')
        ..writeAsStringSync('name: app\nversion: 1.5.0-beta.2+32\n')
        ..renameSync(pubspec.path);
      await until('1.5.0-beta.2');
    });

    test('the target follows what the project supports and the saved choice', () async {
      const androidOnly = FlutterProject(path: '/p/a', name: 'a', version: '1.0.0', hasIos: true, hasAndroid: true);
      final c = BetaController(runner: _Runner({}), hostIsMac: true, hostIsWindows: false)
        ..update(androidOnly, const BuildOptions());
      expect(c.available, isTrue);
      expect(c.desktopAvailable, isFalse);
      expect(c.target, BetaTarget.android);
      expect(c.canChooseTarget, isFalse);

      const both = FlutterProject(
        path: '/p/b',
        name: 'b',
        version: '1.0.0',
        hasIos: false,
        hasAndroid: true,
        hasMacos: true,
        macosAppName: 'B',
      );
      c.update(both, const BuildOptions());
      expect(c.target, BetaTarget.desktop);
      expect(c.canChooseTarget, isTrue);
      c.setTarget(BetaTarget.android);
      expect(c.target, BetaTarget.android);
    });

    test('an Android beta copies the built APK under its beta name, and reads the signing', () async {
      final dir = await Directory.systemTemp.createTemp('beta_test');
      addTearDown(() => dir.delete(recursive: true));
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: app\nversion: 0.2.0+3\n');
      Directory('${dir.path}/android/app').createSync(recursive: true);
      File('${dir.path}/android/app/build.gradle.kts')
          .writeAsStringSync('release { signingConfig = signingConfigs.getByName("debug") }');
      // `flutter build apk`가 남겼을 결과물 (실행은 가짜라 미리 만들어 둔다).
      final apk = File('${dir.path}/build/app/outputs/flutter-apk/app-release.apk')
        ..createSync(recursive: true)
        ..writeAsStringSync('apk');
      final project = FlutterProject(path: dir.path, name: 'app', version: '0.2.0+3', hasIos: false, hasAndroid: true);
      final runner = _Runner({'git rev-parse --short': const CommandResult(0, 'abc1234\n', '')});
      final ends = <RunEnd?>[];
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false, watchPubspec: false, onRunEnded: ends.add)
        ..update(project, const BuildOptions());
      await c.start();
      expect([ends.single!.ok, ends.single!.what, ends.single!.folder], [true, 'app-0.2.0-beta.1+abc1234-android.apk', dir.path]);
      expect(c.facts!.androidDebugSigned, isTrue);
      expect(runner.ran.where((a) => a.first == 'security'), isEmpty);
      expect(c.output, '${dir.path}/build/beta/app-0.2.0-beta.1+abc1234-android.apk');
      expect(File(c.output!).readAsStringSync(), 'apk');
      expect(apk.existsSync(), isTrue);
    });

    test('nothing is read until the section is shown', () async {
      final runner = _Runner({});
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false);
      c.update(_mac, const BuildOptions());
      expect(c.available, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(runner.ran, isEmpty);
      c.show();
      // 명령 전에 파일을 읽으므로 몇 틱이 걸릴지 정해져 있지 않다.
      for (var i = 0; i < 100 && runner.ran.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(runner.ran, isNotEmpty);
    });

    test('start prepares the DMG folder, runs the steps and keeps the output', () async {
      final dir = await Directory.systemTemp.createTemp('beta_test');
      addTearDown(() => dir.delete(recursive: true));
      final project = FlutterProject(
        path: dir.path,
        name: 'app',
        version: '0.2.0+3',
        hasIos: false,
        hasAndroid: false,
        hasMacos: true,
        macosAppName: 'App',
      );
      final runner = _Runner({'git rev-parse --short': const CommandResult(0, 'abc1234\n', '')});
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false)
        ..update(project, const BuildOptions());
      await c.start();
      expect(c.statuses, everyElement(StepStatus.done));
      expect(c.output, '${dir.path}/build/beta/App-0.2.0-beta.1+abc1234-macos.dmg');
      expect(Link('${dir.path}/build/beta/dmg/Applications').targetSync(), '/Applications');
      expect(runner.ran.where((a) => a.first == 'hdiutil'), hasLength(1));
    }, skip: macOnly);

    test('a failed notarization is told apart, and other work blocks the start', () async {
      final dir = await Directory.systemTemp.createTemp('beta_test');
      addTearDown(() => dir.delete(recursive: true));
      final project = FlutterProject(
        path: dir.path,
        name: 'app',
        version: '0.2.0',
        hasIos: false,
        hasAndroid: false,
        hasMacos: true,
        macosAppName: 'App',
      );
      final runner = _Runner({
        'security find-identity': const CommandResult(0, '"Developer ID Application: Me (T)"', ''),
        'xcrun notarytool': const CommandResult(69, '', 'No Keychain password item found for profile'),
      });
      var busy = true;
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false, isBusyElsewhere: () => busy)
        ..update(project, const BuildOptions());
      await c.start();
      expect(runner.ran, isEmpty);
      busy = false;
      await c.start();
      expect(c.failure, BetaFailure.notary);
      // DMG는 이미 만들어졌다 — 버리지 않고 공증만 다시 할 수 있다.
      expect(c.output, endsWith('-macos.dmg'));
      expect(c.notarized, isFalse);
      expect(c.canNotarizeOnly, isTrue);
      expect(c.statuses.last, StepStatus.pending);

      runner.answers.remove('xcrun notarytool');
      runner.ran.clear();
      await c.notarizeOnly();
      expect(runner.ran.map((a) => a.take(2).join(' ')), ['xcrun notarytool', 'xcrun stapler']);
      expect([c.failure, c.notarized, c.canNotarizeOnly], [null, true, false]);
      expect(c.output, endsWith('-macos.dmg'));
      expect(c.statuses, everyElement(StepStatus.done));
    });

    test('stopping during notarization keeps the DMG; stopping the build does not', () async {
      final dir = await Directory.systemTemp.createTemp('beta_test');
      addTearDown(() => dir.delete(recursive: true));
      final project = FlutterProject(
        path: dir.path,
        name: 'app',
        version: '0.2.0',
        hasIos: false,
        hasAndroid: false,
        hasMacos: true,
        macosAppName: 'App',
      );
      final runner = _Runner({
        'security find-identity': const CommandResult(0, '"Developer ID Application: Me (T)"', ''),
      });
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false)
        ..update(project, const BuildOptions());
      runner.onRun = (args) {
        if (args.contains('notarytool')) {
          expect(c.notarizing, isTrue);
          c.cancel();
        }
      };
      await c.start();
      expect([c.failure, c.notarized, c.canNotarizeOnly], [null, false, true]);
      expect(c.output, endsWith('-macos.dmg'));

      runner.onRun = (args) {
        if (args.first == 'flutter') {
          expect(c.notarizing, isFalse);
          c.cancel();
        }
      };
      await c.start();
      expect(c.output, isNull);
      expect(c.canNotarizeOnly, isFalse);
    });

    test('signing and the installer can be skipped, and the choice is remembered', () async {
      final runner = _Runner({
        'security find-identity': const CommandResult(0, '"Developer ID Application: Me (T)"', ''),
      });
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false, watchPubspec: false)
        ..update(_mac, const BuildOptions());
      await c.refresh();
      expect(c.plan!.steps.map((s) => s.kind), contains(BetaStepKind.notarize));
      c.setSign(false);
      c.setZip(true);
      expect(c.plan!.steps.map((s) => s.kind), [BetaStepKind.build, BetaStepKind.copy, BetaStepKind.image]);

      final again = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false, watchPubspec: false)
        ..update(_mac, const BuildOptions());
      await again.refresh();
      expect([again.sign, again.zip], [false, true]);
    });

    test('an unreadable version blocks until the fallback is accepted', () async {
      const odd = FlutterProject(
        path: '/p/odd',
        name: 'odd',
        version: 'next',
        hasIos: false,
        hasAndroid: false,
        hasMacos: true,
        macosAppName: 'Odd',
      );
      final runner = _Runner({'git rev-parse --short': const CommandResult(0, 'abc1234\n', '')});
      final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false, watchPubspec: false)
        ..update(odd, const BuildOptions());
      await c.refresh();
      expect(c.plan, isNull);
      await c.acceptFallbackVersion();
      expect(c.facts!.version.full, '0.0.0-beta.1+abc1234');
      expect(c.plan!.runnable, isTrue);
      // 다른 프로젝트까지 따라가지 않는다.
      c.update(_mac, const BuildOptions());
      expect(c.useFallbackVersion, isFalse);
    });
  });

  testWidgets('the section fits the docked width and shows version, signing and steps', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(380, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final runner = _Runner({
      'git rev-parse --short': const CommandResult(0, 'abc1234\n', ''),
      'git tag': const CommandResult(0, 'v1.3.0\n', ''),
      'security find-identity': const CommandResult(0, '"Developer ID Application: Me (TEAM123456)"', ''),
    });
    final c = BetaController(runner: runner, hostIsMac: true, hostIsWindows: false)..update(_mac, const BuildOptions());
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: c,
              builder: (_, _) => SingleChildScrollView(child: BetaSection(controller: c)),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text('Version 1.3.1-beta.1+abc1234'), findsOneWidget);
    expect(find.text('Signed with Developer ID Application: Me (TEAM123456)'), findsOneWidget);
    expect(find.textContaining('Notarize'), findsWidgets);
    expect(find.text('6. Staple the ticket'), findsOneWidget);
    expect(find.text('Make beta installer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  Future<void> pumpSection(WidgetTester tester, BetaController c) async {
    tester.view.physicalSize = const Size(380, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: c,
              builder: (_, _) => SingleChildScrollView(child: BetaSection(controller: c)),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
  }

  FilledButton makeButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.ancestor(of: find.text('Make beta installer'), matching: find.bySubtype<FilledButton>()),
  );

  testWidgets('turning signing off drops notarizing and says what the receiver will see', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final c = BetaController(
      runner: _Runner({'security find-identity': const CommandResult(0, '"Developer ID Application: Me (T)"', '')}),
      hostIsMac: true,
      hostIsWindows: false,
    )..update(_mac, const BuildOptions());
    await pumpSection(tester, c);
    await tester.tap(find.text('Sign with Developer ID'));
    await tester.pump();
    expect(find.textContaining('Signing and notarizing are skipped'), findsOneWidget);
    expect(find.text('3. Make the DMG'), findsOneWidget);
    expect(makeButton(tester).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without Inno Setup a zip can be made instead', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late Directory dir;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('beta_test');
      File('${dir.path}/installer/windows/app.iss')
        ..createSync(recursive: true)
        ..writeAsStringSync('');
    });
    addTearDown(() => tester.runAsync(() => dir.delete(recursive: true)));
    final c = BetaController(runner: _Runner({}), hostIsMac: false, hostIsWindows: true, watchPubspec: false)
      ..update(
        FlutterProject(
          path: dir.path,
          name: 'app',
          version: '1.0.0',
          hasIos: false,
          hasAndroid: false,
          hasWindows: true,
          windowsBinaryName: 'app',
        ),
        const BuildOptions(),
      );
    await pumpSection(tester, c);
    expect(makeButton(tester).onPressed, isNull);
    await tester.tap(find.text('Make a zip'));
    await tester.pump();
    expect(makeButton(tester).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('another build in progress is explained and can be stopped', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var busy = true;
    final c = BetaController(
      runner: _Runner({}),
      hostIsMac: true,
      hostIsWindows: false,
      isBusyElsewhere: () => busy,
      stopElsewhere: () => busy = false,
    )..update(_mac, const BuildOptions());
    await pumpSection(tester, c);
    expect(makeButton(tester).onPressed, isNull);
    await tester.tap(find.text('Stop'));
    c.update(_mac, const BuildOptions());
    await tester.pump();
    expect(busy, isFalse);
    expect(makeButton(tester).onPressed, isNotNull);
  });

  testWidgets('a project with macOS and Android offers both targets', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(380, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const both = FlutterProject(
      path: '/p/app',
      name: 'app',
      version: '1.3.0+30',
      hasIos: false,
      hasAndroid: true,
      hasMacos: true,
      macosAppName: 'Daylight Taskbench',
    );
    final c = BetaController(runner: _Runner({}), hostIsMac: true, hostIsWindows: false, watchPubspec: false)
      ..update(both, const BuildOptions());
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: c,
              builder: (_, _) => SingleChildScrollView(child: BetaSection(controller: c)),
            ),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text('macOS'), findsOneWidget);
    expect(find.text('Android APK'), findsOneWidget);
    expect(find.text('3. Make the DMG'), findsOneWidget);

    await tester.tap(find.text('Android APK'));
    await tester.pump();
    expect(c.target, BetaTarget.android);
    expect(find.text('3. Make the DMG'), findsNothing);
    expect(find.textContaining('flutter build apk --release'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the refresh button reads an edited pubspec.yaml again', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(380, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late Directory dir;
    late BetaController c;
    await tester.runAsync(() async {
      dir = await Directory.systemTemp.createTemp('beta_test');
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: app\nversion: 1.4.0+31\n');
    });
    addTearDown(() => tester.runAsync(() => dir.delete(recursive: true)));
    final project = FlutterProject(
      path: dir.path,
      name: 'app',
      version: '1.4.0+31',
      hasIos: false,
      hasAndroid: false,
      hasMacos: true,
      macosAppName: 'App',
    );
    // 단추만으로 바뀌는지 보려고 파일 감시는 끈다.
    c = BetaController(runner: _Runner({}), hostIsMac: true, hostIsWindows: false, watchPubspec: false)
      ..update(project, const BuildOptions());
    // 파일 읽기는 진짜 I/O라 runAsync 로 기다리고, 그 뒤 이어지는 일은 pump 로 흘려보낸다.
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
    }

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: c,
            builder: (_, _) => SingleChildScrollView(child: BetaSection(controller: c)),
          ),
        ),
      ),
    );
    await settle();
    expect(find.text('Version 1.4.0-beta.1'), findsOneWidget);

    await tester.runAsync(() async {
      File('${dir.path}/pubspec.yaml').writeAsStringSync('name: app\nversion: 1.5.0-beta.2+32\n');
    });
    await settle();
    // 감시가 꺼져 있으니 단추를 누르기 전에는 그대로다.
    expect(find.text('Version 1.4.0-beta.1'), findsOneWidget);

    await tester.tap(find.byTooltip('Read again'));
    await settle();
    expect(find.text('Version 1.5.0-beta.2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
