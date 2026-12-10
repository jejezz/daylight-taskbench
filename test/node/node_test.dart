// Node 칸의 순수 로직: 감지·종류·패키지 매니저·스크립트 역할·명령 조립·실패 처방·환경 점검 (docs/NODE_RUNNER.md §11).

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/core/check_status.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/node/detect/node_detector.dart';
import 'package:daylight_taskbench/docks/node/detect/node_project.dart';
import 'package:daylight_taskbench/docks/node/run/node_controller.dart';
import 'package:daylight_taskbench/docks/node/run/node_plan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_support.dart';

class _FakeDiagnostics implements NodeDiagnosticsService {
  _FakeDiagnostics({this.node = 'v20.11.0', this.manager = '10.2.0', this.electronEnv = false});

  final String? node;
  final String? manager;
  final bool electronEnv;

  @override
  Future<String?> nodeVersion() async => node;

  @override
  Future<String?> managerVersion(PackageManager pm) async => manager;

  @override
  bool electronRunAsNodeSet() => electronEnv;
}

Map<String, String> scripts(Map<String, String> m) => m;

NodeProject project(Map<String, Object?> json, {Map<String, DateTime> locks = const {}, NodeModulesState modules = NodeModulesState.ok}) {
  final p = parsePackageJson('/p', json.cast<String, dynamic>(), fallbackName: 'p');
  return NodeProject(
    path: p.path,
    name: p.name,
    kind: p.kind,
    scripts: p.scripts,
    packageManagerField: p.packageManagerField,
    lockfiles: locks,
    nodeModules: modules,
  );
}

void main() {
  late Directory dir;

  setUp(() async => dir = await tempDir('node'));
  tearDown(() => dir.deleteSync(recursive: true));

  void write(String rel, String text) => (File('${dir.path}/$rel')..createSync(recursive: true)).writeAsStringSync(text);

  group('NodeDetector', () {
    const detector = NodeDetector();

    test('스크립트가 있으면 켜지고, 이름·버전을 읽는다', () async {
      write('package.json', jsonEncode({'name': 'app', 'version': '1.2.3', 'scripts': {'start': 'node .'}}));
      final found = await detector.detect(dir.path);
      expect(found.single.name, 'app');
      expect(found.single.version, '1.2.3');
    });

    test('스크립트가 없어도 알려진 의존성(electron·vite…)이 있으면 켜진다', () async {
      write('package.json', jsonEncode({'devDependencies': {'electron': '^30'}}));
      expect(await detector.detect(dir.path), hasLength(1));
    });

    test('스크립트도 알려진 의존성도 없는 package.json 은 켜지지 않는다', () async {
      write('package.json', jsonEncode({'name': 'lib', 'dependencies': {'lodash': '1'}}));
      expect(await detector.detect(dir.path), isEmpty);
    });

    test('깨진 JSON·객체가 아닌 JSON 은 켜지지 않는다', () async {
      write('package.json', '{ not json');
      expect(await detector.detect(dir.path), isEmpty);
      write('package.json', '[]');
      expect(await detector.detect(dir.path), isEmpty);
    });

    test('Flutter 프로젝트 루트(pubspec.yaml 이 같이 있음)는 제외한다', () async {
      write('package.json', jsonEncode({'scripts': {'lint': 'eslint .'}}));
      write('pubspec.yaml', 'name: x');
      expect(await detector.detect(dir.path), isEmpty);
    });

    test('depth 0 에서 못 찾으면 바로 아래 폴더를 보고, node_modules·dist 는 건너뛴다', () async {
      write('desktop/package.json', jsonEncode({'name': 'desktop', 'scripts': {'dev': 'vite'}}));
      write('node_modules/x/package.json', jsonEncode({'scripts': {'test': 'x'}}));
      write('dist/package.json', jsonEncode({'scripts': {'test': 'x'}}));
      final found = await detector.detect(dir.path);
      expect(found.map((p) => p.name), ['desktop']);
    });

    test('workspaces 루트만 잡는다 (하위 패키지는 depth 0 에서 이미 잡혔으므로 찾지 않는다)', () async {
      write('package.json', jsonEncode({'name': 'root', 'workspaces': ['packages/*'], 'scripts': {'build': 'turbo build'}}));
      write('packages/a/package.json', jsonEncode({'name': 'a', 'scripts': {'build': 'tsc'}}));
      expect((await detector.detect(dir.path)).map((p) => p.name), ['root']);
    });
  });

  group('종류 판정', () {
    test('Electron > 웹 > 서버 > React Native > 일반 순서', () {
      expect(nodeKindOf({'electron', 'vite', 'express'}), NodeKind.electron);
      expect(nodeKindOf({'vite', 'express'}), NodeKind.web);
      expect(nodeKindOf({'express', 'react-native'}), NodeKind.server);
      expect(nodeKindOf({'react-native'}), NodeKind.reactNative);
      expect(nodeKindOf({'lodash'}), NodeKind.node);
    });

    test('dependencies 와 devDependencies 를 모두 본다', () {
      expect(project({'devDependencies': {'electron': '1'}}).kind, NodeKind.electron);
      expect(project({'dependencies': {'next': '1'}}).kind, NodeKind.web);
    });
  });

  group('패키지 매니저', () {
    final old = DateTime(2026, 1, 1);
    final recent = DateTime(2026, 6, 1);

    test('사용자 선택 > 잠금 파일 > packageManager 필드 > npm', () {
      expect(detectPackageManager(userChoice: 'yarn', lockfiles: {'pnpm-lock.yaml': old}).manager, PackageManager.yarn);
      expect(detectPackageManager(lockfiles: {'pnpm-lock.yaml': old}, packageManagerField: 'yarn@4').manager, PackageManager.pnpm);
      expect(detectPackageManager(packageManagerField: 'pnpm@9.1.0').manager, PackageManager.pnpm);
      expect(detectPackageManager().manager, PackageManager.npm);
      expect(detectPackageManager().source, PmSource.fallback);
    });

    test('잠금 파일 이름마다 매니저가 정해지고, 여럿이면 가장 최근 것을 쓴다', () {
      expect(detectPackageManager(lockfiles: {'bun.lockb': old}).manager, PackageManager.bun);
      expect(detectPackageManager(lockfiles: {'npm-shrinkwrap.json': old}).manager, PackageManager.npm);
      final c = detectPackageManager(lockfiles: {'package-lock.json': old, 'yarn.lock': recent});
      expect(c.manager, PackageManager.yarn);
      expect(c.detail, 'yarn.lock');
    });
  });

  group('스크립트 역할', () {
    ScriptRole role(String name, [String value = 'x']) => classifyScript(name, value).role;

    test('이름 규칙', () {
      expect(role('start'), ScriptRole.run);
      expect(role('dev:web'), ScriptRole.run);
      expect(role('build'), ScriptRole.build);
      expect(role('build:css'), ScriptRole.build);
      expect(role('build:win'), ScriptRole.package, reason: '패키징 단어가 든 build:* 는 패키징');
      expect(role('dist:mac'), ScriptRole.package);
      expect(role('make'), ScriptRole.package);
      expect(role('test:unit'), ScriptRole.test);
      expect(role('typecheck'), ScriptRole.lint);
      expect(role('lint:fix'), ScriptRole.lint);
      expect(role('postinstall'), ScriptRole.other);
    });

    test('이름으로 모르면 값으로 판단하고 "추정" 표시가 붙는다', () {
      final g = classifyScript('desktop', 'electron .');
      expect((g.role, g.guessed), (ScriptRole.run, true));
      expect(classifyScript('ship', 'electron-builder --win').role, ScriptRole.package);
      expect(classifyScript('web', 'vite build').role, ScriptRole.build);
      expect(classifyScript('web', 'vite').role, ScriptRole.run);
      expect(classifyScript('check-types', 'tsc --noEmit').role, ScriptRole.lint);
      expect(classifyScript('compile-all', 'tsc -p .').role, ScriptRole.build);
      expect(classifyScript('t', 'node --test').role, ScriptRole.test);
      expect(classifyScript('x', 'rm -rf out').role, ScriptRole.other);
      expect(classifyScript('start', 'node .').guessed, false, reason: '이름 규칙에서 맞았으면 추정이 아니다');
    });

    test('&& 로 이어진 명령은 조각마다 보고, 빌드 뒤 실행(tsc && electron .)은 실행이다', () {
      expect(classifyScript('go', 'tsc && electron .').role, ScriptRole.run);
      expect(classifyScript('go', 'vite build && electron-builder').role, ScriptRole.package);
    });

    test('pre·post 는 숨기고 본체에 표시만 한다', () {
      final list = buildScripts({'prebuild': 'clean', 'build': 'tsc', 'postbuild': 'copy', 'prepare': 'husky', 'pretty': 'x'});
      expect(list.map((s) => s.name), ['build', 'prepare', 'pretty']);
      expect(list.first.hasHooks, true);
    });

    test('종류별 기본 선택 우선순위', () {
      List<NodeScript> s(List<String> names) => buildScripts({for (final n in names) n: 'x'});
      NodeScript? def(List<String> names, NodeKind k, ScriptRole r) => defaultScriptFor(s(names), k, r);
      expect(def(['dev', 'start'], NodeKind.electron, ScriptRole.run)?.name, 'start');
      expect(def(['start', 'dev'], NodeKind.web, ScriptRole.run)?.name, 'dev');
      expect(def(['start', 'start:dev'], NodeKind.server, ScriptRole.run)?.name, 'start:dev');
      expect(def(['dev', 'start'], NodeKind.node, ScriptRole.run)?.name, 'start');
      expect(def(['dist', 'make'], NodeKind.electron, ScriptRole.package)?.name, 'make');
      expect(def(['dist'], NodeKind.web, ScriptRole.package), isNull, reason: '패키징 칩은 Electron 에서만');
      expect(def(['start'], NodeKind.electron, ScriptRole.package), isNull, reason: '스크립트가 없으면 칩을 만들지 않는다');
    });
  });

  group('명령 조립', () {
    final locks = {'package-lock.json': DateTime(2026, 1, 1)};
    final p = project({
      'scripts': {'dev': 'vite', 'build': 'vite build'},
      'devDependencies': {'vite': '1'},
    }, locks: locks);

    NodePlan plan(PackageManager m, String? target, {String extra = '', NodeProject? proj}) =>
        buildNodePlan(project: proj ?? p, manager: m, target: target, options: NodeOptions(extraArgs: extra));

    test('매니저별 스크립트 실행, npm 은 인자 앞에 -- 를 붙인다', () {
      expect(plan(PackageManager.npm, 'dev').steps.single.args, ['npm', 'run', 'dev']);
      expect(plan(PackageManager.npm, 'dev', extra: '--port 4000').steps.single.args, ['npm', 'run', 'dev', '--', '--port', '4000']);
      expect(plan(PackageManager.pnpm, 'dev', extra: '--port 4000').steps.single.args, ['pnpm', 'run', 'dev', '--port', '4000']);
      expect(plan(PackageManager.yarn, 'build').steps.single.args, ['yarn', 'run', 'build']);
      expect(plan(PackageManager.bun, 'build').steps.single.args, ['bun', 'run', 'build']);
    });

    test('run 역할만 interactive(계속 도는 단계)이다', () {
      expect(plan(PackageManager.npm, 'dev').steps.single.interactive, true);
      expect(plan(PackageManager.npm, 'build').steps.single.interactive, false);
    });

    test('설치: npm 은 잠금 파일이 있으면 ci, 없으면 install, 나머지는 install', () {
      expect(plan(PackageManager.npm, nodeInstallTarget).steps.single.args, ['npm', 'ci']);
      expect(plan(PackageManager.npm, nodeInstallTarget, proj: project({'scripts': {'a': 'x'}})).steps.single.args, ['npm', 'install']);
      expect(plan(PackageManager.pnpm, nodeInstallTarget).steps.single.args, ['pnpm', 'install']);
    });

    test('기본 환경(색 끄기)이 미리보기 명령 줄에 보이고, 폴더는 프로젝트 루트다', () {
      final step = plan(PackageManager.npm, 'dev').steps.single;
      expect(step.commandLine, 'NO_COLOR=1 FORCE_COLOR=0 npm_config_update_notifier=false npm run dev');
      expect(step.workingDirectory, '/p');
    });

    test('ELECTRON_RUN_AS_NODE 는 Electron 일 때만 빼고, 미리보기에 알린다', () {
      final e = project({'scripts': {'start': 'electron .'}, 'devDependencies': {'electron': '1'}});
      final plan1 = plan(PackageManager.npm, 'start', proj: e);
      expect(plan1.removedEnv, [electronRunAsNode]);
      expect(plan1.steps.single.commandLine, isNot(contains(electronRunAsNode)));
      expect(plan(PackageManager.npm, 'dev').removedEnv, isEmpty);
    });

    test('스크립트가 없거나 읽지 못한 프로젝트는 계획을 세울 수 없다', () {
      expect(plan(PackageManager.npm, 'nope').blocker, NodeBlocker.noScript);
      expect(buildNodePlan(project: null, manager: PackageManager.npm, target: 'x', options: const NodeOptions()).blocker, NodeBlocker.noProject);
      final broken = NodeProject(path: '/p', name: 'p', readError: 'bad');
      expect(plan(PackageManager.npm, 'dev', proj: broken).blocker, NodeBlocker.readFailed);
    });

    test('옵션은 JSON 으로 저장하고, 모르는 필드·깨진 값은 버린다', () {
      const o = NodeOptions(pm: 'pnpm', extraArgs: '--x');
      expect(NodeOptions.fromJson(o.toJson()).pm, 'pnpm');
      expect(NodeOptions.fromJson('{"pm":"cargo","extraArgs":3,"new":1}').pm, '');
      expect(NodeOptions.fromJson('not json').isDefault, true);
      expect(NodeOptions.fromJson(null).isDefault, true);
    });

    test('splitArgs 는 따옴표를 존중한다', () {
      expect(splitArgs('--a "x y" \'z w\' b'), ['--a', 'x y', 'z w', 'b']);
    });
  });

  group('출력 읽기', () {
    test('dev 서버 주소를 찾는다', () {
      expect(findLocalUrl('  ➜  Local:   http://localhost:5173/\n'), 'http://localhost:5173/');
      expect(findLocalUrl('listening on http://127.0.0.1:3000'), 'http://127.0.0.1:3000');
      expect(findLocalUrl('see https://example.com'), isNull);
    });

    test('실패 처방: 실제 npm·Electron 오류 문구', () {
      expect(explainNodeFailure("'vite' is not recognized as an internal or external command"), NodeFailure.missingModules);
      expect(explainNodeFailure('sh: 1: vite: not found'), NodeFailure.missingModules);
      expect(explainNodeFailure('Error: Cannot find module \'express\''), NodeFailure.missingModules);
      expect(explainNodeFailure("'npm' is not recognized as an internal or external command"), NodeFailure.toolMissing);
      expect(explainNodeFailure('Error: listen EADDRINUSE: address already in use :::3000'), NodeFailure.portInUse);
      expect(explainNodeFailure('Error: Electron failed to install correctly, please delete node_modules/electron'), NodeFailure.electronInstall);
      expect(explainNodeFailure('Error: error:0308010C:digital envelope routines::unsupported'), NodeFailure.opensslLegacy);
      expect(explainNodeFailure('npm WARN EBADENGINE Unsupported engine'), NodeFailure.engine);
      expect(explainNodeFailure('Cannot create symbolic link : 클라이언트가 필요한 권한을 가지고 있지 않습니다.'), NodeFailure.symlink);
      expect(explainNodeFailure('npm ERR! code ELIFECYCLE'), isNull, reason: '소음 줄은 원인이 아니다');
    });
  });

  group('Node 버전 요구', () {
    test('단순한 모양만 비교하고 모르는 모양은 null', () {
      expect(nodeVersionSatisfies('>=18', 'v20.11.0'), true);
      expect(nodeVersionSatisfies('>=22', 'v20.11.0'), false);
      expect(nodeVersionSatisfies('20', 'v20.11.0'), true);
      expect(nodeVersionSatisfies('v18.19.0', 'v20.11.0'), false);
      expect(nodeVersionSatisfies('20.x', '20.1.0'), true);
      expect(nodeVersionSatisfies('^18', 'v18.2.0'), true);
      expect(nodeVersionSatisfies('lts/*', 'v20.0.0'), isNull);
      expect(nodeVersionSatisfies('>=18 <22', 'v20.0.0'), isNull);
    });
  });

  group('NodeProject.read (파일)', () {
    test('깨진 JSON 은 칸이 켜진 채 읽지 못했다는 이유를 담는다', () async {
      write('package.json', '{ nope');
      final p = await NodeProject.read(dir.path);
      expect(p.readError, isNotNull);
      expect(p.installNeeded, false);
    });

    test('node_modules 없음 → 설치 필요, 잠금 파일이 더 새로우면 오래됨', () async {
      write('package.json', jsonEncode({'scripts': {'start': 'node .'}}));
      write('package-lock.json', '{}');
      expect((await NodeProject.read(dir.path)).nodeModules, NodeModulesState.missing);
      Directory('${dir.path}/node_modules').createSync();
      final lock = File('${dir.path}/package-lock.json');
      lock.setLastModifiedSync(DateTime.now().add(const Duration(days: 1)));
      expect((await NodeProject.read(dir.path)).nodeModules, NodeModulesState.stale);
      lock.setLastModifiedSync(DateTime.now().subtract(const Duration(days: 2)));
      expect((await NodeProject.read(dir.path)).nodeModules, NodeModulesState.ok);
    });

    test('.nvmrc 가 engines.node 보다 먼저, 잠금 파일은 이름과 함께 읽는다', () async {
      write('package.json', jsonEncode({'scripts': {'a': 'x'}, 'engines': {'node': '>=16'}}));
      write('.nvmrc', '20\n');
      write('pnpm-lock.yaml', '');
      final p = await NodeProject.read(dir.path);
      expect(p.nodeRequirement, (value: '20', source: '.nvmrc'));
      expect(p.detectedManager().manager, PackageManager.pnpm);
    });

    test('산출물 폴더: build.directories.output 이 먼저', () async {
      write('package.json', jsonEncode({'scripts': {'dist': 'electron-builder'}, 'build': {'directories': {'output': 'release-out'}}}));
      final p = await NodeProject.read(dir.path);
      expect(outputDirCandidates(p, p.scripts.first).first, 'release-out');
    });
  });

  group('환경 점검', () {
    Future<NodeController> run(NodeProject p, _FakeDiagnostics d) async {
      final ws = await makeWorkspace();
      addTearDown(ws.dispose);
      final c = NodeController(runner: ws.runner, prefs: ws.prefs, diagnosticsService: d)..setProject(p);
      await c.runDiagnostics();
      return c;
    }

    CheckStatus? status(NodeController c, NodeCheckId id) => c.checks.where((k) => k.id == id).firstOrNull?.status;

    test('Node·매니저를 못 찾으면 실패', () async {
      final c = await run(project({'scripts': {'a': 'x'}}), _FakeDiagnostics(node: null, manager: null));
      expect(status(c, NodeCheckId.node), CheckStatus.fail);
      expect(status(c, NodeCheckId.manager), CheckStatus.fail);
    });

    test('engines 가 안 맞으면 경고, 못 읽는 모양은 건너뛴다', () async {
      final p = NodeProject(path: '/p', name: 'p', nodeRequirement: (value: '>=22', source: 'engines.node'));
      expect(status(await run(p, _FakeDiagnostics()), NodeCheckId.nodeRequirement), CheckStatus.warn);
      final odd = NodeProject(path: '/p', name: 'p', nodeRequirement: (value: 'lts/*', source: '.nvmrc'));
      expect(status(await run(odd, _FakeDiagnostics()), NodeCheckId.nodeRequirement), isNull);
    });

    test('node_modules 없음·잠금 파일 여럿·packageManager 불일치는 경고', () async {
      final p = NodeProject(
        path: '/p',
        name: 'p',
        packageManagerField: 'pnpm@9',
        lockfiles: {'package-lock.json': DateTime(2026, 1, 1), 'yarn.lock': DateTime(2026, 2, 1)},
        nodeModules: NodeModulesState.missing,
      );
      final c = await run(p, _FakeDiagnostics());
      expect(status(c, NodeCheckId.nodeModules), CheckStatus.warn);
      expect(status(c, NodeCheckId.lockfiles), CheckStatus.warn);
      expect(status(c, NodeCheckId.managerField), CheckStatus.warn);
    });

    test('Electron 만: ELECTRON_RUN_AS_NODE 와 바이너리를 본다', () async {
      final e = NodeProject(path: '/p', name: 'p', kind: NodeKind.electron, electronInstalled: false);
      final c = await run(e, _FakeDiagnostics(electronEnv: true));
      expect(status(c, NodeCheckId.electronEnv), CheckStatus.warn);
      expect(status(c, NodeCheckId.electronBinary), CheckStatus.warn);
      final plain = await run(project({'scripts': {'a': 'x'}}), _FakeDiagnostics(electronEnv: true));
      expect(status(plain, NodeCheckId.electronEnv), isNull);
    });
  });

  group('환경 변수 빼기 (command_runner)', () {
    test('표시한 키만 빼고 나머지는 얹는다 (대소문자 무시 옵션)', () {
      final env = environmentWithUnset(
        {'NO_COLOR': '1', '${unsetEnvPrefix}electron_run_as_node': ''},
        parent: {'ELECTRON_RUN_AS_NODE': '1', 'PATH': '/bin'},
        caseInsensitive: true,
      );
      expect(env, {'PATH': '/bin', 'NO_COLOR': '1'});
      expect(environmentWithUnset({'A': '1'}, parent: {'B': '2'}), isNull, reason: '뺄 것이 없으면 그대로 물려받는다');
    });
  });
}
