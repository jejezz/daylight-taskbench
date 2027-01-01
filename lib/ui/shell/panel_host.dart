// 패널 자리 (docs/SIDEBAR_LAYOUT.md §2.3): 사이드바에서 고른 것 하나가 세로 전체를 쓴다.
// 안 보이는 패널도 위젯은 살아 있다 — 다른 메뉴를 봐도 빌드 출력이 이어지고, 탐색기의 펼친 폴더와 스크롤이 남는다.

import 'package:flutter/material.dart';

import '../../docks/dock_module.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../theme/taskbench_style.dart';
import '../../workspace/workspace.dart';
import '../style/pulse_dot.dart';
import 'panels/panel_card.dart';
import 'panels/panel_header.dart';

/// 패널이 이보다 낮아지지 않는다. 창이 너무 낮으면 칸 안이 넘치는 대신 패널이 스크롤된다.
const double _minPanelHeight = 320;

class PanelHost extends StatefulWidget {
  const PanelHost({
    super.key,
    required this.docks,
    required this.workspace,
    required this.shownDockId,
    required this.explorerShown,
    required this.explorer,
    required this.noticesShown,
    required this.notices,
    required this.onSelectDock,
  });

  /// 지금 폴더에 맞는 칸들.
  final List<DockModule> docks;
  final Workspace workspace;

  /// 고른 칸. 탐색기를 보는 동안에도 그대로다.
  final String? shownDockId;

  /// 칸 대신 탐색기를 보이는 중.
  final bool explorerShown;
  final WidgetBuilder explorer;

  /// 칸 대신 알림을 보이는 중. 보일 때만 만든다 — 있는 동안은 모두 읽은 것이 된다.
  final bool noticesShown;
  final WidgetBuilder notices;

  /// 실행기가 둘 이상일 때 머리줄 아래에서 다른 실행기를 골랐다.
  final ValueChanged<String> onSelectDock;

  @override
  State<PanelHost> createState() => _PanelHostState();
}

class _PanelHostState extends State<PanelHost> {
  /// 탐색기는 처음 열 때 만든다 (안 쓰는 사람의 폴더까지 읽지 않게). 그 뒤로는 살려 둔다.
  late bool _explorerBuilt = widget.explorerShown;

  @override
  void didUpdateWidget(PanelHost old) {
    super.didUpdateWidget(old);
    _explorerBuilt = _explorerBuilt || widget.explorerShown;
  }

  @override
  Widget build(BuildContext context) {
    final runners = [for (final d in widget.docks) if (d.isRunner) d];
    return PanelCard(
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: SizedBox(
            height: c.maxHeight < _minPanelHeight ? _minPanelHeight : c.maxHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final dock in widget.docks)
                  _Kept(
                    key: ValueKey('panel.${dock.id}'),
                    visible: !widget.explorerShown && !widget.noticesShown && dock.id == widget.shownDockId,
                    child: Column(
                      children: [
                        _DockHeader(dock: dock, workspace: widget.workspace),
                        if (dock.isRunner && runners.length > 1)
                          _RunnerPicker(
                            runners: runners,
                            workspace: widget.workspace,
                            selected: dock.id,
                            onSelect: widget.onSelectDock,
                          ),
                        Expanded(child: Builder(builder: (context) => dock.body(context, widget.workspace))),
                      ],
                    ),
                  ),
                if (_explorerBuilt)
                  _Kept(
                    key: const ValueKey('panel.explorer'),
                    visible: widget.explorerShown,
                    child: Builder(builder: widget.explorer),
                  ),
                if (widget.noticesShown) Builder(key: const ValueKey('panel.notices'), builder: widget.notices),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 안 보이는 동안 그리지 않고, 애니메이션과 키보드 포커스도 멈추지만 State 는 남긴다.
class _Kept extends StatelessWidget {
  const _Kept({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: !visible,
    child: TickerMode(
      enabled: visible,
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
