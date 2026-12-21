// 탭 줄 + 도구 줄 + 편집 영역 (daylight-workbench 의 ui/editor_pane.dart 를 줄여 옮겼다).
// [Taskbench에서 달라진 곳] 아이콘은 `Icons.x`, 색은 ColorScheme·TaskbenchStyle. 문제 표시(단계 19), 변경 표시·정의로 이동·
// 개요·짝 파일(단계 20)을 더했다.

import 'package:flutter/foundation.dart';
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
import 'change_marks.dart';
import 'dart_chunk_analyzer.dart';
import 'editor_controller.dart';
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
                    const SingleActivator(
                      LogicalKeyboardKey.keyL,
                      control: true,
                      alt: true,
                    ): controller.formatActive,
                    const SingleActivator(
                      LogicalKeyboardKey.keyF,
                      shift: true,
                      alt: true,
                    ): controller.formatActive,
                    ..._zoomBindings(EditorZoomScope.maybeOf(context)),
                    // 줄 복제 (VS Code 와 같다). re_editor 는 Alt+↑↓(줄 이동)만 쓰고 Shift 를 더한 조합은 비어 있다.
                    const SingleActivator(
                      LogicalKeyboardKey.arrowDown,
                      shift: true,
                      alt: true,
                    ): () =>
                        duplicateLines(tab.controller, down: true),
                    const SingleActivator(
                      LogicalKeyboardKey.arrowUp,
                      shift: true,
                      alt: true,
                    ): () =>
                        duplicateLines(tab.controller, down: false),
                    // 정의로 이동·짝 파일·바뀐 곳 이동·개요 (단계 20, VS Code 와 같은 키).
                    const SingleActivator(LogicalKeyboardKey.f12): () =>
                        goToDefinition(context, controller, tab),
                    const SingleActivator(LogicalKeyboardKey.keyO, alt: true): () =>
                        controller.openCompanion(tab),
                    const SingleActivator(LogicalKeyboardKey.f5, alt: true): () =>
                        controller.goToChange(tab, forward: true),
                    const SingleActivator(LogicalKeyboardKey.f5, alt: true, shift: true): () =>
                        controller.goToChange(tab, forward: false),
                    SingleActivator(
                      LogicalKeyboardKey.period,
                      shift: true,
                      meta: _mac,
                      control: !_mac,
                    ): () =>
                        showOutline(context, controller, tab),
                    // 줄로 가기: VS Code 처럼 macOS 에서도 Ctrl+G (⌘G 는 "다음 찾기"로 남겨 둔다).
                    const SingleActivator(
                      LogicalKeyboardKey.keyG,
                      control: true,
                    ): () =>
                        showGoToLine(context, controller, tab),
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
    required this.tab,
    required this.onSave,
    required this.onChangeTap,
    required this.onDefinitionClick,
  });

  final EditorTab tab;

  /// 변경 표시를 눌렀다.
  final ValueChanged<DiffHunk> onChangeTap;

  /// ⌘/Ctrl+클릭 — 편집기가 커서를 옮긴 다음에 정의를 찾는다.
  final VoidCallback onDefinitionClick;

  /// Ctrl/Cmd+S. re_editor 는 저장 단축키를 받아 아무것도 하지 않고 삼키므로, 바깥 `CallbackShortcuts`까지 올라가지 않는다.
  final VoidCallback onSave;

  @override
  State<_CodeView> createState() => _CodeViewState();
}

class _CodeViewState extends State<_CodeView> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  late final CodeScrollController _scroll = CodeScrollController(
    verticalScroller: _vertical,
    horizontalScroller: _horizontal,
  );

  @override
  void dispose() {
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

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final problems = tab.isUntitled
        ? const <Diagnostic>[]
        : ProblemsScope.maybeOf(context)?.forFile(tab.path) ?? const <Diagnostic>[];
    return ZoomWheel(
      scrollers: [_vertical, _horizontal],
      child: Listener(
        // ⌘/Ctrl+클릭: 편집기가 누른 자리로 커서를 옮긴 뒤(같은 프레임 안) 정의로 간다.
        onPointerUp: (e) {
          final keys = HardwareKeyboard.instance;
          final primary = _mac ? keys.isMetaPressed : keys.isControlPressed;
          if (!primary || tab.isUntitled) return;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) widget.onDefinitionClick();
          });
        },
        child: CodeEditor(
        controller: tab.controller,
        findController: tab.find,
        focusNode: tab.focusNode,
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
          final guides =
              EditorSettingsScope.maybeOf(context)?.indentGuides ?? true;
          return Row(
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
      ),
      ),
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
                Text(label, style: theme.textTheme.labelMedium),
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
