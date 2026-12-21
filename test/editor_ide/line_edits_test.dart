// 기본 편집 동작 (PLAN.md 단계 18): 줄 복제, 언어별 주석 토글, 줄로 가기 입력.

import 'package:daylight_taskbench/editor/file_language.dart';
import 'package:daylight_taskbench/editor/line_edits.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';

CodeLineEditingController _c(String text, CodeLineSelection sel) =>
    CodeLineEditingController.fromText(text)..selection = sel;

CodeLineSelection _at(int line, int offset) =>
    CodeLineSelection.collapsed(index: line, offset: offset);

void main() {
  group('줄 복제', () {
    test('아래로: 줄을 아래에 붙이고 커서는 새 줄로', () {
      final c = _c('a\nbb\nc', _at(1, 1));
      duplicateLines(c, down: true);
      expect(c.text, 'a\nbb\nbb\nc');
      expect(c.selection.extentIndex, 2);
      expect(c.selection.extentOffset, 1);
    });

    test('위로: 줄을 위에 붙이고 커서는 위쪽 줄에', () {
      final c = _c('a\nbb\nc', _at(1, 2));
      duplicateLines(c, down: false);
      expect(c.text, 'a\nbb\nbb\nc');
      expect(c.selection.extentIndex, 1);
    });

    test('여러 줄 선택을 통째로 복제하고 선택도 따라간다', () {
      final c = _c(
        'x\n1\n2\ny',
        const CodeLineSelection(baseIndex: 1, baseOffset: 0, extentIndex: 2, extentOffset: 1),
      );
      duplicateLines(c, down: true);
      expect(c.text, 'x\n1\n2\n1\n2\ny');
      expect(c.selection.baseIndex, 3);
      expect(c.selection.extentIndex, 4);
    });

    test('마지막 줄도 복제된다', () {
      final c = _c('a\nz', _at(1, 0));
      duplicateLines(c, down: true);
      expect(c.text, 'a\nz\nz');
    });

    test('실행 취소 한 번으로 되돌린다', () {
      final c = _c('a\nb', _at(0, 0));
      duplicateLines(c, down: true);
      c.undo();
      expect(c.text, 'a\nb');
    });
  });

  group('주석 토글', () {
    CodeLineEditingValue fmt(String path, String text, CodeLineSelection sel, {bool single = true}) {
      final c = _c(text, sel);
      return LanguageCommentFormatter(FileLanguage.of(path)).format(c.value, '  ', single);
    }

    String textOf(CodeLineEditingValue v) => v.codeLines.asString(TextLineBreak.lf);

    test('Dart 는 // 로 주석을 달고 다시 걷는다', () {
      final on = fmt('a.dart', '  foo();', _at(0, 3));
      expect(textOf(on), '  // foo();');
      final off = LanguageCommentFormatter(FileLanguage.of('a.dart')).format(on, '  ', true);
      expect(textOf(off), '  foo();');
    });

    test('YAML 은 #', () {
      expect(textOf(fmt('a.yaml', 'key: 1', _at(0, 0))), '# key: 1');
    });

    test('XML·AXAML 은 커서만 있어도 줄 전체를 <!-- --> 로 감싸고 다시 푼다', () {
      final lang = FileLanguage.of('a.axaml');
      final on = fmt('a.axaml', '  <Button />', _at(0, 4));
      expect(textOf(on), '  <!-- <Button /> -->');
      final off = LanguageCommentFormatter(lang).format(
        on.copyWith(selection: _at(0, 6)),
        '  ',
        true,
      );
      expect(textOf(off), '  <Button />');
    });

    test('주석이 없는 언어(JSON)는 그대로다', () {
      expect(textOf(fmt('a.json', '{"a": 1}', _at(0, 0))), '{"a": 1}');
    });
  });

  test('줄로 가기 입력', () {
    expect(parseGoToLine('42'), (42, 1));
    expect(parseGoToLine(' 42:7 '), (42, 7));
    expect(parseGoToLine('42,7'), (42, 7));
    expect(parseGoToLine('42 7'), (42, 7));
    expect(parseGoToLine(''), isNull);
    expect(parseGoToLine('0'), isNull);
    expect(parseGoToLine('abc'), isNull);
    expect(parseGoToLine('4:0'), isNull);
  });
}
