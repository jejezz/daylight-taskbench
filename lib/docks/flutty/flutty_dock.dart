// Flutty Dock 칸 — 실기기·데스크톱 빌드/설치/실행 (flutty-dock-flutter 이식, PLAN.md 단계 4).
//
// 공유 영역의 폴더(Workspace.selectedDir)에서 Flutter 프로젝트를 depth 0 → 1 로 찾고(여럿이면 드롭다운),
// 고른 프로젝트를 [FluttyController]에 넘긴다. 칸이 접혀 있어도 이 객체는 살아 있어 빌드가 이어지고,
// 브랜치가 바뀌면(onHeadChange) 프로젝트를 다시 찾고 실행 중이었다면 배너로 알린다 (§1.10, 중단하지 않음).

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/build_record.dart';
import '../../core/run_session.dart';
import '../../core/tool_paths.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/taskbench_style.dart';
import '../../workspace/git_state.dart';
import '../../workspace/project_detector.dart';
import '../../workspace/workspace.dart';
import '../dock_module.dart';
import 'devices/device_service.dart';
import 'doctor/diagnostics.dart';
import 'flutter/flutter_project.dart';
import 'install/flutty_controller.dart';
import 'ui/flutty_dock_body.dart';
import 'ui/flutty_make_view.dart';
import '../../lsp/known_servers.dart';
import '../../lsp/language_server_spec.dart';

class FluttyDock extends DockModule {
  // ignore: prefer_initializing_formals
  FluttyDock({this.detector = const FlutterDetector(), this.tools, FluttyController? controller}) : _controller = controller;

  final ProjectDetector detector;

  /// 설정 창 "도구" 구역에 flutter·adb 줄을 더하려고 받는다 (없으면 더하지 않음 — 테스트).
  final ToolPaths? tools;

  FluttyController? _controller;
  bool _ownsController = false;

  /// 화면과 테스트가 읽는다. [attach] 전에는 null.
  FluttyController? get controller => _controller;

  List<DetectedProject> _projects = const [];
  String? _forDir;
  int _generation = 0;
  Workspace? _workspace;
  bool _disposed = false;

  /// 빌드가 도는 동안 브랜치가 바뀌었다는 알림 (배너). 사용자가 닫거나 실행이 끝나면 사라진다.
  String? branchChangedWhileRunning;

  List<DetectedProject> get projects => _projects;

  /// 여럿일 때 고른 프로젝트. 선택은 고른 폴더별로 기억한다 (`flutty.project_choice:<dir>`).
  DetectedProject? selected(Workspace w) {
    if (_projects.isEmpty) return null;
    final saved = w.prefs.getString('flutty.project_choice:${w.selectedDir}');
    return _projects.firstWhere((p) => p.path == saved, orElse: () => _projects.first);
  }

  Future<void> choose(Workspace w, DetectedProject p) async {
    await w.prefs.setString('flutty.project_choice:${w.selectedDir}', p.path);
    await _syncProject(w);
    notifyListeners();
  }

  /// 칸이 처음 펼쳐질 때 기기·환경 점검을 시작한다.
  void ensureStarted() => _controller?.init();

  void dismissBranchBanner() {
    branchChangedWhileRunning = null;
    notifyListeners();
  }

  @override
  String get id => 'flutty';

  @override
  IconData get icon => Icons.play_circle_outline_rounded;

  @override
  bool get isRunner => true;

  @override
  String title(AppLocalizations l10n) => l10n.dockFluttyTitle;

  @override
  bool appliesTo(Workspace w) => _projects.isNotEmpty;

  // [Taskbench에서 달라진 곳] 언어 서버 (단계 21): 이 칸이 보일 때 에디터가 쓸 서버.
  @override
  List<LanguageServerSpec> languageServers(Workspace w) => [dartLanguageServer];

  @override
  void attach(Workspace w) {
    _workspace = w;
    if (_controller == null) {
      _ownsController = true;
      _controller = FluttyController(
        runner: w.runner,
        deviceService: ProcessDeviceService(w.runner),
        diagnosticsService: ProcessDiagnosticsService(w.runner),
      );
    }
    _controller!
      ..addListener(_onController)
      ..onRunEnded = (e) => onRunEnded?.call(e);
    _registerTools();
    w.addListener(_onWorkspace);
    _saved = w.savedFiles.listen((e) {
      if (e.hotReload) _controller?.hotReloadOnSave(e.path);
    });
    _onWorkspace();
  }

  StreamSubscription<FileSaved>? _saved;

  void _registerTools() {
    final t = tools;
    if (t == null) return;
    t
      ..register(const ToolSpec('flutter', 'flutter'))
      ..register(const ToolSpec('adb', 'adb (Android)'));
    // Windows 설치 파일(베타·릴리스)을 만드는 Inno Setup.
    if (Platform.isWindows) t.register(const ToolSpec('iscc', 'Inno Setup (ISCC.exe)'));
    // [Taskbench에서 달라진 곳] 언어 서버 실행 파일 (설정의 "언어 서버" 칸에서 직접 지정할 수 있다).
    t.register(const ToolSpec('dart', 'dart (Dart SDK)'));
    final previous = t.onChanged;
    t.onChanged = () {
      previous?.call();
      _controller?.toolsChanged();
    };
  }

  @override
  void detach(Workspace w) {
    w.removeListener(_onWorkspace);
    _saved?.cancel();
    _saved = null;
    _controller?.removeListener(_onController);
    _workspace = null;
    _generation++; // 진행 중이던 검색 결과는 버린다
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsController) _controller?.dispose();
    super.dispose();
  }

  void _onController() {
    final c = _controller;
    if (c != null && !c.running && !c.beta.running) branchChangedWhileRunning = null;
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
    if (gen != _generation || _disposed) return; // 그 사이 폴더가 또 바뀌었거나 칸이 사라졌다
    _projects = found;
    await _syncProject(w, generation: gen);
    if (gen != _generation || _disposed) return;
    notifyListeners();
  }

  /// 고른 프로젝트의 상세(플랫폼 폴더, 번들 ID …)를 읽어 컨트롤러에 넘긴다.
  Future<void> _syncProject(Workspace w, {int? generation}) async {
    final c = _controller;
    if (c == null) return;
    final picked = selected(w);
    FlutterProject? detail;
    if (picked != null) {
      try {
        detail = await FlutterProject.detect(picked.path);
      } on FileSystemException {
        // 위와 같다.
      }
    }
    if (_disposed || (generation != null && generation != _generation)) return;
    await c.setProject(detail);
  }

  @override
  void onHeadChange(Workspace w, HeadChange change) {
    // 브랜치에 따라 pubspec·하위 프로젝트가 생기거나 사라질 수 있다 — 다시 찾는다 (§1.10).
    if (change.kind != HeadChangeKind.branch && change.kind != HeadChangeKind.commit) return;
    if (change.kind == HeadChangeKind.branch && ((_controller?.running ?? false) || (_controller?.beta.running ?? false))) {
      branchChangedWhileRunning = change.to.branch ?? change.to.sha ?? '';
      notifyListeners();
    }
    if (change.kind == HeadChangeKind.branch) _controller?.markDiagnosticsStale();
    // 베타 버전에 커밋이 들어가므로 다시 읽는다 (만드는 중이면 시작할 때 이미 읽었다).
    final beta = _controller?.beta;
    if (beta != null && beta.shown && !beta.running) beta.refresh();
    _detect(w);
  }

  @override
  Future<void> onRefresh(Workspace w) async {
    // 점검은 _detect → setProject 가 다시 읽는다.
    _detect(w);
    final c = _controller;
    if (c != null && c.started) unawaited(c.refreshDevices());
  }

  /// 병합·rebase 등이 진행 중이면 빌드 결과를 믿기 어렵다 (§1.10).
  bool operationInProgress(Workspace w) => (w.git?.operation ?? RepoOperation.none) != RepoOperation.none;

  @override
  TaskbenchMood mood(Workspace w) {
    final c = _controller;
    if (c == null) return TaskbenchMood.idle;
    if (c.busy) return TaskbenchMood.working;
    if (c.statuses.contains(StepStatus.failed) || c.beta.statuses.contains(StepStatus.failed)) {
      return TaskbenchMood.failed;
    }
    if (branchChangedWhileRunning != null || operationInProgress(w)) return TaskbenchMood.warning;
    if (c.statuses.isNotEmpty && c.statuses.every((s) => s == StepStatus.done)) return TaskbenchMood.success;
    return TaskbenchMood.idle;
  }

  @override
  bool busy(Workspace w) => _controller?.busy ?? false;

  @override
  void stop(Workspace w) {
    _controller?.cancel();
    _controller?.beta.cancel();
  }

  @override
  Widget summary(BuildContext context, Workspace w) {
    final p = selected(w);
    if (p == null) return const SizedBox.shrink();
    return Text(
      p.version == null ? p.name : '${p.name} ${p.version}',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.bodySmall,
    );
  }

  @override
  Widget body(BuildContext context, Workspace w) => FluttyDockBody(dock: this, workspace: w);

  @override
  String? makeBlocked(AppLocalizations l10n, Workspace w, MakeKind kind) {
    final c = _controller;
    if (kind != MakeKind.beta || c == null || c.project == null || c.beta.available) return null;
    return c.hostIsWindows ? l10n.fdBetaUnsupportedWindows : l10n.fdBetaUnsupportedMac;
  }

  @override
  Future<int> lastBetaNumber(String series) async => await _controller?.beta.lastNumber(series) ?? 0;

  @override
  LocalRun? localRun(Workspace w) => _controller?.localRun;

  @override
  String? projectPath(Workspace w) => selected(w)?.path;

  @override
  Future<BuildRecord?> lastBeta(Workspace w) async => _controller?.beta.lastBeta();

  @override
  Widget makeView(BuildContext context, Workspace w, MakeKind kind) =>
      FluttyMakeView(dock: this, workspace: w, beta: kind == MakeKind.beta);
}
