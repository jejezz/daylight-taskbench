// Node 프로젝트 읽기 — `package.json` 의 종류·스크립트·패키지 매니저 (docs/NODE_RUNNER.md §3~§4).
// 파일만 읽고 프로세스는 띄우지 않는다. 판단(역할·기본 선택)은 순수 함수라 테스트가 파일 없이 돈다.

import 'dart:convert';
import 'dart:io';

/// 프로젝트 종류 — 어떤 스크립트를 기본으로 고르고 어떤 보조 단추를 켤지만 정한다 (§3.2).
enum NodeKind { electron, web, server, reactNative, node }

enum PackageManager { npm, pnpm, yarn, bun }

/// 스크립트 역할 (§4.2). `other` 는 칩이 없고 목록에서만 돌린다.
enum ScriptRole { run, build, package, test, lint, other }

const _webDeps = {'vite', 'next', 'nuxt', 'astro', 'react-scripts', '@angular/cli', '@sveltejs/kit', 'webpack-dev-server', 'parcel'};
const _serverDeps = {'express', 'fastify', 'koa', '@nestjs/core', 'hono'};

/// 의존성 이름으로 종류를 정한다 (위에서 아래, 처음 맞는 것).
NodeKind nodeKindOf(Set<String> deps) {
  if (deps.contains('electron')) return NodeKind.electron;
  if (deps.any(_webDeps.contains)) return NodeKind.web;
  if (deps.any(_serverDeps.contains)) return NodeKind.server;
  if (deps.contains('react-native')) return NodeKind.reactNative;
  return NodeKind.node;
}

/// 감지 조건의 "알려진 의존성" — 스크립트가 없어도 이것이 있으면 칸이 켜진다 (§3.1).
bool hasKnownDependency(Set<String> deps) => nodeKindOf(deps) != NodeKind.node;

class NodeScript {
  const NodeScript({required this.name, required this.command, required this.role, this.guessed = false, this.hasHooks = false});

  final String name;
  final String command;
  final ScriptRole role;

  /// 역할을 이름이 아니라 값(명령 본문)으로 추정했다 — 화면에 "추정" 표시를 한다 (§4.4).
  final bool guessed;

  /// `pre<name>`·`post<name>` 이 있어 npm 이 함께 돌린다.
  final bool hasHooks;
}

// ── 역할 분류 (§4.2) ──────────────────────────────────────────────────────────

ScriptRole? _byName(String n) {
  const run = {'start', 'dev', 'serve', 'develop', 'watch', 'electron:dev', 'start:dev'};
  if (run.contains(n) || n.startsWith('dev:')) return ScriptRole.run;
  // 패키징 단어가 든 build:* 는 빌드가 아니라 패키징이다.
  const pack = {'package', 'make', 'dist', 'pack', 'release', 'electron:build'};
  if (pack.contains(n) || n.startsWith('dist:') || RegExp(r'^build:(win|mac|linux|dist|package|pack|electron)').hasMatch(n)) return ScriptRole.package;
  if (n == 'build' || n == 'compile' || n == 'tsc' || n.startsWith('build:')) return ScriptRole.build;
  if (n == 'test' || n.startsWith('test:') || n == 'e2e' || n == 'vitest' || n == 'jest') return ScriptRole.test;
  const lint = {'lint', 'typecheck', 'type-check', 'format:check', 'check'};
  if (lint.contains(n) || n.startsWith('lint:')) return ScriptRole.lint;
  return null;
}

/// `&&`·`;` 로 이어진 명령은 조각마다 본다. 쉘 문법은 해석하지 않는다 (§4.2).
ScriptRole? _byValue(String command) {
  final segments = command.split(RegExp(r'&&|;|\|\|')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  bool any(RegExp r) => segments.any(r.hasMatch);
  RegExp re(String p) => RegExp(p);
  // 우선순위: 패키징 > 실행 > 테스트 > 점검 > 빌드 (`tsc && electron .` 은 빌드가 아니라 실행이다).
  if (any(re(r'\belectron-builder\b')) || any(re(r'\belectron-forge\s+(make|package)\b')) || any(re(r'\belectron-packager\b'))) {
    return ScriptRole.package;
  }
  if (any(re(r'^electron(\s+\.|\s*$)')) ||
      any(re(r'\belectron-forge\s+start\b')) ||
      any(re(r'^vite\s*$')) ||
      any(re(r'\bnext\s+dev\b')) ||
      any(re(r'\bnodemon\b')) ||
      any(re(r'\bts-node-dev\b')) ||
      any(re(r'\btsx\s+watch\b'))) {
    return ScriptRole.run;
  }
  if (any(re(r'\b(vitest|jest|mocha)\b')) || any(re(r'\bplaywright\s+test\b')) || any(re(r'\bnode\s+--test\b'))) return ScriptRole.test;
  if (any(re(r'\beslint\b')) || any(re(r'\bprettier\s+--check\b')) || any(re(r'\btsc\b.*--noEmit'))) return ScriptRole.lint;
  if (any(re(r'\bvite\s+build\b')) || any(re(r'\bnext\s+build\b')) || any(re(r'\btsc\b(?!.*--noEmit)')) || any(re(r'\bwebpack\b')) || any(re(r'\besbuild\b'))) {
    return ScriptRole.build;
  }
  return null;
}

/// 이름으로 먼저, 이름으로 모르면 값으로 역할을 정한다. 값으로 정했으면 `guessed`.
({ScriptRole role, bool guessed}) classifyScript(String name, String command) {
  final byName = _byName(name);
  if (byName != null) return (role: byName, guessed: false);
  final byValue = _byValue(command);
  if (byValue != null) return (role: byValue, guessed: true);
  return (role: ScriptRole.other, guessed: false);
}

/// `scripts` 맵에서 스크립트 목록을 만든다. `pre<x>`·`post<x>`(x 가 있는 스크립트)는 숨기고 x 에 표시만 한다 (§4.2).
List<NodeScript> buildScripts(Map<String, String> scripts) {
  bool isHook(String n) {
    for (final p in const ['pre', 'post']) {
      if (n.startsWith(p) && n.length > p.length && scripts.containsKey(n.substring(p.length))) return true;
    }
    return false;
  }

  return [
    for (final e in scripts.entries)
      if (!isHook(e.key))
        () {
          final c = classifyScript(e.key, e.value);
          return NodeScript(
            name: e.key,
            command: e.value,
            role: c.role,
            guessed: c.guessed,
            hasHooks: scripts.containsKey('pre${e.key}') || scripts.containsKey('post${e.key}'),
          );
        }(),
  ];
}

// ── 기본 선택 (§4.3) ─────────────────────────────────────────────────────────

List<String> _priority(NodeKind kind, ScriptRole role) => switch ((kind, role)) {
      (NodeKind.electron, ScriptRole.run) => const ['start', 'dev', 'electron:dev', 'start:dev'],
      (NodeKind.electron, ScriptRole.package) => const ['package', 'make', 'dist', 'electron:build'],
      (NodeKind.web, ScriptRole.run) => const ['dev', 'start', 'serve'],
      (NodeKind.server, ScriptRole.run) => const ['dev', 'start:dev', 'start'],
      (_, ScriptRole.run) => const ['start', 'dev'],
      (_, ScriptRole.build) => const ['build', 'compile'],
      (_, ScriptRole.test) => const ['test'],
      (_, ScriptRole.lint) => const ['lint', 'typecheck', 'type-check', 'check'],
      _ => const [],
    };

/// [role] 의 스크립트들을 기본 우선순위 → 파일 순서로 늘어놓는다. 앞의 것이 기본이다.
List<NodeScript> candidatesFor(List<NodeScript> scripts, NodeKind kind, ScriptRole role) {
  final all = scripts.where((s) => s.role == role).toList();
  final order = _priority(kind, role);
  int rank(NodeScript s) {
    final i = order.indexOf(s.name);
    return i < 0 ? order.length : i;
  }

  // 정렬은 안정적이다 — 우선순위 밖에서는 파일 순서가 남는다.
  final indexed = [for (var i = 0; i < all.length; i++) (i, all[i])];
  indexed.sort((a, b) {
    final r = rank(a.$2).compareTo(rank(b.$2));
    return r != 0 ? r : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}

/// 칩으로 보일 역할의 기본 스크립트. 없으면 null (칩을 만들지 않는다).
/// 패키징은 Electron 에서만 칩이 되고, 스크립트가 없으면 만들지 않는다 (§10 결정 3).
NodeScript? defaultScriptFor(List<NodeScript> scripts, NodeKind kind, ScriptRole role) {
  if (role == ScriptRole.other) return null;
  if (role == ScriptRole.package && kind != NodeKind.electron) return null;
  return candidatesFor(scripts, kind, role).firstOrNull;
}

// ── 패키지 매니저 (§4.1) ──────────────────────────────────────────────────────

const lockfileManagers = {
  'pnpm-lock.yaml': PackageManager.pnpm,
  'yarn.lock': PackageManager.yarn,
  'bun.lock': PackageManager.bun,
  'bun.lockb': PackageManager.bun,
  'package-lock.json': PackageManager.npm,
  'npm-shrinkwrap.json': PackageManager.npm,
};

PackageManager? managerFromField(String? field) {
  if (field == null) return null;
  final name = field.split('@').first.trim();
  return PackageManager.values.where((m) => m.name == name).firstOrNull;
}

/// 판별 근거 — 화면이 문구로 만든다.
enum PmSource { user, lockfile, field, fallback }

class PmChoice {
  const PmChoice(this.manager, this.source, [this.detail]);

  final PackageManager manager;
  final PmSource source;

  /// 잠금 파일 이름 등.
  final String? detail;
}

/// 사용자가 고른 값 > 잠금 파일(여럿이면 가장 최근) > `packageManager` 필드 > npm.
/// [lockfiles] 는 `파일 이름 → 바뀐 시각`.
PmChoice detectPackageManager({String? userChoice, Map<String, DateTime> lockfiles = const {}, String? packageManagerField}) {
  final user = PackageManager.values.where((m) => m.name == userChoice).firstOrNull;
  if (user != null) return PmChoice(user, PmSource.user);
  if (lockfiles.isNotEmpty) {
    final newest = lockfiles.entries.reduce((a, b) => b.value.isAfter(a.value) ? b : a);
    return PmChoice(lockfileManagers[newest.key]!, PmSource.lockfile, newest.key);
  }
  final field = managerFromField(packageManagerField);
  if (field != null) return PmChoice(field, PmSource.field, packageManagerField);
  return const PmChoice(PackageManager.npm, PmSource.fallback);
}

// ── Node 버전 요구 (§6) ──────────────────────────────────────────────────────

/// `.nvmrc`·`engines.node` 의 요구가 [actual] 에서 맞는지. 단순한 모양(`>=N`·`N.x`·`^N`·정수·`vN.M.P`)만 비교하고
/// 모르는 모양이면 null (건너뛴다).
bool? nodeVersionSatisfies(String required, String actual) {
  final req = required.trim();
  final have = int.tryParse(RegExp(r'^v?(\d+)').firstMatch(actual.trim())?.group(1) ?? '');
  if (have == null) return null;
  final ge = RegExp(r'^>=\s*v?(\d+)(\.[\dx*]+)*$').firstMatch(req);
  if (ge != null) return have >= int.parse(ge.group(1)!);
  final exact = RegExp(r'^[\^~=]?\s*v?(\d+)(\.([\dx*]+))*$').firstMatch(req);
  if (exact != null) return have == int.parse(exact.group(1)!);
  return null;
}

// ── 프로젝트 ────────────────────────────────────────────────────────────────

enum NodeModulesState { ok, missing, stale }

class NodeProject {
  const NodeProject({
    required this.path,
    required this.name,
    this.version,
    this.kind = NodeKind.node,
    this.scripts = const [],
    this.packageManagerField,
    this.enginesNode,
    this.nodeRequirement,
    this.lockfiles = const {},
    this.nodeModules = NodeModulesState.ok,
    this.electronInstalled = true,
    this.outputDir,
    this.readError,
  });

  final String path;
  final String name;
  final String? version;
  final NodeKind kind;
  final List<NodeScript> scripts;
  final String? packageManagerField;
  final String? enginesNode;

  /// `.nvmrc`·`.node-version`(있으면) → `engines.node` 순서로 고른 요구와 그 출처 파일.
  final ({String value, String source})? nodeRequirement;

  /// 폴더에 있는 잠금 파일과 바뀐 시각.
  final Map<String, DateTime> lockfiles;
  final NodeModulesState nodeModules;
  final bool electronInstalled;

  /// electron-builder 설정에서 읽은 산출물 폴더(프로젝트 루트 기준). 모르면 null.
  final String? outputDir;
  final String? readError;

  bool get installNeeded => readError == null && nodeModules != NodeModulesState.ok;

  PmChoice detectedManager({String? userChoice}) =>
      detectPackageManager(userChoice: userChoice, lockfiles: lockfiles, packageManagerField: packageManagerField);

  NodeScript? scriptNamed(String name) => scripts.where((s) => s.name == name).firstOrNull;

  /// `package.json` 한 개를 읽는다. 깨진 JSON 이면 [readError] 를 담아 돌려준다 (칸은 켜진다).
  static Future<NodeProject> read(String dir, {String? name, String? version}) async {
    final sep = Platform.pathSeparator;
    final fallbackName = name ?? dir.split(RegExp(r'[\\/]')).last;
    final Map<String, dynamic> json;
    try {
      final decoded = jsonDecode(await File('$dir${sep}package.json').readAsString());
      if (decoded is! Map<String, dynamic>) return NodeProject(path: dir, name: fallbackName, version: version, readError: 'package.json is not an object');
      json = decoded;
    } on FormatException catch (e) {
      return NodeProject(path: dir, name: fallbackName, version: version, readError: e.message);
    } on FileSystemException catch (e) {
      return NodeProject(path: dir, name: fallbackName, version: version, readError: e.message);
    }
    final p = parsePackageJson(dir, json, fallbackName: fallbackName);

    // 파일 시스템 상태: 잠금 파일·node_modules·Electron 바이너리·설정 파일.
    final locks = <String, DateTime>{};
    for (final f in lockfileManagers.keys) {
      final file = File('$dir$sep$f');
      if (file.existsSync()) locks[f] = file.statSync().modified;
    }
    final modulesDir = Directory('$dir${sep}node_modules');
    var state = NodeModulesState.ok;
    if (!modulesDir.existsSync()) {
      state = NodeModulesState.missing;
    } else {
      final base = locks.isNotEmpty ? locks.values.reduce((a, b) => a.isAfter(b) ? a : b) : File('$dir${sep}package.json').statSync().modified;
      if (base.isAfter(modulesDir.statSync().modified)) state = NodeModulesState.stale;
    }
    String? requirementOf(String f) {
      final file = File('$dir$sep$f');
      if (!file.existsSync()) return null;
      final t = file.readAsStringSync().trim();
      return t.isEmpty ? null : t.split('\n').first.trim();
    }

    ({String value, String source})? req;
    for (final f in const ['.nvmrc', '.node-version']) {
      final v = requirementOf(f);
      if (v != null) {
        req = (value: v, source: f);
        break;
      }
    }
    if (req == null && p.enginesNode != null) req = (value: p.enginesNode!, source: 'engines.node');

    return NodeProject(
      path: dir,
      name: p.name,
      version: p.version ?? version,
      kind: p.kind,
      scripts: p.scripts,
      packageManagerField: p.packageManagerField,
      enginesNode: p.enginesNode,
      nodeRequirement: req,
      lockfiles: locks,
      nodeModules: state,
      electronInstalled: p.kind != NodeKind.electron || Directory('$dir${sep}node_modules${sep}electron${sep}dist').existsSync(),
      outputDir: p.outputDir ?? _builderOutputDir(dir),
    );
  }
}

/// `package.json` 내용만으로 정할 수 있는 부분 (순수).
NodeProject parsePackageJson(String dir, Map<String, dynamic> json, {required String fallbackName}) {
  Set<String> keys(Object? m) => m is Map ? {for (final k in m.keys) '$k'} : <String>{};
  final deps = {...keys(json['dependencies']), ...keys(json['devDependencies'])};
  final rawScripts = json['scripts'];
  final scripts = <String, String>{
    if (rawScripts is Map)
      for (final e in rawScripts.entries)
        if (e.value is String) '${e.key}': e.value as String,
  };
  final engines = json['engines'];
  String? outputDir;
  final build = json['build'];
  if (build is Map && build['directories'] is Map && (build['directories'] as Map)['output'] is String) {
    outputDir = (build['directories'] as Map)['output'] as String;
  }
  return NodeProject(
    path: dir,
    name: json['name'] is String && (json['name'] as String).isNotEmpty ? json['name'] as String : fallbackName,
    version: json['version'] is String ? json['version'] as String : null,
    kind: nodeKindOf(deps),
    scripts: buildScripts(scripts),
    packageManagerField: json['packageManager'] is String ? json['packageManager'] as String : null,
    enginesNode: engines is Map && engines['node'] is String ? engines['node'] as String : null,
    outputDir: outputDir,
  );
}

/// `electron-builder.yml|.json` 의 `directories.output` — 간단한 줄 검사만 한다 (YAML 전체를 읽지 않는다).
String? _builderOutputDir(String dir) {
  final sep = Platform.pathSeparator;
  try {
    final yml = File('$dir${sep}electron-builder.yml');
    if (yml.existsSync()) {
      final m = RegExp(r'^\s+output:\s*["\x27]?([^"\x27\n#]+?)["\x27]?\s*(#.*)?$', multiLine: true).firstMatch(yml.readAsStringSync());
      if (m != null) return m.group(1);
    }
    final js = File('$dir${sep}electron-builder.json');
    if (js.existsSync()) {
      final d = jsonDecode(js.readAsStringSync());
      if (d is Map && d['directories'] is Map && (d['directories'] as Map)['output'] is String) return (d['directories'] as Map)['output'] as String;
    }
  } on Object {
    // 읽지 못하면 후보 폴더로 돌아간다.
  }
  return null;
}

/// 패키징 뒤 열 산출물 폴더 후보 (§5.3) — 실제로 있는 첫 폴더를 연다.
List<String> outputDirCandidates(NodeProject p, NodeScript? script) {
  final cmd = script?.command ?? '';
  final forge = cmd.contains('electron-forge') || p.scripts.any((s) => s.command.contains('electron-forge'));
  return [
    ?p.outputDir,
    if (forge) ...['out/make', 'out'],
    'dist',
    'release',
    'out',
  ];
}
