// 편집기 명령 표와 오른쪽 단추 메뉴.
//
// 편집기의 명령은 이름·키·쓸 수 있는 조건·하는 일을 [editorCommands] 한 표에 둔다. 메뉴와 우리가 거는 키([editorBindings])가
// 같은 표를 읽으므로 새 명령은 한 줄만 더하면 된다. re_editor 가 스스로 처리하는 키(복사·찾기 등)는 [EditorCommand.bind] 없이
// 글자만 적는다. 지금 쓸 수 없는 명령은 숨기지 않고 흐리게 두고 이유를 붙인다.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:re_editor/re_editor.dart';

import '../l10n/app_localizations.dart';
import 'editor_controller.dart';
import 'editor_tab.dart';
import 'line_diff.dart';
import 'line_edits.dart';
import 'navigation.dart';

/// 화면이 쥔 동작 — 명령 표는 화면(`editor_pane`)을 참조하지 않고 이것으로 받는다.
class EditorCommandActions {
  const EditorCommandActions({
    required this.goToDefinition,
    required this.rename,
    required this.showOutline,
    required this.showGoToLine,
    required this.showChange,
    this.complete,
  });

  final VoidCallback goToDefinition;
  final VoidCallback rename;
  final VoidCallback showOutline;
  final VoidCallback showGoToLine;
  final ValueChanged<DiffHunk> showChange;

  /// 완성 창 열기. 언어 서버가 없으면 null.
  final VoidCallback? complete;
}

class EditorCommand {
  const EditorCommand({
    required this.id,
    required this.label,
    required this.run,
    this.key,
    this.bind = const [],
    this.disabledReason,
  });

  final String id;
  final String label;
  final VoidCallback run;

  /// 메뉴에 적는 키.
  final SingleActivator? key;

  /// 우리가 직접 거는 키 ([editorBindings]).
  final List<SingleActivator> bind;

  /// 지금 쓸 수 없는 이유. 쓸 수 있으면 null.
  final String? disabledReason;

  bool get enabled => disabledReason == null;
}

bool get _mac => defaultTargetPlatform == TargetPlatform.macOS;

/// [line]에 걸친 바뀐 곳 (지우기만 한 곳은 그 자리의 한 줄).
DiffHunk? hunkAtLine(List<DiffHunk> hunks, int line) {
  for (final h in hunks) {
    if (line >= h.newStart && line < h.newStart + (h.newCount == 0 ? 1 : h.newCount)) return h;
  }
  return null;
}

/// 메뉴에 보이는 묶음. 묶음 사이에는 구분선을 긋는다.
List<List<EditorCommand>> editorCommands(
  AppLocalizations l10n,
  EditorController controller,
  EditorTab tab,
  EditorCommandActions actions,
) {
  final text = tab.controller;
  SingleActivator primary(LogicalKeyboardKey k, {bool shift = false}) =>
      SingleActivator(k, meta: _mac, control: !_mac, shift: shift);
  final needsFile = tab.isUntitled ? l10n.editorWhySaveFirst : null;
  final needsServer = needsFile ?? (actions.complete == null ? l10n.editorWhyNoServer : null);
  final noChanges = tab.changes.value.isEmpty ? l10n.editorWhyNoChanges : null;
  final here = hunkAtLine(tab.changes.value, text.selection.extentIndex);

  void comment() {
    final next = LanguageCommentFormatter(tab.language).format(text.value, text.options.indent, true);
    text.runRevocableOp(() => text.value = next);
  }

  return [
    [
      EditorCommand(
        id: 'definition',
        label: l10n.editorCmdDefinition,
        key: const SingleActivator(LogicalKeyboardKey.f12),
        bind: const [SingleActivator(LogicalKeyboardKey.f12)],
        disabledReason: needsFile,
        run: actions.goToDefinition,
      ),
      EditorCommand(
        id: 'rename',
        label: l10n.editorCmdRename,
        key: const SingleActivator(LogicalKeyboardKey.f2),
        disabledReason: needsServer,
        run: actions.rename,
      ),
      EditorCommand(
        id: 'complete',
        label: l10n.editorCmdComplete,
        key: const SingleActivator(LogicalKeyboardKey.space, control: true),
        disabledReason: needsServer,
        run: () => actions.complete?.call(),
      ),
    ],
    [
      EditorCommand(
        id: 'outline',
        label: l10n.editorCmdOutline,
        key: primary(LogicalKeyboardKey.period, shift: true),
        bind: [primary(LogicalKeyboardKey.period, shift: true)],
        disabledReason: needsFile,
        run: actions.showOutline,
      ),
      EditorCommand(
        id: 'companion',
        label: l10n.editorCmdCompanion,
        key: const SingleActivator(LogicalKeyboardKey.keyO, alt: true),
        bind: const [SingleActivator(LogicalKeyboardKey.keyO, alt: true)],
        disabledReason: needsFile ?? (companionCandidates(tab.path).isEmpty ? l10n.editorWhyNoCompanion : null),
        run: () => controller.openCompanion(tab),
      ),
      // 줄로 가기: VS Code 처럼 macOS 에서도 Ctrl+G (⌘G 는 "다음 찾기"로 남겨 둔다).
      EditorCommand(
        id: 'goToLine',
        label: l10n.editorCmdGoToLine,
        key: const SingleActivator(LogicalKeyboardKey.keyG, control: true),
        bind: const [SingleActivator(LogicalKeyboardKey.keyG, control: true)],
        run: actions.showGoToLine,
      ),
    ],
    [
      EditorCommand(id: 'cut', label: l10n.editorCmdCut, key: primary(LogicalKeyboardKey.keyX), run: text.cut),
      EditorCommand(id: 'copy', label: l10n.editorCmdCopy, key: primary(LogicalKeyboardKey.keyC), run: text.copy),
      EditorCommand(id: 'paste', label: l10n.editorCmdPaste, key: primary(LogicalKeyboardKey.keyV), run: text.paste),
      EditorCommand(
        id: 'selectAll',
        label: l10n.editorCmdSelectAll,
        key: primary(LogicalKeyboardKey.keyA),
        run: text.selectAll,
      ),
    ],
    [
      EditorCommand(id: 'find', label: l10n.editorCmdFind, key: primary(LogicalKeyboardKey.keyF), run: tab.find.findMode),
      EditorCommand(
        id: 'replace',
        label: l10n.editorCmdReplace,
        key: primary(LogicalKeyboardKey.keyR),
        run: tab.find.replaceMode,
      ),
    ],
    [
      EditorCommand(
        id: 'comment',
        label: l10n.editorCmdComment,
        key: primary(LogicalKeyboardKey.slash),
        disabledReason: tab.language.canComment ? null : l10n.editorWhyNoComment,
        run: comment,
      ),
      // 줄 복제 (VS Code 와 같다). re_editor 는 Alt+↑↓(줄 이동)만 쓰고 Shift 를 더한 조합은 비어 있다.
      EditorCommand(
        id: 'duplicate',
        label: l10n.editorCmdDuplicate,
        key: const SingleActivator(LogicalKeyboardKey.arrowDown, shift: true, alt: true),
        bind: const [SingleActivator(LogicalKeyboardKey.arrowDown, shift: true, alt: true)],
        run: () => duplicateLines(text, down: true),
      ),
      EditorCommand(
        id: 'duplicateUp',
        label: l10n.editorCmdDuplicateUp,
        key: const SingleActivator(LogicalKeyboardKey.arrowUp, shift: true, alt: true),
        bind: const [SingleActivator(LogicalKeyboardKey.arrowUp, shift: true, alt: true)],
        run: () => duplicateLines(text, down: false),
      ),
      EditorCommand(
        id: 'moveUp',
        label: l10n.editorCmdMoveUp,
        key: const SingleActivator(LogicalKeyboardKey.arrowUp, alt: true),
        run: text.moveSelectionLinesUp,
      ),
      EditorCommand(
        id: 'moveDown',
        label: l10n.editorCmdMoveDown,
        key: const SingleActivator(LogicalKeyboardKey.arrowDown, alt: true),
        run: text.moveSelectionLinesDown,
      ),
      EditorCommand(
        id: 'format',
        label: l10n.editorCmdFormat,
        key: const SingleActivator(LogicalKeyboardKey.keyF, shift: true, alt: true),
        bind: const [
          SingleActivator(LogicalKeyboardKey.keyF, shift: true, alt: true),
          SingleActivator(LogicalKeyboardKey.keyL, control: true, alt: true),
        ],
        disabledReason: controller.canFormat(tab) ? null : l10n.editorWhyNoFormat,
        run: controller.formatActive,
      ),
    ],
    [
      EditorCommand(
        id: 'nextChange',
        label: l10n.editorCmdNextChange,
        key: const SingleActivator(LogicalKeyboardKey.f5, alt: true),
        bind: const [SingleActivator(LogicalKeyboardKey.f5, alt: true)],
        disabledReason: noChanges,
        run: () => controller.goToChange(tab, forward: true),
      ),
      EditorCommand(
        id: 'previousChange',
        label: l10n.editorCmdPreviousChange,
        key: const SingleActivator(LogicalKeyboardKey.f5, alt: true, shift: true),
        bind: const [SingleActivator(LogicalKeyboardKey.f5, alt: true, shift: true)],
        disabledReason: noChanges,
        run: () => controller.goToChange(tab, forward: false),
      ),
      EditorCommand(
        id: 'showChange',
        label: l10n.editorCmdShowChange,
        disabledReason: noChanges ?? (here == null ? l10n.editorWhyNotChangedLine : null),
        run: () {
          if (here != null) actions.showChange(here);
        },
      ),
    ],
  ];
}

/// 표에서 우리가 거는 키만 모은다. 쓸 수 없는 명령도 건다 — 누르면 컨트롤러가 이유를 알린다(전과 같다).
Map<ShortcutActivator, VoidCallback> editorBindings(List<List<EditorCommand>> groups) => {
  for (final group in groups)
    for (final c in group)
      for (final k in c.bind) k: c.run,
};

/// 키 글자 (`⌘⇧.` · `Ctrl+Shift+.`).
String activatorLabel(SingleActivator a, {bool? mac}) {
  final m = mac ?? _mac;
  final k = a.trigger;
  final key = switch (k) {
    LogicalKeyboardKey.period => '.',
    LogicalKeyboardKey.slash => '/',
    LogicalKeyboardKey.space => 'Space',
    LogicalKeyboardKey.arrowUp => '↑',
    LogicalKeyboardKey.arrowDown => '↓',
    _ => k.keyLabel.length == 1 ? k.keyLabel.toUpperCase() : k.keyLabel,
  };
  if (m) return '${a.control ? '⌃' : ''}${a.alt ? '⌥' : ''}${a.shift ? '⇧' : ''}${a.meta ? '⌘' : ''}$key';
  return [if (a.control) 'Ctrl', if (a.alt) 'Alt', if (a.shift) 'Shift', if (a.meta) 'Win', key].join('+');
}

/// 오른쪽 단추 메뉴를 [at](화면 좌표)에 띄우고, 고른 명령을 돌려준다.
Future<EditorCommand?> showEditorMenu(BuildContext context, Offset at, List<List<EditorCommand>> groups) {
  final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final theme = Theme.of(context);
  final faint = theme.colorScheme.onSurfaceVariant;
  return showMenu<EditorCommand>(
    context: context,
    position: RelativeRect.fromRect(overlay.globalToLocal(at) & const Size(1, 1), Offset.zero & overlay.size),
    // 기본 300ms 는 굼떠 보인다 (탐색기 메뉴와 같다).
    popUpAnimationStyle: const AnimationStyle(duration: Duration(milliseconds: 60)),
    items: [
      for (final (i, group) in groups.indexed) ...[
        if (i > 0) const PopupMenuDivider(height: 6),
        for (final c in group)
          PopupMenuItem<EditorCommand>(
            key: ValueKey('editorMenu:${c.id}'),
            value: c,
            enabled: c.enabled,
            height: 28,
            child: Row(
              children: [
                Expanded(child: Text(c.label)),
                const SizedBox(width: 24),
                Text(
                  c.disabledReason ?? (c.key == null ? '' : activatorLabel(c.key!)),
                  style: theme.textTheme.bodySmall?.copyWith(color: faint),
                ),
              ],
            ),
          ),
      ],
    ],
  );
}

/// re_editor 는 데스크톱에서 오른쪽 단추를 누르면 이 컨트롤러의 [show]를 부른다. 메뉴는 스스로 닫히므로 [hide]는 할 일이 없다.
class EditorMenuController implements SelectionToolbarController {
  const EditorMenuController(this.onShow);

  final ValueChanged<Offset> onShow;

  @override
  void show({
    required BuildContext context,
    required CodeLineEditingController controller,
    required TextSelectionToolbarAnchors anchors,
    Rect? renderRect,
    required LayerLink layerLink,
    required ValueNotifier<bool> visibility,
  }) => onShow(anchors.primaryAnchor);

  @override
  void hide(BuildContext context) {}
}
