// Node Runner 칸 — `package.json` 의 스크립트를 실행·빌드·패키징·테스트·점검으로 묶어 돌린다 (docs/NODE_RUNNER.md).
//
// 공유 영역의 폴더에서 Node 프로젝트를 depth 0 → 1 로 찾고(여럿이면 드롭다운), 고른 프로젝트의 `package.json` 을 읽는다.
// 브랜치가 바뀌면(onHeadChange) 접혀 있어도 다시 읽는다 (§1.10). 구조는 Gradle·Avalonia 칸과 같다.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/check_status.dart';
import '../../core/run_session.dart';
import '../../core/tool_paths.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/taskbench_style.dart';
import '../../workspace/git_state.dart';
import '../../workspace/project_detector.dart';
import '../../workspace/workspace.dart';
import '../dock_module.dart';
import '../started_view.dart';
import 'detect/node_detector.dart';
import 'detect/node_project.dart';
import 'run/node_controller.dart';
import 'run/node_plan.dart';
import 'ui/node_dock_body.dart';
import 'ui/node_run_tab.dart';
import '../../lsp/known_servers.dart';
import '../../lsp/language_server_spec.dart';

class NodeDock extends DockModule {
  // ignore: prefer_initializing_formals
  NodeDock({this.detector = const NodeDetector(), this.tools, NodeController? controller}) : _controller = controller;

  final ProjectDetector detector;

  /// 설정 창 "도구" 구역에 node 줄을 더하려고 받는다 (없으면 더하지 않음 — 테스트).
  final ToolPaths? tools;

  NodeController? _controller;

  /// 화면과 테스트가 읽는다. [attach] 전에는 null.
  NodeController? get controller => _controller;

  /// 실행 중에 브랜치가 바뀌었다는 알림 (배너). 사용자가 닫거나 실행이 끝나면 사라진다.
  String? branchChangedWhileRunning;

  List<DetectedProject> _projects = const [];

  /// 고른 프로젝트의 상세. 아직 읽는 중이거나 프로젝트가 없으면 null.
  NodeProject? get project => _controller?.project;

  String? _forDir;
  int _generation = 0;
  Workspace? _workspace;
  bool _disposed = false;

  List<DetectedProject> get projects => _projects;

  /// 여럿일 때 고른 프로젝트. 선택은 고른 폴더별로 기억한다 (`node.project_choice:<dir>`).
  DetectedProject? selected(Workspace w) {
    if (_projects.isEmpty) return null;
    final saved = w.prefs.getString('node.project_choice:${w.selectedDir}');
    return _projects.firstWhere((p) => p.path == saved, orElse: () => _projects.first);
  }

  Future<void> choose(Workspace w, DetectedProject p) async {
    await w.prefs.setString('node.project_choice:${w.selectedDir}', p.path);
    await _readProject(w);
    notifyListeners();
  }

  @override
  String get id => 'node';

  @override
  IconData get icon => Icons.terminal_rounded;

  @override
  bool get isRunner => true;

  @override
  String title(AppLocalizations l10n) => l10n.dockNodeTitle;

  @override
  bool appliesTo(Workspace w) => _projects.isNotEmpty;

  // [Taskbench에서 달라진 곳] 언어 서버 (단계 21): 이 칸이 보일 때 에디터가 쓸 서버.
  @override
  List<LanguageServerSpec> languageServers(Workspace w) => [typescriptLanguageServer];

  @override
  void attach(Workspace w) {
    _workspace = w;
    _controller ??= NodeController(runner: w.runner, prefs: w.prefs);
    _controller!
      ..addListener(_onController)
      ..onRunEnded = (e) => onRunEnded?.call(e);
    _controller!.onRunFinished = () {
      // 설치·빌드가 끝나면 `node_modules` 상태가 달라졌을 수 있다.
      final ws = _workspace;
      if (ws != null && !_disposed) _readProject(ws);
    };
    _registerTools();
    w.addListener(_onWorkspace);
    _onWorkspace();
  }

  void _registerTools() {
    final t = tools;
    if (t == null) return;
    // npm·pnpm·yarn·bun 은 node 를 지정한 폴더(PATH 앞에 들어간다)에서 먼저 찾는다 (ToolPaths 의 effectivePath).
    t.register(const ToolSpec('node', 'node (Node.js)'));
    // [Taskbench에서 달라진 곳] 언어 서버 실행 파일 (설정의 "언어 서버" 칸에서 직접 지정할 수 있다).
    t
      ..register(const ToolSpec('tsc', 'typescript (tsc)'))
      ..register(const ToolSpec('typescript-language-server', 'typescript-language-server'));
    final previous = t.onChanged;
    t.onChanged = () {
      previous?.call();
      _controller?.toolsChanged();
    };
  }

  @override
  void detach(Workspace w) {
    w.removeListener(_onWorkspace);
    _controller?.removeListener(_onController);
    _workspace = null;
    _generation++; // 진행 중이던 검색 결과는 버린다
  }

  @override
  void dispose() {
    _disposed = true;
    _controller?.dispose();
    super.dispose();
  }

  /// 칸이 처음 펼쳐질 때 환경 점검을 시작한다.
  void ensureStarted() => _controller?.ensureStarted();

  void dismissBranchBanner() {
    branchChangedWhileRunning = null;
    notifyListeners();
  }

  void _onController() {
    final c = _controller;
    if (c != null && !c.running) branchChangedWhileRunning = null;
    if (!_disposed) notifyListeners();
  }

  void _onWorkspace() {
    final w = _workspace;
    if (w == null) return;
    if (w.selectedDir != _forDir) _detect(w);
  }

  Future<void> _detect(Workspace w) async {
    final dir = w.selectedDir;
    _forDir = dir;
    final gen = ++_generation;
    var found = const <DetectedProject>[];
    if (dir != null) {
      try {
        found = await detector.detect(dir);
      } on FileSystemException {
        // 브랜치를 바꾸는 사이 파일이 사라졌다 — 없는 것으로 보고, 다음 변화에서 다시 찾는다.
      }
    }
    if (gen != _generation || _disposed) return;
    _projects = found;
    await _readProject(w, generation: gen);
    if (gen != _generation || _disposed) return;
    notifyListeners();
  }

  Future<void> _readProject(Workspace w, {int? generation}) async {
    final picked = selected(w);
    NodeProject? detail;
    if (picked != null) {
      detail = await NodeProject.read(picked.path, name: picked.name, version: picked.version);
    }
    if (_disposed || (generation != null && generation != _generation)) return;
    _controller?.setProject(detail);
  }

  @override
  void onHeadChange(Workspace w, HeadChange change) {
    // 브랜치에 따라 스크립트·의존성·잠금 파일이 달라질 수 있다 — 다시 읽는다 (§9).
    if (change.kind != HeadChangeKind.branch && change.kind != HeadChangeKind.commit) return;
    if (change.kind == HeadChangeKind.branch && (_controller?.running ?? false)) {
      // 실행 중이면 중지하지 않고 알리기만 한다 (dev 서버는 파일 변경을 보고 다시 빌드할 수 있다).
      branchChangedWhileRunning = change.to.branch ?? change.to.sha ?? '';
      notifyListeners();
    }
    if (change.kind == HeadChangeKind.branch) _controller?.markDiagnosticsStale();
    _detect(w);
  }

  @override
  Future<void> onRefresh(Workspace w) async {
    await _detect(w);
    final c = _controller;
    if (c == null || !c.started) return;
    unawaited(c.runDiagnostics());
  }

  /// 병합·rebase 등이 진행 중이면 빌드 결과를 믿기 어렵다 (§1.10).
  bool operationInProgress(Workspace w) => (w.git?.operation ?? RepoOperation.none) != RepoOperation.none;

  @override
  TaskbenchMood mood(Workspace w) {
    final c = _controller;
    if (c == null) return TaskbenchMood.idle;
    if (c.busy) return TaskbenchMood.working;
    if (c.statuses.contains(StepStatus.failed)) return TaskbenchMood.failed;
    if (branchChangedWhileRunning != null || operationInProgress(w) || c.diagnosticsStale || (c.project?.installNeeded ?? false)) {
      return TaskbenchMood.warning;
    }
    if (c.statuses.isNotEmpty && c.statuses.every((s) => s == StepStatus.done)) return TaskbenchMood.success;
    // node 를 못 찾는 등 실행 전에 알아야 할 실패는 눈에 띄게 한다.
    if (c.checks.any((x) => x.status == CheckStatus.fail || x.status == CheckStatus.warn)) return TaskbenchMood.warning;
    return TaskbenchMood.idle;
  }

  @override
  bool busy(Workspace w) => _controller?.busy ?? false;

  @override
  void stop(Workspace w) => _controller?.cancel();

  @override
  Widget summary(BuildContext context, Workspace w) {
    final l10n = AppLocalizations.of(context);
    final p = selected(w);
    final c = _controller;
    if (p == null) return const SizedBox.shrink();
    // 실행 중·실패·설치 필요는 접힌 채로도 보여야 한다 (§1.5, §5.4). 평소에는 `스크립트 · 매니저`.
    final name = c?.lastTarget == nodeInstallTarget ? l10n.ndActionInstall : (c?.lastTarget ?? c?.target ?? '');
    final String text;
    if (c != null && c.busy && c.running) {
      text = l10n.ndSummaryRunning(name);
    } else if (c != null && c.statuses.contains(StepStatus.failed)) {
      text = l10n.ndSummaryFailed(name);
    } else if (c?.project?.installNeeded ?? false) {
      text = l10n.ndSummaryInstallNeeded;
    } else if (c != null && c.target != null) {
      final t = c.target == nodeInstallTarget ? l10n.ndActionInstall : c.target!;
      text = '$t · ${c.manager.name}';
    } else {
      text = [p.name, ?p.version].join(' · ');
    }
    return Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall);
  }

  @override
  Widget body(BuildContext context, Workspace w) => NodeDockBody(dock: this, workspace: w);

  @override
  LocalRun? localRun(Workspace w) => _controller?.localRun;

  @override
  String? projectPath(Workspace w) => selected(w)?.path;

  @override
  Widget makeView(BuildContext context, Workspace w, MakeKind kind) {
    final c = _controller;
    if (c == null) return const SizedBox.shrink();
    return StartedView(
      start: ensureStarted,
      listenable: Listenable.merge([this, c]),
      builder: (_) => NodeRunTab(controller: c, log: w.runner.log),
    );
  }
}
