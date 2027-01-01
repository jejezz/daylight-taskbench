import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/explorer/native_files.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';

import '../git/commands.dart';
import '../github/models.dart';
import '../release/os_package.dart';
import '../release/windows_build.dart';
import '../repo/repo_controller.dart';
import 'repo_actions.dart';
import 'repo_scope.dart';
import 'tabs/os_package_ui.dart' show releaseRemote;
import 'tabs/release_tab.dart' show RunView;
import 'widgets.dart';

/// 비공개 저장소의 "Windows 빌드 (GitHub)": 브랜치나 태그를 골라 빌드하고, 끝나면 설치 파일을 받거나
/// 그 태그의 릴리스에 올린다. 쓸 수 없는 저장소(공개, 워크플로 없음)에서는 아무것도 그리지 않는다.
class WindowsBuildCard extends StatefulWidget {
  const WindowsBuildCard({
    super.key,
    required this.repo,
    this.initialRef,
    this.onUploaded,
    this.margin = const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
    this.pickFolder = getDirectoryPath,
    this.reveal = NativeFiles.reveal,
  });

  final RepoController repo;

  /// 처음 고를 브랜치·태그. 없거나 GitHub에 없으면 지금 브랜치, 그것도 없으면 기본 브랜치.
  final String? initialRef;
  final VoidCallback? onUploaded;
  final EdgeInsetsGeometry margin;

  /// 폴더를 고르고 파일을 보여 주는 방법 (테스트에서 바꾼다).
  final Future<String?> Function({String? confirmButtonText}) pickFolder;
  final Future<void> Function(String path) reveal;

  @override
  State<WindowsBuildCard> createState() => _WindowsBuildCardState();
}

class _WindowsBuildCardState extends State<WindowsBuildCard> {
  String? _picked;
  WorkflowRun? _run;

  /// 고른 곳이 태그이고 릴리스가 있을 때만.
  GitHubRelease? _release;
  String? _loadedFor;
  int _request = 0;
  Timer? _poll;
  bool _working = false;

  /// 방금 시작한 실행은 목록에 늦게 나타난다. 이 번호보다 새 것이 보일 때까지 기다린다.
  int? _startedAfter;
  int _waits = 0;

  @override
  void didUpdateWidget(WindowsBuildCard old) {
    super.didUpdateWidget(old);
    if (old.initialRef != widget.initialRef) _picked = null;
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  bool _isTag(String ref) => widget.repo.tags.any((t) => t.name == ref);

  String? _refOf(List<String> refs) =>
      [_picked, widget.initialRef, widget.repo.status.head, widget.repo.defaultBranch].where(refs.contains).firstOrNull ??
      refs.firstOrNull;

  Future<void> _load(String ref) async {
    _poll?.cancel();
    final request = ++_request;
    if (_loadedFor != ref) {
      _run = null;
      _release = null;
      _startedAfter = null;
    }
    _loadedFor = ref;
    final repo = widget.repo;
    final list = await repo.read(GhCommands.runList(branch: ref, workflow: windowsBuildWorkflow, limit: 1));
    final latest = list.ok ? WorkflowRun.parseList(list.stdout).firstOrNull : null;
    WorkflowRun? run = latest;
    if (latest != null) {
      final view = await repo.read(GhCommands.runView(latest.id));
      if (view.ok) run = WorkflowRun.parse(view.stdout) ?? latest;
    }
    GitHubRelease? release;
    if (_isTag(ref) && run?.state == RunState.success) {
      final view = await repo.read(GhCommands.releaseView(ref));
      release = view.ok ? GitHubRelease.parse(view.stdout) : null;
    }
    // 그 사이 다른 곳을 골랐거나 다시 불러왔다.
    if (!mounted || request != _request) return;
    setState(() {
      // 읽지 못했으면 보던 것을 둔다.
      if (list.ok) _run = run;
      _release = release;
      final after = _startedAfter;
      if (after != null && ((run?.id ?? 0) > after || ++_waits > 12)) _startedAfter = null;
    });
    if (_startedAfter != null) {
      _poll = Timer(const Duration(seconds: 5), () => _load(ref));
    } else if (_run != null && !_run!.done) {
      _poll = Timer(const Duration(seconds: 15), () => _load(ref));
    }
  }

  Future<void> _start(String ref) async {
    final l10n = AppLocalizations.of(context);
    final command = GhCommands.workflowRun(windowsBuildWorkflow, ref);
    final ok = await confirmDanger(
      context,
      title: l10n.bdWinBuildConfirmTitle(ref),
      message: l10n.bdWinBuildConfirmMessage,
      confirm: l10n.bdWinBuildStart,
      commands: [command],
    );
    if (!ok || !mounted) return;
    final before = _run?.id ?? 0;
    final started = await RepoActions.report(context, widget.repo.execute(command), done: l10n.bdWinBuildStarted(ref));
    if (!started || !mounted) return;
    setState(() {
      _startedAfter = before;
      _waits = 0;
    });
    await _load(ref);
  }

  Future<void> _download(WorkflowRun run) async {
    final l10n = AppLocalizations.of(context);
    final parent = await widget.pickFolder(confirmButtonText: l10n.bdAssetDownload);
    if (parent == null || !mounted) return;
    setState(() => _working = true);
    // 같은 이름의 파일이 있어도 덮어쓰지 않게 실행마다 새 폴더에 받는다.
    final dir = '$parent${Platform.pathSeparator}windows-build-${run.id}';
    final ok = await RepoActions.report(
      context,
      widget.repo.execute(GhCommands.runDownload(run.id, windowsBuildArtifact, dir)),
      done: l10n.bdWinBuildDownloaded,
    );
    if (mounted) setState(() => _working = false);
    if (ok) await widget.reveal(dir);
  }

  Future<void> _upload(WorkflowRun run, String tag) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmDanger(
      context,
      title: l10n.bdWinBuildUploadTitle(tag),
      message: l10n.bdWinBuildUploadMessage,
      confirm: l10n.bdWinBuildUpload,
    );
    if (!ok || !mounted) return;
    setState(() => _working = true);
    final done = await uploadWindowsBuild(widget.repo, run, tag, remote: releaseRemote(widget.repo));
    if (!mounted) return;
    setState(() => _working = false);
    final problem = done.problem;
    if (problem == null) {
      showDone(context, l10n.bdDonePackageUploaded);
      widget.onUploaded?.call();
      await _load(tag);
      return;
    }
    showCommandError(context, switch (problem) {
      UploadProblem.command => done.result,
      UploadProblem.noRelease => CommandResult(1, '', l10n.bdWinBuildNoRelease(tag)),
      UploadProblem.otherCommit => CommandResult(1, '', l10n.bdWinBuildOtherCommit(tag)),
      UploadProblem.noInstaller => CommandResult(1, '', l10n.bdWinBuildNoInstaller),
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = RepoScope.of(context);
    if (!RepoScope.environmentOf(context).ghReady || !canBuildWindowsOnGitHub(repo)) return const SizedBox.shrink();
    final refs = windowsBuildRefs(repo);
    final ref = _refOf(refs);
    if (ref == null) return const SizedBox.shrink();
    if (ref != _loadedFor) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ref != _loadedFor) _load(ref);
      });
    }

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final run = ref == _loadedFor ? _run : null;
    final waiting = _startedAfter != null;
    final running = waiting || (run != null && !run.done);
    final busy = repo.busy || _working;
    final tag = _isTag(ref);
    final ready = !waiting && run?.state == RunState.success;
    final release = _release;
    final ahead = repo.localBranches.where((b) => b.name == ref).firstOrNull?.ahead ?? 0;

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
              Expanded(child: Text(l10n.bdWinBuildTitle, style: theme.textTheme.titleSmall)),
              IconButton(
                tooltip: l10n.bdAppBarRefresh,
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => _load(ref),
              ),
            ],
          ),
          Text(l10n.bdWinBuildWhy, style: small),
          DropdownButton<String>(
            key: const ValueKey('winBuild.ref'),
            isExpanded: true,
            value: ref,
            items: [
              for (final r in refs)
                DropdownMenuItem(
                  value: r,
                  child: Text(_isTag(r) ? l10n.bdWinBuildTag(r) : r, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: busy || waiting ? null : (v) => setState(() => _picked = v),
          ),
          if (ahead > 0) Text(l10n.bdWinBuildAhead(ahead), style: small),
          if (waiting)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(l10n.bdWinBuildWaiting, style: small),
            )
          else if (run != null) ...[
            const SizedBox(height: AppSpacing.sm),
            RunView(run: run),
            Text(
              [if (run.headSha.length >= 7) run.headSha.substring(0, 7), relativeTime(l10n, run.created)].join(' · '),
              style: small,
            ),
          ],
          if (ready && tag && release == null) Text(l10n.bdWinBuildNoRelease(ref), style: small),
          const SizedBox(height: AppSpacing.sm),
          if (running || _working) const LinearProgressIndicator(minHeight: 2),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (ready && run != null)
                OutlinedButton.icon(
                  onPressed: busy ? null : () => _download(run),
                  icon: const Icon(Icons.download_rounded, size: 16),
                  label: Text(l10n.bdWinBuildDownload),
                ),
              if (ready && run != null && release != null && !PackageCoverage.of(release).has(PackageOs.windows))
                FilledButton.icon(
                  onPressed: busy ? null : () => _upload(run, ref),
                  icon: const Icon(Icons.upload_rounded, size: 16),
                  label: Text(l10n.bdWinBuildUpload),
                ),
              if (!running && run == null)
                FilledButton.tonalIcon(
                  onPressed: busy ? null : () => _start(ref),
                  icon: const Icon(Icons.cloud_outlined, size: 16),
                  label: Text(l10n.bdWinBuildStart),
                )
              else if (!running)
                TextButton(onPressed: busy ? null : () => _start(ref), child: Text(l10n.bdWinBuildAgain))
              else if (run != null && !run.done)
                TextButton(
                  onPressed: busy
                      ? null
                      : () async {
                          await RepoActions.report(
                            context,
                            repo.execute(GhCommands.runCancel(run.id)),
                            done: l10n.bdDoneRunCancelled,
                          );
                          if (mounted) await _load(ref);
                        },
                  child: Text(l10n.bdCiCancel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
