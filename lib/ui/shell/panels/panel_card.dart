// 패널과 가운데 자리의 바깥 껍질: 주색 워시·테두리·글로우가 있는 둥근 카드. 카드 사이와 창 가장자리는
// [PanelWidths.pad]·[PanelWidths.handle] 만큼 띄운다. 목록 카드(`GlassCard`, 12)보다 조금 더 둥글다(사용자 결정, 14).

import 'package:flutter/material.dart';

import '../../style/glass_card.dart';

const double panelRadius = 14;

/// 자리가 [minWidth]보다 좁아도 내용은 그 폭으로 그리고 넘는 부분을 자른다.
/// 창이 넓어지는 짧은 동안 편집기가 폭 0으로 그려지면 배치 오류가 나서 화면 전체가 누르기를 받지 못한다.
class MinWidthBox extends StatelessWidget {
  const MinWidthBox({super.key, required this.minWidth, required this.child});

  final double minWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => ClipRect(
      clipBehavior: c.maxWidth < minWidth ? Clip.hardEdge : Clip.none,
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: c.maxWidth < minWidth ? minWidth : c.maxWidth,
        maxWidth: c.maxWidth < minWidth ? minWidth : c.maxWidth,
        child: child,
      ),
    ),
  );
}

class PanelCard extends StatelessWidget {
  const PanelCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      GlassCard(radius: panelRadius, active: true, child: child);
}

/// 패널을 끄는 동안 놓일 자리.
class PanelGhost extends StatelessWidget {
  const PanelGhost({super.key, required this.isLeft});

  final bool isLeft;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return IgnorePointer(
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(panelRadius),
          border: Border.all(color: color, width: 2),
        ),
        child: Icon(isLeft ? Icons.west_rounded : Icons.east_rounded, color: color),
      ),
    );
  }
}
