// 코드 완성 (PLAN.md 단계 21): 언어 서버가 준 후보를 지금 친 글자로 거르고, 고르면 넣는다.
// re_editor 의 자동 완성은 후보를 그 자리에서(동기로) 만들어야 해서 늦게 오는 서버 답을 보일 수 없다 — 그래서 창을 따로 띄운다.
// 키(↑↓·Enter·Tab)는 re_editor 의 자동 완성과 같은 길(편집기 위의 Actions)로 가로챈다.

import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';

import '../lsp/lsp_types.dart';
import '../theme/app_theme.dart';
import 'editor_theme.dart';

/// 낱말 글자 (식별자).
bool isWordChar(int c) =>
    (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95 || c == 36 || c > 127;

/// [line]의 [cursor] 앞에서 낱말이 시작하는 칸.
int wordStartOf(String line, int cursor) {
  var i = cursor.clamp(0, line.length);
  while (i > 0 && isWordChar(line.codeUnitAt(i - 1))) {
    i--;
  }
  return i;
}

/// 받은 후보와 그것을 물은 자리.
class CompletionModel {
  CompletionModel(this.items, {required this.line, required this.wordStart, this.isIncomplete = false});

  final List<LspCompletionItem> items;
  final int line;
  final int wordStart;
  final bool isIncomplete;

  /// [prefix](낱말 시작부터 커서까지)로 거른 후보. 앞부분이 맞는 것 → 글자가 차례로 든 것, 같은 무리 안에서는 서버의 순서(sortText).
  List<LspCompletionItem> filtered(String prefix) {
    final sorted = [...items]..sort((a, b) => (a.sortText ?? a.label).compareTo(b.sortText ?? b.label));
    if (prefix.isEmpty) return sorted;
    final p = prefix.toLowerCase();
    final exactCase = <LspCompletionItem>[];
    final starts = <LspCompletionItem>[];
    final fuzzy = <LspCompletionItem>[];
    for (final item in sorted) {
      final f = item.filter;
      if (f.startsWith(prefix)) {
        exactCase.add(item);
      } else if (f.toLowerCase().startsWith(p)) {
        starts.add(item);
      } else if (_subsequence(p, f.toLowerCase())) {
        fuzzy.add(item);
      }
    }
    return [...exactCase, ...starts, ...fuzzy];
  }

  static bool _subsequence(String q, String s) {
    var i = 0;
    for (var j = 0; j < s.length && i < q.length; j++) {
      if (s[j] == q[i]) i++;
    }
    return i == q.length;
  }
}

/// [item]을 넣을 때의 편집: [start]부터 [end]까지(그 줄의 칸)를 [text]로, 그 뒤 커서는 [start] + [cursor].
({int start, int end, String text, int cursor}) completionEdit(LspCompletionItem item, String line, int wordStart, int cursor) {
  var start = wordStart;
  var end = cursor;
  var raw = item.insertText ?? item.label;
  final edit = item.textEdit;
  if (edit != null && edit.range.start.line == edit.range.end.line) {
    raw = edit.newText;
    start = edit.range.start.character.clamp(0, line.length);
    // 서버가 범위를 정한 뒤에 더 친 글자까지 덮는다.
    end = edit.range.end.character < cursor ? cursor : edit.range.end.character.clamp(0, line.length);
  }
  // 커서 뒤에 이어지는 낱말 글자도 덮는다 (`fo|o` 에서 고르면 `foo` 가 남지 않게).
  while (end < line.length && isWordChar(line.codeUnitAt(end)) && edit == null) {
    end++;
  }
  if (item.snippet) {
    final (text, at) = expandSnippet(raw);
    return (start: start, end: end, text: text, cursor: at ?? text.length);
  }
  return (start: start, end: end, text: raw, cursor: raw.length);
}

/// 후보를 [controller]의 [line] 줄에 넣는다 (되돌리기 한 번으로 취소).
void applyCompletion(CodeLineEditingController controller, LspCompletionItem item, int line, int wordStart) {
  final sel = controller.selection;
  if (sel.extentIndex != line) return;
  final text = controller.codeLines[line].text;
  final e = completionEdit(item, text, wordStart, sel.extentOffset);
  // 여러 줄 글(스니펫)은 줄바꿈째 들어간다.
  controller.replaceSelection(
    e.text,
    CodeLineSelection(baseIndex: line, baseOffset: e.start, extentIndex: line, extentOffset: e.end),
  );
  final before = e.text.substring(0, e.cursor);
  final nl = before.lastIndexOf('\n');
  final cursorLine = line + '\n'.allMatches(before).length;
  final cursorOffset = nl < 0 ? e.start + before.length : before.length - nl - 1;
  controller.selection = CodeLineSelection.collapsed(index: cursorLine, offset: cursorOffset);
}

IconData completionIcon(int? kind) => switch (kind) {
  2 || 3 || 4 => Icons.functions_rounded, // 메서드·함수·생성자
  5 || 10 => Icons.label_outline_rounded, // 필드·속성
  6 || 12 || 21 => Icons.data_array_rounded, // 변수·값·상수
  7 || 8 || 22 || 25 => Icons.data_object_rounded, // 클래스·인터페이스·구조체·형 매개변수
  9 => Icons.inventory_2_outlined, // 모듈
  13 || 20 => Icons.format_list_bulleted_rounded, // enum·enum 멤버
  14 => Icons.key_rounded, // 키워드
  15 => Icons.content_paste_go_rounded, // snippet
  17 => Icons.insert_drive_file_outlined, // 파일
  _ => Icons.text_fields_rounded,
};

/// 완성 창. [items]·[selected]만 그리고, 고르기는 [onPick].
class CompletionPopup extends StatelessWidget {
  const CompletionPopup({super.key, required this.items, required this.selected, required this.onPick});

  final List<LspCompletionItem> items;
  final int selected;
  final ValueChanged<LspCompletionItem> onPick;

  static const width = 420.0;
  static const rowHeight = 24.0;
  static const maxRows = 9;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mono = editorTextStyle(context).copyWith(fontSize: 12.5);
    final current = selected >= 0 && selected < items.length ? items[selected] : null;
    final doc = current?.documentation?.trim();
    return Material(
      key: const ValueKey('completionPopup'),
      elevation: 6,
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: rowHeight * maxRows),
              child: _SelectedScroll(
                selected: selected,
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemExtent: rowHeight,
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final on = i == selected;
                    return InkWell(
                      onTap: () => onPick(item),
                      child: Container(
                        color: on ? scheme.secondaryContainer : null,
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                        child: Row(
                          children: [
                            Icon(completionIcon(item.kind), size: 14, color: scheme.primary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(item.label, style: mono, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            if (item.detail != null && item.detail!.isNotEmpty) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  item.detail!,
                                  textAlign: TextAlign.right,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: mono.copyWith(fontSize: 11, color: scheme.onSurfaceVariant),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (doc != null && doc.isNotEmpty) ...[
              Divider(height: 1, color: theme.dividerColor),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 120),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(cleanMarkdown(doc), style: theme.textTheme.bodySmall),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 고른 줄이 보이게 스크롤한다.
class _SelectedScroll extends StatefulWidget {
  const _SelectedScroll({required this.selected, required this.child});

  final int selected;
  final Widget child;

  @override
  State<_SelectedScroll> createState() => _SelectedScrollState();
}

class _SelectedScrollState extends State<_SelectedScroll> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(_SelectedScroll old) {
    super.didUpdateWidget(old);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final top = widget.selected * CompletionPopup.rowHeight;
      final view = _scroll.position.viewportDimension;
      if (top < _scroll.offset) {
        _scroll.jumpTo(top);
      } else if (top + CompletionPopup.rowHeight > _scroll.offset + view) {
        _scroll.jumpTo(top + CompletionPopup.rowHeight - view);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrimaryScrollController(controller: _scroll, child: widget.child);
}

/// 서버가 주는 Markdown 을 읽기 좋게: 코드 울타리(```)를 걷고, 굵게·기울임 표시를 뗀다.
String cleanMarkdown(String text) => text
    .replaceAll(RegExp(r'^```[\w-]*\s*$', multiLine: true), '')
    .replaceAllMapped(RegExp(r'\*\*([^*]+)\*\*'), (m) => m.group(1)!)
    .replaceAllMapped(RegExp(r'(?<!\w)_([^_\n]+)_(?!\w)'), (m) => m.group(1)!)
    .replaceAllMapped(RegExp(r'\\([\\`*_{}\[\]()#+\-.!])'), (m) => m.group(1)!)
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

/// 호버 창.
class HoverPopup extends StatelessWidget {
  const HoverPopup({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      key: const ValueKey('hoverPopup'),
      elevation: 6,
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 320),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: SelectableText(cleanMarkdown(text), style: editorTextStyle(context).copyWith(fontSize: 12.5)),
        ),
      ),
    );
  }
}
