// 창 아래 상태 막대 (docs/SIDEBAR_LAYOUT.md §2.10): 왼쪽에 Git(브랜치·올리고 받을 커밋·변경·충돌), 오른쪽에 실행기·편집기·문제·터미널.
// 어느 패널을 보고 있어도 보인다. 오른쪽은 알릴 것이 있을 때만 나오고, 누르면 그 자리로 간다. 여기서는 읽기만 한다
// (브랜치 전환만 예외 — 전에 위쪽 줄에 있던 메뉴 그대로다).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../docks/branch/git/refs.dart' show Branch;
import '../../docks/branch/ui/repo_actions.dart';
import '../../docks/dock_module.dart';
import '../../editor/editor_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../problems/problems_controller.dart';
import '../../terminal/terminal_sessions_controller.dart';
import '../../theme/app_theme.dart';
import '../../theme/taskbench_style.dart';
import '../../workspace/git_state.dart';
import '../../workspace/workspace.dart';
import '../style/pulse_dot.dart';
import '../style/status_pill.dart' show Tone, toneColor;
import 'panels/panel_layout.dart';

const double statusBarHeight = 30;

/// 이보다 좁으면 오른쪽 항목은 아이콘과 숫자만 보인다 (글자 크기 배율 1 기준).
const double _labelsFrom = 720;

/// Git 몫이 이보다 좁으면 상태를 하나만 보인다 (글자 크기 배율 1 기준).
const double _compactGitBelow = 240;

/// 진행 중인 병합·rebase 등과 충돌 수. 사이드바 아이콘의 툴팁도 쓴다.
String operationLabel(AppLocalizations l10n, GitState g) => switch (g.operation) {
  RepoOperation.rebasing => l10n.bdHeaderRebasing(g.conflictCount),
  RepoOperation.cherryPicking => l10n.bdHeaderCherryPicking(g.conflictCount),
  RepoOperation.reverting => l10n.bdHeaderReverting(g.conflictCount),
  _ => l10n.bdHeaderMerging(g.conflictCount),
};

class StatusBar extends StatelessWidget {
  const StatusBar({
    super.key,
    required this.workspace,
    required this.docks,
    required this.panels,
    required this.editor,
    required this.problems,
    required this.terminals,
    required this.onBranches,
    required this.onSelectDock,
    required this.onProblems,
  });

  final Workspace workspace;

  /// 지금 폴더에 맞는 칸들. 그 가운데 실행기의 상태를 보인다.
  final List<DockModule> docks;
  final PanelLayout panels;
  final EditorController editor;
  final ProblemsController problems;
  final TerminalSessionsController terminals;

  /// 브랜치 메뉴의 "브랜치" — Git 칸의 브랜치 탭을 연다.
  final VoidCallback onBranches;
  final ValueChanged<String> onSelectDock;
  final VoidCallback onProblems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final git = workspace.git;
    return Material(
      color: theme.appBarTheme.backgroundColor,
      shape: Border(top: BorderSide(color: theme.dividerColor)),
      child: SizedBox(
        height: math.max(statusBarHeight, scaler.scale(16) + 14),
        child: LayoutBuilder(
          builder: (context, c) => Row(
            children: [
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: git == null
                    ? const SizedBox.shrink()
                    : _GitStatus(workspace: workspace, git: git, onBranches: onBranches),
              ),
              // 아무리 많아도 절반까지만 쓴다 — 브랜치가 먼저 읽혀야 한다.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth / 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: ListenableBuilder(
                    listenable: Listenable.merge([editor, problems, terminals]),
                    builder: (context, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: _items(context, labels: c.maxWidth >= scaler.scale(_labelsFrom)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _items(BuildContext context, {required bool labels}) {
    final l10n = AppLocalizations.of(context);
    final tab = panels.center == CenterView.editor ? editor.activeTab : null;
    final unsaved = editor.tabs.where((t) => t.dirty).length;
    final errors = problems.errorCount, warnings = problems.warningCount;
    final shells = terminals.sessions.length;
    return [
      for (final d in docks)
        if (d.isRunner) ?_runner(context, l10n, d, labels),
      if (errors + warnings > 0)
        _Item(
          key: const ValueKey('status.problems'),
          icon: errors > 0 ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
          label: labels ? l10n.problemsSummary(errors, warnings) : '${errors > 0 ? errors : warnings}',
          tooltip: l10n.problemsSummary(errors, warnings),
          tone: errors > 0 ? Tone.danger : Tone.warning,
          onTap: onProblems,
        ),
      if (unsaved > 0)
        _Item(
          key: const ValueKey('status.unsaved'),
          icon: Icons.edit_note_rounded,
          label: labels ? l10n.statusUnsaved(unsaved) : '$unsaved',
          tooltip: l10n.statusUnsaved(unsaved),
          tone: Tone.warning,
          onTap: () => _showCenter(CenterView.editor),
        ),
      if (tab != null)
        // 커서가 움직일 때마다 이 글자만 다시 그린다.
        ListenableBuilder(
          listenable: tab.controller,
          builder: (context, _) {
            final at = tab.controller.selection;
            return _Item(
              key: const ValueKey('status.cursor'),
              label: [
                l10n.statusLineColumn(at.extentIndex + 1, at.extentOffset + 1),
                if (labels) tab.language.id == 'plain' ? l10n.languagePlain : tab.language.label,
              ].join('  ·  '),
            );
          },
        ),
      if (shells > 0)
        _Item(
          key: const ValueKey('status.terminal'),
          icon: Icons.terminal_rounded,
          label: labels ? l10n.statusTerminals(shells) : '$shells',
          tooltip: l10n.statusTerminals(shells),
          onTap: () => _showCenter(CenterView.terminal),
        ),
    ];
  }

  /// 실행기는 할 말이 있을 때만: 실행 중 · 실패 · 확인 필요 · 완료.
  Widget? _runner(BuildContext context, AppLocalizations l10n, DockModule dock, bool labels) {
    final busy = dock.busy(workspace);
    final mood = busy ? TaskbenchMood.working : dock.mood(workspace);
    final (text, icon) = switch (mood) {
      TaskbenchMood.idle => (null, null),
      TaskbenchMood.working => (l10n.statusRunning, null),
      TaskbenchMood.failed => (l10n.statusFailed, Icons.error_outline_rounded),
      TaskbenchMood.warning => (l10n.statusAttention, Icons.warning_amber_rounded),
      TaskbenchMood.success => (l10n.statusDone, Icons.check_circle_outline_rounded),
    };
    if (text == null) return null;
    final full = '${dock.title(l10n)}: $text';
    return _Item(
      key: ValueKey('status.${dock.id}'),
      icon: icon,
      leading: icon == null ? PulseDot(color: context.style.moodColor(mood), pulsing: busy) : null,
      label: labels ? full : text,
      tooltip: full,
      color: context.style.moodColor(mood),
      onTap: () => onSelectDock(dock.id),
    );
  }

  void _showCenter(CenterView view) {
    view == CenterView.editor ? panels.setEditor(true) : panels.setTerminal(true);
    panels.showCenter(view);
  }
}

/// 막대의 한 항목. [onTap]이 없으면 누를 수 없는 글자다.
class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.label,
    this.icon,
    this.leading,
    this.tooltip,
    this.tone = Tone.neutral,
    this.color,
    this.onTap,
  });

  final String label;
  final IconData? icon;
  final Widget? leading;
  final String? tooltip;
  final Tone tone;

  /// 의미 색 대신 쓸 색 (실행기의 상태색).
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = color ?? toneColor(context, tone);
    final item = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 5)],
            if (icon != null) ...[Icon(icon, size: 15, color: c), const SizedBox(width: 4)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c),
              ),
            ),
          ],
        ),
      ),
    );
    return tooltip == null ? item : Tooltip(message: tooltip!, child: item);
  }
}

/// 브랜치(누르면 전환 메뉴)와 Git 상태.
class _GitStatus extends StatelessWidget {
  const _GitStatus({required this.workspace, required this.git, required this.onBranches});

  final Workspace workspace;
  final GitState git;
  final VoidCallback onBranches;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final branch = git.branch ?? l10n.branchDetached;
    final states = _states(l10n);
    final home = _returnTarget(git);
    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < MediaQuery.textScalerOf(context).scale(_compactGitBelow);
        return Row(
          children: [
            if (home != null)
              IconButton(
                tooltip: l10n.branchReturnTooltip(home),
                iconSize: 16,
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                constraints: const BoxConstraints.tightFor(width: 26, height: 26),
                icon: const Icon(Icons.keyboard_return_rounded),
                onPressed: () => _returnToDefault(context, home),
              ),
            Flexible(
              child: Tooltip(
                message: l10n.branchChipTooltip(branch),
                child: PopupMenuButton<String>(
                  tooltip: '',
                  enabled: workspace.repo != null,
                  onSelected: (name) => _select(context, name),
                  itemBuilder: (_) => _menu(context, l10n),
                  // 누르면 로컬 브랜치 목록 — 고르면 바로 전환한다. Git 칸을 열지 않아도 된다.
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.call_split_rounded,
                          size: 16,
                          color: git.detached ? toneColor(context, Tone.warning) : theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            branch,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (git.operation != RepoOperation.none)
              // 충돌 안내는 가장 급하므로 먼저 자리를 받고, 남는 폭은 브랜치가 쓴다.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth * 0.65),
                child: states.first,
              )
            else
              ...compact ? states.take(1) : states,
          ],
        );
      },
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
      onBranches();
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

  List<Widget> _states(AppLocalizations l10n) {
    final g = git;
    if (g.operation != RepoOperation.none) {
      final label = operationLabel(l10n, g);
      return [_Item(label: label, tone: Tone.danger, icon: Icons.warning_amber_rounded, tooltip: label)];
    }
    return [
      if (g.upstream == null && !g.detached) _Item(label: l10n.branchNoUpstream),
      if (g.ahead > 0) _Item(label: '↑${g.ahead}', tone: Tone.primary),
      if (g.behind > 0) _Item(label: '↓${g.behind}', tone: Tone.warning),
      if (g.changedCount > 0) _Item(label: '● ${l10n.stateChanges(g.changedCount)}'),
      if (g.clean && g.ahead == 0 && g.behind == 0) _Item(label: '✓ ${l10n.stateUpToDate}', tone: Tone.success),
    ];
  }
}
