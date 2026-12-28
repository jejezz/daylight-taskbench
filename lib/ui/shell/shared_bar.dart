// 모든 칸 위에 고정되는 공유 영역 두 줄 (PLAN.md §1.9): 앱 바(44) + 폴더·브랜치 줄(36).
// 상태의 주인은 Workspace 하나이고 여기서는 읽기만 한다.

import 'package:flutter/material.dart';

import '../../app_identity.dart';
import '../../docks/branch/git/refs.dart' show Branch;
import '../../docks/branch/ui/repo_actions.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../workspace/git_state.dart';
import '../../workspace/workspace.dart';
import '../style/app_mark.dart';
import 'panels/panel_layout.dart';
import 'panels/expand_button.dart';
import '../style/status_pill.dart';

const double sharedBarHeight = 44;
const double branchBarHeight = 36;

/// 이 폭보다 좁으면 아이콘 단추를 좁혀 앱 이름에 자리를 준다.
const double _narrowBelow = 420;
const double _narrowIconWidth = 32;

/// 브랜치·상태 몫이 이보다 좁으면 상태 pill 을 하나만 보인다 (글자 크기 배율 1 기준).
const double _compactPillsBelow = 240;

/// 충돌 안내가 있을 때 폴더 이름에 남기는 폭.
const double _folderMinWidth = 96;

String _name(String path) =>
    path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).lastOrNull ?? path;

/// ① 앱 바: 아이콘 · 앱 이름 · 단추 (conventions/title-bar.md §3). 배경은 OS 제목 표시줄과 같은 단색이다.
class WorkspaceBar extends StatelessWidget {
  const WorkspaceBar({
    super.key,
    required this.workspace,
    required this.onSettings,
    required this.onAbout,
    this.panels,
  });

  /// 확장 패널 상태. null이면 패널 단추를 보이지 않는다.
  final PanelLayout? panels;
  final Workspace workspace;
  final VoidCallback onSettings;
  final VoidCallback onAbout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final root = workspace.root;
    return LayoutBuilder(builder: (context, constraints) {
    final narrow = constraints.maxWidth < _narrowBelow;
    return Container(
      height: sharedBarHeight,
      decoration: ShapeDecoration(
        color: theme.appBarTheme.backgroundColor,
        shape: theme.appBarTheme.shape ?? const Border(),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.md),
          const ExcludeSemantics(child: AppMark(size: 32)),
          const SizedBox(width: 10),
          Expanded(
            child: Row(children: [
              // 폴더 이름은 아랫줄에 있다 (WorkspaceInfoBar). 앱 이름은 앱 바가 제목 표시줄 대신 보인다.
              Flexible(
                child: Text(
                  AppIdentity.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.appBarTheme.titleTextStyle,
                ),
              ),
            ]),
          ),
          if (root != null)
            IconButton(
              padding: narrow ? EdgeInsets.zero : null,
              style: narrow ? IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap) : null,
              constraints: narrow ? const BoxConstraints.tightFor(width: _narrowIconWidth, height: sharedBarHeight) : null,
              tooltip: l10n.refreshTooltip,
              icon: workspace.refreshing
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh_rounded),
              onPressed: workspace.refreshing ? null : workspace.requestRefresh,
            ),
          // 확장(탐색기·에디터·터미널 모두 켜기/끄기) — 도킹 모드에서도 보여야 해서 앱 바에 둔다 (§1.13).
          // 좁아도 가리지 않는다 — 가장 자주 쓰는 단추다.
          if (panels != null && root != null)
            ListenableBuilder(
              listenable: panels!,
              builder: (_, _) => ExpandButton(panels: panels!, compact: narrow),
            ),
          IconButton(
            padding: narrow ? EdgeInsets.zero : null,
            style: narrow ? IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap) : null,
            constraints: narrow ? const BoxConstraints.tightFor(width: _narrowIconWidth, height: sharedBarHeight) : null,
            tooltip: l10n.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: onSettings,
          ),
          IconButton(
            padding: narrow ? EdgeInsets.zero : null,
            style: narrow ? IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap) : null,
            constraints: narrow ? const BoxConstraints.tightFor(width: _narrowIconWidth, height: sharedBarHeight) : null,
            tooltip: l10n.aboutTooltip,
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: onAbout,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
    );
    });
  }
}

/// 폴더 이름. 누르면 최근 저장소 · 폴더 열기 · 닫기 · GitHub 관리 메뉴가 열린다.
class _FolderButton extends StatelessWidget {
  const _FolderButton({
    required this.workspace,
    required this.onOpenFolder,
    required this.onOpenRecent,
    this.onGithubAdmin,
  });

  final Workspace workspace;
  final VoidCallback onOpenFolder;
  final ValueChanged<String> onOpenRecent;
  final VoidCallback? onGithubAdmin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final root = workspace.root;
    final sel = workspace.selectedDir;
    if (root == null) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: sel ?? root,
      position: PopupMenuPosition.under,
      onSelected: (v) {
        switch (v) {
          case '\u0000open':
            onOpenFolder();
          case '\u0000close':
            workspace.close();
          case '\u0000github':
            onGithubAdmin?.call();
          default:
            onOpenRecent(v);
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          height: 28,
          child: Text(
            l10n.workspaceRecent,
            style: theme.textTheme.labelMedium,
          ),
        ),
        for (final p in workspace.recent.take(8))
          PopupMenuItem(
            value: p,
            child: Text(
              _name(p),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: '\u0000open',
          child: Text(l10n.workspaceOpenFolder),
        ),
        PopupMenuItem(
          value: '\u0000close',
          child: Text(l10n.workspaceCloseRepo),
        ),
        if (onGithubAdmin != null) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            value: '\u0000github',
            child: Text(l10n.ghAdminTitle),
          ),
        ],
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: _name(root),
                    style: theme.textTheme.titleSmall,
                  ),
                  if (sel != null &&
                      sel != root &&
                      sel.startsWith(root))
                    TextSpan(
                      text:
                          ' / ${sel.substring(root.length).replaceFirst(RegExp(r'^[\\/]'), '')}',
                      style: theme.textTheme.bodySmall,
                    ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            Icons.arrow_drop_down_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

/// ② 폴더·브랜치 줄: 왼쪽에 폴더 이름(열기 메뉴), 오른쪽 끝에 브랜치 칩 + 상태 pill.
class WorkspaceInfoBar extends StatelessWidget {
  const WorkspaceInfoBar({
    super.key,
    required this.workspace,
    required this.onOpenFolder,
    required this.onOpenRecent,
    this.onGithubAdmin,
    this.onBranchTap,
  });

  final Workspace workspace;
  final VoidCallback onOpenFolder;
  final ValueChanged<String> onOpenRecent;

  /// "GitHub 관리" 열기 — 폴더 메뉴의 마지막 항목. 지금 저장소가 아니라 계정 전체를 다루므로 단추 줄에 두지 않는다.
  /// 저장소를 열지 않았을 때는 시작 화면에 있다.
  final VoidCallback? onGithubAdmin;
  final VoidCallback? onBranchTap;

  @override
  Widget build(BuildContext context) {
    final g = workspace.git;
    return SizedBox(
      height: branchBarHeight,
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.sm,
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            // 긴 브랜치 이름이 폴더 이름을 밀어내지 않게 오른쪽 몫을 제한한다. 남는 폭은 폴더가 받는다.
            // 충돌 안내는 길고 가장 급하므로 폴더에는 최소 폭만 남기고 오른쪽에 준다.
            final busy = g != null && g.operation != RepoOperation.none;
            final right = busy ? c.maxWidth - _folderMinWidth : c.maxWidth * 0.58;
            return Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _FolderButton(
                      workspace: workspace,
                      onOpenFolder: onOpenFolder,
                      onOpenRecent: onOpenRecent,
                      onGithubAdmin: onGithubAdmin,
                    ),
                  ),
                ),
                if (g != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: right - AppSpacing.sm),
                    child: _branch(context, g, right),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _branch(BuildContext context, GitState g, double width) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final branch = g.branch ?? l10n.branchDetached;
    // 글자 크기 설정이 크면 pill 도 넓어지므로 기준도 함께 키운다.
    final compact = width < MediaQuery.textScalerOf(context).scale(_compactPillsBelow);
    final pills = _pills(l10n, g);
    final home = _returnTarget(g);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (home != null)
          IconButton(
            tooltip: l10n.branchReturnTooltip(home),
            iconSize: 18,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            icon: const Icon(Icons.keyboard_return_rounded),
            onPressed: () => _returnToDefault(context, home),
          ),
        Flexible(
          child: Tooltip(
            message: l10n.branchChipTooltip(branch),
            child: PopupMenuButton<String>(
              tooltip: '',
              position: PopupMenuPosition.under,
              enabled: workspace.repo != null,
              onSelected: (name) => _select(context, name),
              itemBuilder: (_) => _menu(context, l10n),
              // 칩을 누르면 로컬 브랜치 목록 — 고르면 바로 전환한다. Dock 이 접혀 있어도 된다.
              child: Container(
                // pill 과 같은 높이·가운데 정렬 — 아이콘·이름·pill 의 눈높이가 한 줄로 맞는다.
                height: pillHeight,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.call_split_rounded,
                      size: 20,
                      color: g.detached
                          ? toneColor(context, Tone.warning)
                          : theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        branch,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        strutStyle: const StrutStyle(
                          fontSize: 15,
                          height: 1.2,
                          forceStrutHeight: true,
                          leading: 0,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        if (g.operation != RepoOperation.none)
          Flexible(flex: 3, child: pills.first)
        else
          ...compact ? pills.take(1) : pills,
      ],
    );
  }

  /// 돌아갈 기본 브랜치(main 등). 이미 거기 있거나, 병합·rebase 중이라 전환할 수 없으면 null.
  String? _returnTarget(GitState g) {
    final base = workspace.repo?.defaultBranch;
    if (base == null || base == g.branch || g.operation != RepoOperation.none) return null;
    return base;
  }

  /// 전환만 한다 (pull 은 하지 않는다). 커밋하지 않은 변경에 막히면 임시 저장하고 다시 하기를 제안한다.
  Future<void> _returnToDefault(BuildContext context, String name) async {
    final repo = workspace.repo;
    if (repo == null || repo.busy) return;
    await RepoActions.withStashRetry(
      context,
      repo,
      repo.switchToDefault,
      done: AppLocalizations.of(context).bdDoneSwitch(name),
      openRepo: workspace.requestOpen,
    );
  }

  static const _openTab = '\u0000tab';

  List<PopupMenuEntry<String>> _menu(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final repo = workspace.repo;
    final locals = repo?.localBranches ?? const <Branch>[];
    return [
      for (final b in locals)
        CheckedPopupMenuItem<String>(
          value: b.name,
          checked: b.current,
          child: Text(
            b.name,
            overflow: TextOverflow.ellipsis,
            style: AppFonts.userContent,
          ),
        ),
      if (locals.isNotEmpty) const PopupMenuDivider(),
      PopupMenuItem<String>(value: _openTab, child: Text(l10n.bdTabBranches)),
    ];
  }

  Future<void> _select(BuildContext context, String name) async {
    if (name == _openTab) {
      onBranchTap?.call();
      return;
    }
    final repo = workspace.repo;
    if (repo == null) return;
    final target = repo.localBranches.where((b) => b.name == name).firstOrNull;
    if (target == null || target.current) return;
    final l10n = AppLocalizations.of(context);
    await RepoActions.withStashRetry(
      context,
      repo,
      () => repo.switchTo(target),
      done: l10n.bdDoneSwitch(name),
      openRepo: workspace.requestOpen,
    );
  }

  List<Widget> _pills(AppLocalizations l10n, GitState g) {
    Widget p(String label, Tone tone) => Padding(
      padding: const EdgeInsets.only(right: 4),
      child: StatusPill(label: label, tone: tone),
    );
    if (g.operation != RepoOperation.none) {
      final n = g.conflictCount;
      final label = switch (g.operation) {
        RepoOperation.rebasing => l10n.bdHeaderRebasing(n),
        RepoOperation.cherryPicking => l10n.bdHeaderCherryPicking(n),
        RepoOperation.reverting => l10n.bdHeaderReverting(n),
        _ => l10n.bdHeaderMerging(n),
      };
      return [
        StatusPill(
          label: label,
          tone: Tone.danger,
          icon: Icons.warning_amber_rounded,
          tooltip: label,
        ),
      ];
    }
    return [
      if (g.upstream == null && !g.detached)
        p(l10n.branchNoUpstream, Tone.neutral),
      if (g.ahead > 0) p('↑${g.ahead}', Tone.primary),
      if (g.behind > 0) p('↓${g.behind}', Tone.warning),
      if (g.changedCount > 0)
        p('● ${l10n.stateChanges(g.changedCount)}', Tone.neutral),
      if (g.clean && g.ahead == 0 && g.behind == 0)
        p('✓ ${l10n.stateUpToDate}', Tone.success),
    ];
  }
}
