// 패널과 가운데 자리의 바깥 껍질: 주색 워시·테두리·글로우가 있는 둥근 카드. 카드 사이와 창 가장자리는
// [PanelWidths.pad]·[PanelWidths.handle] 만큼 띄운다. 목록 카드(`GlassCard`, 12)보다 조금 더 둥글다(사용자 결정, 14).

import 'package:flutter/material.dart';

import '../../style/glass_card.dart';

const double panelRadius = 14;

class PanelCard extends StatelessWidget {
  const PanelCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      GlassCard(radius: panelRadius, active: true, child: child);
}
