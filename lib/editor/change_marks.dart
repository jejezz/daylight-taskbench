// 변경 표시 (PLAN.md 단계 20): 줄 번호 옆에 마지막 커밋(HEAD) 이후 바뀐 줄을 띠로 보인다 — 더한 줄 초록, 고친 줄 파랑,
// 지운 자리 빨간 삼각형. 누르면 그 덩어리의 옛 글·새 글을 보이고 되돌릴 수 있다 (VS Code 의 "변경 내용 보기").
//
// 줄 위치는 편집기가 배치 중에 알려 주므로 그리기만 다시 한다 (problem_marks.dart 와 같은 방식).

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:re_editor/re_editor.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../theme/taskbench_style.dart';
import 'editor_controller.dart';
import 'editor_tab.dart';
import 'editor_theme.dart';
import 'line_diff.dart';

class ChangeMarks extends StatelessWidget {
  const ChangeMarks({
    super.key,
    required this.indicator,
    required this.changes,
    required this.onTap,
  });

  final CodeIndicatorValueNotifier indicator;
  final ValueListenable<List<DiffHunk>> changes;
  final ValueChanged<DiffHunk> onTap;

  static const width = 6.0;

  static ({Color add, Color modify, Color delete}) colorsOf(BuildContext context) => (
    add: context.style.success,
    modify: Theme.of(context).colorScheme.primary,
    delete: Theme.of(context).colorScheme.error,
  );

  /// 눌린 높이 [dy]에 있는 덩어리.
  DiffHunk? _hunkAt(double dy) {
    final value = indicator.value;
    if (value == null) return null;
    for (final p in value.paragraphs) {
      if (dy < p.top || dy >= p.top + p.height) continue;
      for (final h in changes.value) {
        if (h.isDelete) {
          // 지운 자리는 그 줄의 위쪽 가장자리 근처.
          if (h.newStart == p.index || h.newStart == p.index + 1 && dy > p.top + p.height * 0.6) return h;
        } else if (p.index >= h.newStart && p.index < h.newStart + h.newCount) {
          return h;
        }
      }
      return null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = colorsOf(context);
    // 줄 번호 열은 높이를 느슨하게 준다 — 끝까지 채워야 어느 줄이든 누를 수 있다.
    return SizedBox(
      width: width,
      height: double.infinity,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) {
            final h = _hunkAt(d.localPosition.dy);
            if (h != null) onTap(h);
          },
          child: CustomPaint(
            key: const ValueKey('changeMarksPaint'),
            painter: _ChangesPainter(indicator: indicator, changes: changes, colors: colors),
          ),
        ),
      ),
    );
  }
}

class _ChangesPainter extends CustomPainter {
  _ChangesPainter({required this.indicator, required this.changes, required this.colors})
    : super(repaint: Listenable.merge([indicator, changes]));

  final CodeIndicatorValueNotifier indicator;
  final ValueListenable<List<DiffHunk>> changes;
  final ({Color add, Color modify, Color delete}) colors;

  @override
  void paint(Canvas canvas, Size size) {
    final value = indicator.value;
    final hunks = changes.value;
    if (value == null || hunks.isEmpty) return;
    final paint = Paint();
    for (final p in value.paragraphs) {
      for (final h in hunks) {
        if (h.isDelete) {
          if (h.newStart != p.index) continue;
          // 지운 자리: 이 줄 위쪽 경계의 작은 삼각형.
          final path = Path()
            ..moveTo(0, p.top - 4)
            ..lineTo(size.width, p.top)
            ..lineTo(0, p.top + 4)
            ..close();
          canvas.drawPath(path, paint..color = colors.delete);
        } else if (p.index >= h.newStart && p.index < h.newStart + h.newCount) {
          canvas.drawRect(
            Rect.fromLTWH(1, p.top, size.width - 2, p.height),
            paint..color = h.isAdd ? colors.add : colors.modify,
          );
        }
      }
    }
    // 파일 끝에서 지운 줄(마지막 줄 뒤): 마지막 줄 아래 경계.
    final last = value.paragraphs.isEmpty ? null : value.paragraphs.last;
    if (last != null) {
      for (final h in hunks) {
        if (h.isDelete && h.newStart == last.index + 1) {
          final y = last.top + last.height;
          final path = Path()
            ..moveTo(0, y - 4)
            ..lineTo(size.width, y)
            ..lineTo(0, y + 4)
            ..close();
          canvas.drawPath(path, paint..color = colors.delete);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_ChangesPainter old) =>
      old.indicator != indicator || old.changes != changes || old.colors != colors;
}

/// 바뀐 덩어리를 보인다: 옛 줄(−)과 새 줄(+), 되돌리기·이전·다음.
Future<void> showChangePeek(
  BuildContext context,
  EditorController controller,
  EditorTab tab,
  DiffHunk first,
) async {
  var hunk = first;
  await showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final l10n = AppLocalizations.of(context);
        final theme = Theme.of(context);
        final colors = ChangeMarks.colorsOf(context);
        final base = tab.baseLines ?? const <String>[];
        final lines = tab.controller.codeLines;
        final old = base.sublist(hunk.oldStart.clamp(0, base.length), (hunk.oldStart + hunk.oldCount).clamp(0, base.length));
        final now = [
          for (var i = hunk.newStart; i < hunk.newStart + hunk.newCount && i < lines.length; i++) lines[i].text,
        ];
        final style = editorTextStyle(context).copyWith(fontSize: 12);
        Widget row(String sign, String text, Color color) => Container(
          color: color.withValues(alpha: 0.12),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 1),
          child: Text('$sign $text', style: style, softWrap: false, overflow: TextOverflow.fade),
        );
        void move(bool forward) {
          final list = tab.changes.value;
          if (list.isEmpty) return;
          final i = list.indexOf(hunk);
          final next = list[(i < 0 ? 0 : i + (forward ? 1 : -1)) % list.length];
          controller.goTo(tab, next.newStart + 1, 1);
          setState(() => hunk = next);
        }

        final count = tab.changes.value.length;
        final at = tab.changes.value.indexOf(hunk);
        return AlertDialog(
          title: Text(
            l10n.changePeekTitle(hunk.newStart + 1, at < 0 ? 1 : at + 1, count == 0 ? 1 : count),
            style: theme.textTheme.titleSmall,
          ),
          content: SizedBox(
            width: 560,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 360),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final l in old) row('−', l, colors.delete),
                    for (final l in now) row('+', l, colors.add),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: count > 1 ? () => move(false) : null, child: Text(l10n.changePrev)),
            TextButton(onPressed: count > 1 ? () => move(true) : null, child: Text(l10n.changeNext)),
            TextButton(
              key: const ValueKey('changeRevert'),
              onPressed: () {
                controller.revertHunk(tab, hunk);
                Navigator.pop(context);
              },
              child: Text(l10n.changeRevert),
            ),
            FilledButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonClose)),
          ],
        );
      },
    ),
  );
}
