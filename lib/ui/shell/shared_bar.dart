// 모든 칸 위에 고정되는 공유 영역 두 줄 (PLAN.md §1.9): 앱 바(44) + 폴더·브랜치 줄(44).
// 상태의 주인은 Workspace 하나이고 여기서는 읽기만 한다.

import 'dart:math' as math;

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

/// 폴더·브랜치 줄이 한 줄일 때의 높이. 좁아서 두 줄로 나뉘면 약 72다.
const double branchBarHeight = 44;

/// 두 줄 배치에서 폴더 이름 줄의 높이 (누르는 자리).
const double _folderRowHeight = 28;

/// 이 폭보다 좁으면 아이콘 단추를 좁혀 앱 이름에 자리를 준다.
const double _narrowBelow = 420;
const double _narrowIconWidth = 32;

/// 브랜치·상태 몫이 이보다 좁으면 상태 pill 을 하나만 보인다 (글자 크기 배율 1 기준).
const double _compactPillsBelow = 240;

/// 한 줄 배치에서 브랜치·상태에 남겨야 하는 폭 (글자 크기 배율 1 기준). 이만큼 남지 않으면 두 줄로 나눈다.
const double _branchRoom = 320;

/// 두 줄 배치에서 브랜치 줄의 왼쪽 여백. 칩 안쪽 여백만큼 줄여 아이콘이 폴더 이름과 같은 선에서 시작한다.
const double _branchInset = AppSpacing.md - 8;

/// 폴더 이름 옆 펼침 화살표의 크기.
const double _folderArrow = 24;

String _name(String path) =>
    path.split(RegExp(r'[\\/]')).where((s) => s.isNotEmpty).lastOrNull ?? path;

/// ① 앱 바: 아이콘 · 앱 이름 · 단추 (conventions/title-bar.md §3). 배경은 OS 제목 표시줄과 같은 단색이다.
class WorkspaceBar extends StatelessWidget {
  const WorkspaceBar({
    super.key,
    required this.workspace,
    required this.onSettings,
    required this.onAbout,
    this.onRemotePc,
    this.panels,
  });

  /// 원격 PC 화면을 연다. null이면 단추를 보이지 않는다.
  final VoidCallback? onRemotePc;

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
          if (onRemotePc != null)
            IconButton(
              padding: narrow ? EdgeInsets.zero : null,
              style: narrow ? IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap) : null,
              constraints: narrow ? const BoxConstraints.tightFor(width: _narrowIconWidth, height: sharedBarHeight) : null,
              tooltip: l10n.pcTitle,
              icon: const Icon(Icons.desktop_windows_outlined),
              onPressed: onRemotePc,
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

/// 프로젝트 이름과, 하위 폴더를 골랐으면 그 경로. 저장소가 없으면 null.
/// 이름은 앱 제목과 같은 크기의 대문자다. 글자만 바꿔 보이고 툴팁·메뉴에는 실제 이름이 나온다 (결정 32).
TextSpan? _folderText(BuildContext context, Workspace workspace) {
  final root = workspace.root;
  if (root == null) return null;
  final sel = workspace.selectedDir;
  final theme = Theme.of(context);
  return TextSpan(
    children: [
      TextSpan(
        text: _name(root).toUpperCase(),
        style: theme.appBarTheme.titleTextStyle,
      ),
      if (sel != null && sel != root && sel.startsWith(root))
        TextSpan(
          text: ' / ${sel.substring(root.length).replaceFirst(RegExp(r'^[\\/]'), '')}',
          style: theme.textTheme.bodySmall,
        ),
    ],
  );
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
              _folderText(context, workspace)!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(
            Icons.arrow_drop_down_rounded,
            size: _folderArrow,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

/// ② 폴더·브랜치 줄: 대문자로 보이는 폴더 이름(열기 메뉴)과 브랜치 칩 + 상태 pill.
/// 넓으면 한 줄(왼쪽 폴더 · 오른쪽 끝 브랜치), 좁으면 두 줄(폴더 / 브랜치 · 오른쪽 끝 상태)이다 (결정 31).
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
    final scaler = MediaQuery.textScalerOf(context);
    final folder = _FolderButton(
      workspace: workspace,
      onOpenFolder: onOpenFolder,
      onOpenRecent: onOpenRecent,
      onGithubAdmin: onGithubAdmin,
    );
    return LayoutBuilder(
      builder: (context, c) {
        final inner = c.maxWidth - AppSpacing.md - AppSpacing.sm;
        final nameWidth = _folderWidth(context);
        // 이름을 다 보이고도 브랜치·상태 자리가 남으면 한 줄, 아니면 두 줄로 나눈다 (결정 31).
        // 브랜치·상태의 실제 길이는 보지 않는다 — 브랜치를 바꿀 때마다 줄 수가 바뀌면 화면이 출렁인다.
        final inline = inner - nameWidth >= scaler.scale(_branchRoom);
        if (inline) {
          final right = inner - nameWidth - AppSpacing.sm;
          return Container(
            height: math.max(branchBarHeight, scaler.scale(branchBarHeight - 16) + 16),
            padding: const EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(child: Align(alignment: Alignment.centerLeft, child: folder)),
                if (g != null) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: right),
                    child: _branch(context, g, right),
                  ),
                ],
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(_branchInset, 6, AppSpacing.sm, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: scaler.scale(_folderRowHeight),
                padding: const EdgeInsets.only(left: AppSpacing.md - _branchInset),
                child: folder,
              ),
              if (g != null) SizedBox(height: 32, child: _branch(context, g, inner, stacked: true)),
            ],
          ),
        );
      },
    );
  }

  /// 폴더 단추가 잘리지 않고 다 보이는 데 필요한 폭 (이름 + 하위 폴더 + 화살표).
  double _folderWidth(BuildContext context) {
    final span = _folderText(context, workspace);
    if (span == null) return 0;
    final painter = TextPainter(
      text: TextSpan(style: DefaultTextStyle.of(context).style, children: [span]),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble() + _folderArrow + 1;
    painter.dispose();
    return width;
  }

  Widget _branch(BuildContext context, GitState g, double width, {bool stacked = false}) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final branch = g.branch ?? l10n.branchDetached;
    // 글자 크기 설정이 크면 pill 도 넓어지므로 기준도 함께 키운다.
    final compact = width < MediaQuery.textScalerOf(context).scale(_compactPillsBelow);
    final pills = _pills(l10n, g);
    final home = _returnTarget(g);
    return Row(
      mainAxisSize: stacked ? MainAxisSize.max : MainAxisSize.min,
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
        // 두 줄 배치에서는 남는 폭을 브랜치가 받아 상태가 오른쪽 끝에 붙는다.
        Flexible(
          fit: stacked ? FlexFit.tight : FlexFit.loose,
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: stacked ? null : 1,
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
        ),
        const SizedBox(width: 4),
        if (g.operation != RepoOperation.none)
          // 충돌 안내는 가장 급하므로 먼저 자리를 받고, 남는 폭은 브랜치가 쓴다.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * 0.65),
            child: pills.first,
          )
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
