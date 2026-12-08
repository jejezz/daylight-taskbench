import 'package:flutter/material.dart';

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
  final inPlace = await checkoutMatchesTag(
    repo,
    tag,
    remote: releaseRemote(repo),
  );
  if (!context.mounted) return false;
  if (inPlace == null) {
    showCommandError(
      context,
      CommandResult(1, '', l10n.bdPackageTagMissing(tag)),
    );
    return false;
  }
  final ok = await confirmDanger(
    context,
    title: l10n.bdPackageConfirmTitle(tag),
    message: inPlace
        ? l10n.bdPackageConfirmInPlace(tag)
        : l10n.bdPackageConfirmWorktree(tag),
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
/// [tag]가 없으면 가장 최근 초안(없으면 가장 최근 릴리스)을 본다. 초안이 아니고 이 OS도 이미
/// 올라갔으면 아무것도 그리지 않는다.
class AddOsPackageCard extends StatefulWidget {
  const AddOsPackageCard({
    super.key,
    required this.repo,
    this.tag,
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
  final VoidCallback? onChanged;
  final EdgeInsetsGeometry margin;

  @override
  State<AddOsPackageCard> createState() => _AddOsPackageCardState();
}

class _AddOsPackageCardState extends State<AddOsPackageCard> {
  GitHubRelease? _release;
  bool _uploading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(AddOsPackageCard old) {
    super.didUpdateWidget(old);
    if (old.tag != widget.tag) _load();
  }

  Future<void> _load() async {
    final repo = widget.repo;
    var tag = widget.tag;
    if (tag == null) {
      final list = await repo.read(GhCommands.releaseList(limit: 10));
      final releases = list.ok
          ? ReleaseSummary.parseList(list.stdout)
          : const <ReleaseSummary>[];
      tag = (releases.where((r) => r.draft).firstOrNull ?? releases.firstOrNull)
          ?.tag;
    }
    GitHubRelease? release;
    if (tag != null) {
      final view = await repo.read(GhCommands.releaseView(tag));
      release = view.ok ? GitHubRelease.parse(view.stdout) : null;
    }
    if (mounted) setState(() => _release = release);
  }

  Future<void> _after(bool ok) async {
    if (!ok) return;
    await _load();
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final release = _release;
    final os = thisPackageOs;
    if (release == null || os == null) return const SizedBox.shrink();
    final coverage = PackageCoverage.of(release);
    if (!release.draft && coverage.has(os)) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // RepoScope로 다시 그린다 — 불러오기가 늦게 끝나도 닫힌 저장소에 리스너를 붙이지 않는다.
    final busy = RepoScope.of(context).busy;
    return Container(
      margin: widget.margin,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: AppSpacing.sm),
          if (_uploading)
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.bdPackageRunning,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            )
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
        ],
      ),
    );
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
