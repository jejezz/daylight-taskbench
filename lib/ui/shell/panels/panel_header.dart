// 패널과 에디터의 위쪽 머리줄 (아이콘 · 이름 · 단추 · 닫기). 높이가 같아 나란한 카드의 구분선이 이어진다.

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

/// 이 아래의 [PanelHeader]가 오른쪽 끝에 보일 닫기 단추의 동작. 패널마다 따로 넘기지 않아도 모든 머리줄이 같아진다.
class PanelActions extends InheritedWidget {
  const PanelActions({super.key, required this.onClose, required super.child});

  final VoidCallback onClose;

  static PanelActions? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PanelActions>();

  @override
  bool updateShouldNotify(PanelActions old) => onClose != old.onClose;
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
      child: Row(
        children: [
          ...children,
          if (PanelActions.maybeOf(context) case final actions?) PanelCloseButton(onPressed: actions.onClose),
        ],
      ),
    );
  }
}
