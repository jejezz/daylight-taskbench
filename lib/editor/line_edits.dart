// 기본 편집 동작 (PLAN.md 단계 18): 언어별 주석 토글, 줄 복제, "줄로 가기" 입력 해석.
// 줄 이동(Alt+↑↓)·줄 삭제·들여쓰기·괄호 자동 닫기는 re_editor 포크가 이미 한다 — 여기에는 없던 것만 둔다.

import 'package:re_editor/re_editor.dart';

import 'file_language.dart';

/// ⌘/Ctrl+/ (한 줄 주석)와 ⌘/Ctrl+Shift+/ (여러 줄 주석)를 [language]의 기호로 한다.
///
/// 한 줄 주석이 없는 언어(XML·AXAML·CSS·Markdown)는 ⌘/ 도 여러 줄 주석으로 하되, 고른 줄 전체(들여쓰기 뒤부터 줄 끝까지)를
/// 감싼다 — 커서만 있는 자리에 빈 `<!--  -->`를 넣지 않게. 여러 줄 주석이 없는 언어는 ⌘⇧/ 도 한 줄 주석으로 한다.
class LanguageCommentFormatter implements CodeCommentFormatter {
  LanguageCommentFormatter(this.language);

  final FileLanguage language;

  @override
  CodeLineEditingValue format(
    CodeLineEditingValue value,
    String indent,
    bool single,
  ) {
    final line = language.lineComment;
    final block = language.blockComment;
    if (line != null && (single || block == null)) {
      return DefaultCodeCommentFormatter(
        singleLinePrefix: line,
      ).format(value, indent, true);
    }
    if (block == null) return value;
    if (!single && !value.selection.isCollapsed) {
      // 고른 글만 감싼다 (re_editor 의 기본 동작).
      return DefaultCodeCommentFormatter(
        multiLinePrefix: block.$1,
        multiLineSuffix: block.$2,
      ).format(value, indent, false);
    }
    return _toggleBlockOverLines(value, block.$1, block.$2);
  }
}

/// 고른 줄 전체를 [open]·[close]로 감싸거나, 이미 감싸져 있으면 푼다. 첫 줄은 들여쓰기 뒤, 끝 줄은 끝 공백 앞에 붙인다.
CodeLineEditingValue _toggleBlockOverLines(
  CodeLineEditingValue value,
  String open,
  String close,
) {
  final s = value.selection;
  final lines = value.codeLines;
  final start = s.startIndex;
  final end = s.endIndex;
  final first = lines[start].text;
  final indent = first.length - first.trimLeft().length;
  final lastTrimmed = lines[end].text.trimRight();
  final commented =
      first.startsWith(open, indent) && lastTrimmed.endsWith(close);
  final texts = [for (var i = start; i <= end; i++) lines[i].text];
  var shift = 0; // 첫 줄에서 커서가 움직인 만큼
  if (commented) {
    var body = texts.first.substring(indent + open.length);
    var removed = open.length;
    if (body.startsWith(' ')) {
      body = body.substring(1);
      removed++;
    }
    texts.first = texts.first.substring(0, indent) + body;
    shift = -removed;
    var last = texts.last.trimRight();
    final tail = texts.last.substring(last.length);
    last = last.substring(0, last.length - close.length);
    if (last.endsWith(' ')) last = last.substring(0, last.length - 1);
    texts.last = last + tail;
  } else {
    texts.first = '${texts.first.substring(0, indent)}$open ${texts.first.substring(indent)}';
    shift = open.length + 1;
    final last = texts.last.trimRight();
    texts.last = '$last $close${texts.last.substring(last.length)}';
  }
  final next = CodeLines.of([
    for (var i = 0; i < lines.length; i++)
      i < start || i > end ? lines[i] : lines[i].copyWith(text: texts[i - start]),
  ]);
  int clampOffset(int index, int offset, bool onFirst) {
    final o = onFirst && offset > indent ? offset + shift : offset;
    return o.clamp(0, next[index].text.length);
  }

  return value.copyWith(
    codeLines: next,
    selection: s.copyWith(
      baseOffset: clampOffset(s.baseIndex, s.baseOffset, s.baseIndex == start),
      extentOffset: clampOffset(s.extentIndex, s.extentOffset, s.extentIndex == start),
    ),
  );
}

/// 고른 줄(커서가 있는 줄)을 복제한다. [down]이면 아래에 붙이고 커서는 새 줄로 따라가며, 아니면 위에 붙이고 커서는 위쪽 줄에
/// 남는다 (VS Code 의 Shift+Alt+↓/↑). 실행 취소 한 번으로 되돌린다.
void duplicateLines(CodeLineEditingController controller, {required bool down}) {
  final s = controller.selection;
  final lines = controller.codeLines;
  final start = s.startIndex;
  final end = s.endIndex;
  final block = [for (var i = start; i <= end; i++) lines[i].text].join('\n');
  final count = end - start + 1;
  if (down) {
    final endLength = lines[end].text.length;
    controller.replaceSelection(
      '\n$block',
      CodeLineSelection.collapsed(index: end, offset: endLength),
    );
    controller.selection = s.copyWith(
      baseIndex: s.baseIndex + count,
      extentIndex: s.extentIndex + count,
    );
  } else {
    controller.replaceSelection(
      '$block\n',
      CodeLineSelection.collapsed(index: start, offset: 0),
    );
    controller.selection = s;
  }
  controller.makeCursorVisible();
}

/// "줄로 가기" 입력을 (줄, 칸)으로 읽는다. `12`, `12:5`, `12,5`, `12 5`를 받는다(1부터). 칸이 없으면 1.
/// 숫자가 아니거나 1보다 작으면 null.
(int, int)? parseGoToLine(String input) {
  final m = RegExp(r'^\s*(\d+)\s*(?:[:,\s]\s*(\d+))?\s*$').firstMatch(input);
  if (m == null) return null;
  final line = int.parse(m.group(1)!);
  final column = m.group(2) == null ? 1 : int.parse(m.group(2)!);
  if (line < 1 || column < 1) return null;
  return (line, column);
}
