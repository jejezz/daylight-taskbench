// 폴더를 펼칠 때 내용을 읽는 파일 트리 (daylight-workbench 에서 옮겼고 다시 짰다).
// [Taskbench에서 달라진 곳]
//  · 아이콘은 `Icons.x`로, 처음 펼칠 위치([expandTo])를 받는다 — 저장소의 하위 폴더를 열었다면 탐색기가 그 위치까지
//    펼쳐 보여 준다 (PLAN.md §1.13).
//  · **선택**이 있다: 한 번 누르면 선택(강조)되고, 파일은 **두 번 누르면** 열린다. 방향키로 선택을 옮긴다
//    (↑↓ 이동 · → 펼치기/첫 자식 · ← 접기/부모 · Enter 파일 열기·폴더 접고 펼치기 · Home/End).
//  · 줄 목록을 한 곳에서 쥐고 그린다(보이는 줄 목록) — 방향키 이동이 보이는 줄 순서를 알아야 해서다.
//  · 파일 작업([FileTreeActions]): 오른쪽 단추 메뉴, F2 이름 바꾸기 · Delete 삭제 · Ctrl/⌘ + C·X·V, 끌어서 옮기기
//    (앱 안, 앱 밖으로 끌어내기, 밖에서 끌어다 놓기).

import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import 'file_icons.dart';
import 'file_kind.dart';
import 'native_files.dart';

/// 한 줄의 높이. 고정이라서 선택을 옮길 때 화면 안으로 스크롤하는 계산이 단순하다.
const double fileTreeRowHeight = 26;

/// 이 시간 안에 같은 파일을 다시 누르면 더블클릭이다. 첫 클릭을 기다렸다가 처리하지 않으므로 선택은 바로 보인다.
const Duration fileTreeDoubleTap = Duration(milliseconds: 350);

/// 트리가 요청하는 파일 작업. 확인 대화상자·실제 작업·에디터 탭 정리는 구현하는 쪽(탐색기 패널)이 한다.
abstract class FileTreeActions {
  /// 붙여넣을 것이 있는가 (메뉴의 붙여넣기를 켠다).
  bool get canPaste;

  void copy(String path);
  void cut(String path);

  /// 복사·잘라낸 것을 [dir] 안에 붙인다.
  Future<void> paste(String dir);
  Future<void> rename(String path);
  Future<void> delete(String path);
  Future<void> newFile(String dir);
  Future<void> newFolder(String dir);
  void copyPath(String path);
  Future<void> reveal(String path);

  /// [paths]를 [dir] 위에 놓았다 (앱 안의 끌기든 밖에서 온 것이든).
  Future<void> dropInto(List<String> paths, String dir);

  /// 이 앱에서 시작한 운영체제 끌기가 끝났다 (다른 프로그램이 옮겨 갔을 수 있으니 다시 읽는다).
  Future<void> dragEnded(List<String> paths);
}

class FileTree extends StatefulWidget {
  const FileTree({
    super.key,
    required this.root,
    required this.onOpenFile,
    this.activePath,
    this.revision = 0,
    this.expandTo,
    this.selectPath,
    this.actions,
  });

  /// 다시 읽은 뒤 이 경로를 골라 보여 준다 (방금 만든·옮긴·이름을 바꾼 파일). [revision]이 오를 때 적용한다.
  final String? selectPath;

  /// 파일 작업. null 이면 읽기 전용 트리다 (메뉴·끌기·작업 키가 없다).
  final FileTreeActions? actions;

  final String root;

  /// 지금 열려 있는 파일(에디터가 붙으면 쓴다). 선택과는 별개로 글자색만 달리 보인다.
  final String? activePath;

  /// 올라가면 펼쳐진 폴더의 내용을 다시 읽는다.
  final int revision;

  /// 이 경로까지 폴더를 펼친다 (저장소 루트와 같거나 그 하위 폴더).
  final String? expandTo;

  /// 파일을 두 번 누르거나 Enter 로 열 때 부른다.
  final void Function(String path) onOpenFile;

  @override
  State<FileTree> createState() => _FileTreeState();
}

const _hidden = {'.git'};

String _baseName(String p) =>
    p.split(RegExp(r'[/\\]')).where((s) => s.isNotEmpty).last;

String _pathKey(String p) {
  final n = p.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
  return Platform.isWindows ? n.toLowerCase() : n;
}

bool _samePath(String a, String? b) => b != null && _pathKey(a) == _pathKey(b);

String _dirName(String p) {
  final i = p.lastIndexOf(RegExp(r'[/\\]'));
  return i <= 0 ? p : p.substring(0, i);
}

enum _Kind { dir, file, error }

class _Row {
  const _Row(this.kind, this.path, this.depth, [this.text]);

  final _Kind kind;
  final String path;
  final int depth;
  final String? text;

  bool get selectable => kind != _Kind.error;
  bool get isDir => kind == _Kind.dir;
}

class _FileTreeState extends State<FileTree> {
  final _focus = FocusNode(debugLabel: 'fileTree');
  final _scroll = ScrollController();
  final _expanded = <String>{};
  final _children = <String, List<FileSystemEntity>>{};
  final _errors = <String, String>{};
  String? _selected;
  String? _lastTapPath;
  DateTime? _lastTapAt;
  final _boxKey = GlobalKey();

  /// 끌어서 놓을 폴더로 강조 중인 경로 (끌기가 트리 위에 있을 때만).
  String? _dropDir;

  /// 눌린 채 움직이는지 보려고 기억하는 시작점: 어느 줄에서, 어느 포인터가, 어디서 눌렸나.
  String? _pressPath;
  Offset? _pressAt;

  /// 이 줄을 화면 안으로 스크롤할 차례를 기다린다 (그 폴더를 읽어 오면 줄이 생긴다).
  bool _scrollPending = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
    ExplorerDropZone.register(() => _boxKey.currentContext?.findRenderObject() as RenderBox?);
    _reset();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    ExplorerDropZone.unregister();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  void _reset() {
    _expanded
      ..clear()
      ..add(widget.root);
    _children.clear();
    _errors.clear();
    _selected = null;
    _expandPathTo(widget.expandTo);
    for (final d in _expanded.toList()) {
      _load(d);
    }
  }

  @override
  void didUpdateWidget(FileTree old) {
    super.didUpdateWidget(old);
    if (old.root != widget.root) {
      _reset();
    } else {
      if (old.expandTo != widget.expandTo) {
        final before = {..._expanded};
        _expandPathTo(widget.expandTo);
        for (final d in _expanded.difference(before)) {
          _load(d);
        }
      }
      if (old.revision != widget.revision) {
        final target = widget.selectPath;
        if (target != null) _revealAndSelect(target);
        for (final d in _expanded.toList()) {
          _load(d);
        }
      }
    }
  }

  /// [target]까지 가는 길 위의 폴더를 펼침 목록에 넣는다.
  void _expandPathTo(String? target) {
    if (target == null) return;
    final sep = Platform.pathSeparator;
    String n(String s) => s.replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
    final root = n(widget.root);
    final t = n(target);
    if (t != root && !t.startsWith('$root/')) return;
    var current = widget.root;
    for (final seg in t.substring(root.length).split('/').where((s) => s.isNotEmpty)) {
      current = '$current$sep$seg';
      _expanded.add(current);
    }
  }

  /// [path]의 상위 폴더들을 펼치고 [path]를 고른다. 줄은 폴더를 읽어 온 뒤에 생기므로 스크롤은 그때 한다.
  void _revealAndSelect(String path) {
    _expandPathTo(_dirName(path));
    _selected = path;
    _scrollPending = true;
  }

  Future<void> _load(String dir) async {
    try {
      final list = await Directory(dir).list(followLinks: false).toList();
      list.removeWhere((e) => _hidden.contains(_baseName(e.path)));
      list.sort((a, b) {
        final ad = a is Directory, bd = b is Directory;
        if (ad != bd) return ad ? -1 : 1;
        return _baseName(a.path).toLowerCase().compareTo(_baseName(b.path).toLowerCase());
      });
      if (!mounted) return;
      setState(() {
        _children[dir] = list;
        _errors.remove(dir);
      });
      if (_scrollPending && _rows().any((r) => _samePath(r.path, _selected))) {
        _scrollPending = false;
        _scrollToSelected();
      }
    } on FileSystemException catch (e) {
      if (mounted) setState(() => _errors[dir] = e.message);
    }
  }

  /// 지금 보이는 줄들 (펼친 폴더의 자식만).
  List<_Row> _rows() {
    final rows = <_Row>[_Row(_Kind.dir, widget.root, 0)];
    void walk(String dir, int depth) {
      final error = _errors[dir];
      if (error != null) rows.add(_Row(_Kind.error, dir, depth, error));
      for (final e in _children[dir] ?? const <FileSystemEntity>[]) {
        final isDir = e is Directory;
        rows.add(_Row(isDir ? _Kind.dir : _Kind.file, e.path, depth));
        if (isDir && _expanded.contains(e.path)) walk(e.path, depth + 1);
      }
    }

    if (_expanded.contains(widget.root)) walk(widget.root, 1);
    return rows;
  }

  void _toggle(String dir) {
    setState(() {
      if (!_expanded.remove(dir)) {
        _expanded.add(dir);
        _load(dir);
      }
    });
  }

  void _select(String path, {bool scroll = false}) {
    setState(() => _selected = path);
    if (scroll) _scrollToSelected();
  }

  void _scrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final i = _rows().indexWhere((r) => _samePath(r.path, _selected));
      if (i < 0) return;
      final top = i * fileTreeRowHeight;
      final bottom = top + fileTreeRowHeight;
      final view = _scroll.position.viewportDimension;
      final offset = _scroll.offset;
      if (top < offset) {
        _scroll.jumpTo(top);
      } else if (bottom > offset + view) {
        _scroll.jumpTo(bottom - view);
      }
    });
  }

  void _tap(_Row row) {
    _focus.requestFocus();
    final now = DateTime.now();
    final again =
        _lastTapPath == row.path && _lastTapAt != null && now.difference(_lastTapAt!) < fileTreeDoubleTap;
    _lastTapPath = row.path;
    _lastTapAt = now;
    _select(row.path);
    if (row.isDir) {
      // 폴더는 한 번 누르면 접고 펼친다. 더블클릭의 두 번째 클릭에서는 다시 접지 않는다.
      if (!again) _toggle(row.path);
    } else if (again) {
      _lastTapPath = null;
      widget.onOpenFile(row.path);
    }
  }

  /// 파일 작업 키: F2 이름 바꾸기, Delete 삭제, Ctrl/⌘ + C 복사 · X 잘라내기 · V 붙여넣기. 처리했으면 true.
  bool _onFileKey(LogicalKeyboardKey key, HardwareKeyboard keyboard) {
    final actions = widget.actions;
    final path = _selected;
    if (actions == null || path == null) return false;
    final isRoot = _samePath(widget.root, path);
    final command = keyboard.isControlPressed || keyboard.isMetaPressed;
    final plain = !command && !keyboard.isAltPressed;
    final isDir = _rows().any((r) => _samePath(r.path, path) && r.isDir);
    if (plain && key == LogicalKeyboardKey.f2 && !isRoot) {
      actions.rename(path);
    } else if (plain && key == LogicalKeyboardKey.delete && !isRoot) {
      actions.delete(path);
    } else if (command && !keyboard.isAltPressed && key == LogicalKeyboardKey.keyC && !isRoot) {
      actions.copy(path);
    } else if (command && !keyboard.isAltPressed && key == LogicalKeyboardKey.keyX && !isRoot) {
      actions.cut(path);
    } else if (command && !keyboard.isAltPressed && key == LogicalKeyboardKey.keyV && actions.canPaste) {
      // 폴더가 골라져 있으면 그 안에, 파일이면 그 파일이 있는 폴더에 붙인다.
      actions.paste(isDir ? path : _dirName(path));
    } else {
      return false;
    }
    return true;
  }

  // ── 오른쪽 단추 메뉴 ───────────────────────────────────────────────────────

  Future<void> _showMenu(Offset global, String path, {required bool isDir}) async {
    final actions = widget.actions;
    if (actions == null) return;
    final l10n = AppLocalizations.of(context);
    final isRoot = _samePath(widget.root, path);
    final dir = isDir ? path : _dirName(path);
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    PopupMenuEntry<VoidCallback> item(String label, VoidCallback run, {String? hint, bool enabled = true}) =>
        PopupMenuItem<VoidCallback>(
          value: run,
          enabled: enabled,
          height: 34,
          child: Row(
            children: [
              Expanded(child: Text(label)),
              if (hint != null) ...[
                const SizedBox(width: 24),
                Text(hint, style: Theme.of(context).textTheme.bodySmall),
              ],
            ],
          ),
        );
    final cmd = Platform.isMacOS ? '⌘' : 'Ctrl+';
    final entries = <PopupMenuEntry<VoidCallback>>[
      if (!isDir) item(l10n.explorerMenuOpen, () => widget.onOpenFile(path)),
      if (isDir) ...[
        item(l10n.explorerMenuNewFile, () => actions.newFile(dir)),
        item(l10n.explorerMenuNewFolder, () => actions.newFolder(dir)),
        const PopupMenuDivider(height: 8),
      ] else
        const PopupMenuDivider(height: 8),
      if (!isRoot) ...[
        item(l10n.explorerMenuCopy, () => actions.copy(path), hint: '${cmd}C'),
        item(l10n.explorerMenuCut, () => actions.cut(path), hint: '${cmd}X'),
      ],
      item(l10n.explorerMenuPaste, () => actions.paste(dir), hint: '${cmd}V', enabled: actions.canPaste),
      if (!isRoot) ...[
        const PopupMenuDivider(height: 8),
        item(l10n.explorerMenuRename, () => actions.rename(path), hint: 'F2'),
        item(l10n.explorerMenuDelete, () => actions.delete(path), hint: 'Del'),
      ],
      const PopupMenuDivider(height: 8),
      item(l10n.explorerMenuCopyPath, () => actions.copyPath(path)),
      item(l10n.explorerMenuReveal, () => actions.reveal(path)),
    ];
    final run = await showMenu<VoidCallback>(
      context: context,
      position: RelativeRect.fromRect(global & const Size(1, 1), Offset.zero & overlay.size),
      items: entries,
      // 기본 300ms 는 굼떠 보인다. 닫힐 때도 같은 시간을 쓴다.
      popUpAnimationStyle: const AnimationStyle(duration: Duration(milliseconds: 60)),
    );
    run?.call();
  }

  // ── 끌기 ─────────────────────────────────────────────────────────────────

  /// 줄에서 누른 채 이만큼 움직이면 끌기가 시작된다.
  static const _dragSlop = 8.0;

  void _onPointerDown(PointerDownEvent e, _Row row) {
    if (widget.actions == null || e.buttons != kPrimaryButton || _samePath(row.path, widget.root)) {
      _pressPath = null;
      return;
    }
    _pressPath = row.path;
    _pressAt = e.position;
  }

  void _onPointerMove(PointerMoveEvent e) {
    final path = _pressPath;
    final from = _pressAt;
    if (path == null || from == null || (e.position - from).distance < _dragSlop) return;
    _pressPath = null;
    _beginDrag(path);
  }

  Future<void> _beginDrag(String path) async {
    final actions = widget.actions;
    if (actions == null) return;
    ExplorerDrag.begin([path]);
    try {
      await NativeFiles.startDrag([path]);
    } finally {
      // 놓기 알림이 끌기 종료 뒤에 도착할 수 있어서 잠깐 더 "우리 끌기"로 둔다.
      Future<void>.delayed(const Duration(milliseconds: 400), ExplorerDrag.end);
      if (mounted) setState(() => _dropDir = null);
    }
    await actions.dragEnded([path]);
  }

  void _onPointerEnd(PointerEvent e) => _pressPath = null;

  // ── 놓기 ─────────────────────────────────────────────────────────────────

  /// 트리 안의 위치(세로)가 가리키는 폴더: 폴더 줄이면 그 폴더, 파일 줄이면 그 파일의 폴더, 빈 곳이면 루트.
  String _dropTargetAt(Offset local) {
    final rows = _rows();
    final y = local.dy - 4 + (_scroll.hasClients ? _scroll.offset : 0);
    final i = (y / fileTreeRowHeight).floor();
    if (i < 0 || i >= rows.length) return widget.root;
    final r = rows[i];
    if (!r.selectable) return widget.root;
    return r.isDir ? r.path : _dirName(r.path);
  }

  void _hoverDrop(DropEventDetails d) {
    final target = _dropTargetAt(d.localPosition);
    if (target != _dropDir) setState(() => _dropDir = target);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (_onFileKey(event.logicalKey, keyboard)) return KeyEventResult.handled;
    // ⌘/Ctrl/Alt 가 눌린 조합은 셸의 단축키에 맡긴다.
    if (keyboard.isMetaPressed || keyboard.isControlPressed || keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final rows = _rows().where((r) => r.selectable).toList();
    if (rows.isEmpty) return KeyEventResult.ignored;
    final i = rows.indexWhere((r) => _samePath(r.path, _selected));
    final key = event.logicalKey;

    void move(int to) => _select(rows[to.clamp(0, rows.length - 1)].path, scroll: true);

    if (key == LogicalKeyboardKey.arrowDown) {
      move(i < 0 ? 0 : i + 1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      move(i < 0 ? 0 : i - 1);
    } else if (key == LogicalKeyboardKey.home) {
      move(0);
    } else if (key == LogicalKeyboardKey.end) {
      move(rows.length - 1);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      if (i < 0) return KeyEventResult.ignored;
      final r = rows[i];
      if (!r.isDir) return KeyEventResult.handled;
      if (!_expanded.contains(r.path)) {
        _toggle(r.path);
      } else if (i + 1 < rows.length && rows[i + 1].depth > r.depth) {
        move(i + 1); // 첫 자식으로
      }
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      if (i < 0) return KeyEventResult.ignored;
      final r = rows[i];
      if (r.isDir && _expanded.contains(r.path) && r.path != widget.root) {
        _toggle(r.path);
      } else {
        // 부모 폴더로
        for (var j = i - 1; j >= 0; j--) {
          if (rows[j].depth < r.depth) {
            move(j);
            break;
          }
        }
      }
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (i < 0) return KeyEventResult.ignored;
      final r = rows[i];
      if (r.isDir) {
        _toggle(r.path);
      } else {
        widget.onOpenFile(r.path);
      }
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    final actions = widget.actions;
    Widget tree = Focus(
      focusNode: _focus,
      onKeyEvent: _onKey,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        // 줄 밖의 빈 곳을 오른쪽으로 누르면 루트 폴더의 메뉴.
        // 누름(tapDown)이 아니라 뗌에 연다. tapDown 은 겹친 감지기(줄 + 여기) 모두에게
        // 올 수 있어 메뉴가 두 개 뜬다. tapUp 은 이긴 하나에게만 온다.
        onSecondaryTapUp: actions == null
            ? null
            : (d) => _showMenu(d.globalPosition, widget.root, isDir: true),
        child: ListView.builder(
          key: _boxKey,
          controller: _scroll,
          padding: const EdgeInsets.symmetric(vertical: 4),
          itemExtent: fileTreeRowHeight,
          itemCount: rows.length,
          itemBuilder: (context, i) {
            final r = rows[i];
            return Listener(
              key: ValueKey('tree-row:${r.path}'),
              onPointerDown: (e) => _onPointerDown(e, r),
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerEnd,
              onPointerCancel: _onPointerEnd,
              child: GestureDetector(
                behavior: HitTestBehavior.deferToChild,
                onSecondaryTapUp: actions == null || !r.selectable
                    ? null
                    : (d) {
                        _focus.requestFocus();
                        _select(r.path);
                        _showMenu(d.globalPosition, r.path, isDir: r.isDir);
                      },
                child: _RowTile(
                  row: r,
                  expanded: _expanded.contains(r.path),
                  selected: _samePath(r.path, _selected),
                  focused: _focus.hasFocus,
                  active: r.path == widget.activePath,
                  dropTarget: _dropDir != null && _samePath(r.path, _dropDir),
                  onTap: r.selectable ? () => _tap(r) : null,
                ),
              ),
            );
          },
        ),
      ),
    );
    if (actions != null) {
      tree = DropTarget(
        // 숨은 패널로 살아 있는 동안에는 받지 않는다 (놓은 자리만 보고 받아 버린다).
        enable: TickerMode.valuesOf(context).enabled,
        onDragEntered: _hoverDrop,
        onDragUpdated: _hoverDrop,
        onDragExited: (_) => setState(() => _dropDir = null),
        onDragDone: (d) {
          final target = _dropTargetAt(d.localPosition);
          setState(() => _dropDir = null);
          actions.dropInto([for (final f in d.files) f.path], target);
        },
        child: tree,
      );
    }
    return tree;
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({
    required this.row,
    required this.expanded,
    required this.selected,
    required this.focused,
    required this.active,
    required this.onTap,
    this.dropTarget = false,
  });

  /// 끌어 온 것을 놓으면 들어갈 폴더인가 (강조).
  final bool dropTarget;
  final _Row row;
  final bool expanded;
  final bool selected;

  /// 트리에 키보드 포커스가 있는가 — 선택 강조가 더 진하다.
  final bool focused;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final indent = 8.0 + row.depth * 14;

    if (row.kind == _Kind.error) {
      return Padding(
        padding: EdgeInsets.fromLTRB(indent + 20, 2, 8, 2),
        child: Text(
          row.text ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
        ),
      );
    }

    final background = dropTarget
        ? scheme.primary.withValues(alpha: 0.22)
        : selected
        ? (focused ? scheme.primaryContainer : scheme.primaryContainer.withValues(alpha: 0.5))
        : null;
    final textStyle = active ? TextStyle(color: scheme.primary, fontWeight: FontWeight.w700) : null;

    final Widget leading;
    if (row.isDir) {
      leading = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(expanded ? Icons.expand_more_rounded : Icons.chevron_right_rounded, size: 16),
          const SizedBox(width: 2),
          Icon(
            expanded ? Icons.folder_open_rounded : Icons.folder_rounded,
            size: 16,
            color: scheme.primary,
          ),
        ],
      );
    } else {
      final icon = context.fileIcon(fileKindOf(row.path));
      leading = Padding(
        padding: const EdgeInsets.only(left: 18),
        child: Icon(icon.icon, size: 15, color: icon.color),
      );
    }

    final tile = InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.fromLTRB(indent, 0, 8, 0),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _baseName(row.path),
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
            ),
          ],
        ),
      ),
    );
    return Semantics(
      selected: selected,
      child: background == null
          ? Material(type: MaterialType.transparency, child: tile)
          : Material(color: background, child: tile),
    );
  }
}
