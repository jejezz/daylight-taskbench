// 확장 모드의 탐색기 패널 (PLAN.md §1.13): 머리줄(제목 · 빠른 열기 · 새로 고침) + 파일 트리.
// 저장소 루트를 보이고, 고른 하위 폴더(`selectedDir`)까지 펼친다. 파일을 누르면 [onOpenFile]로 넘긴다.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import '../core/notice_center.dart';
import '../workspace/workspace_scope.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../editor/editor_controller.dart';
import '../l10n/app_localizations.dart';
import '../problems/problems_controller.dart';
import '../problems/problems_view.dart';
import '../ui/shell/panels/panel_header.dart';
import '../workspace/workspace.dart';
import 'file_ops.dart';
import 'file_tree.dart';
import 'name_dialog.dart';
import 'native_files.dart';
import 'project_search_controller.dart';
import 'project_search_view.dart';

/// 탐색기 패널이 보이는 쪽.
enum ExplorerView { files, search, problems }

class ExplorerPanel extends StatefulWidget {
  const ExplorerPanel({
    super.key,
    required this.workspace,
    required this.onOpenFile,
    this.onQuickOpen,
    this.quickOpenShortcut = '',
    this.editor,
    this.onNewUntitled,
    this.view,
    this.search,
    this.searchShortcut = '',
    this.problems,
    this.problemsShortcut = '',
    this.onOpenAt,
  });

  /// 지금 보이는 쪽 (파일 트리·검색·문제). 셸이 쥔다 — 단축키로 바꾸고, 탐색기를 껐다 켜도 남는다.
  /// null 이면 파일 트리만 있고 머리줄 아래 전환 줄도 없다.
  final ValueNotifier<ExplorerView>? view;

  /// 프로젝트 검색 상태 (셸이 쥔다).
  final ProjectSearchController? search;

  /// 문제 목록 (셸이 쥔다).
  final ProblemsController? problems;

  /// 툴팁에 보일 문제 목록 단축키 (예: `⌘⇧M`).
  final String problemsShortcut;

  /// 툴팁에 보일 검색 단축키 (예: `⌘⇧H`).
  final String searchShortcut;

  /// 검색 결과를 누르면 그 줄·칸을 연다. 없으면 [onOpenFile]로 파일만 연다.
  final void Function(String path, int line, int column)? onOpenAt;

  /// 열린 편집기 탭들. 이름을 바꾸거나 옮기면 탭의 경로를 따라 바꾸고, 지우면 탭을 정리한다.
  final EditorController? editor;

  /// 머리줄의 "새 파일": 이름을 묻지 않고 제목 없는 탭을 열어 저장할 때 묻는다. null 이면 이름부터 묻고 파일을 만든다
  /// (내장 에디터를 쓰지 않을 때).
  final VoidCallback? onNewUntitled;

  final Workspace workspace;
  final ValueChanged<String> onOpenFile;

  /// 머리줄의 "파일 이름으로 열기" 단추. null 이면 단추를 보이지 않는다.
  final VoidCallback? onQuickOpen;

  /// 툴팁에 보일 단축키 (예: `⌘⇧O`).
  final String quickOpenShortcut;

  @override
  State<ExplorerPanel> createState() => _ExplorerPanelState();
}

class _ExplorerPanelState extends State<ExplorerPanel> implements FileTreeActions {
  int _revision = 0;

  /// 다시 읽은 뒤 트리가 골라 보여 줄 경로.
  String? _selectPath;

  /// 복사·잘라내기로 담아 둔 경로 (붙여넣기를 기다린다).
  String? _clipPath;
  bool _clipCut = false;
  int _seenFsRevision = 0;

  @override
  void initState() {
    super.initState();
    _seenFsRevision = widget.editor?.fileSystemRevision ?? 0;
    widget.editor?.addListener(_onEditorChanged);
    _refreshRequests = widget.workspace.refreshRequests.listen((_) => _refresh());
  }

  /// 앱 바의 새로 고침을 누르면 트리도 다시 읽는다.
  StreamSubscription<void>? _refreshRequests;

  @override
  void didUpdateWidget(ExplorerPanel old) {
    super.didUpdateWidget(old);
    if (old.editor != widget.editor) {
      old.editor?.removeListener(_onEditorChanged);
      widget.editor?.addListener(_onEditorChanged);
    }
  }

  @override
  void dispose() {
    _refreshRequests?.cancel();
    widget.editor?.removeListener(_onEditorChanged);
    super.dispose();
  }

  /// 제목 없는 탭이 처음 저장되어 새 파일이 생기면 트리를 다시 읽고 그 파일을 고른다.
  void _onEditorChanged() {
    final editor = widget.editor;
    if (editor == null || editor.fileSystemRevision == _seenFsRevision || !mounted) return;
    _seenFsRevision = editor.fileSystemRevision;
    _refresh(select: editor.lastChangedPath);
  }

  void _refresh({String? select}) {
    if (!mounted) return;
    setState(() {
      _revision++;
      _selectPath = select;
    });
  }

  /// 하지 못한 일은 알림에도 남긴다.
  void _failed(String text) {
    if (mounted) recordNotice(context, NoticeKind.failure, text);
    _snack(text);
  }

  void _snack(String text) => ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text)));

  String? get _root => widget.workspace.root;

  /// 새 파일: 에디터를 쓸 수 있으면 제목 없는 탭(저장할 때 이름을 묻는다), 아니면 이름부터 묻고 파일을 만든 뒤 연다.
  Future<void> _newFile(String root) async {
    final onNew = widget.onNewUntitled;
    if (onNew != null) {
      onNew();
      return;
    }
    await newFile(widget.workspace.selectedDir ?? root);
  }

  @override
  Future<void> newFile(String dir) async {
    final root = _root;
    if (root == null) return;
    final l10n = AppLocalizations.of(context);
    final path = await askNewFilePath(
      context,
      rootDir: root,
      baseDir: dir,
      title: l10n.explorerNewFileTitle,
      confirmLabel: l10n.explorerNewFileCreate,
      hint: l10n.explorerNewFileHint,
    );
    if (path == null || !mounted) return;
    _refresh(select: path);
    widget.onOpenFile(path);
  }

  @override
  Future<void> newFolder(String dir) async {
    final root = _root;
    if (root == null) return;
    final l10n = AppLocalizations.of(context);
    final path = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        title: l10n.explorerNewFolderTitle,
        confirmLabel: l10n.explorerNewFileCreate,
        hint: l10n.explorerNewFolderHint,
        note: l10n.explorerNewFileBase(dir),
        submit: (input) async {
          final r = await createFolder(rootDir: root, dir: dir, name: input);
          return switch (r.status) {
            FileOpStatus.ok => NameSubmit.done(r.path!),
            FileOpStatus.exists => NameSubmit.error(l10n.explorerNameExists),
            FileOpStatus.invalid => NameSubmit.error(l10n.explorerNameInvalid),
            _ => NameSubmit.error(l10n.explorerOpFailed(r.error ?? '')),
          };
        },
      ),
    );
    if (path != null) _refresh(select: path);
  }

  @override
  Future<void> rename(String path) async {
    final l10n = AppLocalizations.of(context);
    final name = p.basename(path);
    final isDir = FileSystemEntity.isDirectorySync(path);
    final stemEnd = isDir ? name.length : name.length - p.extension(name).length;
    final target = await showDialog<String>(
      context: context,
      builder: (_) => NameDialog(
        title: l10n.explorerRenameTitle,
        confirmLabel: l10n.explorerRenameConfirm,
        initial: name,
        selectUpTo: stemEnd,
        submit: (input) async {
          final r = await renameEntry(path, input);
          return switch (r.status) {
            FileOpStatus.ok || FileOpStatus.nothing => NameSubmit.done(r.path ?? path),
            FileOpStatus.exists => NameSubmit.error(l10n.explorerNameExists),
            FileOpStatus.invalid => NameSubmit.error(l10n.explorerNameInvalid),
            FileOpStatus.missing => NameSubmit.error(l10n.explorerSourceMissing),
            _ => NameSubmit.error(l10n.explorerOpFailed(r.error ?? '')),
          };
        },
      ),
    );
    if (target == null) return;
    if (target != path) await widget.editor?.pathMoved(path, target);
    _refresh(select: target);
  }

  @override
  Future<void> delete(String path) async {
    final l10n = AppLocalizations.of(context);
    final isDir = FileSystemEntity.isDirectorySync(path);
    final canTrash = await NativeFiles.canTrash;
    if (!mounted) return;
    final dirty = widget.editor?.hasUnsavedUnder(path) ?? false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.explorerDeleteTitle(p.basename(path))),
        content: Text(
          [
            canTrash ? l10n.explorerDeleteTrashBody : l10n.explorerDeleteForeverBody,
            if (isDir) l10n.explorerDeleteFolderNote,
            if (dirty) l10n.explorerDeleteDirtyNote,
          ].join('\n\n'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.commonCancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.explorerDeleteConfirm),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // 휴지통을 쓸 수 있다고 알린 뒤에는 실패해도 몰래 영구 삭제하지 않는다.
    final String? error;
    if (canTrash) {
      error = await NativeFiles.trash([path]) ? null : l10n.explorerOpFailed(p.basename(path));
    } else {
      final r = await deleteEntry(path);
      error = r.ok || r.status == FileOpStatus.missing ? null : l10n.explorerOpFailed(r.error ?? '');
    }
    if (!mounted) return;
    if (error != null) {
      _failed(error);
      return;
    }
    widget.editor?.pathRemoved(path);
    _refresh();
  }

  @override
  bool get canPaste => _clipPath != null;

  @override
  void copy(String path) => setState(() {
    _clipPath = path;
    _clipCut = false;
  });

  @override
  void cut(String path) => setState(() {
    _clipPath = path;
    _clipCut = true;
  });

  @override
  Future<void> paste(String dir) async {
    final src = _clipPath;
    if (src == null) return;
    final done = await _transferAll([src], dir, move: _clipCut);
    if (done && _clipCut && mounted) setState(() => _clipPath = null);
  }

  @override
  Future<void> dropInto(List<String> paths, String dir) async {
    if (paths.isEmpty) return;
    // 이 앱의 탐색기에서 끌어 온 것은 옮기고, 밖(파일 관리자 등)에서 온 것은 복사한다.
    final fromInside = ExplorerDrag.active;
    await _transferAll(paths, dir, move: fromInside);
  }

  @override
  Future<void> dragEnded(List<String> paths) async {
    // 파일 관리자 등 다른 프로그램이 옮겨 갔을 수 있다.
    for (final path in paths) {
      if (FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.notFound) {
        widget.editor?.pathRemoved(path);
      }
    }
    _refresh();
  }

  /// [sources]를 [dir]로 복사·이동한다. 이름이 겹치면 하나씩 묻는다. 끝까지 마쳤으면 true (취소하면 false).
  Future<bool> _transferAll(List<String> sources, String dir, {required bool move}) async {
    final l10n = AppLocalizations.of(context);
    String? last;
    var finished = true;
    for (final src in sources) {
      var r = await transfer(source: src, destDir: dir, move: move);
      if (r.status == FileOpStatus.exists) {
        if (!mounted) return false;
        final choice = await _askConflict(p.basename(src), dir);
        if (choice == null) {
          finished = false;
          break;
        }
        r = await transfer(source: src, destDir: dir, move: move, onExists: choice);
      }
      switch (r.status) {
        case FileOpStatus.ok:
          last = r.path;
          if (move && r.path != null) await widget.editor?.pathMoved(src, r.path!);
        case FileOpStatus.intoSelf:
          _snack(l10n.explorerIntoSelf);
        case FileOpStatus.missing:
          _snack(l10n.explorerSourceMissing);
        case FileOpStatus.failed:
          _failed(l10n.explorerOpFailed(r.error ?? ''));
        case _:
          break;
      }
    }
    _refresh(select: last);
    return finished;
  }

  Future<ConflictAction?> _askConflict(String name, String dir) {
    final l10n = AppLocalizations.of(context);
    return showDialog<ConflictAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.explorerConflictTitle),
        content: Text(l10n.explorerConflictBody(name, dir)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, ConflictAction.keepBoth),
            child: Text(l10n.explorerConflictKeepBoth),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, ConflictAction.replace),
            child: Text(l10n.explorerConflictReplace),
          ),
        ],
      ),
    );
  }

  @override
  void copyPath(String path) => Clipboard.setData(ClipboardData(text: path));

  @override
  Future<void> reveal(String path) => NativeFiles.reveal(path);

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final problems = widget.problems;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.workspace, ?view, ?problems]),
      builder: (context, _) {
        final root = widget.workspace.root;
        final shown = root == null ? ExplorerView.files : view?.value ?? ExplorerView.files;
        return LayoutBuilder(
          builder: (context, constraints) => _column(context, root, shown, constraints.maxHeight),
        );
      },
    );
  }

  Widget _column(BuildContext context, String? root, ExplorerView shown, double height) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final view = widget.view;
    final search = widget.search;
    final problems = widget.problems;
    // 창을 아주 낮게 줄이면 전환 줄은 숨긴다 (머리줄만으로도 넘치지 않게 — 단축키로는 여전히 바뀐다).
    final showTabs = view != null && root != null && height >= panelHeaderHeight + 30 + 48;
    return Column(
      children: [
        PanelHeader(
          children: [
            Icon(Icons.folder_outlined, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.panelExplorer,
                style: theme.textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.onQuickOpen != null && root != null)
              IconButton(
                tooltip: l10n.explorerQuickOpenTooltip(
                  widget.quickOpenShortcut,
                ),
                style: panelHeaderButtonStyle,
                iconSize: 18,
                icon: const Icon(Icons.search_rounded),
                onPressed: widget.onQuickOpen,
              ),
            IconButton(
              tooltip: l10n.explorerNewFile,
              style: panelHeaderButtonStyle,
              iconSize: 18,
              icon: const Icon(Icons.note_add_outlined),
              onPressed: root == null ? null : () => _newFile(root),
            ),
            IconButton(
              tooltip: l10n.explorerRefresh,
              style: panelHeaderButtonStyle,
              iconSize: 18,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: root == null
                  ? null
                  : () {
                      setState(() => _revision++);
                      if (shown == ExplorerView.search) search?.rerun();
                    },
            ),
          ],
        ),
        if (showTabs)
          _ViewTabs(
            shown: shown,
            hasSearch: search != null,
            problems: problems,
            searchTooltip: l10n.explorerSearchTooltip(widget.searchShortcut),
            problemsTooltip: l10n.explorerProblemsTooltip(widget.problemsShortcut),
            onSelect: (v) {
              view.value = v;
              if (v == ExplorerView.search) search?.show();
            },
          ),
        Expanded(
          child: root == null
              ? const SizedBox.shrink()
              // 파일 트리는 다른 쪽을 보는 동안에도 살려 둔다 (펼친 폴더·스크롤을 잃지 않게).
              : IndexedStack(
                  index: shown.index,
                  sizing: StackFit.expand,
                  children: [
                    FileTree(
                      key: ValueKey(root),
                      root: root,
                      expandTo: widget.workspace.selectedDir,
                      revision: _revision,
                      selectPath: _selectPath,
                      actions: this,
                      onOpenFile: widget.onOpenFile,
                    ),
                    if (search != null)
                      ProjectSearchView(controller: search, onOpenAt: _openAt)
                    else
                      const SizedBox.shrink(),
                    if (problems != null)
                      ProblemsView(controller: problems, root: root, onOpenAt: _openAt)
                    else
                      const SizedBox.shrink(),
                  ],
                ),
        ),
      ],
    );
  }

  void _openAt(String path, int line, int column) {
    final open = widget.onOpenAt;
    open == null ? widget.onOpenFile(path) : open(path, line, column);
  }
}

/// 머리줄 아래의 "파일 | 검색 | 문제 N" 전환 줄. 폭을 셋이 나눠 가져 좁은 탐색기(160px)에서도 들어간다.
class _ViewTabs extends StatelessWidget {
  const _ViewTabs({
    required this.shown,
    required this.hasSearch,
    required this.problems,
    required this.searchTooltip,
    required this.problemsTooltip,
    required this.onSelect,
  });

  final ExplorerView shown;
  final bool hasSearch;
  final ProblemsController? problems;
  final String searchTooltip;
  final String problemsTooltip;
  final ValueChanged<ExplorerView> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final errors = problems?.errorCount ?? 0;
    final count = problems?.all.length ?? 0;
    Widget tab(ExplorerView v, String label, {String? tooltip, Color? accent}) {
      final selected = v == shown;
      final child = InkWell(
        key: ValueKey('explorerTab.${v.name}'),
        onTap: selected ? null : () => onSelect(v),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 2,
                color: theme.colorScheme.primary.withValues(alpha: selected ? 1 : 0),
              ),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: accent ?? (selected ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant),
              fontWeight: selected ? FontWeight.w600 : null,
            ),
          ),
        ),
      );
      return Expanded(
        child: tooltip == null ? child : Tooltip(message: tooltip, child: child),
      );
    }

    return Container(
      height: 30,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        children: [
          tab(ExplorerView.files, l10n.explorerTabFiles),
          if (hasSearch) tab(ExplorerView.search, l10n.explorerTabSearch, tooltip: searchTooltip),
          if (problems != null)
            tab(
              ExplorerView.problems,
              count == 0 ? l10n.explorerTabProblems : '${l10n.explorerTabProblems} $count',
              tooltip: problemsTooltip,
              accent: errors > 0 ? theme.colorScheme.error : null,
            ),
        ],
      ),
    );
  }
}
