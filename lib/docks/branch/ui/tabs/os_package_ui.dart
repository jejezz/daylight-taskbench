import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';

import '../../git/commands.dart';
import '../../github/models.dart';
import '../../release/os_package.dart';
import '../../release/repo_release_info.dart';
import '../../repo/repo_controller.dart';
import '../repo_actions.dart';
import '../repo_scope.dart';
import '../widgets.dart';
import 'release_list.dart';

String packageOsName(PackageOs os) => switch (os) {
  PackageOs.macos => 'macOS',
  PackageOs.windows => 'Windows',
  PackageOs.linux => 'Linux',
};

/// 릴리스·태그를 올리고 받는 원격 (ReleaseFlow.remote와 같은 규칙).
String releaseRemote(RepoController repo) =>
    repo.githubRemote?.name ?? repo.defaultRemote ?? 'origin';

/// OS마다 올라갔는지: `✓ macOS` `– Windows` `– Linux (선택)`.
class OsCoverageRow extends StatelessWidget {
  const OsCoverageRow({super.key, required this.coverage});

  final PackageCoverage coverage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final os in PackageOs.values)
          if (requiredPackageOses.contains(os) ||
              coverage.has(os) ||
              os == thisPackageOs)
            StatusPill(
              label: requiredPackageOses.contains(os)
                  ? packageOsName(os)
                  : l10n.bdOsOptional(packageOsName(os)),
              tone: coverage.has(os)
                  ? Tone.success
                  : (requiredPackageOses.contains(os)
                        ? Tone.warning
                        : Tone.neutral),
              icon: coverage.has(os)
                  ? Icons.check_rounded
                  : Icons.remove_rounded,
              tooltip: coverage.has(os)
                  ? l10n.bdOsUploaded
                  : l10n.bdOsNotUploaded,
            ),
      ],
    );
  }
}

/// 올라간 릴리스에서 이어 할 일: GitHub의 릴리스 페이지 열기와, 이 OS의 설치 파일 실행.
class ReleaseLinks extends StatefulWidget {
  const ReleaseLinks({
    super.key,
    required this.repo,
    required this.release,
    this.open = launchUrl,
  });

  final RepoController repo;
  final GitHubRelease release;

  /// 주소·파일을 여는 방법 (테스트에서 바꾼다).
  final Future<bool> Function(Uri) open;

  @override
  State<ReleaseLinks> createState() => _ReleaseLinksState();
}

class _ReleaseLinksState extends State<ReleaseLinks> {
  bool _preparing = false;

  Future<void> _runInstaller(ReleaseAsset asset) async {
    setState(() => _preparing = true);
    final got = await fetchInstaller(widget.repo, widget.release.tag, asset);
    if (mounted) setState(() => _preparing = false);
    if (!mounted) return;
    final path = got.path;
    if (path == null) {
      showCommandError(context, got.result);
    } else if (!await widget.open(Uri.file(path)) && mounted) {
      showCommandError(context, CommandResult(1, '', path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final os = thisPackageOs;
    final asset = os == null ? null : installerFor(os, widget.release.assets);
    final busy = RepoScope.of(context).busy;
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        TextButton.icon(
          onPressed: () => widget.open(Uri.parse(widget.release.url)),
          icon: const Icon(Icons.open_in_new_rounded, size: 14),
          label: Text(l10n.bdReleaseOpenPage),
        ),
        if (asset != null)
          TextButton.icon(
            onPressed: busy || _preparing ? null : () => _runInstaller(asset),
            icon: _preparing
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.install_desktop_rounded, size: 14),
            label: Text(l10n.bdReleaseRunInstaller),
          ),
      ],
    );
  }
}

/// 이 컴퓨터의 패키지를 [tag] 릴리스에 올린다. 버전 올림·커밋·태그는 하지 않는다.
/// 체크아웃이 태그와 다르면 임시 worktree에서 만든다. 올렸으면 true.
/// [onStart]는 확인을 받고 실제로 빌드를 시작할 때 부른다.
Future<bool> uploadThisOsPackage(
  BuildContext context,
  RepoController repo,
  String tag, {
  VoidCallback? onStart,
}) async {
  final l10n = AppLocalizations.of(context);
  if (canCheckTools(repo.root)) {
    final check = await repo.read(GhCommands.packageCheck);
    if (!context.mounted) return false;
    final tools = parsePrerequisites(check.stdout);
    // 빠진 것이 있으면 빌드를 시작하지 않고 무엇이 필요한지 보여 준다.
    if (tools.any((t) => t.missing)) {
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.bdToolsTitle),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(child: ToolCheckList(tools: tools)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.commonClose),
            ),
          ],
        ),
      );
      return false;
    }
  }
  // 다시 태그된 릴리스라면 이 컴퓨터에는 옛 태그가 남아 있을 수 있다 — 항상 원격과 맞춘 뒤 비교한다.
  final sync = await syncTagFromRemote(repo, tag, remote: releaseRemote(repo));
  if (!context.mounted) return false;
  if (!sync.ok) {
    showCommandError(context, CommandResult(1, '', l10n.bdPackageTagFetchFailed(tag, sync.error)));
    return false;
  }
  final inPlace = await checkoutMatchesTag(repo, tag);
  if (!context.mounted) return false;
  if (inPlace == null) {
    showCommandError(
      context,
      CommandResult(1, '', l10n.bdPackageTagMissing(tag)),
    );
    return false;
  }
  final base = inPlace
      ? l10n.bdPackageConfirmInPlace(tag)
      : l10n.bdPackageConfirmWorktree(tag);
  final ok = await confirmDanger(
    context,
    title: l10n.bdPackageConfirmTitle(tag),
    message: sync.updated ? '${l10n.bdPackageTagUpdated(tag, sync.from!, sync.to!)}\n\n$base' : base,
    confirm: l10n.bdPackageBuild,
    commands: packageCommandsFor(tag, inPlace: inPlace),
  );
  if (!ok || !context.mounted) return false;
  onStart?.call();
  return RepoActions.report(
    context,
    uploadPackageForTag(repo, tag, inPlace: inPlace),
    done: l10n.bdDonePackageUploaded,
  );
}

/// 필수 OS가 빠졌으면 한 번 묻는다. 게시해도 되면 true.
Future<bool> confirmPublishCoverage(
  BuildContext context,
  PackageCoverage coverage,
) async {
  if (coverage.complete) return true;
  final l10n = AppLocalizations.of(context);
  return confirmDanger(
    context,
    title: l10n.bdPublishIncompleteTitle,
    message: l10n.bdPublishIncompleteMessage(
      coverage.missing.map(packageOsName).join(', '),
    ),
    confirm: l10n.bdReleasePublishDraft,
  );
}

/// 초안을 게시한다. 필수 OS가 빠졌으면 먼저 묻는다. 게시했으면 true.
Future<bool> publishDraftRelease(
  BuildContext context,
  RepoController repo,
  String tag,
) async {
  final l10n = AppLocalizations.of(context);
  final view = await repo.read(GhCommands.releaseView(tag));
  final release = view.ok ? GitHubRelease.parse(view.stdout) : null;
  if (!context.mounted) return false;
  final go =
      release == null ||
      await confirmPublishCoverage(context, PackageCoverage.of(release));
  if (!go) return false;
  if (!context.mounted) return false;
  return RepoActions.report(
    context,
    repo.execute(GhCommands.releasePublishDraft(tag)),
    done: l10n.bdDoneReleasePublished(tag),
  );
}

/// 두 번째 OS부터 쓰는 입구: 이미 있는 릴리스에 이 컴퓨터의 패키지를 더한다.
///
/// [tag]가 없으면 [latestTag]에 릴리스가 없을 때는 그 태그를, 아니면 가장 최근 초안(없으면 가장
/// 최근 릴리스)을 본다. 초안이 아니고 이 OS도 이미 올라갔으면 아무것도 그리지 않는다.
///
/// 태그만 있고 릴리스가 없으면(마법사를 중간에 닫았거나 태그만 달았을 때) 방식에 맞춰 이 컴퓨터의
/// 패키지 올리기(`package.sh`가 초안을 만든다) 또는 CI 릴리스 실행을 보인다.
class AddOsPackageCard extends StatefulWidget {
  const AddOsPackageCard({
    super.key,
    required this.repo,
    this.tag,
    this.latestTag,
    this.onChanged,
    this.margin = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.sm,
    ),
  });

  final RepoController repo;
  final String? tag;

  /// 가장 최근 버전 태그. 릴리스가 없는 태그를 알아보는 데 쓴다.
  final String? latestTag;
  final VoidCallback? onChanged;
  final EdgeInsetsGeometry margin;

  @override
  State<AddOsPackageCard> createState() => _AddOsPackageCardState();
}

class _AddOsPackageCardState extends State<AddOsPackageCard> {
  GitHubRelease? _release;
  bool _uploading = false;

  /// 릴리스가 없는 태그. 있으면 [_release]는 null이다.
  String? _bareTag;

  /// 릴리스가 없는 태그를 CI로 낼 때의 워크플로. null이면 이 컴퓨터에서 만든다.
  ReleaseWorkflow? _ci;

  /// 그 태그의 CI가 아직 도는 중인가.
  bool _ciRunning = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AddOsPackageCard old) {
    super.didUpdateWidget(old);
    if (old.tag != widget.tag || old.latestTag != widget.latestTag) _load();
  }

  Future<void> _load() async {
    final repo = widget.repo;
    final list = await repo.read(GhCommands.releaseList());
    // 목록을 못 읽으면 "릴리스 없음"인지 알 수 없으므로 아무것도 바꾸지 않는다.
    if (!list.ok) return;
    final releases = ReleaseSummary.parseList(list.stdout);
    bool released(String t) => releases.any((r) => r.tag == t);
    final wanted = widget.tag ?? widget.latestTag;
    final bare = wanted != null && !released(wanted) ? wanted : null;

    GitHubRelease? release;
    ReleaseWorkflow? ci;
    var running = false;
    if (bare != null) {
      ci = await _ciFor(repo);
      if (ci != null) {
        final runs = await repo.read(GhCommands.runList(branch: bare, workflow: ci.file, limit: 1));
        final run = runs.ok ? WorkflowRun.parseList(runs.stdout).firstOrNull : null;
        running = run != null && !run.done;
      } else if (!hasPackageScript(repo.root)) {
        return;
      }
    } else if (hasPackageScript(repo.root)) {
      final tag = widget.tag ??
          (releases.where((r) => r.draft).firstOrNull ?? releases.firstOrNull)?.tag;
      if (tag != null) {
        final view = await repo.read(GhCommands.releaseView(tag));
        release = view.ok ? GitHubRelease.parse(view.stdout) : null;
      }
    }
    if (mounted) {
      setState(() {
        _release = release;
        _bareTag = bare;
        _ci = ci;
        _ciRunning = running;
      });
    }
  }

  /// 이 저장소가 CI 방식이고 앱이 직접 실행할 수 있으면 그 워크플로. 태그 push로 도는 워크플로는
  /// 태그가 이미 있으므로 다시 시작할 것이 없다.
  Future<ReleaseWorkflow?> _ciFor(RepoController repo) async {
    final workflow = detectReleaseWorkflows(repo.root).firstOrNull;
    if (workflow == null || workflow.onTags) return null;
    final prefs = await SharedPreferences.getInstance();
    final method = releaseMethodFor(
      ciAvailable: true,
      packageScriptFound: hasPackageScript(repo.root),
      chosen: ReleaseMethod.values.asNameMap()[prefs.getString(releaseMethodKey(repo.root))],
      isPublic: await repo.loadVisibility(),
    );
    return method == ReleaseMethod.ci ? workflow : null;
  }

  Future<void> _startCi(BuildContext context, String tag, ReleaseWorkflow workflow) async {
    final l10n = AppLocalizations.of(context);
    final command = GhCommands.workflowRun(workflow.file, tag, publish: true);
    final ok = await confirmDanger(
      context,
      title: l10n.bdCiReleaseConfirmTitle(tag),
      message: l10n.bdCiReleaseConfirmMessage(workflow.file),
      confirm: l10n.bdCiStart,
      commands: [command],
    );
    if (!ok || !context.mounted) return;
    final started = await RepoActions.report(
      context,
      widget.repo.execute(command),
      done: l10n.bdDoneCiRelease(tag),
    );
    if (started && mounted) setState(() => _ciRunning = true);
  }

  /// 릴리스가 없는 태그의 카드.
  Widget _bare(BuildContext context, String tag, PackageOs? os) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final busy = RepoScope.of(context).busy;
    final ci = _ci;
    return _frame(context, [
      Text(l10n.bdNoReleaseTitle(tag), style: theme.textTheme.titleSmall),
      const SizedBox(height: 4),
      Text(
        ci == null ? l10n.bdNoReleaseLocal : (_ciRunning ? l10n.bdNoReleaseCiRunning : l10n.bdNoReleaseCi),
        style: theme.textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.sm),
      if (_uploading)
        _progress(context)
      else
        Align(
          alignment: Alignment.centerRight,
          child: ci != null
              ? FilledButton.icon(
                  onPressed: busy || _ciRunning ? null : () => _startCi(context, tag, ci),
                  icon: const Icon(Icons.rocket_launch_rounded, size: 16),
                  label: Text(l10n.bdCiStart),
                )
              : os == null
              ? const SizedBox.shrink()
              : FilledButton.icon(
                  onPressed: busy ? null : () => _upload(context, tag),
                  icon: const Icon(Icons.upload_rounded, size: 16),
                  label: Text(l10n.bdAddPackageThisOs(packageOsName(os))),
                ),
        ),
    ]);
  }

  Widget _frame(BuildContext context, List<Widget> children) {
    final theme = Theme.of(context);
    return Container(
      margin: widget.margin,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    );
  }

  Widget _progress(BuildContext context) => Row(
    children: [
      const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Text(
          AppLocalizations.of(context).bdPackageRunning,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );

  Future<void> _after(bool ok) async {
    if (!ok) return;
    await _load();
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final release = _release;
    final os = thisPackageOs;
    final bare = _bareTag;
    if (bare != null) return _bare(context, bare, os);
    if (release == null || os == null) return const SizedBox.shrink();
    final coverage = PackageCoverage.of(release);
    if (!release.draft && coverage.has(os)) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // RepoScope로 다시 그린다 — 불러오기가 늦게 끝나도 닫힌 저장소에 리스너를 붙이지 않는다.
    final busy = RepoScope.of(context).busy;
    return _frame(context, [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.bdAddPackageTitle(release.tag),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (release.draft) StatusPill(label: l10n.bdReleaseDraft),
            ],
          ),
          const SizedBox(height: 4),
          Text(l10n.bdAddPackageWhy, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          OsCoverageRow(coverage: coverage),
          ReleaseLinks(repo: widget.repo, release: release),
          const SizedBox(height: AppSpacing.sm),
          if (_uploading)
            _progress(context)
          else
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (coverage.has(os))
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _upload(context, release.tag),
                    child: Text(l10n.bdAddPackageAgain(packageOsName(os))),
                  )
                else
                  FilledButton.icon(
                    onPressed: busy
                        ? null
                        : () => _upload(context, release.tag),
                    icon: const Icon(Icons.upload_rounded, size: 16),
                    label: Text(l10n.bdAddPackageThisOs(packageOsName(os))),
                  ),
                if (release.draft)
                  coverage.complete
                      ? FilledButton(
                          onPressed: busy
                              ? null
                              : () => _publish(context, release.tag),
                          child: Text(l10n.bdReleasePublishDraft),
                        )
                      : OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => _publish(context, release.tag),
                          child: Text(l10n.bdReleasePublishDraft),
                        ),
              ],
            ),
    ]);
  }

  Future<void> _publish(BuildContext context, String tag) async =>
      _after(await publishDraftRelease(context, widget.repo, tag));

  Future<void> _upload(BuildContext context, String tag) async {
    final ok = await uploadThisOsPackage(
      context,
      widget.repo,
      tag,
      onStart: () => setState(() => _uploading = true),
    );
    if (mounted) setState(() => _uploading = false);
    await _after(ok);
  }
}
