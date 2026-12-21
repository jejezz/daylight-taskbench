// 줄 단위 비교 (PLAN.md 단계 20, 변경 표시의 바탕).

import 'dart:math';

import 'package:daylight_taskbench/editor/line_diff.dart';
import 'package:flutter_test/flutter_test.dart';

/// [hunks]를 [a]에 적용하면 [b]가 되는가 — 비교 결과가 맞는지 보는 기준.
List<String> _apply(List<String> a, List<String> b, List<DiffHunk> hunks) {
  final out = <String>[];
  var i = 0;
  for (final h in hunks) {
    out.addAll(a.sublist(i, h.oldStart));
    out.addAll(b.sublist(h.newStart, h.newStart + h.newCount));
    i = h.oldStart + h.oldCount;
  }
  out.addAll(a.sublist(i));
  return out;
}

void main() {
  DiffHunk h(int os, int oc, int ns, int nc) => DiffHunk(oldStart: os, oldCount: oc, newStart: ns, newCount: nc);

  test('같으면 빈 목록', () {
    expect(diffLines(['a', 'b'], ['a', 'b']), isEmpty);
  });

  test('더함·지움·고침', () {
    expect(diffLines(['a', 'c'], ['a', 'b', 'c']), [h(1, 0, 1, 1)]);
    expect(diffLines(['a', 'b', 'c'], ['a', 'c']), [h(1, 1, 1, 0)]);
    expect(diffLines(['a', 'b', 'c'], ['a', 'B', 'c']), [h(1, 1, 1, 1)]);
    final mod = diffLines(['a', 'b', 'c'], ['a', 'B', 'C', 'c'])!;
    expect(mod.single.isModify, isTrue);
  });

  test('떨어진 곳 여러 개', () {
    final a = ['1', '2', '3', '4', '5', '6', '7'];
    final b = ['1', 'x', '3', '4', '5', '7', 'y'];
    final hunks = diffLines(a, b)!;
    expect(hunks, [h(1, 1, 1, 1), h(5, 1, 5, 0), h(7, 0, 6, 1)]);
  });

  test('처음·끝', () {
    expect(diffLines(['a'], ['z', 'a']), [h(0, 0, 0, 1)]);
    expect(diffLines(['a', 'b'], ['a']), [h(1, 1, 1, 0)]);
    expect(diffLines([], ['a']), [h(0, 0, 0, 1)]);
  });

  test('CRLF 는 줄 끝을 걷어 LF 와 같게', () {
    expect(splitLines('a\r\nb\r\n'), ['a', 'b', '']);
    expect(diffLines(splitLines('a\r\nb\r\n'), splitLines('a\nb\n')), isEmpty);
  });

  test('너무 많이 바뀌면 null', () {
    final a = [for (var i = 0; i < 300; i++) 'a$i'];
    final b = [for (var i = 0; i < 300; i++) 'b$i'];
    expect(diffLines(a, b, maxEdits: 100), isNull);
    expect(diffLines(a, b), isNotNull);
  });

  test('무작위로 고친 글: 덩어리를 적용하면 새 글이 된다', () {
    final rnd = Random(7);
    for (var round = 0; round < 300; round++) {
      final a = [for (var i = 0; i < rnd.nextInt(30); i++) 'l${rnd.nextInt(6)}'];
      final b = List.of(a);
      for (var k = 0; k < rnd.nextInt(6); k++) {
        final op = rnd.nextInt(3);
        if (op == 0 || b.isEmpty) {
          b.insert(rnd.nextInt(b.length + 1), 'n${rnd.nextInt(6)}');
        } else if (op == 1) {
          b.removeAt(rnd.nextInt(b.length));
        } else {
          b[rnd.nextInt(b.length)] = 'm${rnd.nextInt(6)}';
        }
      }
      final hunks = diffLines(a, b)!;
      expect(_apply(a, b, hunks), b, reason: '$a → $b : $hunks');
      for (final x in hunks) {
        expect(x.oldCount > 0 || x.newCount > 0, isTrue);
      }
    }
  });
}
