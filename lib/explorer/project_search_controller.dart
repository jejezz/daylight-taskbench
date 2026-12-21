// 프로젝트 검색·바꾸기의 상태 (PLAN.md 단계 18). 셸이 쥐어서 탐색기를 껐다 켜도 검색어와 결과가 남는다.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../editor/editor_controller.dart';
import 'project_search.dart';

/// 바꾸기 결과. [skipped]는 디스크에서 읽거나 쓰지 못한 파일.
class ReplaceOutcome {
  const ReplaceOutcome({
    required this.count,
    required this.files,
    required this.skipped,
  });

  final int count;
  final int files;
  final List<String> skipped;
}

class ProjectSearchController extends ChangeNotifier {
  ProjectSearchController({
    required this.rootOf,
    this.editor,
    Future<SearchResult> Function(SearchRequest)? search,
    this.debounce = const Duration(milliseconds: 300),
  }) : _search = search ?? searchProject {
    query.addListener(_onQueryChanged);
  }

  /// 지금 저장소 루트. 저장소가 바뀌면 앞 저장소의 결과는 보이지 않는다.
  final String? Function() rootOf;

  /// 열린 탭: 편집 중인 글에서 찾고, 바꾸기도 그 탭에 한다. null 이면 디스크만.
  final EditorController? editor;
  final Future<SearchResult> Function(SearchRequest) _search;
  final Duration debounce;

  final query = TextEditingController();
  final replacement = TextEditingController();
  final queryFocus = FocusNode();

  /// 탐색기가 검색 쪽을 보이고 있나 (아니면 파일 트리).
  bool get visible => _visible;
  bool _visible = false;

  /// 바꾸기 입력 줄을 보이나.
  bool get replaceOpen => _replaceOpen;
  bool _replaceOpen = false;

  SearchOptions get options => _options;
  SearchOptions _options = const SearchOptions();

  /// 지금 저장소에서 찾은 결과. 다른 저장소에서 찾은 것이면 빈 결과.
  SearchResult get result =>
      _resultRoot == rootOf() ? _result : const SearchResult();
  SearchResult _result = const SearchResult();
  String? _resultRoot;

  bool get searching => _searching;
  bool _searching = false;

  bool get replacing => _replacing;
  bool _replacing = false;

  int _generation = 0;
  Timer? _timer;
  String _lastQuery = '';

  /// 검색 쪽을 보이고 검색어 칸에 포커스를 준다 (⌘/Ctrl+Shift+H). 에디터에서 고른 글이 있으면 [selected]로 채운다.
  void show({String? selected}) {
    _visible = true;
    if (selected != null && selected.isNotEmpty && !selected.contains('\n')) {
      query.text = selected;
    }
    query.selection = TextSelection(baseOffset: 0, extentOffset: query.text.length);
    notifyListeners();
    // 다른 저장소에서 찾았던 검색어면 지금 저장소에서 다시 찾는다.
    if (query.text.isNotEmpty && _resultRoot != rootOf()) rerun();
    // 탐색기가 막 켜졌으면 칸이 아직 없다 — 그린 뒤에 포커스를 준다.
    WidgetsBinding.instance.addPostFrameCallback((_) => queryFocus.requestFocus());
  }

  /// 파일 트리로 돌아간다. 검색어와 결과는 남긴다.
  void hide() {
    if (!_visible) return;
    _visible = false;
    notifyListeners();
  }

  void toggleReplace() {
    _replaceOpen = !_replaceOpen;
    notifyListeners();
  }

  void setOptions(SearchOptions value) {
    _options = value;
    notifyListeners();
    rerun();
  }

  void _onQueryChanged() {
    if (query.text == _lastQuery) return; // 선택만 바뀐 것
    _timer?.cancel();
    _timer = Timer(debounce, rerun);
  }

  /// 지금 검색어·설정으로 다시 찾는다. 앞서 시작한 찾기의 결과는 버린다.
  Future<void> rerun() async {
    _timer?.cancel();
    final root = rootOf();
    final text = query.text;
    _lastQuery = text;
    final generation = ++_generation;
    if (root == null || text.isEmpty) {
      _result = const SearchResult();
      _resultRoot = root;
      _searching = false;
      notifyListeners();
      return;
    }
    _searching = true;
    notifyListeners();
    final r = await _search(
      SearchRequest(
        root: root,
        query: text,
        options: _options,
        overrides: editor?.openTexts() ?? const {},
      ),
    );
    if (generation != _generation) return;
    _result = r;
    _resultRoot = root;
    _searching = false;
    notifyListeners();
  }

  /// 지금 결과의 파일들에서 모두 바꾼다. 열린 파일은 편집기 글을 바꾸고(저장하지 않음·실행 취소 가능),
  /// 나머지는 디스크에 바로 쓴다. 끝나면 다시 찾는다.
  Future<ReplaceOutcome> replaceAll() async {
    final text = query.text;
    final with_ = replacement.text;
    var count = 0;
    var files = 0;
    final skipped = <String>[];
    final found = result;
    if (text.isEmpty || found.files.isEmpty) {
      return const ReplaceOutcome(count: 0, files: 0, skipped: []);
    }
    _replacing = true;
    notifyListeners();
    try {
      final open = editor?.openTexts() ?? const <String, String>{};
      for (final f in found.files) {
        final current = open[f.path] ?? editor?.tabFor(f.path)?.controller.text;
        try {
          if (current != null) {
            final (next, n) = replaceInText(current, text, with_, _options);
            if (n == 0) continue;
            editor!.replaceOpenText(f.path, next);
            count += n;
            files++;
          } else {
            final file = File(f.path);
            final before = utf8.decode(await file.readAsBytes());
            final (next, n) = replaceInText(before, text, with_, _options);
            if (n == 0) continue;
            await file.writeAsBytes(utf8.encode(next), flush: true);
            count += n;
            files++;
          }
        } on Object {
          skipped.add(f.relative);
        }
      }
    } finally {
      _replacing = false;
    }
    await rerun();
    return ReplaceOutcome(count: count, files: files, skipped: skipped);
  }

  @override
  void dispose() {
    _timer?.cancel();
    query.dispose();
    replacement.dispose();
    queryFocus.dispose();
    super.dispose();
  }
}
