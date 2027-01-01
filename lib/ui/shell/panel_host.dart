// 패널을 두는 자리 하나 (docs/SIDEBAR_LAYOUT.md §2.3): 거기에 켠 패널 가운데 하나가 보이고, 둘 이상이면 위에 탭이 나온다.
// 안 보이는 패널도 위젯은 살아 있다 — 다른 메뉴를 봐도 빌드 출력과 원격 연결의 단계가 이어진다.

import 'package:flutter/material.dart';

import '../../docks/dock_module.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../theme/taskbench_style.dart';
import '../../workspace/workspace.dart';
import '../style/pulse_dot.dart';
import 'panels/panel_card.dart';
import 'panels/panel_header.dart';
import 'panels/panel_layout.dart' show PanelId, PanelLayout, PanelSide;
import 'panels/quiet_when_hidden.dart';

/// 패널이 이보다 낮아지지 않는다. 창이 너무 낮으면 칸 안이 넘치는 대신 패널이 스크롤된다.
const double _minPanelHeight = 320;

/// 자리에 놓을 패널 하나.
class PanelEntry {
  const PanelEntry({
    required this.id,
    required this.bodyKey,
    required this.icon,
    required this.label,
    required this.builder,
    this.keep = true,
  });

  final PanelId id;

  /// 자리를 옮겨도 State 가 남게 하는 키.
  final GlobalKey bodyKey;
  final IconData icon;

  /// 탭에 보일 짧은 이름.
  final String label;
  final WidgetBuilder builder;

  /// 안 보일 때도 살려 둔다. 알림은 보일 때만 만든다 — 있는 동안은 모두 읽은 것이 된다.
  final bool keep;
}

class PanelHost extends StatelessWidget {
  const PanelHost({super.key, required this.side, required this.panels, required this.entries, this.onMoveTarget});

  final PanelSide side;
  final PanelLayout panels;

  /// 여기에 놓인 패널들 (탭 순서). 끈 것도 살려 둘 것이면 들어 있다.
  final List<PanelEntry> entries;

  /// 패널을 끄는 동안 놓일 쪽. 끝나면 null.
  final ValueChanged<PanelSide?>? onMoveTarget;

  static PanelSide _sideOf(bool left) => left ? PanelSide.left : PanelSide.right;

  PanelMove? _moveOf(PanelId id) => !panels.canMove(id)
      ? null
      : PanelMove(
          isLeft: side == PanelSide.left,
          to: (left) => panels.move(id, _sideOf(left)),
          onTarget: (left) => onMoveTarget?.call(left == null ? null : _sideOf(left)),
        );

  @override
  Widget build(BuildContext context) {
    final front = panels.front(side);
    final tabs = [for (final e in entries) if (panels.isOpen(e.id)) e];
    return PanelFrame(
      child: Column(
        children: [
          if (tabs.length > 1) _PanelTabs(tabs: tabs, front: front, onSelect: panels.show, moveOf: _moveOf),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final e in entries)
                  if (e.keep || e.id == front)
                    Kept(
                      key: e.bodyKey,
                      visible: e.id == front,
                      child: PanelActions(
                        onClose: () => panels.close(e.id),
                        move: _moveOf(e.id),
                        child: Builder(builder: e.builder),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 같은 자리에 켠 패널들의 탭. 폭을 똑같이 나누고, 좁으면 이름을 줄인다.
class _PanelTabs extends StatelessWidget {
  const _PanelTabs({required this.tabs, required this.front, required this.onSelect, required this.moveOf});

  final PanelMove? Function(PanelId id) moveOf;
  final List<PanelEntry> tabs;
  final PanelId? front;
  final ValueChanged<PanelId> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      height: 34,
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: theme.dividerColor))),
      child: Row(
        children: [
          for (final t in tabs)
            Expanded(
              child: Semantics(
                selected: t.id == front,
                button: true,
                child: PanelDragArea(
                  move: moveOf(t.id),
                  child: Tooltip(
                    message: t.label,
                    child: InkWell(
                      key: ValueKey('panelTab.${t.id.name}'),
                      onTap: () => onSelect(t.id),
                      child: Container(
                        height: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                        decoration: t.id == front
                            ? BoxDecoration(border: Border(bottom: BorderSide(color: scheme.primary, width: 2)))
                            : null,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(t.icon, size: 15, color: t.id == front ? scheme.primary : scheme.onSurfaceVariant),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                t.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: t.id == front ? scheme.primary : scheme.onSurfaceVariant,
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
            ),
        ],
      ),
    );
  }
}

/// Git 이나 Runner 패널. 실행기가 둘 이상이면 머리줄 아래에서 고르고, 안 고른 것도 살아 있다.
class DockGroup extends StatelessWidget {
  const DockGroup({
    super.key,
    required this.docks,
    required this.workspace,
    required this.shownId,
    required this.onSelect,
  });

  final List<DockModule> docks;
  final Workspace workspace;
  final String? shownId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final runners = [for (final d in docks) if (d.isRunner) d];
    return Stack(
      fit: StackFit.expand,
      children: [
        for (final dock in docks)
          Kept(
            key: ValueKey('panel.${dock.id}'),
            visible: dock.id == shownId,
            child: Column(
              children: [
                _DockHeader(dock: dock, workspace: workspace),
                if (dock.isRunner && runners.length > 1)
                  _RunnerPicker(runners: runners, workspace: workspace, selected: dock.id, onSelect: onSelect),
                Expanded(child: Builder(builder: (context) => dock.body(context, workspace))),
              ],
            ),
          ),
      ],
    );
  }
}

/// 패널과 탐색기의 카드. 창이 너무 낮으면 안이 스크롤된다.
class PanelFrame extends StatelessWidget {
  const PanelFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => PanelCard(
    child: LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: SizedBox(height: c.maxHeight < _minPanelHeight ? _minPanelHeight : c.maxHeight, child: child),
      ),
    ),
  );
}

/// 안 보이는 동안 그리지 않고, 애니메이션과 키보드 포커스도 멈추지만 State 는 남긴다.
class Kept extends StatelessWidget {
  const Kept({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: !visible,
    child: QuietWhenHidden(
      visible: visible,
      child: ExcludeFocus(excluding: !visible, child: child),
    ),
  );
}

/// 칸 이름과 한 줄 요약("커밋 2개 올리기", "빌드 중"), 상태 점.
class _DockHeader extends StatelessWidget {
  const _DockHeader({required this.dock, required this.workspace});

  final DockModule dock;
  final Workspace workspace;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PanelHeader(
      children: [
        Icon(dock.icon, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: AppSpacing.sm),
        Text(dock.title(AppLocalizations.of(context)), style: theme.textTheme.titleSmall),
        const SizedBox(width: AppSpacing.sm),
        // 좁은 창에서 요약이 길면 넘치는 대신 줄어든다.
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: dock.summary(context, workspace),
            ),
          ),
        ),
        ..._moodDot(context, dock, workspace),
      ],
    );
  }
}

List<Widget> _moodDot(BuildContext context, DockModule dock, Workspace workspace) {
  final mood = dock.mood(workspace);
  final busy = dock.busy(workspace);
  if (mood == TaskbenchMood.idle && !busy) return const [];
  final shown = busy && mood == TaskbenchMood.idle ? TaskbenchMood.working : mood;
  return [
    const SizedBox(width: AppSpacing.sm),
    PulseDot(color: context.style.moodColor(shown), pulsing: busy),
  ];
}

/// 한 폴더에 실행기가 둘 이상일 때(예: Flutter + Gradle) 볼 것을 고르는 줄.
class _RunnerPicker extends StatelessWidget {
  const _RunnerPicker({
    required this.runners,
    required this.workspace,
    required this.selected,
    required this.onSelect,
  });

  final List<DockModule> runners;
  final Workspace workspace;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final r in runners)
              ChoiceChip(
                visualDensity: VisualDensity.compact,
                showCheckmark: false,
                selected: r.id == selected,
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Text(r.title(l10n)), ..._moodDot(context, r, workspace)],
                ),
                onSelected: (_) => onSelect(r.id),
              ),
          ],
        ),
      ),
    );
  }
}
