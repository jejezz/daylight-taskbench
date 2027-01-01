import 'package:daylight_taskbench/core/ui/label_with_shortcut.dart';
import 'package:flutter/material.dart';

import 'package:daylight_taskbench/core/command_log.dart';
import '../../git/commands.dart';
import '../../git/error_hints.dart';
import '../../git/refs.dart';
import '../../git/worktrees.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import '../../repo/repo_controller.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import '../action_sheet.dart';
import '../help/concepts.dart';
import '../merge_sheet.dart';
import 'pr_tab.dart';
import '../repo_actions.dart';
import '../repo_scope.dart';
import '../widgets.dart';
import '../shortcut_label.dart';
import '../worktree_actions.dart';

/// 브랜치 탭 (UI_UX.md §4.2): 로컬 / 원격, 검색, 전환, 새 브랜치.
class BranchesTab extends StatefulWidget {
  const BranchesTab({super.key});

  @override
  State<BranchesTab> createState() => _BranchesTabState();
}

class _BranchesTabState extends State<BranchesTab> {
  final _filter = TextEditingController();
  bool _localOpen = true;
  bool _remoteOpen = true;
  bool _worktreesOpen = true;
  bool _loadedWorktreeChanges = false;

  @override
  void initState() {
    super.initState();
    _filter.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 커밋하지 않은 변경 수는 폴더마다 git status가 필요해 탭을 열 때 한 번 읽는다.
    if (!_loadedWorktreeChanges) {
      _loadedWorktreeChanges = true;
      final repo = RepoScope.of(context);
      if (repo.worktrees.length > 1) repo.loadWorktreeChanges();
    }
  }

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = RepoScope.of(context);
    final l10n = AppLocalizations.of(context);
    final q = _filter.text.trim().toLowerCase();
    bool match(Branch b) => q.isEmpty || b.name.toLowerCase().contains(q);

    // 현재 브랜치를 맨 위에 둔다.
    final local = repo.localBranches.where(match).toList()
      ..sort(
        (a, b) => a.current ? -1 : (b.current ? 1 : a.name.compareTo(b.name)),
      );
    final remote = repo.remoteBranches.where(match).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        SectionHeader(
          title: l10n.bdBranchesTitle,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            // 병합·삭제된 브랜치 정리 (PLAN.md 3.4 P1)
            IconButton(
              tooltip: l10n.bdBranchesCleanup,
              iconSize: 18,
              icon: const Icon(Icons.cleaning_services_outlined),
              onPressed: repo.busy ? null : () => showCleanupSheet(context, repo),
            ),
            Flexible(child: FilledButton.tonalIcon(
            onPressed: repo.busy || repo.status.unborn
                ? null
                : () => showCreateBranchSheet(context, repo),
            icon: const Icon(Icons.add_rounded, size: 16),
            label: LabelWithShortcut(l10n.bdBranchesNew, shortcutLabel('B')),
          )),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: TextField(
            controller: _filter,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              hintText: l10n.bdBranchesSearchHint,
            ),
          ),
        ),
        if (repo.status.unborn)
          EmptyState(
            icon: Icons.call_split_rounded,
            title: l10n.bdBranchesUnbornTitle,
            message: l10n.bdBranchesUnbornMessage,
          ),
        GroupHeader(
          title: l10n.bdBranchesLocal,
          count: local.length,
          expanded: _localOpen,
          onToggle: () => setState(() => _localOpen = !_localOpen),
        ),
        if (_localOpen)
          for (final b in local) _BranchRow(branch: b, repo: repo),
        GroupHeader(
          title: l10n.bdBranchesRemote,
          count: remote.length,
          expanded: _remoteOpen,
          onToggle: () => setState(() => _remoteOpen = !_remoteOpen),
        ),
        if (_remoteOpen)
          for (final b in remote) _BranchRow(branch: b, repo: repo),
        // worktree (PLAN.md 3.4a): 다른 worktree가 있을 때만.
        if (repo.worktrees.length > 1) ...[
          GroupHeader(
            title: l10n.bdWorktreesTitle,
            count: repo.worktrees.length,
            expanded: _worktreesOpen,
            onToggle: () => setState(() => _worktreesOpen = !_worktreesOpen),
            action: repo.worktrees.any((w) => w.prunable)
                ? TextButton(
                    onPressed: repo.busy ? null : () => WorktreeActions.prune(context, repo),
                    child: Text(l10n.bdWorktreePrune),
                  )
                : null,
          ),
          if (_worktreesOpen)
            for (final w in repo.worktrees) _WorktreeRow(worktree: w, repo: repo),
        ],
      ],
    );
  }
}

enum _BranchMenu {
  switchTo,
  mergeIntoCurrent,
  publish,
  createPr,
  setUpstream,
  rename,
  delete,
  deleteRemote,
  openWorktree,
}

class _BranchRow extends StatefulWidget {
  const _BranchRow({required this.branch, required this.repo});

  final Branch branch;
  final RepoController repo;

  @override
  State<_BranchRow> createState() => _BranchRowState();
}

class _BranchRowState extends State<_BranchRow> {
  /// 마우스를 올리면 시간 대신 [전환] 버튼을 보여 준다. 더블클릭과 메뉴만으로는
  /// 전환 방법이 보이지 않았다 (v0.2.0 릴리스에서 발견).
  bool _hover = false;

  Branch get branch => widget.branch;
  RepoController get repo => widget.repo;

  /// 이 브랜치를 체크아웃하고 있는 다른 worktree (로컬 브랜치만).
  Worktree? get holder => branch.remote ? null : repo.worktreeHolding(branch.name);

  Future<void> _switch(BuildContext context) async {
    if (branch.current || repo.busy) return;
    final l10n = AppLocalizations.of(context);
    final held = holder;
    if (held != null) {
      await WorktreeActions.switchToHeld(context, repo, branch.name, held);
      return;
    }
    await RepoActions.withStashRetry(
      context,
      repo,
      () => repo.switchTo(branch),
      done: l10n.bdDoneSwitch(branch.shortName),
    );
  }

  Future<void> _menu(BuildContext context, Offset? position) async {
    final l10n = AppLocalizations.of(context);
    final items = <PopupMenuEntry<_BranchMenu>>[
      if (!branch.current)
        PopupMenuItem(
          value: _BranchMenu.switchTo,
          child: Text(l10n.bdBranchesSwitch),
        ),
      if (!branch.current && !repo.status.detached)
        PopupMenuItem(
          value: _BranchMenu.mergeIntoCurrent,
          child: Text(l10n.bdBranchesMergeInto(repo.status.head ?? '')),
        ),
      if (!branch.remote &&
          (branch.upstream == null || branch.upstreamGone) &&
          repo.remotes.isNotEmpty)
        PopupMenuItem(
          value: _BranchMenu.publish,
          child: Text(l10n.bdHeaderPublish),
        ),
      // PR 만들기 (UI_UX.md §4.2): GitHub 원격과 gh가 있고 기본 브랜치가 아닐 때.
      if (!branch.remote &&
          branch.name != repo.defaultBranch &&
          repo.githubRemote != null &&
          RepoScope.environmentOf(context).ghReady)
        PopupMenuItem(value: _BranchMenu.createPr, child: Text(l10n.bdPrCreate)),
      if (!branch.remote && repo.remoteBranches.isNotEmpty)
        PopupMenuItem(value: _BranchMenu.setUpstream, child: Text(l10n.bdBranchesSetUpstream)),
      if (!branch.remote)
        PopupMenuItem(
          value: _BranchMenu.rename,
          child: Text(l10n.bdBranchesRename),
        ),
      if (!branch.remote && !branch.current)
        PopupMenuItem(
          value: _BranchMenu.delete,
          child: Text(l10n.bdBranchesDelete),
        ),
      if (holder != null && WorktreeActions.canOpen(context))
        PopupMenuItem(value: _BranchMenu.openWorktree, child: Text(l10n.bdOpenWorktreeFolder)),
      if (branch.remote)
        PopupMenuItem(
          value: _BranchMenu.deleteRemote,
          child: Text(
            l10n.bdBranchesDeleteRemote,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
    ];
    if (items.isEmpty) return;
    final box = context.findRenderObject() as RenderBox;
    final origin =
        position ??
        box.localToGlobal(Offset(box.size.width - 40, box.size.height));
    final choice = await showMenu<_BranchMenu>(
      context: context,
      position: RelativeRect.fromLTRB(
        origin.dx,
        origin.dy,
        origin.dx,
        origin.dy,
      ),
      items: items,
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _BranchMenu.switchTo:
        await _switch(context);
      case _BranchMenu.mergeIntoCurrent:
        await showMergeSheet(context, repo, branch);
      case _BranchMenu.publish:
        final remote = repo.defaultRemote!;
        await RepoActions.report(
          context,
          repo.execute(GitCommands.publish(remote, branch.name)),
          done: l10n.bdDonePublish(branch.name),
        );
      case _BranchMenu.createPr:
        await showCreatePrSheet(context, repo, head: branch.name);
      case _BranchMenu.setUpstream:
        await showSetUpstreamSheet(context, repo, branch);
      case _BranchMenu.rename:
        await showRenameBranchSheet(context, repo, branch);
      case _BranchMenu.delete:
        await _deleteLocal(context);
      case _BranchMenu.deleteRemote:
        await _deleteRemote(context);
      case _BranchMenu.openWorktree:
        if (holder != null) WorktreeActions.open(context, holder!);
    }
  }

  Future<void> _deleteLocal(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    // 다른 worktree가 쥔 브랜치는 그 worktree부터 지운다 (PLAN.md 3.4a).
    final held = holder;
    if (held != null && !await WorktreeActions.removeHolder(context, repo, branch.name, held)) return;
    if (!context.mounted) return;
    final result = await repo.execute(GitCommands.deleteBranch(branch.name));
    if (!context.mounted) return;
    if (result.ok) {
      showDone(context, l10n.bdDoneDeleteBranch(branch.name));
      return;
    }
    // 병합되지 않은 커밋이 있으면 무엇을 잃는지 알리고 강제 삭제를 묻는다.
    if (classifyError(result.combined) == GitErrorKind.branchNotMerged) {
      final force = GitCommands.deleteBranch(branch.name, force: true);
      final ok = await confirmDanger(
        context,
        title: l10n.bdBranchesForceDeleteTitle,
        message: l10n.bdBranchesForceDeleteMessage(branch.name),
        confirm: l10n.bdBranchesDelete,
        commands: [force],
      );
      if (ok && context.mounted) {
        await RepoActions.report(
          context,
          repo.execute(force),
          done: l10n.bdDoneDeleteBranch(branch.name),
        );
      }
      return;
    }
    showCommandError(context, result);
  }

  Future<void> _deleteRemote(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final remote = branch.remoteName!;
    final command = GitCommands.deleteRemoteBranch(remote, branch.shortName);
    final target =
        repo.remotes
            .where((r) => r.name == remote)
            .firstOrNull
            ?.location
            ?.webUrl ??
        remote;
    final ok = await confirmDanger(
      context,
      title: l10n.bdBranchesDeleteRemoteTitle,
      message: l10n.bdBranchesDeleteRemoteMessage(branch.shortName, target),
      confirm: l10n.bdBranchesDelete,
      commands: [command],
    );
    if (ok && context.mounted) {
      await RepoActions.report(
        context,
        repo.execute(command),
        done: l10n.bdDoneDeleteBranch(branch.name),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final b = branch;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onSecondaryTapDown: (d) => _menu(context, d.globalPosition),
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          onDoubleTap: () => _switch(context),
          onTap: () {},
          child: SizedBox(
            height: 40,
            child: Padding(
              padding: const EdgeInsets.only(left: AppSpacing.lg, right: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 14,
                    child: b.current
                        ? Icon(
                            Icons.circle,
                            size: 8,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.userContent.copyWith(
                            fontSize: 13,
                            fontWeight: b.current
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: theme.colorScheme.onSurface,
                            decoration: b.upstreamGone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (b.subject.isNotEmpty)
                          Text(
                            b.subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.merge(
                              AppFonts.userContent,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (holder != null) ...[
                    StatusPill(
                      label: l10n.bdWorktreePill,
                      icon: Icons.folder_copy_outlined,
                      tooltip: l10n.bdWorktreeHeldTooltip(holder!.path),
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (b.upstreamGone)
                    StatusPill(
                      label: l10n.bdBranchesUpstreamGone,
                      tone: Tone.warning,
                    ),
                  if (b.ahead > 0) ...[
                    const SizedBox(width: 4),
                    StatusPill(label: '↑${b.ahead}', tone: Tone.primary),
                  ],
                  if (b.behind > 0) ...[
                    const SizedBox(width: 4),
                    StatusPill(label: '↓${b.behind}', tone: Tone.warning),
                  ],
                  const SizedBox(width: 6),
                  if (_hover && !b.current)
                    SizedBox(
                      height: 28,
                      child: Tooltip(
                        message: formatCommandLine(repo.switchCommand(b)),
                        child: TextButton(
                          onPressed: repo.busy ? null : () => _switch(context),
                          child: Text(l10n.bdBranchesSwitch),
                        ),
                      ),
                    )
                  else
                    Text(
                      relativeTime(l10n, b.lastCommit),
                      style: theme.textTheme.labelSmall,
                    ),
                  Builder(
                    builder: (context) => IconButton(
                      tooltip: l10n.bdCommonMore,
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      icon: const Icon(Icons.more_horiz_rounded),
                      onPressed: repo.busy ? null : () => _menu(context, null),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _WorktreeMenu { open, detach, remove }

/// worktree 한 줄 (PLAN.md 3.4a): 폴더 이름 · 브랜치(또는 분리된 HEAD) · 상태 pill.
/// 더블클릭은 그 폴더를 연다.
class _WorktreeRow extends StatelessWidget {
  const _WorktreeRow({required this.worktree, required this.repo});

  final Worktree worktree;
  final RepoController repo;

  /// main worktree 아래에 있으면 그 기준 상대 경로 (`.claude/worktrees/x`).
  String get _shortPath {
    final main = repo.worktrees.firstOrNull?.path;
    final p = worktree.path;
    if (main != null && p != main && p.startsWith(main)) return p.substring(main.length + 1);
    return p;
  }

  Future<void> _menu(BuildContext context, Offset? position) async {
    final l10n = AppLocalizations.of(context);
    final w = worktree;
    final here = repo.isOpenWorktree(w);
    final items = <PopupMenuEntry<_WorktreeMenu>>[
      if (!here && !w.prunable && WorktreeActions.canOpen(context))
        PopupMenuItem(value: _WorktreeMenu.open, child: Text(l10n.bdWorktreeOpen)),
      if (!here && !w.prunable && w.branch != null)
        PopupMenuItem(value: _WorktreeMenu.detach, child: Text(l10n.bdWorktreeDetach)),
      if (!here && !w.main && !w.prunable)
        PopupMenuItem(
          value: _WorktreeMenu.remove,
          child: Text(l10n.bdWorktreeRemove, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
    ];
    if (items.isEmpty) return;
    final box = context.findRenderObject() as RenderBox;
    final origin = position ?? box.localToGlobal(Offset(box.size.width - 40, box.size.height));
    final choice = await showMenu<_WorktreeMenu>(
      context: context,
      position: RelativeRect.fromLTRB(origin.dx, origin.dy, origin.dx, origin.dy),
      items: items,
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case _WorktreeMenu.open:
        WorktreeActions.open(context, w);
      case _WorktreeMenu.detach:
        await WorktreeActions.detach(context, repo, w);
      case _WorktreeMenu.remove:
        await WorktreeActions.remove(context, repo, w);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final w = worktree;
    final here = repo.isOpenWorktree(w);
    final changes = repo.worktreeChanges[w.path] ?? 0;
    return GestureDetector(
      onSecondaryTapDown: (d) => _menu(context, d.globalPosition),
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        onDoubleTap: here || w.prunable ? null : () => WorktreeActions.open(context, w),
        onTap: () {},
        child: SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.lg, right: 4),
            child: Row(children: [
              SizedBox(
                width: 14,
                child: here ? Icon(Icons.circle, size: 8, color: theme.colorScheme.primary) : null,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Tooltip(
                  message: w.path,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.branch ?? l10n.bdWorktreeDetachedHead,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.userContent.copyWith(
                          fontSize: 13,
                          fontWeight: here ? FontWeight.w700 : FontWeight.w500,
                          color: w.branch == null ? theme.colorScheme.onSurfaceVariant : theme.colorScheme.onSurface,
                          decoration: w.prunable ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      Text(
                        _shortPath,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.merge(AppFonts.mono).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (w.main) StatusPill(label: l10n.bdWorktreeMainPill),
              if (here && !w.main) StatusPill(label: l10n.bdWorktreeOpenPill, tone: Tone.primary),
              if (changes > 0) ...[
                const SizedBox(width: 4),
                StatusPill(label: l10n.bdWorktreeChangesPill(changes), tone: Tone.warning),
              ],
              if (w.prunable) ...[
                const SizedBox(width: 4),
                StatusPill(label: l10n.bdWorktreeMissingPill, tone: Tone.warning),
              ],
              if (w.locked) ...[
                const SizedBox(width: 4),
                StatusPill(label: l10n.bdWorktreeLockedPill, icon: Icons.lock_outline_rounded),
              ],
              if (w.byClaude && !here) ...[
                const SizedBox(width: 4),
                Tooltip(
                  message: l10n.bdWorktreeClaudeWarning,
                  child: Icon(Icons.smart_toy_outlined, size: 16, color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              Builder(
                builder: (context) => IconButton(
                  tooltip: l10n.bdCommonMore,
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  icon: const Icon(Icons.more_horiz_rounded),
                  onPressed: repo.busy || here ? null : () => _menu(context, null),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 새 브랜치 (PLAN.md 3.4): 이름 검사, 접두어 제안, 기준, 만든 뒤 전환.
/// [base]: 시작 커밋을 정해서 열 때 (기록 탭의 "여기서 브랜치 만들기").
Future<void> showCreateBranchSheet(BuildContext context, RepoController repo, {String? base}) {
  return showActionSheet<void>(
    context,
    (context) => _CreateBranchSheet(repo: repo, base: base),
  );
}

class _CreateBranchSheet extends StatefulWidget {
  const _CreateBranchSheet({required this.repo, this.base});

  final RepoController repo;
  final String? base;

  @override
  State<_CreateBranchSheet> createState() => _CreateBranchSheetState();
}

class _CreateBranchSheetState extends State<_CreateBranchSheet> {
  final _name = TextEditingController();
  late String? _base = widget.base;
  bool _switchAfter = true;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = widget.repo;
    final name = _name.text.trim();
    final problem = validateBranchName(name);
    final exists = repo.localBranches.any((b) => b.name == name);
    final error = name.isEmpty
        ? null
        : exists
        ? l10n.bdBranchNameExists
        : problem == null
        ? null
        : branchNameProblemText(l10n, problem);
    final command = GitCommands.createBranch(
      name.isEmpty ? '<name>' : name,
      base: _base,
      switchAfter: _switchAfter,
    );
    final valid = name.isNotEmpty && problem == null && !exists;

    Future<void> submit() async {
      if (!valid) return;
      Navigator.pop(context);
      await RepoActions.report(
        context,
        repo.execute(
          GitCommands.createBranch(
            name,
            base: _base,
            switchAfter: _switchAfter,
          ),
        ),
        done: l10n.bdDoneCreateBranch(name),
      );
    }

    return ActionSheetBody(
      title: l10n.bdBranchesNew,
      commands: [command],
      confirmLabel: l10n.bdBranchesCreate,
      onConfirm: valid ? submit : null,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          style: AppFonts.userContent.copyWith(fontSize: 13),
          decoration: InputDecoration(
            labelText: l10n.bdBranchNameLabel,
            errorText: error,
          ),
          onSubmitted: (_) => submit(),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: 6,
          children: [
            for (final p in ['feature/', 'fix/', 'docs/', 'chore/'])
              SmallChip(
                label: p,
                onPressed: () {
                  final rest = _name.text.replaceFirst(
                    RegExp(r'^(feature|fix|docs|chore)/'),
                    '',
                  );
                  _name.text = '$p$rest';
                  _name.selection = TextSelection.collapsed(
                    offset: _name.text.length,
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        DropdownButtonFormField<String?>(
          initialValue: _base,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.bdBranchBaseLabel),
          items: [
            DropdownMenuItem(
              value: null,
              child: Text(l10n.bdBranchBaseCurrent(repo.status.head ?? 'HEAD')),
            ),
            if (widget.base != null && !repo.branches.any((b) => b.name == widget.base))
              DropdownMenuItem(
                value: widget.base,
                child: Text(widget.base!, style: AppFonts.mono.copyWith(fontSize: 12)),
              ),
            for (final b in repo.branches.where((b) => !b.current))
              DropdownMenuItem(
                value: b.name,
                child: Text(b.name, style: AppFonts.userContent),
              ),
          ],
          onChanged: (v) => setState(() => _base = v),
        ),
        const SizedBox(height: AppSpacing.sm),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _switchAfter,
          onChanged: (v) => setState(() => _switchAfter = v ?? true),
          title: Text(l10n.bdBranchSwitchAfter),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      ],
    );
  }
}

String branchNameProblemText(AppLocalizations l10n, BranchNameProblem p) =>
    switch (p) {
      BranchNameProblem.empty => l10n.bdBranchNameEmpty,
      BranchNameProblem.invalidCharacter => l10n.bdBranchNameInvalidCharacter,
      BranchNameProblem.startsWithDash => l10n.bdBranchNameStartsWithDash,
      BranchNameProblem.invalidSequence => l10n.bdBranchNameInvalidSequence,
      BranchNameProblem.invalidEdge => l10n.bdBranchNameInvalidEdge,
    };

Future<void> showRenameBranchSheet(
  BuildContext context,
  RepoController repo,
  Branch branch,
) {
  return showActionSheet<void>(
    context,
    (context) => _RenameBranchSheet(repo: repo, branch: branch),
  );
}

class _RenameBranchSheet extends StatefulWidget {
  const _RenameBranchSheet({required this.repo, required this.branch});

  final RepoController repo;
  final Branch branch;

  @override
  State<_RenameBranchSheet> createState() => _RenameBranchSheetState();
}

class _RenameBranchSheetState extends State<_RenameBranchSheet> {
  late final _name = TextEditingController(text: widget.branch.name);

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    final problem = validateBranchName(name);
    final exists =
        name != widget.branch.name &&
        widget.repo.localBranches.any((b) => b.name == name);
    final valid = problem == null && !exists && name != widget.branch.name;
    final command = GitCommands.renameBranch(widget.branch.name, name);

    Future<void> submit() async {
      if (!valid) return;
      Navigator.pop(context);
      await RepoActions.report(
        context,
        widget.repo.execute(command),
        done: l10n.bdDoneRenameBranch(name),
      );
    }

    return ActionSheetBody(
      title: l10n.bdBranchesRename,
      commands: [command],
      confirmLabel: l10n.bdBranchesRename,
      onConfirm: valid ? submit : null,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          style: AppFonts.userContent.copyWith(fontSize: 13),
          decoration: InputDecoration(
            labelText: l10n.bdBranchNameLabel,
            errorText: exists
                ? l10n.bdBranchNameExists
                : (problem == null
                      ? null
                      : branchNameProblemText(l10n, problem)),
          ),
          onSubmitted: (_) => submit(),
        ),
        if (widget.branch.upstream != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.bdBranchRenameUpstreamNote(widget.branch.upstream!),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}


/// 추적 브랜치 설정 (PLAN.md 3.4 P1): `git branch -u <원격 브랜치> <브랜치>`.
Future<void> showSetUpstreamSheet(BuildContext context, RepoController repo, Branch branch) {
  return showActionSheet<void>(context, (context) {
    String? chosen = branch.upstreamGone ? null : branch.upstream;
    final options = repo.remoteBranches.map((b) => b.name).toList();
    chosen ??= options.where((o) => o.endsWith('/${branch.name}')).firstOrNull ?? options.firstOrNull;
    return StatefulBuilder(builder: (context, setState) {
      final l10n = AppLocalizations.of(context);
      final command = GitCommands.setUpstream(branch.name, chosen ?? '<remote>/<branch>');
      return ActionSheetBody(
        title: l10n.bdBranchesSetUpstream,
        help: Concept.upstream,
        commands: [command],
        confirmLabel: l10n.bdCommonSave,
        onConfirm: chosen == null
            ? null
            : () async {
                Navigator.pop(context);
                await RepoActions.report(context, repo.execute(command), done: l10n.bdDoneSetUpstream(branch.name, chosen!));
              },
        children: [
          Text(l10n.bdBranchesSetUpstreamWhy(branch.name), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: chosen,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.bdBranchesUpstreamLabel),
            items: [
              for (final o in options) DropdownMenuItem(value: o, child: Text(o, style: AppFonts.mono.copyWith(fontSize: 12))),
            ],
            onChanged: (v) => setState(() => chosen = v),
          ),
        ],
      );
    });
  });
}

/// 병합된 브랜치 정리 (PLAN.md 3.4 P1): 원격 기본 브랜치에 병합됐거나 원격에서
/// 사라진 로컬 브랜치를 골라 지운다. 병합되지 않은 것은 강제 삭제라 따로 표시한다.
Future<void> showCleanupSheet(BuildContext context, RepoController repo) async {
  final candidates = await repo.cleanupCandidates();
  if (candidates.any((c) => repo.worktreeHolding(c.branch.name) != null)) await repo.loadWorktreeChanges();
  if (!context.mounted) return;
  await showCleanupSheetWith(context, repo, candidates);
}

Future<void> showCleanupSheetWith(
  BuildContext context,
  RepoController repo,
  List<({Branch branch, bool merged})> candidates,
) {
  final l10n = AppLocalizations.of(context);
  if (candidates.isEmpty) {
    showDone(context, l10n.bdCleanupNothing(repo.defaultBranch ?? 'main'), record: false);
    return Future.value();
  }
  // 다른 worktree가 쥔 브랜치는 그 worktree를 먼저 지운다 (PLAN.md 3.4a).
  // 그 폴더에 커밋하지 않은 변경이 있거나 잠겼으면 고를 수 없다.
  final holders = {
    for (final c in candidates)
      c.branch.name: ?repo.worktreeHolding(c.branch.name),
  };
  bool blocked(String name) {
    final w = holders[name];
    return w != null && (w.locked || (repo.worktreeChanges[w.path] ?? 0) > 0);
  }

  // 병합된 것만 기본으로 고른다. 병합 안 된(원격에서만 사라진) 것과 Claude Code
  // 세션이 쓰고 있을 수 있는 worktree의 브랜치는 사용자가 고른다.
  final selected = {
    for (final c in candidates)
      if (c.merged && !blocked(c.branch.name) && !(holders[c.branch.name]?.byClaude ?? false)) c.branch.name,
  };
  return showActionSheet<void>(context, (context) {
    return StatefulBuilder(builder: (context, setState) {
      final l10n = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final commands = [
        for (final c in candidates)
          if (selected.contains(c.branch.name)) ...[
            if (holders[c.branch.name] case final w?) GitCommands.worktreeRemove(w.path),
            GitCommands.deleteBranch(c.branch.name, force: !c.merged),
          ],
      ];
      final branchCount = selected.length;
      return ActionSheetBody(
        title: l10n.bdBranchesCleanup,
        commands: commands,
        confirmLabel: l10n.bdCleanupConfirm(branchCount),
        danger: true,
        onConfirm: commands.isEmpty
            ? null
            : () async {
                Navigator.pop(context);
                await RepoActions.report(context, repo.executeAll(commands), done: l10n.bdDoneCleanup(branchCount));
              },
        children: [
          Text(l10n.bdCleanupWhy(repo.defaultBranch ?? 'main'), style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.sm),
          for (final c in candidates)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: selected.contains(c.branch.name),
              onChanged: blocked(c.branch.name)
                  ? null
                  : (v) => setState(() => v == true ? selected.add(c.branch.name) : selected.remove(c.branch.name)),
              title: Text(c.branch.name, style: AppFonts.mono.copyWith(fontSize: 12.5)),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  c.merged ? l10n.bdCleanupMerged : l10n.bdCleanupGoneNotMerged,
                  style: TextStyle(color: c.merged ? null : toneColor(context, Tone.warning)),
                ),
                if (holders[c.branch.name] case final w?) ...[
                  Text(
                    blocked(c.branch.name) ? l10n.bdCleanupWorktreeBlocked(w.name) : l10n.bdCleanupWorktree(w.name),
                    style: TextStyle(color: blocked(c.branch.name) ? toneColor(context, Tone.warning) : null),
                  ),
                  if (w.byClaude)
                    Text(l10n.bdWorktreeClaudeWarning, style: TextStyle(color: toneColor(context, Tone.warning))),
                ],
              ]),
            ),
        ],
      );
    });
  });
}
