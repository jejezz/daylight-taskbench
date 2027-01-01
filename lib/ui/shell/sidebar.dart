// 사이드바 (docs/SIDEBAR_LAYOUT.md §2.1): 창 가장자리에 붙은 둥근 사각형의 절반. 창에 붙는 쪽은 평평하고 안쪽 위아래만 둥글다.
// 위치는 창의 왼쪽이나 오른쪽이고, 맨 아래 ⇄ 단추나 반대쪽으로 끌어서 옮긴다 (§2.2).
// 높이는 아이콘 수만큼이고, 창이 낮아 다 들어가지 않으면 안에서 스크롤한다. 무엇을 보일지는 셸이 정하고 여기서는 그리기만 한다.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../theme/taskbench_style.dart';
import 'panels/panel_card.dart';
import 'panels/panel_layout.dart' show SidebarSide;
import 'panels/panel_widths.dart';

class SidebarItem {
  const SidebarItem({
    required this.id,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.behind = false,
    this.shortcut,
    this.alert,
    this.badge = 0,
    this.badgeLabel,
  });

  final String id;
  final IconData icon;
  final String label;

  /// 지금 보인다.
  final bool selected;

  /// 켜져 있지만 같은 쪽의 다른 탭에 가려져 있다. 테두리로 보인다.
  final bool behind;
  final VoidCallback onPressed;

  /// 툴팁 둘째 줄의 단축키.
  final String? shortcut;

  /// 확인이 필요한 일(충돌·실패). 있으면 아이콘에 빨간 느낌표를 달고 툴팁에 이 글을 보인다 (§2.5).
  final String? alert;

  /// 아이콘 위의 빨간 숫자(안 읽은 알림). 0이면 없다. [badgeLabel]은 툴팁에 보일 글.
  final int badge;
  final String? badgeLabel;
}

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.items,
    required this.side,
    required this.onSide,
    required this.onDrag,
  });

  final List<SidebarItem> items;
  final SidebarSide side;

  /// 사이드바를 이쪽으로 옮긴다.
  final ValueChanged<SidebarSide> onSide;

  /// 끄는 동안 지금 놓으면 갈 쪽. 놓거나 그만두면 null.
  final ValueChanged<SidebarSide?> onDrag;

  /// 창에 붙는 쪽은 평평하고 안쪽만 둥글다.
  static BorderRadius radiusOf(SidebarSide side) {
    const r = Radius.circular(panelRadius + 2);
    return side == SidebarSide.left ? const BorderRadius.horizontal(right: r) : const BorderRadius.horizontal(left: r);
  }

  static Border borderOf(SidebarSide side, BorderSide line) => side == SidebarSide.left
      ? Border(top: line, right: line, bottom: line)
      : Border(top: line, left: line, bottom: line);

  @override
  Widget build(BuildContext context) {
    final style = context.style;
    final line = BorderSide(color: style.border, width: style.enabled ? 1 : 2);
    final l10n = AppLocalizations.of(context);
    final radius = radiusOf(side);
    final bar = SizedBox(
      width: PanelWidths.sidebar,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [style.cardTop, style.cardBottom],
          ),
          border: borderOf(side, line),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                for (final item in items) _SidebarButton(key: ValueKey('sidebar.${item.id}'), item: item),
                SizedBox(width: 24, child: Divider(height: 1, color: style.border)),
                _SidebarButton(
                  key: const ValueKey('sidebar.side'),
                  item: SidebarItem(
                    id: 'side',
                    icon: Icons.swap_horiz_rounded,
                    label: side == SidebarSide.left ? l10n.sidebarMoveRight : l10n.sidebarMoveLeft,
                    selected: false,
                    onPressed: () => onSide(side.opposite),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return _SideDrag(onSide: onSide, onDrag: onDrag, child: bar);
  }
}

/// 사이드바를 잡고 옆으로 끄는 동작. 창의 반쪽을 넘겨 놓으면 그쪽으로 간다.
class _SideDrag extends StatefulWidget {
  const _SideDrag({required this.onSide, required this.onDrag, required this.child});

  final ValueChanged<SidebarSide> onSide;
  final ValueChanged<SidebarSide?> onDrag;
  final Widget child;

  @override
  State<_SideDrag> createState() => _SideDragState();
}

class _SideDragState extends State<_SideDrag> {
  SidebarSide? _target;

  void _move(Offset global) {
    final next = global.dx < MediaQuery.sizeOf(context).width / 2 ? SidebarSide.left : SidebarSide.right;
    if (next == _target) return;
    setState(() => _target = next);
    widget.onDrag(next);
  }

  void _end({required bool drop}) {
    final target = _target;
    if (target == null) return;
    setState(() => _target = null);
    widget.onDrag(null);
    if (drop) widget.onSide(target);
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    gestures: {
      _SideDragRecognizer: GestureRecognizerFactoryWithHandlers<_SideDragRecognizer>(
        _SideDragRecognizer.new,
        (r) => r
          ..onStart = ((d) => _move(d.globalPosition))
          ..onUpdate = ((d) => _move(d.globalPosition))
          ..onEnd = ((_) => _end(drop: true))
          ..onCancel = (() => _end(drop: false)),
      ),
    },
    child: Opacity(opacity: _target == null ? 1 : 0.5, child: widget.child),
  );
}

/// 마우스는 1px만 움직여도 끌기로 보므로, 그대로 쓰면 아이콘을 누르다 조금 흔들린 것이 클릭으로 잡히지 않는다.
/// 12px 넘게 움직여야 끌기다. 트랙패드의 두 손가락 쓸기는 끌기로 보지 않는다.
class _SideDragRecognizer extends HorizontalDragGestureRecognizer {
  _SideDragRecognizer()
    : super(supportedDevices: const {PointerDeviceKind.mouse, PointerDeviceKind.touch, PointerDeviceKind.stylus});

  @override
  bool hasSufficientGlobalDistanceToAccept(PointerDeviceKind pointerDeviceKind, double? deviceTouchSlop) =>
      globalDistanceMoved.abs() > 12;
}

/// 끄는 동안 놓일 자리를 보이는 테두리.
class SidebarGhost extends StatelessWidget {
  const SidebarGhost({super.key, required this.side, required this.height});

  final SidebarSide side;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: Container(
        width: PanelWidths.sidebar,
        height: height,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: Sidebar.radiusOf(side),
          border: Sidebar.borderOf(side, BorderSide(color: color, width: 2)),
        ),
      ),
    );
  }
}

class _SidebarButton extends StatelessWidget {
  const _SidebarButton({super.key, required this.item});

  final SidebarItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 고대비에서는 옅은 배경이 보이지 않으므로 주색으로 꽉 채운다.
    final flat = !context.style.enabled;
    return IconButton(
      tooltip: [item.label, ?item.alert, if (item.badge > 0) ?item.badgeLabel, ?item.shortcut].join('\n'),
      isSelected: item.selected,
      iconSize: 22,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(38),
        minimumSize: const Size.square(38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: item.behind ? BorderSide(color: scheme.primary.withValues(alpha: flat ? 1 : 0.5)) : BorderSide.none,
        ),
        foregroundColor: item.selected ? (flat ? scheme.onPrimary : scheme.primary) : scheme.onSurfaceVariant,
        backgroundColor: item.selected ? (flat ? scheme.primary : scheme.primary.withValues(alpha: 0.18)) : null,
      ),
      icon: item.badge > 0
          ? Badge(
              label: Text(item.badge > 99 ? '99+' : '${item.badge}', textScaler: TextScaler.noScaling),
              backgroundColor: scheme.error,
              textColor: scheme.onError,
              child: Icon(item.icon),
            )
          : item.alert == null
          ? Icon(item.icon)
          : Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(item.icon),
                const Positioned(top: -5, right: -6, child: _AlertMark()),
              ],
            ),
      onPressed: item.onPressed,
    );
  }
}

/// 빨간 느낌표. 글자 크기 설정과 상관없이 아이콘에 맞춘 크기다 — 뜻은 툴팁과 상태 막대의 글자로도 보인다.
class _AlertMark extends StatelessWidget {
  const _AlertMark();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.error,
        shape: BoxShape.circle,
        border: Border.all(color: context.style.cardTop, width: 1.5),
      ),
      child: SizedBox.square(
        dimension: 15,
        child: Icon(Icons.priority_high_rounded, size: 10, color: scheme.onError),
      ),
    );
  }
}
