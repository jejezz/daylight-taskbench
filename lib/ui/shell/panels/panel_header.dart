// 패널과 에디터의 위쪽 머리줄 (아이콘 · 이름 · 단추 · 닫기). 높이가 같아 나란한 카드의 구분선이 이어진다.

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../side_drag.dart';

const double panelHeaderHeight = 44;

/// 머리줄 아이콘 단추의 모양. 가장 좁은 탐색기(카드 196)에도 다섯 개가 들어가야 한다.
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

/// 이 아래의 [PanelHeader]가 오른쪽 끝에 보일 단추와 끌기의 동작. 패널마다 따로 넘기지 않아도 모든 머리줄이 같아진다.
class PanelActions extends InheritedWidget {
  const PanelActions({super.key, required this.onClose, this.move, required super.child});

  final VoidCallback onClose;

  /// 반대쪽으로 옮기기. 옮길 수 없으면 null.
  final PanelMove? move;

  static PanelActions? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PanelActions>();

  @override
  bool updateShouldNotify(PanelActions old) => onClose != old.onClose || move != old.move;
}

/// 패널 하나를 왼쪽이나 오른쪽으로 옮기는 방법.
class PanelMove {
  const PanelMove({required this.isLeft, required this.to, required this.onTarget});

  /// 지금 왼쪽에 있는가.
  final bool isLeft;

  /// 왼쪽(true)이나 오른쪽(false)으로 옮긴다.
  final ValueChanged<bool> to;

  /// 끄는 동안 놓일 쪽. 끝나면 null.
  final ValueChanged<bool?> onTarget;
}

/// [move]가 있으면 잡고 끌 수 있다.
class PanelDragArea extends StatelessWidget {
  const PanelDragArea({super.key, required this.move, required this.child});

  final PanelMove? move;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final move = this.move;
    if (move == null) return child;
    return SideDrag(
      onTarget: move.onTarget,
      onDrop: move.to,
      child: MouseRegion(cursor: SystemMouseCursors.grab, child: child),
    );
  }
}

/// 아래에 선이 있는 [panelHeaderHeight] 높이의 줄.
class PanelHeader extends StatelessWidget {
  const PanelHeader({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final actions = PanelActions.maybeOf(context);
    final move = actions?.move;
    final l10n = AppLocalizations.of(context);
    final header = Container(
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
          if (move != null)
            IconButton(
              tooltip: move.isLeft ? l10n.panelMoveRight : l10n.panelMoveLeft,
              style: panelHeaderButtonStyle,
              iconSize: 18,
              icon: Icon(move.isLeft ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded),
              onPressed: () => move.to(!move.isLeft),
            ),
          if (actions != null) PanelCloseButton(onPressed: actions.onClose),
        ],
      ),
    );
    return PanelDragArea(move: move, child: header);
  }
}
