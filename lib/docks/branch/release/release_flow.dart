import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:daylight_taskbench/core/command_runner.dart';
import '../git/commands.dart';
import '../git/commits.dart';
import '../git/status.dart';
import '../git/tags.dart';
import '../github/models.dart';
import '../repo/repo_controller.dart';
import 'repo_release_info.dart';
import 'version_files.dart';

/// 릴리스 마법사 단계 (UI_UX.md §4.5, PLAN.md 3.8.3 — PR 경유가 기본).
/// [ReleaseStep.ci]는 마지막 빌드 단계다: CI 방식은 워크플로를 지켜보고, 로컬 방식은 패키지를 만들어 올린다.
enum ReleaseStep { check, version, pr, merge, tag, notes, ci, done }

/// 무엇으로 공개하는가. 정식이 아니면 GitHub에 프리릴리스로 올라간다.
enum ReleaseChannel { stable, beta, rc }

/// ① 점검 항목.
enum ReleaseCheck { cleanTree, onDefaultBranch, synced, github, hasChanges, bash }

/// ⑤ 태그 전 점검 항목.
enum TagCheck { prMerged, synced, versionMatches, tagFree }

/// "원격과 같다"가 ✕인 이유. 화면이 이유와 알맞은 해결 버튼을 고르는 데 쓴다.
enum SyncProblem {
  /// 추적 브랜치가 없거나 원격에서 사라졌다.
  noUpstream,

  /// 원격에만 있는 커밋이 있다 → Pull.
  behind,

  /// 내게만 있는 커밋이 있다 → Push. PR 방식이면 PR 없이 올라간다.
  ahead,

  /// 양쪽에 서로 없는 커밋이 있다 → Pull.
  diverged,

  /// 커밋은 다르지만 파일 내용은 원격과 같다 → 원격에 맞추기. PR을 squash나
  /// rebase로 병합한 뒤 로컬 기본 브랜치에 옛 커밋이 남으면 이렇게 된다.
  /// Pull 하면 병합 커밋이 하나 더 생겨 ahead가 계속 남는다.
  sameContent,
}

/// 릴리스할 커밋이 기본 브랜치에는 없고 다른 브랜치에 있을 때 그 브랜치.
class WaitingBranch {
  const WaitingBranch({required this.name, required this.ref, required this.count, this.prNumber, this.prUrl});

  /// 원격 이름을 뺀 브랜치 이름 (`staging`).
  final String name;

  /// 커밋을 읽을 때 쓰는 이름 (`staging` 또는 `origin/staging`).
  final String ref;

  /// 기본 브랜치에 없는 커밋 수.
  final int count;

  /// 기본 브랜치로 가는 열린 PR이 이미 있으면 그 번호와 주소.
  final int? prNumber;
  final String? prUrl;
}

/// CI가 실패한 이유 중 따로 안내할 것.
enum CiFailure {
  /// 공증이 거부됐거나 로그인하지 못했다 (Apple 계정 비밀 값).
  notary,

  /// 서명 인증서를 읽지 못했거나 찾지 못했다 (인증서 비밀 값).
  signing,

  /// 번역이 빠졌다.
  untranslated,
}

/// 실패 로그에서 아는 이유를 찾는다. 모르면 null — 그때는 로그를 그대로 보여 준다.
CiFailure? explainCiFailure(String log) {
  bool has(String pattern) => RegExp(pattern, caseSensitive: false).hasMatch(log);
  if (has(r'::error::Untranslated messages|##\[error\]Untranslated messages')) return CiFailure.untranslated;
  if (has(r'notarytool.*(error|invalid)|HTTP status code: 40[13]|status: Invalid|must be signed with.*app-specific password')) {
    return CiFailure.notary;
  }
  if (has(r'security: SecKeychainItemImport|MAC verification failed|no identity found|errSecInternalComponent|0 valid identities found')) {
    return CiFailure.signing;
  }
  return null;
}

/// 원격과 같은지 판정한다. null이면 통과. [sameContent]는 HEAD와 추적 브랜치의
/// 트리가 같은가 (`git diff --quiet @{u} HEAD`). [allowAhead]면 올릴 커밋은
/// 괜찮다 — 바로 커밋 방식의 ⑤는 버전 올림 커밋을 태그와 함께 push한다.
SyncProblem? syncProblem(RepoStatus s, {bool sameContent = false, bool allowAhead = false}) {
  if (!allowAhead && !s.hasUpstream) return SyncProblem.noUpstream;
  if (s.behind == 0 && (s.ahead == 0 || allowAhead)) return null;
  if (s.ahead > 0 && sameContent) return SyncProblem.sameContent;
  if (s.ahead > 0 && s.behind > 0) return SyncProblem.diverged;
  return s.behind > 0 ? SyncProblem.behind : SyncProblem.ahead;
}

/// 릴리스 하나의 진행. 저장소마다 하나이고, 진행 상태를 저장해 앱을 다시
/// 열어도 이어서 한다 (UI_UX.md §4.5 마지막 항목).
class ReleaseFlow extends ChangeNotifier {
  ReleaseFlow(this.repo, {required this.ghReady});

  final RepoController repo;

  /// gh 설치·로그인 여부 (EnvironmentStatus.ghReady).
  bool ghReady;

  ReleaseStep step = ReleaseStep.check;

  /// 바로 커밋 방식 (PLAN.md 3.8.3 P1): 기본 브랜치에 버전 올림을 커밋하고
  /// 커밋과 태그를 함께 push한다. GitHub가 아닌 저장소는 이 방식만 쓸 수 있다.
  bool direct = false;

  /// 저장소별로 정한 버전 파일 (PLAN.md 3.8.2a). 없으면 자동 감지.
  CustomVersionFile? customVersionFile;

  /// 저장소에 conventions `scripts/bump-version.sh`가 있고 pubspec 앱이면
  /// 그 스크립트로 올린다 — 규약 앱과 결과(lock 파일 포함)가 같아진다.
  bool get usesBumpScript =>
      customVersionFile == null &&
      File('${repo.root}/scripts/bump-version.sh').existsSync() &&
      files.any((f) => f.kind == VersionFileKind.pubspec);

  /// Windows에서 bump-version.sh를 돌리려면 Git for Windows의 bash가 있어야 한다.
  bool get needsGitBash => Platform.isWindows && (usesBumpScript || packagesLocally);

  void setDirect(bool value) {
    direct = value;
    notifyListeners();
  }

  /// 사용자가 이 저장소에서 고른 방식. 고른 적이 없으면 null.
  ReleaseMethod? _chosenMethod;
  bool packageScriptFound = false;

  /// CI가 릴리스를 만드는 워크플로가 있는가.
  bool get ciAvailable => workflow != null;

  /// GitHub 저장소가 공개인가. 모르면 null.
  bool? isPublic;

  /// 실제로 쓰는 방식 ([releaseMethodFor]). 스크립트도 워크플로도 없으면 로컬(앱이 릴리스만 만든다)이다.
  ReleaseMethod get method => releaseMethodFor(
    ciAvailable: ciAvailable,
    packageScriptFound: packageScriptFound,
    chosen: _chosenMethod,
    isPublic: isPublic,
  );

  /// 로컬에서 패키지를 만들어 올리는 단계가 있는가.
  bool get packagesLocally => github && method == ReleaseMethod.local && packageScriptFound;

  /// 로컬 방식인데 태그 push로도 CI가 돌아 릴리스를 만드는 저장소.
  bool get tagAlsoRunsCi => method == ReleaseMethod.local && (workflow?.onTags ?? false);

  String get _methodKey => releaseMethodKey(repo.root);

  Future<void> setMethod(ReleaseMethod value) async {
    _chosenMethod = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_methodKey, value.name);
    if (packagesLocally && tools == null) await checkTools();
  }

  /// 이 컴퓨터의 패키징 준비 상태. 아직 보지 않았거나 스크립트가 점검을 모르면 null.
  List<Prerequisite>? tools;
  bool checkingTools = false;

  /// 태그를 올리기 전에 알 수 있게 ① 점검에서 부른다. 진행을 막지는 않는다.
  Future<void> checkTools() async {
    if (checkingTools || !canCheckTools(repo.root)) return;
    checkingTools = true;
    notifyListeners();
    final r = await repo.read(GhCommands.packageCheck);
    checkingTools = false;
    if (_disposed) return;
    final found = parsePrerequisites(r.stdout);
    tools = found.isEmpty ? null : found;
    notifyListeners();
  }

  Future<void> _loadBuildSetup() async {
    final workflows = detectReleaseWorkflows(repo.root);
    workflow = workflows.isEmpty ? null : workflows.first;
    packageScriptFound = hasPackageScript(repo.root);
    final prefs = await SharedPreferences.getInstance();
    _chosenMethod = ReleaseMethod.values.asNameMap()[prefs.getString(_methodKey)];
    if (github) isPublic = await repo.loadVisibility() ?? isPublic;
  }

  /// 버전 파일을 직접 정하거나(null이면 자동 감지로) 되돌린다.
  void setCustomVersionFile(CustomVersionFile? value) {
    customVersionFile = value;
    files = detectVersionFiles(repo.root, custom: value);
    notifyListeners();
  }

  /// GitHub 기능(PR·릴리스·CI)을 쓸 수 있는가.
  bool get github => ghReady && repo.githubRemote != null;
  bool loading = false;
  bool _disposed = false;

  // ① 점검
  final Map<ReleaseCheck, bool> checks = {};
  String? lastTag;

  /// [lastTag]가 프리릴리스일 때, 그 앞의 마지막 정식 태그. 없으면 null.
  String? stableTag;

  /// 이 릴리스에 담기는 커밋 ([baseTag] 이후).
  List<Commit> commits = const [];

  /// [lastTag] 이후의 커밋. 프리릴리스를 정식으로 올릴 때는 비어 있을 수 있다.
  List<Commit> _newCommits = const [];
  List<Commit> get newReleaseCommits => _newCommits.where((c) => !c.isMerge && !c.isRelease).toList();

  /// 마지막 태그가 프리릴리스라 새 커밋 없이도 정식으로 올릴 수 있다.
  bool get canPromote => SemVer.tryParse(lastTag ?? '')?.pre != null;

  /// 커밋을 세기 시작하는 태그: 정식은 프리릴리스를 건너뛰고 마지막 정식부터 모은다.
  String? get baseTag => channel == ReleaseChannel.stable && canPromote ? stableTag : lastTag;

  /// 릴리스할 커밋이 없을 때, 아직 기본 브랜치에 병합되지 않은 커밋이 있는 브랜치.
  WaitingBranch? waiting;
  List<String> _risks = const [];
  List<VersionFile> files = const [];

  /// 올릴 커밋이 있을 때, 그래도 파일 내용은 추적 브랜치와 같은가.
  bool sameContentAsUpstream = false;
  ReleaseWorkflow? workflow;
  WorkflowRun? buildRun;
  DateTime? _buildRequested;

  // ② 버전
  SemVer? next;
  ReleaseChannel channel = ReleaseChannel.stable;
  BumpKind _kind = BumpKind.patch;

  /// 이 컴퓨터에서 만든 마지막 베타의 번호를 알려 준다 (셸이 잇는다). 공개하는 베타가 그보다 낮아지지 않게.
  Future<int> Function(String series)? lastLocalBeta;
  final _localBetas = <String, int>{};

  /// [kind]를 골랐을 때의 버전. 프리릴리스면 이미 쓴 번호 다음 번호를 붙인다.
  SemVer optionFor(BumpKind kind) {
    final base = bump(current, kind);
    if (channel == ReleaseChannel.stable) return base;
    final series = '${base.name}-${channel.name}';
    final re = RegExp('^v?${RegExp.escape(series)}\\.(\\d+)\$');
    var last = channel == ReleaseChannel.beta ? _localBetas[series] ?? 0 : 0;
    for (final name in [current.name, ...repo.tags.map((t) => t.name), ...?repo.remoteTagNames]) {
      final n = int.tryParse(re.firstMatch(name)?.group(1) ?? '') ?? 0;
      if (n > last) last = n;
    }
    return SemVer(base.major, base.minor, base.patch, pre: '${channel.name}.${last + 1}', build: base.build);
  }

  void chooseKind(BumpKind kind) {
    _kind = kind;
    next = optionFor(kind);
    notifyListeners();
  }

  /// 정식 · 베타 · RC를 바꾼다. 올림 크기는 그대로 두고 번호와 담길 커밋을 다시 정한다.
  Future<void> setChannel(ReleaseChannel value) async {
    channel = value;
    if (value == ReleaseChannel.beta && lastLocalBeta != null) {
      for (final k in const [BumpKind.patch, BumpKind.minor, BumpKind.major]) {
        final series = '${bump(current, k).name}-beta';
        _localBetas[series] = await lastLocalBeta!(series);
      }
    }
    await _loadCommits();
    if (_disposed || channel != value) return;
    chooseKind(_kind);
  }

  // ③·④ PR
  PullRequest? pr;

  // ⑤ 태그
  final Map<TagCheck, bool> tagChecks = {};

  // ⑥·⑦ 노트와 CI
  String notes = '';
  WorkflowRun? run;
  String failedLog = '';

  /// 실패 로그 전체 — [failedLog]는 끝 20줄이라 이유가 잘려 나갈 수 있다.
  String _fullLog = '';
  CiFailure? get ciFailure => explainCiFailure(_fullLog.isEmpty ? failedLog : _fullLog);

  GitHubRelease? release;

  /// 태그를 올렸는데 워크플로가 이만큼 지나도 시작되지 않으면 이유를 알린다.
  static const ciStartLimit = Duration(minutes: 2);

  /// 워크플로가 시작되기를 기다리기 시작한 때.
  DateTime? ciWaitingSince;

  bool get ciStartOverdue {
    final since = ciWaitingSince;
    return run == null && since != null && DateTime.now().difference(since) >= ciStartLimit;
  }

  Timer? _poll;

  /// CI 실행(태그 릴리스, 태그 전 수동 빌드)이 끝나면 한 번 부른다 — 알림용.
  void Function(WorkflowRun run, {required bool manualBuild})? onRunFinished;
  final Set<int> _notified = {};

  void _finished(WorkflowRun? run, {required bool manualBuild}) {
    if (run == null || !run.done || !_notified.add(run.id)) return;
    onRunFinished?.call(run, manualBuild: manualBuild);
  }

  List<String> get buildRisks => _risks;
  bool get ciMode => method == ReleaseMethod.ci;
  bool get checksPassed =>
      ReleaseCheck.values.every((c) =>
          (direct && c == ReleaseCheck.github) || (c == ReleaseCheck.bash && !needsGitBash) || (checks[c] ?? false));
  bool get tagChecksPassed => TagCheck.values.every((c) => tagChecks[c] ?? false);
  String get defaultBranch => repo.defaultBranch ?? 'main';
  String get remote => repo.githubRemote?.name ?? repo.defaultRemote ?? 'origin';
  String? get tag => next?.tag;
  String get releaseBranch => 'release/${next?.tag ?? 'vX.Y.Z'}';
  String get displayName => displayNameFor(repo.root, repo.name);

  /// 현재 버전: 버전 파일, 없으면 마지막 태그, 그것도 없으면 0.0.0.
  SemVer get current =>
      files.isNotEmpty ? files.first.version : (SemVer.tryParse(lastTag ?? '') ?? const SemVer(0, 0, 0));

  /// 버전 올림 커밋에 들어갈 파일 변경 (미리 보기용).
  List<(String path, String from, String to)> get fileChanges {
    final n = next;
    if (n == null) return const [];
    return [
      for (final f in files)
        (f.path, f.version.toString(), f.hasBuild ? n.toString() : n.name),
    ];
  }

  List<Commit> get releaseCommits => commits.where((c) => !c.isMerge && !c.isRelease).toList();

  // --- 저장·재개 -----------------------------------------------------------

  String get _key => 'release_flow:${repo.root}';

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    if (step == ReleaseStep.check || step == ReleaseStep.done || next == null) {
      await prefs.remove(_key);
      return;
    }
    await prefs.setString(
      _key,
      jsonEncode({'step': step.name, 'next': next.toString(), 'pr': pr?.number, 'run': run?.id, 'lastTag': lastTag, 'direct': direct, 'public': isPublic}),
    );
  }

  /// 저장된 진행이 있으면 그 단계부터 이어서 연다. 없으면 false.
  Future<bool> resume() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return false;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      next = SemVer.tryParse(m['next'] as String);
      lastTag = m['lastTag'] as String?;
      direct = (m['direct'] ?? false) as bool;
      final pre = next?.pre;
      channel = pre == null
          ? ReleaseChannel.stable
          : (pre.startsWith('beta') ? ReleaseChannel.beta : ReleaseChannel.rc);
      step = ReleaseStep.values.asNameMap()[m['step']] ?? ReleaseStep.check;
      files = detectVersionFiles(repo.root, custom: customVersionFile);
      // 진행 중에 방식이 바뀌지 않게, 네트워크가 안 되면 시작할 때 읽은 값을 쓴다.
      isPublic = m['public'] as bool?;
      await _loadBuildSetup();
      final number = m['pr'] as int?;
      if (number != null) await refreshPr(number: number);
      final runId = m['run'] as int?;
      if (runId != null) await _loadRun(runId);
      if (step == ReleaseStep.ci && run == null) ciWaitingSince = DateTime.now();
      if (step == ReleaseStep.ci && packagesLocally) {
        await _loadRelease();
        unawaited(checkTools());
      }
      if (lastTag != null) await _loadCommits();
      _schedulePoll();
      notifyListeners();
      return next != null;
    } on Object {
      await prefs.remove(_key);
      return false;
    }
  }

  Future<void> cancel() async {
    step = ReleaseStep.check;
    next = null;
    channel = ReleaseChannel.stable;
    _kind = BumpKind.patch;
    pr = null;
    run = null;
    release = null;
    packaged = false;
    failedLog = '';
    _fullLog = '';
    ciWaitingSince = null;
    waiting = null;
    _poll?.cancel();
    await _save();
    notifyListeners();
  }

  // --- ① 점검 -------------------------------------------------------------

  Future<void> runChecks() async {
    loading = true;
    notifyListeners();
    await repo.fetch();
    final last = await repo.read(GitCommands.lastTag);
    lastTag = last.ok ? last.stdout.trim() : null;
    await _loadCommits();
    if (lastTag != null) {
      final changed = await repo.read(GitCommands.changedFiles(lastTag!));
      _risks = buildRiskFiles(changed.stdout.split('\n').where((l) => l.isNotEmpty).toList());
    } else {
      _risks = const [];
    }
    files = detectVersionFiles(repo.root, custom: customVersionFile);
    await _loadBuildSetup();

    await _loadSameContent();
    waiting = newReleaseCommits.isEmpty ? await _findWaiting() : null;

    final s = repo.status;
    checks
      ..[ReleaseCheck.cleanTree] = s.staged.isEmpty && s.unstaged.isEmpty && s.conflicts.isEmpty
      ..[ReleaseCheck.onDefaultBranch] = s.head == defaultBranch
      ..[ReleaseCheck.synced] = syncIssue() == null
      ..[ReleaseCheck.github] = ghReady && repo.githubRemote != null
      ..[ReleaseCheck.hasChanges] = newReleaseCommits.isNotEmpty || canPromote
      ..[ReleaseCheck.bash] = !needsGitBash || repo.runner.gitBashPath() != null;
    loading = false;
    notifyListeners();
    // 몇 초 걸리므로 다른 점검 결과를 먼저 보여 준다.
    if (packagesLocally) unawaited(checkTools());
  }

  /// 지금 상태로 본 "원격과 같다"의 ✕ 이유. null이면 통과.
  SyncProblem? syncIssue({bool allowAhead = false}) =>
      syncProblem(repo.status, sameContent: sameContentAsUpstream, allowAhead: allowAhead);

  Future<void> _loadSameContent() async {
    final s = repo.status;
    if (!s.hasUpstream || s.ahead == 0) {
      sameContentAsUpstream = false;
      return;
    }
    final r = await repo.read(GitCommands.sameTreeAsUpstream);
    sameContentAsUpstream = r.exitCode == 0;
  }

  Future<void> _loadCommits() async {
    Future<List<Commit>> since(String? tag) async {
      final log = await repo.read(GitCommands.log(since: tag, until: 'origin/$defaultBranch'));
      return log.ok ? Commit.parse(log.stdout) : const [];
    }

    if (canPromote) {
      final stable = await repo.read(GitCommands.lastStableTag);
      stableTag = stable.ok ? stable.stdout.trim() : null;
    } else {
      stableTag = null;
    }
    _newCommits = await since(lastTag);
    commits = baseTag == lastTag ? _newCommits : await since(baseTag);
  }

  /// 기본 브랜치에 아직 없는 커밋이 있는 브랜치 하나: 지금 브랜치가 먼저, 아니면 가장 최근 것.
  /// squash로 병합돼 내용이 같은 브랜치는 건너뛴다.
  Future<WaitingBranch?> _findWaiting() async {
    final base = '$remote/$defaultBranch';
    final list = await repo.read(GitCommands.notMergedInto(base, remote));
    if (!list.ok) return null;
    const heads = 'refs/heads/';
    final remotes = 'refs/remotes/$remote/';
    final refs = <String, String>{}; // 이름 → 읽을 때 쓰는 이름. 로컬이 있으면 로컬.
    for (final line in list.stdout.split('\n').map((l) => l.trim())) {
      if (line.startsWith(heads)) {
        final name = line.substring(heads.length);
        refs[name] = name;
      } else if (line.startsWith(remotes)) {
        final name = line.substring(remotes.length);
        if (name != 'HEAD') refs.putIfAbsent(name, () => '$remote/$name');
      }
    }
    refs.remove(defaultBranch);
    final head = repo.status.head;
    final names = [if (refs.containsKey(head)) head!, ...refs.keys.where((n) => n != head)];
    for (final name in names.take(5)) {
      final found = await waitingOn(name, refs[name]!);
      if (found != null) return found;
    }
    return null;
  }

  /// [ref]에 기본 브랜치에 아직 없는 커밋이 있으면 그 수와 열린 PR. 없거나 내용이 같으면 null.
  Future<WaitingBranch?> waitingOn(String name, String ref) async {
    final base = '$remote/$defaultBranch';
    if ((await repo.read(GitCommands.sameTree(base, ref))).ok) return null;
    final count = int.tryParse((await repo.read(GitCommands.countCommits(base, ref))).stdout.trim()) ?? 0;
    if (count == 0) return null;
    int? number;
    String? url;
    if (github) {
      final r = await repo.read(GhCommands.prOpenFor(head: name, base: defaultBranch));
      try {
        final found = r.ok ? (jsonDecode(r.stdout) as List).firstOrNull as Map<String, dynamic>? : null;
        number = found?['number'] as int?;
        url = found?['url'] as String?;
      } on Object {
        // PR을 못 읽으면 새로 만들기를 권한다 — 이미 있으면 gh가 알려 준다.
      }
    }
    return WaitingBranch(name: name, ref: ref, count: count, prNumber: number, prUrl: url);
  }

  /// 태그 전 수동 빌드 (3.8.1): 기본 브랜치로 release 워크플로를 돌린다.
  Future<CommandResult> startManualBuild() async {
    final wf = workflow;
    if (wf == null || !wf.dispatch) return const CommandResult(1, '', 'no workflow_dispatch');
    _buildRequested = DateTime.now().toUtc().subtract(const Duration(seconds: 5));
    final r = await repo.execute(GhCommands.workflowRun(wf.file, defaultBranch));
    if (r.ok) {
      buildRun = null;
      _schedulePoll();
    }
    notifyListeners();
    return r;
  }

  Future<void> _pollManualBuild() async {
    final wf = workflow;
    if (wf == null || _buildRequested == null) return;
    if (buildRun == null) {
      final r = await repo.read(
          GhCommands.runList(branch: defaultBranch, workflow: wf.file, event: 'workflow_dispatch', limit: 1));
      final found = WorkflowRun.parseList(r.stdout).firstOrNull;
      if (found != null && found.created != null && found.created!.isAfter(_buildRequested!)) buildRun = found;
    }
    final id = buildRun?.id;
    if (id != null && !(buildRun?.done ?? false)) {
      final v = await repo.read(GhCommands.runView(id));
      buildRun = WorkflowRun.parse(v.stdout) ?? buildRun;
      _finished(buildRun, manualBuild: true);
    }
  }

  void proceedToVersion() {
    step = ReleaseStep.version;
    if (next == null) {
      _kind = suggestBump(current, commits).kind;
      next = optionFor(_kind);
    }
    notifyListeners();
  }

  // --- ② 버전 -------------------------------------------------------------

  void chooseVersion(SemVer v) {
    next = v;
    notifyListeners();
  }

  /// 버전 올림 커밋. PR 경유면 release/vX.Y.Z 브랜치에, 바로 커밋이면 기본
  /// 브랜치에 만든다. bump-version.sh가 있으면 그것을, 없으면 버전 파일과
  /// lock 파일을 직접 고친다.
  Future<CommandResult> createReleaseCommit() async {
    // 버튼을 연달아 누르면 두 번째가 같은 브랜치를 또 만들려다 실패한다.
    if (_creatingCommit) return const CommandResult(1, '', 'busy');
    _creatingCommit = true;
    try {
      return await _createReleaseCommit();
    } finally {
      _creatingCommit = false;
    }
  }

  bool _creatingCommit = false;

  Future<CommandResult> _createReleaseCommit() async {
    final n = next!;
    var r = const CommandResult(0, '', '');
    if (!direct) {
      // 이전 시도가 브랜치까지 만들고 멈췄다면 이어서 한다.
      if (!repo.localBranches.any((b) => b.name == releaseBranch)) {
        r = await repo.execute(GitCommands.createBranch(releaseBranch));
        if (!r.ok) return r;
      } else {
        if (repo.status.head != releaseBranch) {
          r = await repo.execute(GitCommands.switchTo(releaseBranch));
          if (!r.ok) return r;
        }
        // 버전 올림 커밋까지 이미 있으면 다시 만들지 않는다.
        final last = await repo.read(['git', 'log', '-1', '--format=%s']);
        if (last.ok && last.stdout.trim() == prTitle) {
          step = ReleaseStep.pr;
          await _save();
          notifyListeners();
          return r;
        }
      }
    }
    if (usesBumpScript) {
      r = await repo.execute(bumpScriptCommand);
      if (!r.ok) return r;
    } else if (files.isNotEmpty) {
      for (final f in files) {
        final file = File('${repo.root}/${f.path}');
        file.writeAsStringSync(bumpFile(f, file.readAsStringSync(), n));
      }
      final locks = bumpLockFiles(repo.root, files, n);
      r = await repo.executeAll([
        GitCommands.add([...files.map((f) => f.path), ...locks]),
        GitCommands.commit('chore(release): ${n.tag}'),
      ]);
      if (!r.ok) return r;
    }
    step = direct ? ReleaseStep.tag : ReleaseStep.pr;
    await _save();
    if (direct) await runTagChecks(fetch: false);
    notifyListeners();
    return r;
  }

  /// `bash scripts/bump-version.sh X.Y.Z` — 스크립트가 build number를 +1 하고 커밋한다.
  List<String> get bumpScriptCommand => ['bash', 'scripts/bump-version.sh', next?.name ?? 'X.Y.Z'];

  /// 함께 고칠 lock 파일 (미리 보기용).
  List<String> get lockFiles {
    final out = <String>[];
    for (final f in files) {
      final dir = f.path.contains('/') ? f.path.substring(0, f.path.lastIndexOf('/') + 1) : '';
      if (f.kind == VersionFileKind.cargo && File('${repo.root}/${dir}Cargo.lock').existsSync()) out.add('${dir}Cargo.lock');
      if (f.kind == VersionFileKind.packageJson && File('${repo.root}/${dir}package-lock.json').existsSync()) {
        out.add('${dir}package-lock.json');
      }
    }
    return out;
  }

  List<List<String>> get versionCommands => [
        if (!direct) GitCommands.createBranch(releaseBranch),
        if (usesBumpScript)
          bumpScriptCommand
        else if (files.isNotEmpty) ...[
          GitCommands.add([...files.map((f) => f.path), ...lockFiles]),
          GitCommands.commit('chore(release): ${next?.tag ?? ''}'),
        ],
      ];

  // --- ③ PR ---------------------------------------------------------------

  String get prTitle => 'chore(release): ${next?.tag ?? ''}';

  String prBody(String changesTitle) {
    final lines = releaseCommits.map((c) => '- ${c.subject} (${c.shortHash})').join('\n');
    return '## $changesTitle${baseTag == null ? '' : ' ($baseTag → ${next?.tag})'}\n\n$lines\n';
  }

  List<List<String>> get prCommands => [
        GitCommands.publish(remote, releaseBranch),
        GhCommands.prCreate(base: defaultBranch, head: releaseBranch, title: prTitle),
      ];

  Future<CommandResult> createPr(String body) async {
    var r = await repo.execute(GitCommands.publish(remote, releaseBranch));
    if (!r.ok) return r;
    r = await repo.execute(GhCommands.prCreate(base: defaultBranch, head: releaseBranch, title: prTitle), stdin: body);
    if (!r.ok) return r;
    await refreshPr();
    step = ReleaseStep.merge;
    await _save();
    _schedulePoll();
    notifyListeners();
    return r;
  }

  // --- ④ 병합 -------------------------------------------------------------

  Future<void> refreshPr({int? number}) async {
    final ref = number?.toString() ?? pr?.number.toString() ?? releaseBranch;
    final r = await repo.read(GhCommands.prView(ref, PullRequest.jsonFields));
    if (r.ok) pr = PullRequest.parse(r.stdout) ?? pr;
    if (step == ReleaseStep.merge && (pr?.merged ?? false)) await _afterMerge();
    notifyListeners();
  }

  List<List<String>> get mergeCommands => [
        if (pr != null) GhCommands.prMerge(pr!.number, PrMergeMethod.merge),
        GitCommands.switchTo(defaultBranch),
        GitCommands.pullFastForward,
      ];

  Future<CommandResult> mergePr() async {
    final r = await repo.execute(GhCommands.prMerge(pr!.number, PrMergeMethod.merge));
    if (!r.ok) return r;
    await refreshPr();
    return r;
  }

  Future<void> _afterMerge() async {
    if (repo.status.head != defaultBranch) await repo.execute(GitCommands.switchTo(defaultBranch));
    await repo.execute(GitCommands.pullFastForward);
    // 병합된 release 브랜치는 로컬에서도 정리한다. 실패해도 괜찮다.
    await repo.read(GitCommands.deleteBranch(releaseBranch));
    await repo.refresh();
    step = ReleaseStep.tag;
    await _save();
    await runTagChecks();
  }

  // --- ⑤ 태그 -------------------------------------------------------------

  Future<void> runTagChecks({bool fetch = true}) async {
    if (fetch) await repo.fetch();
    await repo.loadRemoteTags();
    await _loadSameContent();
    final s = repo.status;
    final onDisk = detectVersionFiles(repo.root, custom: customVersionFile);
    final t = tag ?? '';
    tagChecks
      // 바로 커밋 방식에는 PR이 없다. 버전 올림 커밋은 태그와 함께 push하므로
      // ahead는 괜찮고, 원격에 내가 없는 커밋(behind)만 없으면 된다.
      ..[TagCheck.prMerged] = direct || (pr?.merged ?? false)
      ..[TagCheck.synced] = s.head == defaultBranch && syncIssue(allowAhead: direct) == null
      ..[TagCheck.versionMatches] = onDisk.isEmpty || onDisk.every((f) => f.version.name == next?.name)
      ..[TagCheck.tagFree] =
          !repo.tags.any((x) => x.name == t) && !(repo.remoteTagNames?.contains(t) ?? false);
    notifyListeners();
  }

  bool get tagOnRemote => repo.remoteTagNames?.contains(tag) ?? false;

  /// 태그가 이 컴퓨터에만 있다고 확인됐다. 원격을 읽지 못했으면 false — 공개된 태그를 지우지 않게.
  bool get tagOnlyLocal =>
      repo.remoteTagNames != null && !tagOnRemote && repo.tags.any((t) => t.name == tag);

  /// 이미 쓴 태그일 때: 비어 있는 다음 버전을 골라 버전 단계로 돌아간다.
  Future<void> backToNextVersion() async {
    files = detectVersionFiles(repo.root, custom: customVersionFile);
    bool taken(SemVer v) =>
        repo.tags.any((t) => t.name == v.tag) || (repo.remoteTagNames?.contains(v.tag) ?? false);
    // 프리릴리스는 번호만, 정식은 patch를 올린다.
    var v = optionFor(BumpKind.patch);
    for (var i = 0; i < 100 && channel == ReleaseChannel.stable && taken(v); i++) {
      v = bump(v, BumpKind.patch);
    }
    // 여러 번 올려도 build number는 하나만 올린다.
    next = withNextBuild(current, v);
    pr = null;
    tagChecks.clear();
    step = ReleaseStep.version;
    await _save();
    notifyListeners();
  }

  /// 태그 전 점검에서 본 기본 브랜치의 버전 (다를 때 이유에 쓴다).
  String get defaultBranchVersion {
    final onDisk = detectVersionFiles(repo.root, custom: customVersionFile);
    return onDisk.isEmpty ? '' : onDisk.first.version.name;
  }

  String get tagMessage => '$displayName ${next?.name ?? ''}';

  List<List<String>> get tagCommands => [
        // 바로 커밋 방식은 버전 올림 커밋을 태그와 함께 올린다.
        if (direct) GitCommands.publish(remote, defaultBranch),
        GitCommands.createTag(tag ?? '', message: tagMessage),
        GitCommands.pushTags(remote, [tag ?? '']),
      ];

  /// 태그 단계의 명령 미리 보기 — CI를 직접 실행하는 방식은 그 명령까지.
  List<List<String>> get tagPreviewCommands => [...tagCommands, if (github && ciStartsByHand) ciReleaseCommand];

  Future<CommandResult> pushTag() async {
    final r = await repo.executeAll(tagCommands);
    if (!r.ok) return r;
    await repo.loadRemoteTags();
    // GitHub가 아니면 릴리스·CI를 볼 수 없으니 여기서 끝난다.
    step = !github ? ReleaseStep.done : (ciMode ? ReleaseStep.ci : ReleaseStep.notes);
    notes = _draftNotes;
    // 로컬 방식의 노트에는 CI가 붙이던 설치 안내를 붙인다.
    final header = File('${repo.root}/.github/release-notes-header.md');
    if (!ciMode && header.existsSync()) notes = '$notes\n\n---\n\n${header.readAsStringSync()}';
    await _save();
    var result = r;
    if (step == ReleaseStep.ci) ciWaitingSince = DateTime.now();
    if (step == ReleaseStep.ci && ciStartsByHand) result = await startCiRelease();
    _schedulePoll();
    notifyListeners();
    return result;
  }

  /// 태그 push로는 돌지 않아 앱이 워크플로를 실행해야 하는 CI 방식.
  bool get ciStartsByHand => ciMode && !(workflow?.onTags ?? true);

  List<String> get ciReleaseCommand => GhCommands.workflowRun(workflow?.file ?? '', tag ?? '', publish: true);

  Future<CommandResult> startCiRelease() {
    ciWaitingSince = DateTime.now();
    return repo.execute(ciReleaseCommand);
  }

  // --- ⑥ 노트 -------------------------------------------------------------

  String Function() draftNotesBuilder = () => '';
  String get _draftNotes => draftNotesBuilder();

  /// 로컬 패키지는 OS마다 따로 올리므로 초안으로 만들고, 다 올린 뒤 게시한다.
  List<String> get releaseCreateCommand => GhCommands.releaseCreate(tag ?? '',
      title: '$displayName ${tag ?? ''}', prerelease: next?.pre != null, draft: packagesLocally);

  /// 앱이 릴리스를 만드는 저장소 (CI가 만들지 않음).
  Future<CommandResult> createRelease(String body) async {
    final r = await repo.execute(releaseCreateCommand, stdin: body);
    if (!r.ok) return r;
    await _loadRelease();
    step = packagesLocally ? ReleaseStep.ci : ReleaseStep.done;
    await _save();
    notifyListeners();
    return r;
  }

  /// CI가 만든 릴리스의 노트를 고친다.
  Future<CommandResult> editReleaseNotes(String body) async {
    final r = await repo.execute(GhCommands.releaseEditNotes(tag ?? ''), stdin: body);
    if (r.ok) await _loadRelease();
    notifyListeners();
    return r;
  }

  /// 프리릴리스 버전인데 워크플로가 정식으로 올렸다 — 모두에게 '최신'으로 보인다.
  bool get publishedAsStable => next?.pre != null && release != null && !release!.prerelease;

  Future<CommandResult> markPrerelease() async {
    final r = await repo.execute(GhCommands.releaseSetPrerelease(tag ?? '', true));
    if (r.ok) await _loadRelease();
    notifyListeners();
    return r;
  }

  // --- ⑦ 로컬 패키지 -------------------------------------------------------

  List<String> get packageCommand => GhCommands.packageUpload(tag ?? '');

  /// 패키지를 만들고 올리는 중인가.
  bool packaging = false;

  /// 이 컴퓨터에서 이번에 올리는 데 성공했는가.
  bool packaged = false;

  Future<CommandResult> buildPackage() async {
    packaging = true;
    failedLog = '';
    notifyListeners();
    final r = await repo.execute(packageCommand);
    packaging = false;
    if (r.ok) {
      packaged = true;
      await _loadRelease();
    } else {
      failedLog = tail(r.combined);
    }
    notifyListeners();
    return r;
  }

  /// 초안을 게시하고 마친다.
  Future<CommandResult> publishRelease() async {
    final r = await repo.execute(GhCommands.releasePublishDraft(tag ?? ''));
    if (r.ok) await finishPackaging();
    return r;
  }

  /// 초안으로 둔 채 마친다 — 다른 OS를 올린 뒤 릴리스 목록에서 게시한다.
  Future<void> finishPackaging() async {
    await _loadRelease();
    step = ReleaseStep.done;
    await _save();
    notifyListeners();
  }

  // --- ⑦ CI ---------------------------------------------------------------

  Future<void> _pollRun() async {
    final t = tag;
    if (t == null) return;
    if (run == null) {
      final r = await repo.read(GhCommands.runList(branch: t, limit: 1));
      final found = WorkflowRun.parseList(r.stdout).firstOrNull;
      if (found == null) return;
      await _loadRun(found.id);
      await _save();
    } else if (!run!.done) {
      await _loadRun(run!.id);
    }
    if (run != null && run!.done) {
      _finished(run, manualBuild: false);
      if (run!.state == RunState.success) {
        await _loadRelease();
        if (release != null || !ciMode) step = ReleaseStep.done;
        await _save();
      } else if (failedLog.isEmpty) {
        final log = await repo.read(GhCommands.runFailedLog(run!.id));
        _fullLog = log.stdout;
        failedLog = tail(log.stdout);
      }
    }
  }

  /// 로그의 마지막 20줄.
  static String tail(String log) {
    final lines = log.trimRight().split('\n');
    return lines.skip(lines.length > 20 ? lines.length - 20 : 0).join('\n');
  }

  Future<void> _loadRun(int id) async {
    final v = await repo.read(GhCommands.runView(id));
    run = WorkflowRun.parse(v.stdout) ?? run;
  }

  Future<void> _loadRelease() async {
    final r = await repo.read(GhCommands.releaseView(tag ?? ''));
    release = r.ok ? GitHubRelease.parse(r.stdout) : null;
  }

  /// CI가 "태그와 버전 파일의 버전이 다르다"며 멈췄는가. 태그가 버전 올림 커밋
  /// 이전 커밋에 달렸을 때 난다. 다시 실행해도 같은 결과라 태그를 다시 달아야 한다.
  bool get failedForVersionMismatch => RegExp(r'does not match.*version', caseSensitive: false).hasMatch(failedLog);

  /// 잘못 달린 태그를 지운 뒤 태그 단계로 돌아가 버전이 맞는지부터 다시 점검한다.
  Future<void> backToTagStep() async {
    run = null;
    failedLog = '';
    _fullLog = '';
    step = ReleaseStep.tag;
    await _save();
    await runTagChecks();
    notifyListeners();
  }

  Future<CommandResult> rerunFailed() async {
    final id = run?.id;
    if (id == null) return const CommandResult(1, '', '');
    final r = await repo.execute(GhCommands.runRerunFailed(id));
    if (r.ok) {
      failedLog = '';
      _fullLog = '';
      await _loadRun(id);
      _schedulePoll();
    }
    notifyListeners();
    return r;
  }

  // --- 주기 확인 ----------------------------------------------------------

  /// PR 병합을 기다리거나 CI·수동 빌드가 도는 동안 15초마다 확인한다.
  void _schedulePoll() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => poll());
  }

  bool get _waiting =>
      (step == ReleaseStep.merge && !(pr?.merged ?? false)) ||
      (step == ReleaseStep.ci && ciMode) ||
      (_buildRequested != null && !(buildRun?.done ?? false));

  /// 창이 활성화될 때도 부른다.
  Future<void> poll() async {
    if (_disposed) return;
    if (!_waiting) {
      _poll?.cancel();
      return;
    }
    if (_buildRequested != null && !(buildRun?.done ?? false)) await _pollManualBuild();
    if (step == ReleaseStep.merge) await refreshPr();
    if (step == ReleaseStep.ci && ciMode) await _pollRun();
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    super.dispose();
  }
}
