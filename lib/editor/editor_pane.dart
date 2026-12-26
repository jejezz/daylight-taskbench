// 탭 줄 + 도구 줄 + 편집 영역 (daylight-workbench 의 ui/editor_pane.dart 를 줄여 옮겼다).
// [Taskbench에서 달라진 곳] 아이콘은 `Icons.x`, 색은 ColorScheme·TaskbenchStyle. 문제 표시(단계 19), 변경 표시·정의로 이동·
// 개요·짝 파일(단계 20)을 더했다.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:re_editor/re_editor.dart';

import '../explorer/file_icons.dart';
import '../explorer/project_files.dart';
import '../explorer/quick_open.dart';
import '../explorer/file_kind.dart';
import '../l10n/app_localizations.dart';
import '../problems/problems_controller.dart';
import '../theme/app_theme.dart';
import '../theme/taskbench_style.dart';
import '../lsp/lsp_manager.dart';
import '../lsp/lsp_types.dart';
import 'change_marks.dart';
import 'completion.dart';
import 'dart_chunk_analyzer.dart';
import 'editor_commands.dart';
import 'editor_controller.dart';
import 'editor_geometry.dart';
import 'editor_tab.dart';
import 'line_diff.dart';
import 'editor_theme.dart';
import 'editor_zoom.dart';
import 'editor_settings.dart';
import 'find_panel.dart';
import 'fold_plan.dart';
import 'indent_guides.dart';
import 'line_edits.dart';
import 'navigation.dart';
import 'problem_marks.dart';
import 'symbols.dart';
import 'markdown_view.dart';

class EditorPane extends StatelessWidget {
  const EditorPane({super.key, required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tab = controller.activeTab;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.tabs.isNotEmpty) ...[
          _TabBar(controller: controller),
          const Divider(height: 1),
        ],
        if (tab != null && tab.external != ExternalChange.none)
          _ExternalBanner(controller: controller, tab: tab),
        if (tab != null) ...[
          _Toolbar(controller: controller, tab: tab),
          const Divider(height: 1),
        ],
        Expanded(
          child: tab == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      l10n.editorOpenFromExplorer,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : CallbackShortcuts(
                  bindings: {
                    const SingleActivator(
                      LogicalKeyboardKey.keyS,
                      control: true,
                    ): () =>
                        controller.save(tab),
                    const SingleActivator(
                      LogicalKeyboardKey.keyS,
                      meta: true,
                    ): () =>
                        controller.save(tab),
                    ..._zoomBindings(EditorZoomScope.maybeOf(context)),
                    // 나머지 키는 명령 표에서 온다 (오른쪽 단추 메뉴와 같은 표).
                    ...editorBindings(editorCommands(l10n, controller, tab, _commandActions(context, controller, tab))),
                  },
                  child: tab.language.isMarkdown && tab.preview
                      ? MarkdownView(
                          key: ValueKey('${tab.id}#preview'),
                          text: tab.controller.text,
                          baseDir: tab.path.isEmpty
                              ? ''
                              : tab.path.substring(
                                  0,
                                  tab.path.lastIndexOf(RegExp(r'[/\\]')),
                                ),
                        )
                      : _CodeView(
                          key: ValueKey(tab.id),
                          controller: controller,
                          tab: tab,
                          onSave: () => controller.save(tab),
                          onChangeTap: (h) => showChangePeek(context, controller, tab, h),
                          onDefinitionClick: () => goToDefinition(context, controller, tab),
                        ),
                ),
        ),
      ],
    );
  }
}

bool get _mac => defaultTargetPlatform == TargetPlatform.macOS;

/// 개요 단축키 글자.
String get outlineShortcutLabel => _mac ? '⌘⇧.' : 'Ctrl+Shift+.';

/// 명령 표에 넘길 화면 동작. [complete]는 언어 서버가 있을 때만 준다.
EditorCommandActions _commandActions(
  BuildContext context,
  EditorController controller,
  EditorTab tab, {
  VoidCallback? complete,
}) => EditorCommandActions(
  goToDefinition: () => goToDefinition(context, controller, tab),
  rename: () => showRename(context, controller, tab),
  showOutline: () => showOutline(context, controller, tab),
  showGoToLine: () => showGoToLine(context, controller, tab),
  showChange: (h) => showChangePeek(context, controller, tab, h),
  complete: complete,
);

/// 커서 자리의 정의로 간다 (F12·⌘/Ctrl+클릭). 여러 곳이면 고르게 한다.
Future<void> goToDefinition(BuildContext context, EditorController controller, EditorTab tab) async {
  if (tab.isUntitled) return;
  final sel = tab.controller.selection;
  final line = tab.controller.codeLines[sel.extentIndex].text;
  final word = wordAt(line, sel.extentOffset) ?? '';
  final targets = await controller.definitionsAt(tab);
  if (targets.isEmpty || !context.mounted) return;
  if (targets.length == 1) {
    final t = targets.single;
    await controller.openAt(t.path, t.line, t.column);
    return;
  }
  final root = controller.rootOf?.call();
  final picked = await showDialog<NavTarget>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return SimpleDialog(
        title: Text(l10n.editorDefinitionsTitle(word, targets.length)),
        children: [
          for (final t in targets.take(50))
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, t),
              child: Text(
                '${root != null && t.path.startsWith(root) ? t.path.substring(root.length + 1) : t.path}:${t.line}',
                style: AppFonts.mono.copyWith(fontSize: 12),
              ),
            ),
        ],
      );
    },
  );
  if (picked != null) await controller.openAt(picked.path, picked.line, picked.column);
}

/// 파일 개요 (⌘/Ctrl+Shift+.): 빠른 열기를 `@`(이 파일의 심볼)로 연다. `#`로 프로젝트 심볼도 찾는다.
Future<void> showOutline(BuildContext context, EditorController controller, EditorTab tab) async {
  if (tab.isUntitled) return;
  final root = controller.rootOf?.call();
  final index = controller.symbols;
  final pick = await showQuickOpenAt(
    context,
    root: root ?? '',
    files: root == null ? Future.value(const <String>[]) : listProjectFiles(root),
    currentPath: tab.path,
    currentSymbols: () => extractSymbols(tab.controller.text, tab.language.id),
    projectSymbols: root == null || index == null ? null : () => index.symbols(root),
    initial: '@',
  );
  if (pick == null) return;
  if (pick.line > 0) {
    await controller.openAt(pick.path, pick.line, pick.column);
  } else {
    await controller.openFile(pick.path);
  }
}

/// 글자 크기 단축키: Ctrl(macOS는 Cmd)+`+`/`=`, `-`, `0`. 숫자패드 `+`/`-`도 받는다.
Map<ShortcutActivator, VoidCallback> _zoomBindings(EditorZoom? zoom) {
  if (zoom == null) return const {};
  return {
    for (final ctrl in [true, false]) ...{
      SingleActivator(LogicalKeyboardKey.equal, control: ctrl, meta: !ctrl):
          zoom.zoomIn,
      SingleActivator(
        LogicalKeyboardKey.equal,
        control: ctrl,
        meta: !ctrl,
        shift: true,
      ): zoom.zoomIn,
      SingleActivator(LogicalKeyboardKey.numpadAdd, control: ctrl, meta: !ctrl):
          zoom.zoomIn,
      SingleActivator(LogicalKeyboardKey.minus, control: ctrl, meta: !ctrl):
          zoom.zoomOut,
      SingleActivator(
        LogicalKeyboardKey.numpadSubtract,
        control: ctrl,
        meta: !ctrl,
      ): zoom.zoomOut,
      SingleActivator(LogicalKeyboardKey.digit0, control: ctrl, meta: !ctrl):
          zoom.reset,
    },
  };
}

/// 열린 파일이 디스크에서 바뀌었을 때, 수정 중인 탭에서 어떻게 할지 고르게 한다.
class _ExternalBanner extends StatelessWidget {
  const _ExternalBanner({required this.controller, required this.tab});

  final EditorController controller;
  final EditorTab tab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final warning = context.style.warning;
    final deleted = tab.external == ExternalChange.deleted;
    return Container(
      color: warning.withValues(alpha: 0.14),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              deleted ? l10n.editorFileGone : l10n.editorFileChanged,
              style: theme.textTheme.bodySmall,
            ),
          ),
          if (deleted) ...[
            TextButton(
              onPressed: () =>
                  controller.closeTab(controller.tabs.indexOf(tab)),
              child: Text(l10n.editorCloseTab),
            ),
            TextButton(
              onPressed: () => controller.keepMine(tab),
              child: Text(l10n.editorLeaveAsIs),
            ),
          ] else ...[
            TextButton(
              onPressed: () => controller.reloadFromDisk(tab),
              child: Text(l10n.editorReloadDiscard),
            ),
            TextButton(
              onPressed: () => controller.keepMine(tab),
              child: Text(l10n.editorKeepMine),
            ),
          ],
        ],
      ),
    );
  }
}

/// 편집기 단축키. re_editor 기본값에서 바꾸기만 `Ctrl/⌘+R`로 바꾼다(기본은 `Ctrl/⌘+Alt+F`).
/// 터미널에서는 `Ctrl+R`이 셸의 기록 검색이라, 앱 전체 단축키가 아니라 편집기 안에서만 쓴다.
class EditorShortcuts extends CodeShortcutsActivatorsBuilder {
  const EditorShortcuts();

  static const _defaults = DefaultCodeShortcutsActivatorsBuilder();

  @override
  List<ShortcutActivator>? build(CodeShortcutType type) {
    if (type != CodeShortcutType.replace) return _defaults.build(type);
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return [SingleActivator(LogicalKeyboardKey.keyR, control: !mac, meta: mac)];
  }
}

class _CodeView extends StatefulWidget {
  const _CodeView({
    super.key,
    required this.controller,
    required this.tab,
    required this.onSave,
    required this.onChangeTap,
    required this.onDefinitionClick,
  });

  final EditorController controller;
  final EditorTab tab;

  /// Ctrl/Cmd+S. re_editor 는 저장 단축키를 받아 아무것도 하지 않고 삼키므로, 바깥 `CallbackShortcuts`까지 올라가지 않는다.
  final VoidCallback onSave;

  /// 변경 표시를 눌렀다.
  final ValueChanged<DiffHunk> onChangeTap;

  /// ⌘/Ctrl+클릭 — 편집기가 커서를 옮긴 다음에 정의를 찾는다.
  final VoidCallback onDefinitionClick;

  @override
  State<_CodeView> createState() => _CodeViewState();
}

/// 완성 창이 열려 있을 때만 키를 가로채는 동작 (re_editor 의 자동 완성과 같은 길).
/// re_editor 는 바깥 동작이 [CallbackAction]일 때만 부르므로 그것을 잇는다.
class _PopupAction<T extends Intent> extends CallbackAction<T> {
  _PopupAction({required this.enabled, required void Function(T intent) onInvoke, this.consumes})
    : super(onInvoke: (i) {
        onInvoke(i);
        return null;
      });

  final bool Function() enabled;
  final bool Function(T intent)? consumes;

  @override
  bool get isActionEnabled => enabled();

  @override
  bool isEnabled(T intent) => enabled();

  @override
  bool consumesKey(T intent) => consumes?.call(intent) ?? true;
}

class _CodeViewState extends State<_CodeView> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  late final CodeScrollController _scroll = CodeScrollController(
    verticalScroller: _vertical,
    horizontalScroller: _horizontal,
  );
  final _indicatorKey = GlobalKey();
  CodeIndicatorValueNotifier? _indicator;

  // 완성 (단계 21)
  CompletionModel? _completion;
  List<LspCompletionItem> _shown = const [];
  int _selected = 0;
  OverlayEntry? _popup;
  Timer? _completionTimer;
  int _generation = 0;
  late CodeLines _lines = widget.tab.controller.codeLines;

  // 호버 (단계 21)
  Timer? _hoverTimer;
  OverlayEntry? _hoverEntry;
  (int, int)? _hoverAt;

  EditorTab get _tab => widget.tab;

  @override
  void initState() {
    super.initState();
    _tab.controller.addListener(_onEditing);
    _tab.focusNode.addListener(_onFocus);
  }

  @override
  void dispose() {
    _tab.controller.removeListener(_onEditing);
    _tab.focusNode.removeListener(_onFocus);
    _completionTimer?.cancel();
    _hoverTimer?.cancel();
    _closeCompletion();
    _hideHover();
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  /// 글자 하나의 폭 (고정폭 글꼴 기준) — 들여쓰기 선의 간격 계산에 쓴다.
  double _charWidth(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: '0', style: editorTextStyle(context)),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = painter.width;
    painter.dispose();
    return w;
  }

  EditorGeometry? get _geometry {
    final indicator = _indicator;
    if (indicator == null || !mounted) return null;
    return EditorGeometry(
      indicatorKey: _indicatorKey,
      indicator: indicator,
      horizontal: _horizontal,
      textStyle: editorTextStyle(context),
      textInset: AppSpacing.sm,
      lineText: (i) => i < _tab.controller.codeLines.length ? _tab.controller.codeLines[i].text : '',
    );
  }

  bool get _hasServer => widget.controller.lsp != null && !_tab.isUntitled && widget.controller.lsp!.specFor(_tab.path) != null;

  // --- 완성 ---------------------------------------------------------------

  bool get _completionOpen => _popup != null && _shown.isNotEmpty;

  void _onFocus() {
    if (!_tab.focusNode.hasFocus) {
      _closeCompletion();
      _hideHover();
    }
  }

  /// 글이나 커서가 바뀌었다: 입력이면 완성을 묻거나 거르고, 커서가 낱말을 벗어나면 닫는다.
  void _onEditing() {
    final c = _tab.controller;
    final textChanged = !identical(_lines, c.codeLines);
    _lines = c.codeLines;
    if (textChanged) _hideHover();
    if (!_hasServer) return;
    final sel = c.selection;
    if (!sel.isCollapsed || !_tab.focusNode.hasFocus) {
      _closeCompletion();
      return;
    }
    final line = c.codeLines[sel.extentIndex].text;
    final cursor = sel.extentOffset;
    final model = _completion;
    if (!textChanged) {
      // 커서만 움직였다: 같은 낱말 안이면 다시 거르고, 아니면 닫는다.
      if (model != null && (sel.extentIndex != model.line || cursor < model.wordStart || cursor > line.length)) {
        _closeCompletion();
      } else if (model != null) {
        _refilter();
      }
      return;
    }
    final before = cursor > 0 ? line.substring(cursor - 1, cursor) : '';
    final lsp = widget.controller.lsp!;
    if (before.isNotEmpty && lsp.isCompletionTrigger(_tab.path, before) && !isWordChar(before.codeUnitAt(0))) {
      _requestCompletion(trigger: before);
      return;
    }
    if (before.isEmpty || !isWordChar(before.codeUnitAt(0))) {
      _closeCompletion();
      return;
    }
    final start = wordStartOf(line, cursor);
    if (model != null && model.line == sel.extentIndex && model.wordStart == start && !model.isIncomplete) {
      _refilter();
      return;
    }
    // 숫자로 시작하는 낱말(값)에는 열지 않는다.
    final first = line.codeUnitAt(start);
    if (first >= 48 && first <= 57) return;
    _requestCompletion();
  }

  /// 서버에 묻는다 (입력을 잠깐 모아서). [explicit]이면 Ctrl+Space — 바로.
  void _requestCompletion({String? trigger, bool explicit = false}) {
    _completionTimer?.cancel();
    final gen = ++_generation;
    Future<void> ask() async {
      final c = _tab.controller;
      final sel = c.selection;
      final index = sel.extentIndex;
      final line = c.codeLines[index].text;
      final start = trigger != null ? sel.extentOffset : wordStartOf(line, sel.extentOffset);
      final list = await widget.controller.completionAt(_tab, index, sel.extentOffset, trigger: trigger);
      if (!mounted || gen != _generation || list == null) return;
      final now = _tab.controller.selection;
      if (now.extentIndex != index || now.extentOffset < start) return;
      _completion = CompletionModel(list.items, line: index, wordStart: start, isIncomplete: list.isIncomplete);
      _selected = 0;
      _refilter();
    }

    if (explicit) {
      ask();
    } else {
      _completionTimer = Timer(const Duration(milliseconds: 60), ask);
    }
  }

  void _refilter() {
    final model = _completion;
    if (model == null) return;
    final c = _tab.controller;
    final sel = c.selection;
    final line = c.codeLines[model.line].text;
    final prefix = line.substring(model.wordStart.clamp(0, line.length), sel.extentOffset.clamp(model.wordStart, line.length));
    final shown = model.filtered(prefix);
    // 친 글자와 똑같은 하나만 남았으면 열 필요가 없다.
    if (shown.isEmpty || (shown.length == 1 && shown.single.filter == prefix)) {
      _closeCompletion(keepModel: true);
      return;
    }
    _shown = shown;
    if (_selected >= shown.length) _selected = 0;
    _showPopup();
  }

  void _showPopup() {
    final g = _geometry;
    final model = _completion;
    if (g == null || model == null) return;
    final caret = g.caretAt(model.line, model.wordStart);
    if (caret == null) {
      _closeCompletion();
      return;
    }
    final overlay = Overlay.of(context);
    final box = overlay.context.findRenderObject() as RenderBox;
    final at = box.globalToLocal(caret.$1);
    final rows = _shown.length.clamp(1, CompletionPopup.maxRows);
    final height = rows * CompletionPopup.rowHeight + 130;
    final below = at.dy + caret.$2 + height < box.size.height;
    final left = at.dx.clamp(0.0, (box.size.width - CompletionPopup.width - 8).clamp(0.0, double.infinity));
    _popupPlace = (left, below ? at.dy + caret.$2 : null, below ? null : box.size.height - at.dy);
    final entry = _popup;
    if (entry == null) {
      overlay.insert(_popup = OverlayEntry(builder: _buildPopup));
    } else {
      entry.markNeedsBuild();
    }
  }

  (double, double?, double?) _popupPlace = (0, 0, null);

  Widget _buildPopup(BuildContext context) => Positioned(
    left: _popupPlace.$1,
    top: _popupPlace.$2,
    bottom: _popupPlace.$3,
    child: CompletionPopup(items: _shown, selected: _selected, onPick: _accept),
  );

  void _moveSelection(int delta) {
    if (_shown.isEmpty) return;
    _selected = (_selected + delta) % _shown.length;
    if (_selected < 0) _selected += _shown.length;
    _popup?.markNeedsBuild();
  }

  void _accept([LspCompletionItem? item]) {
    final model = _completion;
    final pick = item ?? (_shown.isEmpty ? null : _shown[_selected]);
    _closeCompletion();
    if (model == null || pick == null) return;
    applyCompletion(_tab.controller, pick, model.line, model.wordStart);
    _tab.focusNode.requestFocus();
  }

  void _closeCompletion({bool keepModel = false}) {
    _popup?.remove();
    _popup = null;
    _shown = const [];
    if (!keepModel) {
      _completion = null;
      _generation++;
    }
  }

  // --- 호버 ---------------------------------------------------------------

  void _onPointerHover(PointerHoverEvent e) {
    if (!_hasServer || _completionOpen) return;
    final pos = _geometry?.positionAt(e.position);
    if (pos == _hoverAt && (_hoverEntry != null || _hoverTimer?.isActive == true)) return;
    _hideHover();
    _hoverAt = pos;
    if (pos == null) return;
    final global = e.position;
    _hoverTimer = Timer(const Duration(milliseconds: 500), () async {
      final word = wordAt(_tab.controller.codeLines[pos.$1].text, pos.$2);
      if (word == null) return;
      final hover = await widget.controller.hoverAt(_tab, pos.$1, pos.$2);
      if (!mounted || hover == null || _hoverAt != pos) return;
      _showHover(hover.text, global);
    });
  }

  void _showHover(String text, Offset global) {
    final overlay = Overlay.of(context);
    final box = overlay.context.findRenderObject() as RenderBox;
    final at = box.globalToLocal(global);
    final below = at.dy < box.size.height * 0.6;
    _hoverEntry?.remove();
    overlay.insert(
      _hoverEntry = OverlayEntry(
        builder: (context) => Positioned(
          left: at.dx.clamp(0.0, (box.size.width - 568).clamp(0.0, double.infinity)),
          top: below ? at.dy + 18 : null,
          bottom: below ? null : box.size.height - at.dy + 8,
          child: MouseRegion(
            onExit: (_) => _hideHover(),
            child: HoverPopup(text: text),
          ),
        ),
      ),
    );
  }

  void _hideHover() {
    _hoverTimer?.cancel();
    _hoverTimer = null;
    _hoverEntry?.remove();
    _hoverEntry = null;
    _hoverAt = null;
  }

  // --- 오른쪽 단추 메뉴 ------------------------------------------------------

  /// 누른 곳이 고른 글 밖이면 커서를 먼저 그리 옮긴다 — "정의로 이동"이 마우스 밑 낱말에 듣도록.
  void _moveCaretTo(Offset global) {
    final g = _geometry;
    if (g == null) return;
    var pos = g.positionAt(global);
    if (pos == null) {
      final line = g.lineAt(global);
      if (line == null) return;
      pos = (line, _tab.controller.codeLines[line].text.length);
    }
    final (line, column) = pos;
    final s = _tab.controller.selection;
    final inside =
        !s.isCollapsed &&
        (line > s.startIndex || (line == s.startIndex && column >= s.startOffset)) &&
        (line < s.endIndex || (line == s.endIndex && column <= s.endOffset));
    if (!inside) _tab.controller.selection = CodeLineSelection.collapsed(index: line, offset: column);
  }

  Future<void> _showContextMenu(Offset global) async {
    _closeCompletion();
    _hideHover();
    _tab.focusNode.requestFocus();
    _moveCaretTo(global);
    final picked = await showEditorMenu(
      context,
      global,
      editorCommands(
        AppLocalizations.of(context),
        widget.controller,
        _tab,
        _commandActions(
          context,
          widget.controller,
          _tab,
          complete: _hasServer ? () => _requestCompletion(explicit: true) : null,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _tab.focusNode.requestFocus();
    // 메뉴가 닫히고 편집기가 포커스를 되찾은 다음에 실행한다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) picked.run();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  // --- 키 ------------------------------------------------------------------

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = e.logicalKey;
    final keys = HardwareKeyboard.instance;
    if (key == LogicalKeyboardKey.escape && (_completionOpen || _hoverEntry != null)) {
      _closeCompletion();
      _hideHover();
      return KeyEventResult.handled;
    }
    // Ctrl+Space: 완성 (macOS 에서도 Ctrl — VS Code 와 같다).
    if (key == LogicalKeyboardKey.space && keys.isControlPressed && !keys.isShiftPressed && _hasServer) {
      _requestCompletion(explicit: true);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.f2 && !_tab.isUntitled) {
      showRename(context, widget.controller, _tab);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final problems = tab.isUntitled
        ? const <Diagnostic>[]
        : ProblemsScope.maybeOf(context)?.forFile(tab.path) ?? const <Diagnostic>[];
    final editor = CodeEditor(
      controller: tab.controller,
      findController: tab.find,
      focusNode: tab.focusNode,
      toolbarController: EditorMenuController(_showContextMenu),
      shortcutsActivatorsBuilder: const EditorShortcuts(),
      shortcutOverrideActions: {
        CodeShortcutSaveIntent: CallbackAction<CodeShortcutSaveIntent>(
          onInvoke: (_) => widget.onSave(),
        ),
      },
      scrollController: _scroll,
      wordWrap: false,
      findBuilder: (context, find, readOnly) =>
          FindPanel(controller: find, readOnly: readOnly),
      padding: const EdgeInsets.all(AppSpacing.sm),
      commentFormatter: tab.language.canComment
          ? LanguageCommentFormatter(tab.language)
          : null,
      chunkAnalyzer: tab.language.isDart
          ? const DartChunkAnalyzer()
          : const DefaultCodeChunkAnalyzer(),
      style: buildEditorStyle(
        context,
        languageId: tab.language.id,
        mode: tab.language.mode,
      ),
      indicatorBuilder: (context, editing, chunks, notifier) {
        tab.chunks = chunks;
        _indicator = notifier;
        final guides =
            EditorSettingsScope.maybeOf(context)?.indentGuides ?? true;
        return Row(
          key: _indicatorKey,
          children: [
            ProblemMarks(indicator: notifier, diagnostics: problems),
            DefaultCodeLineNumber(
              controller: editing,
              notifier: notifier,
              textStyle: editorLineNumberStyle(context, focused: false),
              focusedTextStyle: editorLineNumberStyle(context, focused: true),
            ),
            ChangeMarks(indicator: notifier, changes: tab.changes, onTap: widget.onChangeTap),
            DefaultCodeChunkIndicator(
              width: 20,
              controller: chunks,
              notifier: notifier,
            ),
            if (guides)
              IndentGuides(
                editing: editing,
                indicator: notifier,
                horizontal: _horizontal,
                charWidth: _charWidth(context),
                textInset: AppSpacing.sm,
              ),
          ],
        );
      },
    );
    return ZoomWheel(
      scrollers: [_vertical, _horizontal],
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: MouseRegion(
          onHover: _onPointerHover,
          onExit: (_) {
            _hoverTimer?.cancel();
          },
          child: Listener(
            // ⌘/Ctrl+클릭: 편집기가 누른 자리로 커서를 옮긴 뒤(같은 프레임 안) 정의로 간다.
            onPointerDown: (_) => _hideHover(),
            onPointerUp: (e) {
              final keys = HardwareKeyboard.instance;
              final primary = _mac ? keys.isMetaPressed : keys.isControlPressed;
              if (!primary || tab.isUntitled) return;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) widget.onDefinitionClick();
              });
            },
            // 완성 창이 열려 있으면 ↑↓·Enter·Tab 을 창이 받는다.
            child: Actions(
              actions: {
                CodeShortcutCursorMoveIntent: _PopupAction<CodeShortcutCursorMoveIntent>(
                  enabled: () => _completionOpen,
                  consumes: (i) => i.direction == AxisDirection.up || i.direction == AxisDirection.down,
                  onInvoke: (i) => _moveSelection(i.direction == AxisDirection.up ? -1 : 1),
                ),
                CodeShortcutNewLineIntent: _PopupAction<CodeShortcutNewLineIntent>(
                  enabled: () => _completionOpen,
                  onInvoke: (_) => _accept(),
                ),
                CodeShortcutIndentIntent: _PopupAction<CodeShortcutIndentIntent>(
                  enabled: () => _completionOpen,
                  onInvoke: (_) => _accept(),
                ),
              },
              child: editor,
            ),
          ),
        ),
      ),
    );
  }
}

/// 이름 바꾸기 (F2): 새 이름을 받아 언어 서버로 바꾼다.
Future<void> showRename(BuildContext context, EditorController controller, EditorTab tab) async {
  final sel = tab.controller.selection;
  final word = wordAt(tab.controller.codeLines[sel.extentIndex].text, sel.extentOffset) ?? '';
  final name = await showDialog<String>(context: context, builder: (context) => _RenameDialog(initial: word));
  if (name == null || name.isEmpty || name == word) return;
  await controller.renameAt(tab, name);
}

/// 입력 칸을 창이 쥔다 — 닫히는 동안에도 쓰이므로 창과 함께 버린다.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _input = TextEditingController(text: widget.initial)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.initial.length);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.renameTitle),
      content: TextField(
        key: const ValueKey('renameField'),
        controller: _input,
        autofocus: true,
        decoration: InputDecoration(hintText: l10n.renameHint),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(onPressed: () => Navigator.pop(context, _input.text.trim()), child: Text(l10n.renameGo)),
      ],
    );
  }
}

/// 도구 줄의 언어 서버 상태 (준비됨·띄우는 중·멈춤·없음).
class _LspStatus extends StatelessWidget {
  const _LspStatus({required this.controller, required this.tab});

  final EditorController controller;
  final EditorTab tab;

  @override
  Widget build(BuildContext context) {
    final lsp = controller.lsp;
    if (lsp == null || tab.isUntitled) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: lsp,
      builder: (context, _) {
        final server = controller.serverOf(tab);
        if (server == null) return const SizedBox.shrink();
        final l10n = AppLocalizations.of(context);
        final scheme = Theme.of(context).colorScheme;
        final name = server.spec.label;
        final (color, label, tip) = switch (server.state) {
          LspState.ready => (context.style.success, name, l10n.lspReady(name)),
          LspState.starting => (scheme.onSurfaceVariant, '$name…', l10n.lspStarting(name)),
          LspState.failed => (scheme.error, name, l10n.lspFailed(name, server.error ?? '')),
          LspState.missing => (scheme.onSurfaceVariant, l10n.lspMissingShort(name), l10n.lspMissing(name, server.spec.installHint ?? server.spec.command.first)),
          LspState.stopped => (scheme.onSurfaceVariant, name, l10n.lspStarting(name)),
        };
        final help = controller.onLspHelp;
        final needsHelp = help != null && (server.state == LspState.missing || server.state == LspState.failed);
        final body = Padding(
          key: const ValueKey('lspStatus'),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.circle, size: 8, color: color),
              const SizedBox(width: 4),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
              if (needsHelp) ...[
                const SizedBox(width: 2),
                Icon(Icons.help_outline_rounded, size: 12, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        );
        return Tooltip(
          message: needsHelp ? '$tip\n${l10n.lspStatusHelp}' : tip,
          child: needsHelp ? InkWell(onTap: help, borderRadius: BorderRadius.circular(4), child: body) : body,
        );
      },
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.controller, required this.tab});

  final EditorController controller;
  final EditorTab tab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final zoom = EditorZoomScope.maybeOf(context);
    final label = tab.language.id == 'plain'
        ? l10n.languagePlain
        : tab.language.label;
    final editing = !(tab.language.isMarkdown && tab.preview);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        // 가운데가 좁아지는 최소 폭에서도 넘치지 않게 가로로 스크롤한다.
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              // 글자 줄과 단추 줄을 양 끝으로 벌린다 (Spacer 는 가로 스크롤 안에서 쓸 수 없다).
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: theme.textTheme.labelMedium),
                    _LspStatus(controller: controller, tab: tab),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (zoom != null)
                      Tooltip(
                        message: l10n.editorZoomHint,
                        child: TextButton(
                          onPressed: zoom.isDefault ? null : zoom.reset,
                          child: Text('${zoom.percent}%'),
                        ),
                      ),
                    if (editing) ...[
                      IconButton(
                        tooltip: l10n.editorFoldAll,
                        icon: const Icon(Icons.unfold_less_rounded, size: 18),
                        onPressed: () => foldAll(tab.chunks),
                      ),
                      IconButton(
                        tooltip: l10n.editorUnfoldAll,
                        icon: const Icon(Icons.unfold_more_rounded, size: 18),
                        onPressed: () => unfoldAll(tab.controller, tab.chunks),
                      ),
                    ],
                    if (editing && !tab.isUntitled)
                      IconButton(
                        tooltip: l10n.editorOutlineTooltip(outlineShortcutLabel),
                        icon: const Icon(Icons.segment_rounded, size: 18),
                        onPressed: () => showOutline(context, controller, tab),
                      ),
                    if (!tab.isUntitled && companionCandidates(tab.path).isNotEmpty)
                      IconButton(
                        tooltip: l10n.editorCompanionTooltip(_mac ? '⌥O' : 'Alt+O'),
                        icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                        onPressed: () => controller.openCompanion(tab),
                      ),
                    if (controller.canFormat(tab))
                      IconButton(
                        tooltip: l10n.editorFormat,
                        icon: const Icon(
                          Icons.format_align_left_rounded,
                          size: 18,
                        ),
                        onPressed: controller.formatActive,
                      ),
                    if (tab.language.isMarkdown)
                      // 보는 중이면 "편집"으로, 편집 중이면 "보기"(미리보기)로 가는 단추.
                      IconButton(
                        tooltip: tab.preview
                            ? l10n.editorEdit
                            : l10n.editorPreview,
                        icon: Icon(
                          tab.preview
                              ? Icons.edit_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                        ),
                        onPressed: () => controller.togglePreview(tab),
                      ),
                    IconButton(
                      tooltip: l10n.editorSaveTooltip,
                      icon: const Icon(Icons.save_outlined, size: 18),
                      onPressed: tab.dirty || tab.isUntitled
                          ? () => controller.save(tab)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.controller});

  final EditorController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SizedBox(
      height: 36,
      // 탭을 끌어서 순서를 바꾼다. 탭 어디를 잡아도 끌리고, 기본 끌기 손잡이는 그리지 않는다.
      child: ReorderableListView.builder(
        scrollDirection: Axis.horizontal,
        buildDefaultDragHandles: false,
        itemCount: controller.tabs.length,
        onReorderItem: controller.moveTab,
        proxyDecorator: (child, index, animation) =>
            Material(type: MaterialType.transparency, child: child),
        itemBuilder: (context, i) {
          final t = controller.tabs[i];
          final active = i == controller.activeIndex;
          final icon = context.fileIcon(fileKindOf(t.path));
          return ReorderableDragStartListener(
            key: ValueKey(t.id),
            index: i,
            child: Tooltip(
              message: t.isUntitled ? tabTitle(l10n, t) : t.path,
              child: InkWell(
                onTap: () => controller.selectTab(i),
                child: Container(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  decoration: BoxDecoration(
                    color: active
                        ? theme.colorScheme.surfaceContainerHighest
                        : null,
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: theme.colorScheme.primary.withValues(
                          alpha: active ? 1 : 0,
                        ),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(icon.icon, size: 16, color: icon.color),
                      const SizedBox(width: 6),
                      Text(t.dirty ? '● ${tabTitle(l10n, t)}' : tabTitle(l10n, t)),
                      IconButton(
                        iconSize: 14,
                        visualDensity: VisualDensity.compact,
                        tooltip: l10n.commonClose,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () =>
                            closeTabWithPrompt(context, controller, i),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 탭에 보일 이름. 아직 파일이 없는 새 탭은 "제목 없음 N".
String tabTitle(AppLocalizations l10n, EditorTab tab) =>
    tab.isUntitled ? l10n.editorUntitled(tab.untitledNumber) : tab.name;

/// 탭을 닫는다. 고친 내용이 있으면 저장할지 묻는다.
Future<void> closeTabWithPrompt(
  BuildContext context,
  EditorController controller,
  int i,
) async {
  final l10n = AppLocalizations.of(context);
  final t = controller.tabs[i];
  if (!t.dirty) return controller.closeTab(i);
  final choice = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.editorSavePromptTitle(tabTitle(l10n, t))),
      content: Text(l10n.editorSavePromptBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, 'cancel'),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, 'discard'),
          child: Text(l10n.editorDontSave),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, 'save'),
          child: Text(l10n.commonSave),
        ),
      ],
    ),
  );
  // 물어보는 사이 탭이 바뀌었을 수 있다 — 같은 탭을 다시 찾는다.
  final index = controller.tabs.indexOf(t);
  if (index < 0) return;
  if (choice == 'save') {
    if (await controller.save(t)) {
      controller.closeTab(controller.tabs.indexOf(t));
    }
  } else if (choice == 'discard') {
    controller.closeTab(index);
  }
}

/// "줄로 가기" (Ctrl+G): 줄 번호(또는 `줄:칸`)를 받아 그 자리로 커서를 옮긴다.
Future<void> showGoToLine(
  BuildContext context,
  EditorController controller,
  EditorTab tab,
) async {
  final l10n = AppLocalizations.of(context);
  final total = tab.controller.codeLines.length;
  final current = tab.controller.selection.extentIndex + 1;
  final input = TextEditingController(text: '$current');
  input.selection = TextSelection(baseOffset: 0, extentOffset: input.text.length);
  String? error;
  final target = await showDialog<(int, int)>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        void submit() {
          final parsed = parseGoToLine(input.text);
          if (parsed == null) {
            setState(() => error = l10n.editorGoToLineInvalid);
            return;
          }
          Navigator.pop(context, parsed);
        }

        return AlertDialog(
          title: Text(l10n.editorGoToLineTitle),
          content: TextField(
            controller: input,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: l10n.editorGoToLineHint(total),
              errorText: error,
            ),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: submit,
              child: Text(l10n.editorGoToLineGo),
            ),
          ],
        );
      },
    ),
  );
  input.dispose();
  if (target == null) return;
  controller.goTo(tab, target.$1, target.$2);
}
