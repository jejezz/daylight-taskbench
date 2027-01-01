// 숨는 위젯의 애니메이션을 멈춘다. 떠 있던 말풍선은 먼저 닫고, 다 사라진 뒤에 멈춘다.
// 숨기자마자 TickerMode 를 끄면 말풍선이 사라지다 만 채 다음 화면 위에 남는다 (말풍선은 숨은 위젯이 아니라 앱 맨 위에 그려진다).

import 'dart:async';

import 'package:flutter/material.dart';

class QuietWhenHidden extends StatefulWidget {
  const QuietWhenHidden({super.key, required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  State<QuietWhenHidden> createState() => _QuietWhenHiddenState();
}

class _QuietWhenHiddenState extends State<QuietWhenHidden> {
  /// 말풍선이 닫히기 시작하고(0.1초) 사라지는(0.075초) 시간보다 넉넉하게.
  static const _fade = Duration(milliseconds: 400);

  late bool _running = widget.visible;
  Timer? _stop;

  @override
  void didUpdateWidget(QuietWhenHidden old) {
    super.didUpdateWidget(old);
    if (widget.visible == old.visible) return;
    _stop?.cancel();
    _stop = null;
    if (widget.visible) {
      _running = true;
      return;
    }
    // 빌드 중에는 닫을 수 없다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.visible) Tooltip.dismissAllToolTips();
    });
    _stop = Timer(_fade, () => setState(() => _running = false));
  }

  @override
  void dispose() {
    _stop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(enabled: _running, child: widget.child);
}
