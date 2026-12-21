// 빠른 열기: 파일 이름 일부를 치면 맞는 파일이 점수 순으로 나온다 (daylight-workbench 에서 옮겼다).
// 고른 파일의 절대 경로를 돌려준다. 취소하면 null.
// [Taskbench에서 달라진 곳] 단축키는 ⌘/Ctrl+Shift+O — ⌘P 는 Git 칸의 Push 가 쓴다. 아이콘은 `Icons.x`.
// 단계 20: 앞 글자로 쪽을 바꾼다 (VS Code 와 같다) — `@` 지금 파일의 심볼(개요), `#` 프로젝트의 심볼, `:` 줄 번호.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../editor/line_edits.dart';
import '../editor/symbol_index.dart';
import '../editor/symbols.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'file_icons.dart';
import 'file_kind.dart';
import 'project_files.dart';

/// 빠른 열기에서 고른 곳. [line]이 0 이면 파일만 연다.
class QuickOpenPick {
  const QuickOpenPick(this.path, {this.line = 0, this.column = 1});

  final String path;
  final int line;
  final int column;
}

/// 파일만 고르는 빠른 열기 (절대 경로).
Future<String?> showQuickOpen(
  BuildContext context, {
  required String root,
  required Future<List<String>> files,
}) async => (await showQuickOpenAt(context, root: root, files: files))?.path;

/// 빠른 열기. [currentPath]·[currentSymbols]가 있으면 `@`(지금 파일의 심볼)·`:`(줄)을, [projectSymbols]가 있으면
/// `#`(프로젝트 심볼)을 쓸 수 있다. [initial]로 처음 글을 넣어 둔다 (예: 개요는 `@`).
Future<QuickOpenPick?> showQuickOpenAt(
  BuildContext context, {
  required String root,
  required Future<List<String>> files,
  String? currentPath,
  List<CodeSymbol> Function()? currentSymbols,
  Future<List<IndexedSymbol>> Function()? projectSymbols,
  String initial = '',
}) {
  return showDialog<QuickOpenPick>(
    context: context,
    builder: (context) => _QuickOpen(
      root: root,
      files: files,
      currentPath: currentPath,
      currentSymbols: currentSymbols,
      projectSymbols: projectSymbols,
      initial: initial,
    ),
  );
}

/// 목록의 한 줄.
class _Item {
  const _Item({required this.icon, required this.color, required this.title, this.subtitle, required this.pick});

  final IconData icon;
  final Color? color;
  final String title;
  final String? subtitle;
  final QuickOpenPick pick;
}

IconData symbolIcon(SymbolKind kind) => switch (kind) {
  SymbolKind.type => Icons.data_object_rounded,
  SymbolKind.function || SymbolKind.method => Icons.functions_rounded,
  SymbolKind.field => Icons.label_outline_rounded,
  SymbolKind.heading => Icons.title_rounded,
  SymbolKind.key => Icons.vpn_key_outlined,
  SymbolKind.resource => Icons.style_outlined,
};

class _QuickOpen extends StatefulWidget {
  const _QuickOpen({
    required this.root,
    required this.files,
    this.currentPath,
    this.currentSymbols,
    this.projectSymbols,
    this.initial = '',
  });

  final String root;
  final Future<List<String>> files;
  final String? currentPath;
  final List<CodeSymbol> Function()? currentSymbols;
  final Future<List<IndexedSymbol>> Function()? projectSymbols;
  final String initial;

  @override
  State<_QuickOpen> createState() => _QuickOpenState();
}

class _QuickOpenState extends State<_QuickOpen> {
  late final _query = TextEditingController(text: widget.initial)
    ..selection = TextSelection.collapsed(offset: widget.initial.length);
  bool _started = false;
  List<String>? _all;
  List<CodeSymbol>? _fileSymbols;
  List<IndexedSymbol>? _projectSymbols;
  bool _loadingProject = false;
  List<_Item> _shown = const [];
  int _selected = 0;

  @override
  void initState() {
    super.initState();
    widget.files.then((f) {
      if (!mounted) return;
      setState(() {
        _all = f;
        _refilter();
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 처음 목록 (`@`·`:` 은 파일 목록을 기다리지 않는다). 번역 문구를 써서 initState 가 아니라 여기서.
    if (!_started) {
      _started = true;
      _refilter();
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String get _sep => Platform.pathSeparator;

  /// 지금 쪽이 아직 목록을 읽는 중인가.
  bool get _loading {
    final q = _query.text.trimLeft();
    if (q.startsWith('#')) return _projectSymbols == null;
    if (q.startsWith('@') || q.startsWith(':')) return false;
    return _all == null;
  }

  void _refilter() {
    _selected = 0;
    final q = _query.text.trim();
    if (q.startsWith(':') && widget.currentPath != null) {
      final target = parseGoToLine(q.substring(1));
      _shown = target == null
          ? const []
          : [
              _Item(
                icon: Icons.format_list_numbered_rounded,
                color: null,
                title: AppLocalizations.of(context).quickOpenGoToLine(target.$1),
                pick: QuickOpenPick(widget.currentPath!, line: target.$1, column: target.$2),
              ),
            ];
      return;
    }
    if (q.startsWith('@') && widget.currentSymbols != null && widget.currentPath != null) {
      final all = _fileSymbols ??= widget.currentSymbols!();
      final rest = q.substring(1).trim();
      final ranked = rest.isEmpty ? all : _rank(rest, all, (s) => s.name);
      _shown = [
        for (final s in ranked.take(300))
          _Item(
            icon: symbolIcon(s.kind),
            color: null,
            title: s.name,
            subtitle: s.container == null ? ':${s.line}' : '${s.container} · :${s.line}',
            pick: QuickOpenPick(widget.currentPath!, line: s.line, column: s.column),
          ),
      ];
      return;
    }
    if (q.startsWith('#') && widget.projectSymbols != null) {
      final all = _projectSymbols;
      if (all == null) {
        if (!_loadingProject) {
          _loadingProject = true;
          widget.projectSymbols!().then((list) {
            if (!mounted) return;
            setState(() {
              _projectSymbols = list;
              _refilter();
            });
          });
        }
        _shown = const [];
        return;
      }
      final rest = q.substring(1).trim();
      if (rest.isEmpty) {
        _shown = const [];
        return;
      }
      _shown = [
        for (final s in _rank(rest, all, (e) => e.symbol.name).take(100))
          _Item(
            icon: symbolIcon(s.symbol.kind),
            color: null,
            title: s.symbol.name,
            subtitle: '${s.path}:${s.symbol.line}',
            pick: QuickOpenPick(
              '${widget.root}$_sep${s.path.replaceAll('/', _sep)}',
              line: s.symbol.line,
              column: s.symbol.column,
            ),
          ),
      ];
      return;
    }
    final files = _all;
    if (files == null) {
      _shown = const [];
      return;
    }
    _shown = [
      for (final rel in rankFiles(q, files)) _fileItem(rel),
    ];
  }

  _Item _fileItem(String rel) {
    final slash = rel.lastIndexOf('/');
    final icon = context.fileIcon(fileKindOf(rel));
    return _Item(
      icon: icon.icon,
      color: icon.color,
      title: slash < 0 ? rel : rel.substring(slash + 1),
      subtitle: slash < 0 ? null : rel.substring(0, slash),
      pick: QuickOpenPick('${widget.root}$_sep${rel.replaceAll('/', _sep)}'),
    );
  }

  /// 이름 점수 순 (같은 점수는 원래 순서).
  static List<T> _rank<T>(String query, List<T> items, String Function(T) name) {
    final scored = <(int, int, T)>[];
    for (var i = 0; i < items.length; i++) {
      final s = fuzzyScore(query, name(items[i]));
      if (s != null) scored.add((s, i, items[i]));
    }
    scored.sort((a, b) => b.$1 != a.$1 ? b.$1.compareTo(a.$1) : a.$2.compareTo(b.$2));
    return [for (final e in scored) e.$3];
  }

  void _move(int delta) {
    if (_shown.isEmpty) return;
    setState(() => _selected = (_selected + delta).clamp(0, _shown.length - 1));
  }

  void _open(_Item item) => Navigator.of(context).pop(item.pick);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(
        top: 80,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 460),
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowDown): () => _move(1),
            const SingleActivator(LogicalKeyboardKey.arrowUp): () => _move(-1),
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _query,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: widget.currentSymbols != null || widget.projectSymbols != null
                        ? l10n.quickOpenSymbolHint
                        : l10n.quickOpenHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  ),
                  onChanged: (_) => setState(_refilter),
                  onSubmitted: (_) {
                    if (_shown.isNotEmpty) _open(_shown[_selected]);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Flexible(
                  child: _loading
                      ? _note(theme, l10n.quickOpenLoading)
                      : _shown.isEmpty
                      ? _note(theme, _query.text.trimLeft().startsWith('#') ? l10n.quickOpenNoSymbols : l10n.quickOpenNoMatch)
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _shown.length,
                          itemBuilder: (context, i) {
                            final item = _shown[i];
                            return ListTile(
                              dense: true,
                              selected: i == _selected,
                              selectedTileColor:
                                  theme.colorScheme.secondaryContainer,
                              leading: Icon(
                                item.icon,
                                size: 18,
                                color: item.color,
                              ),
                              title: Text(item.title),
                              subtitle: item.subtitle == null
                                  ? null
                                  : Text(
                                      item.subtitle!,
                                      style: AppFonts.mono.copyWith(
                                        fontSize: 11,
                                      ),
                                    ),
                              onTap: () => _open(item),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _note(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: Text(text, style: theme.textTheme.bodySmall),
  );
}
