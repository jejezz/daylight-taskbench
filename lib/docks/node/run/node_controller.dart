// Node 칸의 상태: 프로젝트·스크립트·옵션을 고르고 계획을 실행한다 (docs/NODE_RUNNER.md §5).
// 칸이 접혀 있어도 이 객체는 살아 있어 실행(dev 서버)이 이어진다. 프로세스를 띄우는 일(환경 점검)은 칸이 처음 펼쳐질 때 시작한다.

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/check_status.dart';
import '../../../core/command_runner.dart';
import '../../../core/run_session.dart';
import '../detect/node_project.dart';
import 'node_plan.dart';

enum NodeCheckId { node, nodeRequirement, manager, managerField, lockfiles, nodeModules, electronEnv, electronBinary, project }

/// 점검 항목 한 줄. 문구는 화면이 [id]·[status]·[value] 로 만든다.
class NodeCheck {
  const NodeCheck(this.id, this.status, [this.value, this.extra]);

  final NodeCheckId id;
  final CheckStatus status;
  final String? value;
  final String? extra;
}

/// 환경 점검을 프로세스 없이 테스트하려고 뗀 경계.
abstract interface class NodeDiagnosticsService {
  /// `node --version`. 못 찾으면 null.
  Future<String?> nodeVersion();

  /// `<pm> --version`. 못 찾으면 null.
  Future<String?> managerVersion(PackageManager pm);

  /// 이 앱의 환경에 `ELECTRON_RUN_AS_NODE` 가 있는가.
  bool electronRunAsNodeSet();
}

class ProcessNodeDiagnostics implements NodeDiagnosticsService {
  ProcessNodeDiagnostics(this.runner);

  final CommandRunner runner;

  Future<String?> _version(String exe) async {
    final r = await runner.run([exe, '--version'], quiet: true);
    final v = r.stdout.trim().split('\n').first.trim();
    return r.ok && v.isNotEmpty ? v : null;
  }

  @override
  Future<String?> nodeVersion() => _version('node');

  @override
  Future<String?> managerVersion(PackageManager pm) => _version(pm.name);

  @override
  bool electronRunAsNodeSet() => Platform.environment.keys.any((k) => k.toUpperCase() == electronRunAsNode);
}

class NodeController extends ChangeNotifier {
  NodeController({required this.runner, required this.prefs, NodeDiagnosticsService? diagnosticsService})
      : diagnosticsService = diagnosticsService ?? ProcessNodeDiagnostics(runner);

  final CommandRunner runner;
  final SharedPreferences prefs;
  final NodeDiagnosticsService diagnosticsService;

  // 저장 키는 모두 `node.` 접두어. 폴더마다 따로 저장하는 값은 `<접두어>:<프로젝트 경로>`.
  static const _tabIdKey = 'node.last_tab_id';
  static const _actionKeyPrefix = 'node.action:';
  static const _optionsKeyPrefix = 'node.options:';

  /// 화면의 탭 순서. 저장은 번호가 아니라 이름으로 한다.
  static const tabIds = ['run', 'doctor', 'log'];

  NodeProject? project;

  /// 고른 목표: 스크립트 이름 또는 [nodeInstallTarget].
  String? target;
  NodeOptions options = const NodeOptions();

  /// 저장해 둔 스크립트가 사라져 기본으로 돌아갔을 때의 옛 이름 (한 번 알린다).
  String? droppedTarget;

  bool running = false;

  /// 도는 중인 일 (위저드가 어느 커밋을 실행했는지 적는 데 쓴다).
  LocalRun? localRun;

  List<StepStatus> statuses = const [];
  NodeFailure? hint;
  String? missingCommand;

  /// 마지막으로 시작한 목표 (접힌 제목의 "…중/실패" 문구에 쓴다).
  String? lastTarget;

  /// 마지막으로 시작한 스크립트의 역할 — 끝난 뒤 산출물 폴더 열기를 보일지 정한다.
  NodeScript? lastScript;

  int tabIndex = 0;
  bool started = false;

  /// 환경 점검 결과. 브랜치가 바뀐 뒤에는 오래된 값으로 표시한다 (§6).
  List<NodeCheck> checks = const [];
  bool diagnosing = false;
  bool diagnosticsStale = false;

  /// 실행이 끝났을 때 불린다 — 칸이 프로젝트(`node_modules` 상태 등)를 다시 읽는다.
  VoidCallback? onRunFinished;

  late final RunSession _session = RunSession(runner);

  /// 실행이 끝났다 (사용자가 멈춘 것은 빼고).
  void Function(RunEnd end)? onRunEnded;

  void _ended(RunEnd? end) {
    if (end != null) onRunEnded?.call(end);
  }

  bool get busy => running || diagnosing;

  PmChoice get pmChoice => project?.detectedManager(userChoice: options.pm) ?? const PmChoice(PackageManager.npm, PmSource.fallback);
  PackageManager get manager => pmChoice.manager;

  /// 칩으로 보일 역할들 (스크립트가 있는 것만, 순서 고정).
  List<ScriptRole> get roles {
    final p = project;
    if (p == null) return const [];
    return [
      for (final r in const [ScriptRole.run, ScriptRole.build, ScriptRole.package, ScriptRole.test, ScriptRole.lint])
        if (defaultScriptFor(p.scripts, p.kind, r) != null) r,
    ];
  }

  /// 지금 고른 목표의 역할. 설치면 null, 스크립트가 아니면 null.
  ScriptRole? get targetRole => target == null ? null : project?.scriptNamed(target!)?.role;

  NodePlan get plan => buildNodePlan(project: project, manager: manager, target: target, options: options);

  /// 칸이 처음 펼쳐질 때 불린다 — 환경 점검을 시작한다.
  Future<void> init() async {
    if (started) return;
    started = true;
    final i = tabIds.indexOf(prefs.getString(_tabIdKey) ?? '');
    if (i >= 0) tabIndex = i;
    await runDiagnostics();
  }

  void ensureStarted() {
    if (!started) init();
  }

  String _k(String prefix) => '$prefix${project?.path}';

  void selectTab(int i) {
    tabIndex = i;
    prefs.setString(_tabIdKey, tabIds[i]);
    notifyListeners();
  }

  /// 기본 목표: 실행 → 빌드 → 첫 스크립트.
  String? _defaultTarget(NodeProject p) {
    for (final r in const [ScriptRole.run, ScriptRole.build]) {
      final s = defaultScriptFor(p.scripts, p.kind, r);
      if (s != null) return s.name;
    }
    return p.scripts.firstOrNull?.name;
  }

  /// 고른 프로젝트의 상세가 바뀌었다. 폴더별로 저장한 선택을 복원한다.
  void setProject(NodeProject? p) {
    final sameProject = p != null && project?.path == p.path;
    project = p;
    if (!sameProject) {
      statuses = const [];
      hint = null;
      missingCommand = null;
      droppedTarget = null;
      lastScript = null;
    }
    if (p == null) {
      target = null;
      notifyListeners();
      return;
    }
    final saved = prefs.getString(_k(_actionKeyPrefix));
    if (saved == nodeInstallTarget || (saved != null && p.scriptNamed(saved) != null)) {
      target = saved;
    } else {
      // 브랜치마다 스크립트가 다를 수 있다 — 사라졌으면 기본으로 돌리고 한 번 알린다 (§9).
      if (saved != null && !sameProject) droppedTarget = saved;
      target = _defaultTarget(p);
    }
    options = NodeOptions.fromJson(prefs.getString(_k(_optionsKeyPrefix)));
    notifyListeners();
    if (started && !sameProject) runDiagnostics();
  }

  void dismissDropped() {
    droppedTarget = null;
    notifyListeners();
  }

  void selectTarget(String t) {
    target = t;
    droppedTarget = null;
    prefs.setString(_k(_actionKeyPrefix), t);
    notifyListeners();
  }

  /// 칩: 그 역할의 기본 스크립트를 고른다. 이미 그 역할의 스크립트를 골랐으면 그대로 둔다.
  void selectRole(ScriptRole role) {
    final p = project;
    if (p == null || targetRole == role) return;
    final s = defaultScriptFor(p.scripts, p.kind, role);
    if (s != null) selectTarget(s.name);
  }

  void setOptions(NodeOptions o) {
    options = o;
    prefs.setString(_k(_optionsKeyPrefix), o.toJson());
    notifyListeners();
  }

  /// 환경(Node·패키지 매니저·`node_modules`·`engines`·Electron)을 점검한다. 칸이 처음 펼쳐질 때와 사용자가 요청할 때만 한다.
  Future<void> runDiagnostics() async {
    if (diagnosing) return;
    diagnosing = true;
    notifyListeners();
    final nodeV = await diagnosticsService.nodeVersion();
    final pm = manager;
    final pmV = await diagnosticsService.managerVersion(pm);
    final p = project;
    final out = <NodeCheck>[
      NodeCheck(NodeCheckId.node, nodeV == null ? CheckStatus.fail : CheckStatus.ok, nodeV),
    ];
    final req = p?.nodeRequirement;
    if (req != null && nodeV != null) {
      final ok = nodeVersionSatisfies(req.value, nodeV);
      if (ok != null) out.add(NodeCheck(NodeCheckId.nodeRequirement, ok ? CheckStatus.ok : CheckStatus.warn, req.value, req.source));
    }
    out.add(NodeCheck(NodeCheckId.manager, pmV == null ? CheckStatus.fail : CheckStatus.ok, pmV, pm.name));
    final field = managerFromField(p?.packageManagerField);
    if (p != null && field != null) {
      out.add(NodeCheck(NodeCheckId.managerField, field == pm ? CheckStatus.ok : CheckStatus.warn, p.packageManagerField));
    }
    if (p != null && p.lockfiles.length > 1) {
      out.add(NodeCheck(NodeCheckId.lockfiles, CheckStatus.warn, p.lockfiles.keys.join(', ')));
    }
    if (p != null) {
      out.add(NodeCheck(NodeCheckId.nodeModules, p.nodeModules == NodeModulesState.ok ? CheckStatus.ok : CheckStatus.warn, p.nodeModules.name));
      if (p.kind == NodeKind.electron) {
        if (diagnosticsService.electronRunAsNodeSet()) out.add(const NodeCheck(NodeCheckId.electronEnv, CheckStatus.warn));
        if (p.nodeModules != NodeModulesState.missing) {
          out.add(NodeCheck(NodeCheckId.electronBinary, p.electronInstalled ? CheckStatus.ok : CheckStatus.warn));
        }
      }
      if (p.readError != null) out.add(NodeCheck(NodeCheckId.project, CheckStatus.fail, p.readError));
    }
    checks = out;
    diagnosticsStale = false;
    diagnosing = false;
    notifyListeners();
  }

  /// 도구 경로를 바꾼 뒤 — 점검을 다시 한다.
  void toolsChanged() {
    if (started) runDiagnostics();
  }

  /// 브랜치가 바뀐 뒤 점검 결과를 오래된 것으로 표시한다 (§6).
  void markDiagnosticsStale() {
    if (!started || checks.isEmpty || diagnosticsStale) return;
    diagnosticsStale = true;
    notifyListeners();
  }

  /// 고른 목표를 실행한다. 실패하면 처방을 고른다.
  Future<void> start() async {
    final p = plan;
    if (running || !p.runnable) return;
    running = true;
    final folder = project?.path ?? '';
    localRun = LocalRun(
      folder: folder,
      target: target ?? '',
      builds: true,
      launches: p.steps.any((s) => s.interactive),
    );
    hint = null;
    missingCommand = null;
    lastTarget = target;
    lastScript = target == null ? null : project?.scriptNamed(target!);
    statuses = List.filled(p.steps.length, StepStatus.pending);
    notifyListeners();
    final out = await _session.run(p.steps, List.generate(p.steps.length, (i) => i), onStatus: (i, s) {
      // 도는 중에 프로젝트가 바뀌었으면 단계 목록이 비어 있다.
      if (i < statuses.length) statuses[i] = s;
      notifyListeners();
    });
    final failed = out.failedIndex;
    if (failed != null) {
      final r = out.failedResult!;
      if (r.exitCode == 127) missingCommand = p.steps[failed].args.first;
      hint = explainNodeFailure(r.combined);
    }
    final run = localRun;
    localRun = null;
    running = false;
    notifyListeners();
    _ended(RunEnd.of(out, p.steps, folder: folder, run: run));
    onRunFinished?.call();
  }

  void cancel() => _session.cancel();
}
