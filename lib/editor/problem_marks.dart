// 줄 번호 옆의 문제 표시 (PLAN.md 단계 19): 문제가 있는 줄에 등급 색의 점을 찍고, 마우스를 올리면 문구를 보인다.
//
// 줄 위치는 편집기가 알려 주는 보이는 줄들(접힌 구간 포함)을 그대로 쓴다. 편집기는 그 값을 **배치(layout) 중에** 바꾸므로
// 위젯을 다시 짓지 않고 그리기만 다시 한다 (indent_guides.dart 와 같은 방식 — 배치 중에는 setState 를 할 수 없다).
// 마우스를 올린 줄은 그때 위치에서 찾는다.

import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';

import '../problems/problems_controller.dart';
import '../theme/taskbench_style.dart';

class ProblemMarks extends StatefulWidget {
  const ProblemMarks({
    super.key,
    required this.indicator,
    required this.diagnostics,
  });

  final CodeIndicatorValueNotifier indicator;

  /// 이 파일의 문제.
  final List<Diagnostic> diagnostics;

  static const width = 12.0;

  /// 등급 색: 오류 → error, 경고 → 상태색 warning, 정보 → primary.
  static Color colorOf(BuildContext context, Severity s) => switch (s) {
    Severity.error => Theme.of(context).colorScheme.error,
    Severity.warning => context.style.warning,
    Severity.info => Theme.of(context).colorScheme.primary,
  };

  @override
  State<ProblemMarks> createState() => _ProblemMarksState();
}

class _ProblemMarksState extends State<ProblemMarks> {
  /// 마우스가 올라간 줄 (1부터)과 그 줄의 위치. 문제가 없는 줄이면 null.
  (int, double, double)? _hover;

  Map<int, List<Diagnostic>> get _byLine {
    final byLine = <int, List<Diagnostic>>{};
    for (final d in widget.diagnostics) {
      (byLine[d.line] ??= []).add(d);
    }
    for (final list in byLine.values) {
      list.sort((a, b) => a.severity.index - b.severity.index);
    }
    return byLine;
  }

  void _onHover(Offset local, Map<int, List<Diagnostic>> byLine) {
    final value = widget.indicator.value;
    (int, double, double)? hit;
    if (value != null) {
      for (final p in value.paragraphs) {
        if (local.dy >= p.top && local.dy < p.top + p.height) {
          if (byLine.containsKey(p.index + 1)) hit = (p.index + 1, p.top, p.height);
          break;
        }
      }
    }
    if (hit != _hover) setState(() => _hover = hit);
  }

  @override
  Widget build(BuildContext context) {
    final byLine = _byLine;
    final colors = {for (final s in Severity.values) s: ProblemMarks.colorOf(context, s)};
    final hover = _hover;
    final list = hover == null ? null : byLine[hover.$1];
    return SizedBox(
      width: ProblemMarks.width,
      child: MouseRegion(
        onHover: (e) => _onHover(e.localPosition, byLine),
        onExit: (_) {
          if (_hover != null) setState(() => _hover = null);
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                key: const ValueKey('problemMarksPaint'),
                painter: _MarksPainter(
                  indicator: widget.indicator,
                  worst: {for (final e in byLine.entries) e.key: e.value.first.severity},
                  colors: colors,
                ),
              ),
            ),
            if (hover != null && list != null)
              Positioned(
                top: hover.$2,
                height: hover.$3,
                left: 0,
                right: 0,
                child: Tooltip(
                  message: [
                    for (final d in list) d.code == null ? d.message : '${d.message} (${d.code})',
                  ].join('\n'),
                  waitDuration: Duration.zero,
                  child: const SizedBox.expand(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MarksPainter extends CustomPainter {
  _MarksPainter({
    required this.indicator,
    required this.worst,
    required this.colors,
  }) : super(repaint: indicator);

  final CodeIndicatorValueNotifier indicator;

  /// 줄(1부터) → 그 줄에서 가장 무거운 등급.
  final Map<int, Severity> worst;
  final Map<Severity, Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final value = indicator.value;
    if (value == null || worst.isEmpty) return;
    final paint = Paint();
    for (final p in value.paragraphs) {
      final s = worst[p.index + 1];
      if (s == null) continue;
      canvas.drawCircle(
        Offset(size.width / 2, p.top + p.height / 2),
        3.5,
        paint..color = colors[s]!,
      );
    }
  }

  @override
  bool shouldRepaint(_MarksPainter old) =>
      old.indicator != indicator || !_sameMap(old.worst, worst) || !_sameMap(old.colors, colors);

  static bool _sameMap<K, V>(Map<K, V> a, Map<K, V> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
