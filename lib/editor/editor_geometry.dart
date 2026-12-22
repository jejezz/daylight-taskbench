// 글 자리 ↔ 화면 자리 (PLAN.md 단계 21): 완성 창을 커서 아래에, 호버를 마우스 밑 낱말에 띄우는 데 쓴다.
// re_editor 는 이 계산을 밖에 내놓지 않아서, 편집기가 알려 주는 보이는 줄(줄 번호 열의 위치)과 글꼴로 직접 잰다.
// 줄 위치: 줄 번호 열 안의 [CodeLineRenderParagraph.top]. 칸 위치: 줄 번호 열의 오른쪽 + 안쪽 여백 − 가로 스크롤 + 앞 글자들의 폭.

import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart';

class EditorGeometry {
  EditorGeometry({
    required this.indicatorKey,
    required this.indicator,
    required this.horizontal,
    required this.textStyle,
    required this.textInset,
    required this.lineText,
  });

  /// 줄 번호 열(Row)에 단 키 — 위치와 폭을 잰다.
  final GlobalKey indicatorKey;
  final CodeIndicatorValueNotifier indicator;
  final ScrollController horizontal;
  final TextStyle textStyle;

  /// 줄 번호 열과 글 사이의 여백 (편집기의 padding.left).
  final double textInset;

  /// [index] 줄의 글.
  final String Function(int index) lineText;

  RenderBox? get _box {
    final r = indicatorKey.currentContext?.findRenderObject();
    return r is RenderBox && r.hasSize && r.attached ? r : null;
  }

  double get _scrollX => horizontal.hasClients ? horizontal.offset : 0;

  double _width(String text) {
    if (text.isEmpty) return 0;
    final p = TextPainter(text: TextSpan(text: text, style: textStyle), textDirection: TextDirection.ltr)..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  /// [index] 줄 [offset] 칸의 화면(전역) 자리 — 그 줄의 위쪽. 줄이 보이지 않으면 null. 두 번째 값은 줄 높이.
  (Offset, double)? caretAt(int index, int offset) {
    final box = _box;
    final value = indicator.value;
    if (box == null || value == null) return null;
    for (final p in value.paragraphs) {
      if (p.index != index) continue;
      final text = lineText(index);
      final x = box.size.width + textInset - _scrollX + _width(text.substring(0, offset.clamp(0, text.length)));
      return (box.localToGlobal(Offset(x, p.top)), p.height);
    }
    return null;
  }

  /// 화면(전역) 자리 [global]의 줄 번호. 보이는 줄 밖이면 null.
  int? lineAt(Offset global) {
    final box = _box;
    final value = indicator.value;
    if (box == null || value == null) return null;
    final y = box.globalToLocal(global).dy;
    for (final p in value.paragraphs) {
      if (y >= p.top && y < p.top + p.height) return p.index;
    }
    return null;
  }

  /// 화면(전역) 자리 [global]에 있는 글자의 (줄, 칸). 글 밖이면 null.
  (int, int)? positionAt(Offset global) {
    final box = _box;
    final value = indicator.value;
    if (box == null || value == null) return null;
    final local = box.globalToLocal(global);
    final x = local.dx - box.size.width - textInset + _scrollX;
    if (x < 0) return null;
    for (final p in value.paragraphs) {
      if (local.dy < p.top || local.dy >= p.top + p.height) continue;
      final text = lineText(p.index);
      if (text.isEmpty) return null;
      final painter = TextPainter(text: TextSpan(text: text, style: textStyle), textDirection: TextDirection.ltr)..layout();
      final width = painter.width;
      final pos = painter.getPositionForOffset(Offset(x, painter.height / 2));
      painter.dispose();
      if (x > width) return null; // 줄 끝 너머
      // getPositionForOffset 은 가까운 경계를 준다 — 글자 위라면 그 글자를 가리키게 왼쪽 경계로.
      var offset = pos.offset;
      if (offset > 0 && _width(text.substring(0, offset)) > x) offset--;
      return (p.index, offset.clamp(0, text.length));
    }
    return null;
  }
}
