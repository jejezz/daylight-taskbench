// 패널과 가운데 자리의 위쪽 머리줄 (칸 이름 · 탐색기 제목 · 에디터/터미널 전환). 높이가 같아 나란한 카드의 구분선이 이어진다.

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

const double panelHeaderHeight = 44;

/// 머리줄 아이콘 단추의 모양. 가장 좁은 탐색기(160px)에도 네 개가 들어가야 한다.
final panelHeaderButtonStyle = IconButton.styleFrom(
  minimumSize: const Size.square(28),
  fixedSize: const Size.square(28),
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

/// 패널 머리줄 오른쪽 끝의 닫기(x) 단추 — 패널을 그 자리에서 바로 끈다 (§1.13).
class PanelCloseButton extends StatelessWidget {
  const PanelCloseButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppLocalizations.of(context).panelClose,
      style: panelHeaderButtonStyle,
      iconSize: 18,
      icon: const Icon(Icons.close_rounded),
      onPressed: onPressed,
    );
  }
}

/// 아래에 선이 있는 [panelHeaderHeight] 높이의 줄.
class PanelHeader extends StatelessWidget {
  const PanelHeader({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: panelHeaderHeight,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(children: children),
    );
  }
}
