// 만들기 위저드 (docs/RELEASE_WIZARD.md): ① 브랜치와 종류를 고르고 ② 그 실행기의 화면에서 대상을 확인해 만든다.
// 실행기 칸과는 DockModule.makeView·makeBlocked 로만 이야기한다. 정식은 아직 Git 칸의 릴리스 탭이 맡는다.

import 'package:flutter/material.dart';

import '../../../core/ui/blocked_note.dart';
import '../../../docks/branch/git/refs.dart';
import '../../../docks/branch/repo/repo_controller.dart';
import '../../../docks/branch/ui/repo_actions.dart';
import '../../../docks/branch/ui/repo_scope.dart';
import '../../../docks/branch/ui/widgets.dart' show relativeTime;
import '../../../docks/branch/ui/worktree_actions.dart';
import '../../../docks/dock_module.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../workspace/workspace.dart';
import '../panels/panel_header.dart';
import 'make_flow.dart';

class MakePanel extends StatelessWidget {
  const MakePanel({
    super.key,
    required this.flow,
    required this.workspace,
    required this.runners,
    required this.runnerId,
    required this.onRunner,
    required this.onShowRunner,
    required this.onOpenRelease,
  });

  final MakeFlow flow;
  final Workspace workspace;

  /// 이 폴더에서 쓸 수 있는 실행기들과 지금 고른 것.
  final List<DockModule> runners;
  final String? runnerId;
  final ValueChanged<String> onRunner;
  final ValueChanged<String> onShowRunner;
  final VoidCallback onOpenRelease;

  @override
  Widget build(BuildContext context) {
    final repo = workspace.repo;
    return ListenableBuilder(
      listenable: Listenable.merge([flow, workspace, ?repo, ...runners]),
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final theme = Theme.of(context);
        final making = flow.step == MakeStep.make;
        final dock = runners.where((d) => d.id == (making ? flow.runnerId : runnerId)).firstOrNull;
        final busy = dock?.busy(workspace) ?? false;
        final kind = making ? flow.kind : _effectiveKind(l10n, dock);
        if (busy) flow.started();
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PanelHeader(
              children: [
                Icon(Icons.inventory_2_outlined, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Text(l10n.makeTitle, style: theme.textTheme.titleSmall),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: dock?.summary(context, workspace) ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
            ),
            _Steps(kind: kind, current: !making ? 0 : (busy || flow.result != null ? 2 : 1)),
            Expanded(
              child: making
                  ? _MakeStep(panel: this, dock: dock)
                  : _ChooseStep(panel: this, dock: dock, kind: kind, repo: repo),
            ),
          ],
        );
        return repo == null
            ? content
            : RepoScope(
                repo: repo,
                environment: workspace.environment,
                openRepo: workspace.requestOpen,
                child: content,
              );
      },
    );
  }

  String? blocked(AppLocalizations l10n, DockModule? dock, MakeKind kind) => kind == MakeKind.release
      ? null
      : dock == null
      ? l10n.makeNoProject
      : dock.makeBlocked(l10n, workspace, kind);

  /// 기억한 종류를 여기서 만들 수 없으면 만들 수 있는 첫 종류.
  MakeKind _effectiveKind(AppLocalizations l10n, DockModule? dock) => blocked(l10n, dock, flow.kind) == null
      ? flow.kind
      : MakeKind.values.firstWhere((k) => blocked(l10n, dock, k) == null);
}

/// `1 무엇을 › 2 대상 › 3 실행`.
class _Steps extends StatelessWidget {
  const _Steps({required this.kind, required this.current});

  final MakeKind kind;
  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final steps = [
      l10n.makeStepWhat,
      ...switch (kind) {
        MakeKind.local => [l10n.makeStepTarget, l10n.makeStepRun],
        MakeKind.beta => [l10n.makeStepCheck, l10n.makeStepMake],
        MakeKind.release => [l10n.makeStepRelease],
      },
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final (i, s) in steps.indexed) ...[
            if (i > 0) Text('›', style: theme.textTheme.bodySmall),
            Semantics(
              selected: i == current,
              child: Text(
                '${i + 1} $s',
                style: i == current
                    ? theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.primary)
                    : theme.textTheme.bodySmall,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// ① 브랜치와 종류.
class _ChooseStep extends StatelessWidget {
  const _ChooseStep({required this.panel, required this.dock, required this.kind, required this.repo});

  final MakePanel panel;
  final DockModule? dock;
  final MakeKind kind;
  final RepoController? repo;

  static String _keyOf(Branch b) => '${b.remote ? 'remote' : 'local'}:${b.name}';

  /// 지금 브랜치를 뺀 목록: 로컬(최근 것 먼저), 그다음 로컬에 없는 원격 브랜치.
  List<Branch> _others() {
    final r = repo;
    if (r == null) return const [];
    int recent(Branch a, Branch b) => (b.lastCommit ?? DateTime(0)).compareTo(a.lastCommit ?? DateTime(0));
    final local = {for (final b in r.localBranches) b.name};
    return [
      ...r.localBranches.where((b) => b.name != r.status.head).toList()..sort(recent),
      ...r.remoteBranches.where((b) => !local.contains(b.shortName)).toList()..sort(recent),
    ];
  }

  Future<void> _next(BuildContext context, Branch? to) async {
    final flow = panel.flow, r = repo, runner = dock;
    if (kind == MakeKind.release) {
      panel.onOpenRelease();
      return;
    }
    if (runner == null) return;
    void enter() => flow.enter(kind, runner.id);
    if (to == null || r == null) {
      enter();
      return;
    }
    // 브랜치 탭과 같은 방법: 다른 worktree 가 쥐고 있으면 묻고, 변경 때문에 막히면 보관할지 묻는다.
    final held = r.worktreeHolding(to.shortName);
    if (held != null) {
      await WorktreeActions.switchToHeld(context, r, to.shortName, held);
      if (r.status.head == to.shortName) enter();
      return;
    }
    final l10n = AppLocalizations.of(context);
    await RepoActions.withStashRetry(context, r, () async {
      final done = await r.switchTo(to);
      if (done.ok) enter();
      return done;
    }, done: l10n.bdDoneSwitch(to.shortName));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final ws = panel.workspace, flow = panel.flow, r = repo;
    final git = ws.git;
    final others = _others();
    final chosen = others.where((b) => _keyOf(b) == flow.branch).firstOrNull;
    final busyDock = panel.runners.where((d) => d.busy(ws)).firstOrNull;
    final locked = busyDock != null;
    final release = kind == MakeKind.release;
    final current = git?.branch;
    final shown = chosen ?? r?.localBranches.where((b) => b.name == current).firstOrNull;
    final changes = git?.changedCount ?? 0;
    final base = r?.defaultBranch ?? 'main';

    Widget option(MakeKind k, IconData icon, String title, String help) {
      final reason = panel.blocked(l10n, dock, k);
      return _KindCard(
        key: ValueKey('make.${k.name}'),
        icon: icon,
        title: title,
        help: reason ?? help,
        selected: k == kind,
        onTap: reason != null || locked ? null : () => flow.setKind(k),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
            children: [
              if (locked) ...[
                BlockedNote(
                  l10n.makeBusy(busyDock.title(l10n)),
                  actions: [
                    BlockedAction(
                      l10n.makeShowProgress,
                      flow.runnerId == busyDock.id ? flow.resume : () => panel.onShowRunner(busyDock.id),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (panel.runners.length > 1) ...[
                Text(l10n.makeProject, style: theme.textTheme.labelLarge),
                DropdownButton<String>(
                  isExpanded: true,
                  value: dock?.id,
                  items: [
                    for (final d in panel.runners) DropdownMenuItem(value: d.id, child: Text(d.title(l10n))),
                  ],
                  onChanged: locked ? null : (id) => id == null ? null : panel.onRunner(id),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(l10n.makeBranch, style: theme.textTheme.labelLarge),
              DropdownButton<String>(
                key: const ValueKey('make.branch'),
                isExpanded: true,
                value: chosen == null ? '' : _keyOf(chosen),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(
                      current == null ? l10n.makeBranchDetached(_short(git?.sha)) : l10n.makeBranchCurrent(current),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (final b in others)
                    DropdownMenuItem(value: _keyOf(b), child: Text(b.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: locked ? null : (v) => flow.setBranch(v == null || v.isEmpty ? null : v),
              ),
              if (shown != null && shown.subject.isNotEmpty)
                Text(l10n.makeLastCommit(shown.subject, relativeTime(l10n, shown.lastCommit)), style: small),
              if (chosen == null) ...[
                if (changes > 0) Text(l10n.makeChanges(changes), style: small),
              ] else if (!release) ...[
                Text(l10n.makeWillSwitch(chosen.shortName), style: small),
                if (changes > 0) Text(l10n.makeCarryChanges(changes), style: small),
              ],
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.makeKind, style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.sm),
              option(MakeKind.local, Icons.play_arrow_rounded, l10n.makeLocal, l10n.makeLocalHelp),
              option(MakeKind.beta, Icons.card_giftcard_rounded, l10n.makeBeta, l10n.makeBetaHelp),
              option(MakeKind.release, Icons.rocket_launch_outlined, l10n.makeRelease, l10n.makeReleaseHelp(base)),
              if (release) BlockedNote(l10n.makeReleaseInTab),
            ],
          ),
        ),
        _Footer(
          right: FilledButton(
            key: const ValueKey('make.next'),
            onPressed: locked || (r?.busy ?? false) ? null : () => _next(context, chosen),
            child: Text(switch (kind) {
              MakeKind.local => l10n.makeNextTarget,
              MakeKind.beta => l10n.makeNextCheck,
              MakeKind.release => l10n.makeOpenRelease,
            }),
          ),
        ),
      ],
    );
  }

  static String _short(String? sha) => sha == null ? '-' : sha.substring(0, sha.length.clamp(0, 7));
}

class _KindCard extends StatelessWidget {
  const _KindCard({
    super.key,
    required this.icon,
    required this.title,
    required this.help,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String help;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final off = onTap == null && !selected;
    final radius = BorderRadius.circular(AppRadius.tile);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: onTap != null,
        child: Material(
          color: selected ? scheme.primary.withValues(alpha: 0.12) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: selected ? scheme.primary : theme.dividerColor),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 20, color: selected ? scheme.primary : scheme.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.labelLarge?.copyWith(color: off ? theme.disabledColor : null),
                        ),
                        Text(help, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    size: 18,
                    color: selected ? scheme.primary : (off ? theme.disabledColor : scheme.onSurfaceVariant),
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

/// ②③ 실행기의 화면과 다음에 할 만한 일 하나.
class _MakeStep extends StatelessWidget {
  const _MakeStep({required this.panel, required this.dock});

  final MakePanel panel;
  final DockModule? dock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final flow = panel.flow, d = dock;
    final done = d != null && !d.busy(panel.workspace) && (flow.result?.ok ?? false);
    final thenBeta = flow.kind == MakeKind.local && d != null && panel.blocked(l10n, d, MakeKind.beta) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: d == null
              ? Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: BlockedNote(l10n.makeNoProject),
                )
              : KeyedSubtree(
                  key: ValueKey('${d.id}.${flow.kind.name}'),
                  child: d.makeView(context, panel.workspace, flow.kind),
                ),
        ),
        _Footer(
          left: TextButton.icon(
            key: const ValueKey('make.back'),
            onPressed: flow.back,
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: Text(l10n.makeBack),
          ),
          right: !done
              ? null
              : thenBeta
              ? FilledButton.tonal(
                  onPressed: () {
                    flow
                      ..setKind(MakeKind.beta)
                      ..enter(MakeKind.beta, d.id);
                  },
                  child: Text(l10n.makeThenBeta),
                )
              : flow.kind == MakeKind.beta
              ? FilledButton.tonal(onPressed: panel.onOpenRelease, child: Text(l10n.makeThenRelease))
              : null,
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({this.left, this.right});

  final Widget? left;
  final Widget? right;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
    decoration: BoxDecoration(border: Border(top: BorderSide(color: Theme.of(context).dividerColor))),
    child: Row(
      children: [
        ?left,
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Align(alignment: Alignment.centerRight, child: right)),
      ],
    ),
  );
}
