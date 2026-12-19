// 버튼이 실행할 명령을 만든다 (docs/NODE_RUNNER.md §4.1, §7). 화면에 보이는 명령과 실제로 실행하는 명령이 같다.
// 순수한 계산이라 프로세스 없이 테스트한다.

import 'dart:convert';

import '../../../core/command_log.dart';
import '../../../core/command_runner.dart' show unsetEnvPrefix;
import '../../../core/run_session.dart';
import '../detect/node_project.dart';

/// 목표가 "스크립트"가 아니라 의존성 설치일 때의 [NodeController.target] 값. 스크립트 이름과 겹치지 않는다.
const nodeInstallTarget = '@install';

/// 모든 실행에 더하는 환경 (§7): 색 끄기, 업데이트 알림 끄기. 사용자의 추가 인자로 덮어쓸 수 있다.
const nodeBaseEnv = {'NO_COLOR': '1', 'FORCE_COLOR': '0', 'npm_config_update_notifier': 'false'};

const electronRunAsNode = 'ELECTRON_RUN_AS_NODE';

enum NodeStepKind { script, install }

class NodeStep implements RunStep {
  const NodeStep(this.kind, this.args, {this.workingDirectory, this.environment = const {}, this.interactive = false});

  final NodeStepKind kind;

  @override
  final List<String> args;
  @override
  final String? workingDirectory;
  @override
  final Map<String, String> environment;

  /// 계속 도는 단계(dev 서버) — 끝나는 것이 아니라 사용자가 멈춘다.
  @override
  final bool interactive;

  /// 환경에서 뺀 변수 이름들 (미리보기 옆에 따로 알린다).
  List<String> get removedEnv => [for (final k in environment.keys) if (k.startsWith(unsetEnvPrefix)) k.substring(unsetEnvPrefix.length)];

  /// 터미널에 붙여 넣어 그대로 실행할 수 있는 한 줄 (사용자가 치는 모양 — `npm run dev`).
  String get commandLine => [
        for (final e in environment.entries)
          if (!e.key.startsWith(unsetEnvPrefix)) '${e.key}=${e.value}',
        formatCommandLine(args),
      ].join(' ');
}

/// 계획을 세울 수 없을 때의 이유 — 실행 전에 알려 준다.
enum NodeBlocker { noProject, noScript, readFailed }

class NodePlan {
  const NodePlan({this.steps = const [], this.blocker});

  final List<NodeStep> steps;
  final NodeBlocker? blocker;

  bool get runnable => blocker == null && steps.isNotEmpty;

  List<String> get removedEnv => [for (final s in steps) ...s.removedEnv];
}

/// 고급 옵션. 폴더마다 따로 저장한다 (`node.options:<dir>`), 모르는 필드는 버리고 읽는다.
class NodeOptions {
  const NodeOptions({this.pm = '', this.extraArgs = ''});

  /// 패키지 매니저를 직접 골랐을 때 이름. 비면 자동 판별.
  final String pm;

  /// 명령 끝에 붙일 인자 한 줄 (공백으로 나누고 따옴표를 존중한다).
  final String extraArgs;

  bool get isDefault => pm.isEmpty && extraArgs.trim().isEmpty;

  NodeOptions copyWith({String? pm, String? extraArgs}) => NodeOptions(pm: pm ?? this.pm, extraArgs: extraArgs ?? this.extraArgs);

  String toJson() => jsonEncode({'pm': pm, 'extraArgs': extraArgs});

  static NodeOptions fromJson(String? text) {
    if (text == null) return const NodeOptions();
    try {
      final m = jsonDecode(text);
      if (m is! Map) return const NodeOptions();
      final pm = m['pm'] is String && PackageManager.values.any((v) => v.name == m['pm']) ? m['pm'] as String : '';
      return NodeOptions(pm: pm, extraArgs: m['extraArgs'] is String ? m['extraArgs'] as String : '');
    } on FormatException {
      return const NodeOptions();
    }
  }
}

/// 공백으로 나누되 `"..."`·`'...'` 안은 하나로 본다 (셸을 거치지 않고 인자 목록으로 실행하므로 우리가 나눈다).
List<String> splitArgs(String line) {
  final out = <String>[];
  final cur = StringBuffer();
  String? quote;
  var started = false;
  for (final ch in line.split('')) {
    if (quote != null) {
      if (ch == quote) {
        quote = null;
      } else {
        cur.write(ch);
      }
    } else if (ch == '"' || ch == "'") {
      quote = ch;
      started = true;
    } else if (ch.trim().isEmpty) {
      if (started || cur.isNotEmpty) out.add(cur.toString());
      cur.clear();
      started = false;
    } else {
      cur.write(ch);
      started = true;
    }
  }
  if (started || cur.isNotEmpty) out.add(cur.toString());
  return out;
}

/// 매니저별 스크립트 실행 명령 (§4.1). npm 은 스크립트 인자 앞에 `--` 를 붙인다.
List<String> scriptCommand(PackageManager pm, String script, List<String> extra) => [
      pm.name,
      'run',
      script,
      if (extra.isNotEmpty && pm == PackageManager.npm) '--',
      ...extra,
    ];

/// 설치 명령 — npm 은 잠금 파일이 있으면 `ci`, 없으면 `install`.
List<String> installCommand(PackageManager pm, {required bool hasNpmLock, List<String> extra = const []}) =>
    [pm.name, if (pm == PackageManager.npm && hasNpmLock) 'ci' else 'install', ...extra];

NodePlan buildNodePlan({
  required NodeProject? project,
  required PackageManager manager,
  required String? target,
  required NodeOptions options,
}) {
  if (project == null) return const NodePlan(blocker: NodeBlocker.noProject);
  if (project.readError != null) return const NodePlan(blocker: NodeBlocker.readFailed);
  final extra = splitArgs(options.extraArgs);
  final env = {
    ...nodeBaseEnv,
    // VS Code 터미널 등에서 물려받으면 Electron 이 일반 Node 처럼 돌아 창이 안 뜬다 — 자식 환경에서 뺀다 (§6).
    if (project.kind == NodeKind.electron) '$unsetEnvPrefix$electronRunAsNode': '',
  };

  if (target == nodeInstallTarget) {
    final lock = project.lockfiles.containsKey('package-lock.json') || project.lockfiles.containsKey('npm-shrinkwrap.json');
    return NodePlan(steps: [
      NodeStep(NodeStepKind.install, installCommand(manager, hasNpmLock: lock, extra: extra), workingDirectory: project.path, environment: env),
    ]);
  }
  final script = target == null ? null : project.scriptNamed(target);
  if (script == null) return const NodePlan(blocker: NodeBlocker.noScript);
  return NodePlan(steps: [
    NodeStep(
      NodeStepKind.script,
      scriptCommand(manager, script.name, extra),
      workingDirectory: project.path,
      environment: env,
      interactive: script.role == ScriptRole.run,
    ),
  ]);
}

/// 출력 속 dev 서버 주소 — 첫 것을 돌려준다 (§5.2, 결정 2). `localhost`·`127.0.0.1`·`[::1]`·`0.0.0.0` 만 본다.
String? findLocalUrl(String output) {
  final m = RegExp(r'https?://(?:localhost|127\.0\.0\.1|\[::1\]|0\.0\.0\.0)(?::\d{2,5})?(?:/[^\s\x1b)\]>"\x27]*)?').firstMatch(output);
  return m?.group(0);
}

/// 실패 원문에서 알아낼 수 있는 원인 (§8). 처방 문구는 화면이 고른다.
enum NodeFailure { toolMissing, electronInstall, missingModules, portInUse, opensslLegacy, engine, symlink, permission }

NodeFailure? explainNodeFailure(String output) {
  bool has(Pattern p) => output.contains(p);
  // Windows 의 cmd 는 못 찾은 도구 이름을 따옴표로 알려 준다.
  if (RegExp(r"'(npm|pnpm|yarn|bun|node|npx)' is not recognized").hasMatch(output) || RegExp(r'spawn (npm|pnpm|yarn|bun|node)\S* ENOENT').hasMatch(output)) {
    return NodeFailure.toolMissing;
  }
  if (has('Electron failed to install correctly')) return NodeFailure.electronInstall;
  if (has('EADDRINUSE')) return NodeFailure.portInUse;
  if (has('ERR_OSSL_EVP_UNSUPPORTED') || has('error:0308010C')) return NodeFailure.opensslLegacy;
  if (has('Unsupported engine') || has('EBADENGINE')) return NodeFailure.engine;
  if (has('Cannot create symbolic link')) return NodeFailure.symlink;
  if (RegExp(r"is not recognized as an internal or external command|: command not found|Cannot find module|sh: \d+: .+: not found").hasMatch(output)) {
    return NodeFailure.missingModules;
  }
  if (has('EACCES')) return NodeFailure.permission;
  // `ELIFECYCLE`·`npm ERR!` 꼬리 줄은 원인이 아니라 소음이다 — 처방을 만들지 않는다.
  return null;
}
