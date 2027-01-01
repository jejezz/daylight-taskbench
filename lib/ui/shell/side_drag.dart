// 잡고 옆으로 끌어 왼쪽이나 오른쪽에 놓는 동작 (docs/SIDEBAR_LAYOUT.md §2.2·§2.3). 사이드바, 패널 머리줄, 탭이 같이 쓴다.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// 창의 왼쪽 반에 놓으면 왼쪽, 오른쪽 반에 놓으면 오른쪽이다.
class SideDrag extends StatefulWidget {
  const SideDrag({super.key, required this.onTarget, required this.onDrop, required this.child});

  /// 끄는 동안 지금 놓으면 왼쪽인지. 놓거나 그만두면 null.
  final ValueChanged<bool?> onTarget;

  /// 놓았다. 왼쪽이면 true.
  final ValueChanged<bool> onDrop;
  final Widget child;

  @override
  State<SideDrag> createState() => _SideDragState();
}

class _SideDragState extends State<SideDrag> {
  bool? _left;

  void _move(Offset global) {
    // 패널 안의 MediaQuery 는 창이 아니라 패널의 크기다.
    final view = View.of(context);
    final next = global.dx < view.physicalSize.width / view.devicePixelRatio / 2;
    if (next == _left) return;
    setState(() => _left = next);
    widget.onTarget(next);
  }

  void _end({required bool drop}) {
    final left = _left;
    if (left == null) return;
    setState(() => _left = null);
    widget.onTarget(null);
    if (drop) widget.onDrop(left);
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
    child: Opacity(opacity: _left == null ? 1 : 0.5, child: widget.child),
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
