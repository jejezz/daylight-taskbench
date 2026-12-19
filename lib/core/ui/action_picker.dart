// 실행 칸(Gradle·Node·Avalonia)의 동작 고르기: 한 줄로 이어 붙인 단추.

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class ActionChoice<T extends Object> {
  const ActionChoice({required this.value, required this.label, String? fullLabel, this.icon}) : fullLabel = fullLabel ?? label;

  final T value;

  /// 단추에 쓰는 짧은 이름.
  final String label;

  /// 툴팁에 보이는 전체 이름.
  final String fullLabel;

  /// 이름 앞에 붙는 작은 표시 (예: 설치가 필요함).
  final IconData? icon;
}

/// 칸마다 폭이 같아서 체크 표시는 자리가 넉넉할 때만 붙이고, 좁으면 안쪽 여백을 줄인 뒤
/// 그래도 모자란 글자만 조금 작게 그린다 (줄이 바뀌거나 잘리지 않게).
class ActionPicker<T extends Object> extends StatelessWidget {
  const ActionPicker({super.key, required this.choices, required this.selected, required this.onSelected});

  final List<ActionChoice<T>> choices;

  /// 고른 동작. [choices] 에 없으면 아무 칸도 켜지지 않는다.
  final T? selected;

  /// null 이면 꺼진 단추로 보인다 (실행 중).
  final ValueChanged<T>? onSelected;

  /// 단추 하나가 이 폭 이상 받을 수 있으면 체크 표시를 붙인다.
  static const double _checkFrom = 84;

  @override
  Widget build(BuildContext context) {
    if (choices.isEmpty) return const SizedBox.shrink();
    final current = {for (final c in choices) if (c.value == selected) c.value};
    return LayoutBuilder(
      builder: (context, constraints) {
        final roomy = constraints.maxWidth >= _checkFrom * choices.length;
        return SegmentedButton<T>(
          showSelectedIcon: roomy,
          emptySelectionAllowed: current.isEmpty,
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            padding: roomy ? null : const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: AppSpacing.xs)),
          ),
          segments: [
            for (final c in choices)
              ButtonSegment(
                value: c.value,
                tooltip: c.fullLabel,
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (c.icon != null) Icon(c.icon, size: 14),
                      Text(c.label, maxLines: 1, softWrap: false),
                    ],
                  ),
                ),
              ),
          ],
          selected: current,
          onSelectionChanged: onSelected == null ? null : (s) => onSelected!(s.first),
        );
      },
    );
  }
}
