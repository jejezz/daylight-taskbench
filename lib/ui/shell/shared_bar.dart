// 모든 칸 위에 고정되는 공유 영역 두 줄 (PLAN.md §1.9): 앱 바(44) + 프로젝트 줄(36). 브랜치와 상태는 status_bar.dart.
// 상태의 주인은 Workspace 하나이고 여기서는 읽기만 한다.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_identity.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../workspace/workspace.dart';
import '../style/app_mark.dart';

const double sharedBarHeight = 44;

/// 프로젝트 줄의 높이.
const double projectBarHeight = 36;

/// 프로젝트 이름 앞 홈·새로 고침 단추의 폭. 아이콘(18)이 가운데라 안쪽에 5씩 빈다.
const double _leadingSize = 28;

/// 홈 아이콘이 앱 아이콘과 같은 선에서 시작하도록 왼쪽 여백에서 빼는 폭.
const double _leadingInset = 5;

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
  });

  final Workspace workspace;
  final VoidCallback onSettings;
  final VoidCallback onAbout;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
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
          IconButton(
            tooltip: l10n.settingsTooltip,
            icon: const Icon(Icons.settings_outlined),
            onPressed: onSettings,
          ),
          IconButton(
            tooltip: l10n.aboutTooltip,
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: onAbout,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
    );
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

/// 새로 고침. 이 프로젝트만 다시 읽으므로 프로젝트 이름 앞에 있다.
class _RefreshButton extends StatelessWidget {
  const _RefreshButton({required this.workspace});

  final Workspace workspace;

  @override
  Widget build(BuildContext context) => _LeadingButton(
    tooltip: AppLocalizations.of(context).refreshTooltip,
    icon: workspace.refreshing
        ? const SizedBox.square(dimension: 14, child: CircularProgressIndicator(strokeWidth: 2))
        : const Icon(Icons.refresh_rounded),
    onPressed: workspace.refreshing ? null : workspace.requestRefresh,
  );
}

/// 프로젝트 이름 앞의 작은 아이콘 단추.
class _LeadingButton extends StatelessWidget {
  const _LeadingButton({required this.tooltip, required this.icon, required this.onPressed});

  final String tooltip;
  final Widget icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    iconSize: 18,
    padding: EdgeInsets.zero,
    style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
    constraints: const BoxConstraints.tightFor(width: _leadingSize, height: _leadingSize),
    icon: icon,
    onPressed: onPressed,
  );
}

/// 폴더 이름. 누르면 최근 저장소 · 폴더 열기 · 닫기 · GitHub 관리 메뉴가 열린다.
class _FolderButton extends StatelessWidget {
  const _FolderButton({
    required this.workspace,
    required this.onHome,
    required this.onOpenFolder,
    required this.onOpenRecent,
    this.onGithubAdmin,
  });

  final Workspace workspace;
  final VoidCallback onHome;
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
            onHome();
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

/// ② 프로젝트 줄: 홈, 새로 고침과 대문자로 보이는 폴더 이름(열기 메뉴). 브랜치와 상태는 창 아래 상태 막대에 있다 (결정 36).
class WorkspaceInfoBar extends StatelessWidget {
  const WorkspaceInfoBar({
    super.key,
    required this.workspace,
    required this.onHome,
    required this.onOpenFolder,
    required this.onOpenRecent,
    this.onGithubAdmin,
  });

  final Workspace workspace;
  /// 저장소를 닫고 메인 화면으로 돌아간다.
  final VoidCallback onHome;
  final VoidCallback onOpenFolder;
  final ValueChanged<String> onOpenRecent;

  /// "GitHub 관리" 열기 — 폴더 메뉴의 마지막 항목. 지금 저장소가 아니라 계정 전체를 다루므로 단추 줄에 두지 않는다.
  /// 저장소를 열지 않았을 때는 시작 화면에 있다.
  final VoidCallback? onGithubAdmin;

  @override
  Widget build(BuildContext context) => Container(
    height: math.max(projectBarHeight, MediaQuery.textScalerOf(context).scale(20) + 12),
    padding: const EdgeInsets.only(left: AppSpacing.md - _leadingInset, right: AppSpacing.sm),
    child: Row(
      children: [
        _LeadingButton(tooltip: AppLocalizations.of(context).homeTooltip, icon: const Icon(Icons.home_outlined), onPressed: onHome),
        _RefreshButton(workspace: workspace),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: _FolderButton(
            workspace: workspace,
            onHome: onHome,
            onOpenFolder: onOpenFolder,
            onOpenRecent: onOpenRecent,
            onGithubAdmin: onGithubAdmin,
          ),
        ),
      ],
    ),
  );
}
