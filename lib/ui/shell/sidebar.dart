// 사이드바 (docs/SIDEBAR_LAYOUT.md §2.1): 창 가장자리에 붙은 둥근 사각형의 절반. 창에 붙는 쪽은 평평하고 안쪽 위아래만 둥글다.
// 높이는 아이콘 수만큼이고, 창이 낮아 다 들어가지 않으면 안에서 스크롤한다. 무엇을 보일지는 셸이 정하고 여기서는 그리기만 한다.

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../theme/taskbench_style.dart';
import 'panels/panel_card.dart';
import 'panels/panel_widths.dart';

class SidebarItem {
  const SidebarItem({
    required this.id,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.shortcut,
    this.alert,
  });

  final String id;
  final IconData icon;
  final String label;

  /// 지금 보이는 패널이거나, 켜져 있는 에디터 / 터미널.
  final bool selected;
  final VoidCallback onPressed;

  /// 툴팁 둘째 줄의 단축키.
  final String? shortcut;

  /// 확인이 필요한 일(충돌·실패). 있으면 아이콘에 빨간 느낌표를 달고 툴팁에 이 글을 보인다 (§2.5).
  final String? alert;
}

class Sidebar extends StatelessWidget {
  const Sidebar({super.key, required this.items});

  final List<SidebarItem> items;

  static const _radius = BorderRadius.horizontal(right: Radius.circular(panelRadius + 2));

  @override
  Widget build(BuildContext context) {
    final style = context.style;
    final line = BorderSide(color: style.border, width: style.enabled ? 1 : 2);
    return SizedBox(
      width: PanelWidths.sidebar,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: _radius,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [style.cardTop, style.cardBottom],
          ),
          border: Border(top: line, right: line, bottom: line),
        ),
        child: ClipRRect(
          borderRadius: _radius,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [for (final item in items) _SidebarButton(key: ValueKey('sidebar.${item.id}'), item: item)],
            ),
          ),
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
      tooltip: [item.label, ?item.alert, ?item.shortcut].join('\n'),
      isSelected: item.selected,
      iconSize: 22,
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(38),
        minimumSize: const Size.square(38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        foregroundColor: item.selected ? (flat ? scheme.onPrimary : scheme.primary) : scheme.onSurfaceVariant,
        backgroundColor: item.selected ? (flat ? scheme.primary : scheme.primary.withValues(alpha: 0.18)) : null,
      ),
      icon: item.alert == null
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
