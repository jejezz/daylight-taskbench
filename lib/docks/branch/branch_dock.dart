// Branch Dock 칸 — 단계 1 자리표시자. 단계 3에서 branch-dock-flutter 의 화면이 이 칸 안으로 들어온다.
// 지금은 칸이 공유 상태(GitState)와 브랜치 전환 신호(HeadChange)를 제대로 받는지 눈으로 확인하게 한다.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/taskbench_style.dart';
import '../../ui/style/status_pill.dart';
import '../../workspace/git_state.dart';
import '../../workspace/workspace.dart';
import '../dock_module.dart';
import 'github/models.dart';
import 'release/release_flow.dart';
import 'release/repo_release_info.dart';
import 'repo/repo_controller.dart';
import 'repo/repo_prefs.dart';
import 'ui/branch_dock_body.dart';
import 'ui/services.dart';

class BranchDock extends DockModule {
  /// 브랜치가 바뀔 때마다 늘어난다 — 본문이 "닫아 둔 안내"를 다시 보이게 하는 신호.
  int epoch = 0;

  int? _tabRequest;

  /// 공유 영역 등 바깥에서 특정 탭으로 가 달라고 요청한다.
  void showTab(int index) {
    _tabRequest = index;
    notifyListeners();
  }

  int? takeTabRequest() {
    final t = _tabRequest;
    _tabRequest = null;
    return t;
  }

  // ── 릴리스 진행 ─────────────────────────────────────────────────────────
  // 릴리스 탭과 만들기 위저드가 같은 진행을 본다 — Git 패널을 한 번도 열지 않아도 이어지게 칸이 쥔다.

  Workspace? _ws;
  VoidCallback? _listener;
  AppServices? _services;
  RepoController? _repo;
  ReleaseFlow? _flow;
  Future<bool>? _resumed;

  AppServices servicesFor(Workspace w) => _services ??= AppServices(runner: w.runner, prefs: RepoPrefs(w.prefs));

  /// 열린 저장소의 릴리스 진행. 저장소가 없으면 null.
  ReleaseFlow? get flow => _flow;

  /// 저장해 둔 진행을 이어서 열었는가.
  Future<bool> get resumed => _resumed ?? Future.value(false);

  /// 셸이 등록한다: 릴리스 CI·수동 빌드가 끝났다.
  void Function(WorkflowRun run, {required bool manualBuild})? onReleaseRunEnded;

  /// 셸이 등록한다: 이 컴퓨터에서 만든 마지막 베타의 번호.
  Future<int> Function(String series)? lastLocalBeta;

  /// 점검이 바로 될 만하면 시작한다. 아니면 시작 화면이 이유를 보인다.
  /// [again]이면 이미 점검했어도 다시 한다 — 그 사이 PR을 병합했을 수 있다.
  void startRelease(Workspace w, {bool again = false}) {
    final flow = _flow, repo = _repo;
    if (flow == null || repo == null) return;
    if (again && flow.checks.isNotEmpty && flow.step == ReleaseStep.check && !flow.loading) {
      flow.runChecks();
      return;
    }
    if (flow.checks.isEmpty &&
        flow.step == ReleaseStep.check &&
        repo.githubRemote != null &&
        w.environment.ghReady &&
        missingReleaseFiles(repo.root).isEmpty) {
      flow.ghReady = true;
      flow.runChecks();
    }
  }

  @override
  void attach(Workspace w) {
    _ws = w;
    w.addListener(_listener = () => _syncRepo(w));
    _syncRepo(w);
  }

  @override
  void detach(Workspace w) {
    if (_listener case final l?) w.removeListener(l);
    _listener = null;
    _ws = null;
    _dropFlow();
  }

  @override
  void dispose() {
    if (_listener case final l?) _ws?.removeListener(l);
    _dropFlow();
    super.dispose();
  }

  void _dropFlow() {
    _flow?.dispose();
    _flow = null;
    _repo = null;
    _resumed = null;
  }

  void _syncRepo(Workspace w) {
    final repo = w.repo;
    if (repo == _repo) {
      // gh를 확인하기 전에 만든 진행이면 지금 안 것을 알린다.
      final flow = _flow;
      if (flow != null && flow.step == ReleaseStep.check && flow.checks.isEmpty) flow.ghReady = w.environment.ghReady;
      return;
    }
    _dropFlow();
    _repo = repo;
    if (repo == null) return;
    final flow = ReleaseFlow(repo, ghReady: w.environment.ghReady)
      ..onRunFinished = ((run, {required manualBuild}) => onReleaseRunEnded?.call(run, manualBuild: manualBuild))
      ..lastLocalBeta = ((series) async => await lastLocalBeta?.call(series) ?? 0)
      ..customVersionFile = servicesFor(w).prefs.customVersionFile(repo.root);
    _flow = flow;
    // 진행 중이던 릴리스가 있으면 이어서 연다 (UI_UX.md §4.5).
    _resumed = flow.resume();
    unawaited(_resumed);
  }

  /// 받은 HeadChange 를 최근 순으로 적어 둔다 (자리표시자 확인용, 계약 테스트도 이것을 본다).
  final List<HeadChange> received = [];

  @override
  String get id => 'branch';

  @override
  IconData get icon => Icons.call_split_rounded;

  @override
  String title(AppLocalizations l10n) => l10n.dockBranchTitle;

  @override
  TaskbenchMood mood(Workspace w) => w.git?.operation == RepoOperation.none || w.git == null ? TaskbenchMood.idle : TaskbenchMood.failed;

  @override
  bool busy(Workspace w) => w.repo?.busy ?? false;

  @override
  void stop(Workspace w) => w.repo?.cancel();

  @override
  void onHeadChange(Workspace w, HeadChange change) {
    received.insert(0, change);
    if (change.kind == HeadChangeKind.branch) epoch++;
    if (received.length > 20) received.removeLast();
    notifyListeners();
  }

  @override
  Widget summary(BuildContext context, Workspace w) {
    final l10n = AppLocalizations.of(context);
    final g = w.git;
    if (g == null) return const SizedBox.shrink();
    final (String label, Tone tone) = switch (g) {
      GitState(operation: != RepoOperation.none) => (l10n.stateMerging(g.conflictCount), Tone.danger),
      GitState(behind: > 0) => (l10n.summaryPull(g.behind), Tone.warning),
      GitState(ahead: > 0) => (l10n.summaryPush(g.ahead), Tone.primary),
      _ => (l10n.stateUpToDate, Tone.success),
    };
    final state = StatusPill(label: label, tone: tone);
    // [Taskbench에서 달라진 곳] GitHub 저장소의 공개/비공개 배지. repo 가 알려 줄 때만 보인다.
    final repo = w.repo;
    if (repo == null) return state;
    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final pub = repo.isPublic;
        if (pub == null) return state;
        return Row(mainAxisSize: MainAxisSize.min, children: [
          StatusPill(
            label: pub ? l10n.bdPublishPublic : l10n.bdPublishPrivate,
            tone: pub ? Tone.neutral : Tone.warning,
            icon: pub ? Icons.public_rounded : Icons.lock_outline_rounded,
          ),
          const SizedBox(width: 6),
          state,
        ]);
      },
    );
  }

  @override
  Widget body(BuildContext context, Workspace w) => BranchDockBody(workspace: w, dock: this);
}
