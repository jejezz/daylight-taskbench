// 열린 편집기 탭과 그 파일들 (daylight-workbench 의 StudioController 에서 편집기 탭에 해당하는 부분을 줄여 옮겼다).
// 탭 열기·닫기·순서·저장·디스크 변경 감지만 한다. 프로젝트(저장소) 열기·worktree·git 비교·정렬은 여기 없다 —
// 저장소는 Workspace 가 쥔다.
//
// 알림 문구는 번역이 필요해서 컨트롤러는 [EditorMessage](종류 + 값)만 남기고, 화면이 번역해 보여 준다.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:re_editor/re_editor.dart';

import '../lsp/lsp_manager.dart';
import '../lsp/lsp_types.dart';
import 'editor_tab.dart';
import 'line_diff.dart';
import 'navigation.dart';
import 'symbol_index.dart';
import 'formatters.dart';

enum EditorMessageKind {
  fileTooLarge,
  notUtf8Open,
  readFailed,
  saveFailed,
  diskChangedSaveBlocked,
  changedNotUtf8,
  changedReloaded,
  reloadedFromDisk,
  notUtf8Reload,
  formatted,
  alreadyFormatted,
  formatNoDart,
  formatTempWriteFailed,
  formatFailed,
  formatFailedDetail,
  formatJsonInvalid,

  /// 브랜치·커밋이 바뀐 뒤 열린 파일을 정리한 결과의 요약. [EditorMessage.counts]는 [다시 읽음, 닫음, 수정 중이라 남김].
  headChanged,

  /// 커서 밑 낱말([EditorMessage.arg])의 정의를 찾지 못했다.
  noDefinition,

  /// 짝 파일(axaml↔cs, 코드↔테스트)이 없다.
  noCompanion,

  /// 이 파일에는 커밋 이후 바뀐 곳이 없다 (또는 Git 이 보지 않는 파일).
  noChanges,

  /// 이름을 바꿨다. [EditorMessage.counts]는 [바꾼 곳, 파일 수].
  renamed,

  /// 언어 서버가 이 자리의 이름을 바꿀 수 없다고 했다 (또는 서버가 없다).
  renameUnavailable,

  /// 이름 바꾸기 중 파일을 쓰지 못했다 ([EditorMessage.arg]는 오류).
  renameFailed,
}

/// 화면이 번역해서 보여 주는 알림 하나. [arg]는 파일 이름 또는 오류 문구.
class EditorMessage {
  const EditorMessage(this.kind, [this.arg = '', this.counts = const []]);

  final EditorMessageKind kind;
  final String arg;

  /// 요약 알림이 쓰는 개수들.
  final List<int> counts;
}

/// 경로 비교용 키: 구분자를 `/`로 통일하고 Windows 에서는 대소문자를 무시한다.
String pathKey(String path) {
  final p = path.replaceAll('\\', '/');
  return Platform.isWindows ? p.toLowerCase() : p;
}

/// [EditorController._applyDiskChange]의 결과: 화면을 다시 그릴 일이 없다 / 다시 그리기만 / 고치지 않은 탭을 다시 읽었다 /
/// 고치던 탭이라 건드리지 않고 표시만 했다.
enum _DiskOutcome { none, redraw, reloaded, keptMine }

class EditorController extends ChangeNotifier {
  EditorController({
    this.formatDart,
    this.formatOnSave,
    this.onSaved,
    this.baseTextOf,
    this.symbols,
    this.rootOf,
    this.lsp,
  });

  /// 언어 서버 (단계 21). 있으면 글을 서버와 맞추고, 정의·호버·완성·이름 바꾸기를 먼저 서버에 묻는다.
  final LspManager? lsp;

  /// 글이 바뀐 뒤 서버에 알리기까지 (입력을 모은다).
  static const lspChangeDelay = Duration(milliseconds: 150);
  final _lspTimers = <EditorTab, Timer>{};

  /// 파일의 커밋된(HEAD) 글. 셸이 git 으로 읽어 준다 — 에디터는 Git 을 모른다 (§1.13). 없거나 null 이면 변경 표시가 없다.
  final Future<String?> Function(String path)? baseTextOf;

  /// 프로젝트 심볼 색인 ("정의로 이동"·빠른 열기의 `#`). 없으면 지금 파일 안에서만 찾는다.
  final SymbolIndex? symbols;

  /// 저장소 루트. 정의 찾기·짝 파일이 프로젝트 밖으로 나가지 않게 한다.
  final String? Function()? rootOf;

  /// 파일을 디스크에 쓴 뒤 불린다 (경로). 셸이 hot reload·분석을 잇는다 — 에디터는 그 뒤를 모른다.
  final void Function(String path)? onSaved;

  /// Dart 글을 정렬한다 (`dart format`). 없으면 Dart 정렬 기능을 쓸 수 없다.
  final Future<FormatResult> Function(String path, String text)? formatDart;

  /// 저장하기 직전에 정렬할지. 없으면 정렬하지 않는다.
  final bool Function()? formatOnSave;

  /// 이보다 큰 파일은 열지 않는다.
  static const maxFileBytes = 2 * 1024 * 1024;

  final List<EditorTab> tabs = [];
  int activeIndex = -1;

  /// 제목 없는 새 탭을 처음 저장할 때 파일 경로를 정한다 (이름을 묻고 파일을 만든다). 취소하면 null.
  /// 화면(셸)이 대화상자를 띄우는 함수를 꽂는다. 없으면 제목 없는 탭은 저장할 수 없다.
  Future<String?> Function(EditorTab tab)? pickSavePath;

  /// 언어 서버가 없거나 멈췄을 때 도구 줄의 상태를 누르면 (셸이 설정의 "언어 서버" 칸을 연다).
  VoidCallback? onLspHelp;

  /// 제목 없는 탭이 파일이 되는 등 디스크에 파일이 생기거나 옮겨질 때 올라간다 — 탐색기가 다시 읽는 신호.
  int fileSystemRevision = 0;

  /// 마지막으로 [fileSystemRevision]을 올린 파일 경로 (탐색기가 그 파일을 고르게 한다).
  String? lastChangedPath;

  /// 마지막으로 낸 알림(열 수 없는 파일, 저장 실패 등). 화면이 보여 주고 [clearMessage]로 지운다.
  EditorMessage? message;

  bool _disposed = false;

  EditorTab? get activeTab =>
      activeIndex >= 0 && activeIndex < tabs.length ? tabs[activeIndex] : null;

  /// [path]를 가진 탭. 경로 표기(구분자·대소문자)가 달라도 같은 파일이면 찾는다.
  EditorTab? tabFor(String path) {
    final key = pathKey(path);
    return tabs.where((t) => pathKey(t.path) == key).firstOrNull;
  }

  /// 파일을 탭으로 연다. 이미 열려 있으면 그 탭으로 옮긴다. 열지 못했으면 [message]를 남긴다.
  Future<void> openFile(String path) async {
    final existing = tabs.indexWhere((t) => pathKey(t.path) == pathKey(path));
    if (existing >= 0) {
      activeIndex = existing;
      notifyListeners();
      return;
    }
    final file = File(path);
    final name = file.uri.pathSegments.last;
    try {
      if (await file.length() > maxFileBytes) {
        message = EditorMessage(EditorMessageKind.fileTooLarge, name);
        notifyListeners();
        return;
      }
      final text = utf8.decode(await file.readAsBytes());
      final tab = EditorTab(path, text)..stamp = await _stampOf(path);
      _watch(tab);
      tabs.add(tab);
      activeIndex = tabs.length - 1;
      unawaited(loadBase(tab));
      lsp?.opened(path, tab.controller.text);
    } on FormatException {
      message = EditorMessage(EditorMessageKind.notUtf8Open, name);
    } on FileSystemException catch (e) {
      message = EditorMessage(EditorMessageKind.readFailed, e.message);
    }
    notifyListeners();
  }

  /// 파일이 아직 없는 새 탭을 연다 ("제목 없음 N"). 처음 저장할 때 이름을 묻는다.
  EditorTab openUntitled() {
    final used = {for (final t in tabs) t.untitledNumber};
    var n = 1;
    while (used.contains(n)) {
      n++;
    }
    final tab = EditorTab('', '', untitledNumber: n);
    _watch(tab);
    tabs.add(tab);
    activeIndex = tabs.length - 1;
    notifyListeners();
    return tab;
  }

  /// 탐색기에서 [from]이 [to]로 이름이 바뀌거나 옮겨졌다 (폴더면 그 안의 파일까지). 열린 탭의 경로를 따라 바꾼다.
  Future<void> pathMoved(String from, String to) async {
    final fromKey = pathKey(from);
    var changed = false;
    for (final tab in tabs) {
      if (tab.isUntitled) continue;
      final key = pathKey(tab.path);
      String? newPath;
      if (key == fromKey) {
        newPath = to;
      } else if (key.startsWith('$fromKey/')) {
        // 폴더가 옮겨졌다: 앞부분만 바꾸고 나머지(하위 경로)는 원래 표기를 유지한다.
        final rest = tab.path.substring(from.length);
        newPath = '$to$rest';
      }
      if (newPath == null) continue;
      lsp?.closed(tab.path);
      tab.bindToPath(newPath);
      unawaited(loadBase(tab));
      lsp?.opened(newPath, tab.controller.text);
      tab.stamp = await _stampOf(newPath);
      tab.external = ExternalChange.none;
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// 탐색기에서 [path]가 지워졌다 (폴더면 그 안의 파일까지). 고치지 않은 탭은 닫고, 고치던 탭은 남겨 "파일이 사라졌다"로 표시한다.
  void pathRemoved(String path) {
    final key = pathKey(path);
    var changed = false;
    for (final tab in List.of(tabs)) {
      if (tab.isUntitled) continue;
      final k = pathKey(tab.path);
      if (k != key && !k.startsWith('$key/')) continue;
      changed = true;
      if (tab.dirty) {
        tab.external = ExternalChange.deleted;
        tab.stamp = null;
      } else {
        final i = tabs.indexOf(tab);
        final wasActive = i == activeIndex;
        tabs.removeAt(i);
        _lspTimers.remove(tab)?.cancel();
        lsp?.closed(tab.path);
        if (activeIndex > i || (wasActive && activeIndex >= tabs.length)) activeIndex -= 1;
        Future<void>.microtask(tab.dispose);
      }
    }
    if (tabs.isEmpty) activeIndex = -1;
    if (changed) notifyListeners();
  }

  /// 파일을 열고 [line]/[column](1부터)에 커서를 두어 보여 준다. 오류 목록·검색 결과에서 이동할 때 쓴다.
  Future<void> openAt(String path, int line, int column) async {
    await openFile(path);
    final tab = tabFor(path);
    if (tab == null) return;
    goTo(tab, line, column);
  }

  /// 이미 열린 [tab]의 [line]/[column](1부터)에 커서를 두고 보여 준다. 범위를 넘으면 끝에 맞춘다. "줄로 가기"(Ctrl+G)가 쓴다.
  void goTo(EditorTab tab, int line, int column) {
    if (!tabs.contains(tab)) return;
    tab.preview = false; // Markdown 보기에서는 커서도 줄도 보이지 않는다
    activeIndex = tabs.indexOf(tab);
    final lines = tab.controller.codeLines;
    final index = (line - 1).clamp(0, lines.length - 1);
    final offset = (column - 1).clamp(0, lines[index].text.length);
    tab.controller.selection = CodeLineSelection.collapsed(
      index: index,
      offset: offset,
    );
    notifyListeners();
    // 편집기가 화면에 올라와 배치를 마친 뒤에 그 줄이 가운데 오게 스크롤한다.
    void center() {
      try {
        tab.controller.makeCursorCenterIfInvisible();
      } on Object {
        // 편집기가 아직 붙지 않았으면 선택만 남는다.
      }
      tab.focusNode.requestFocus();
    }

    SchedulerBinding.instance.addPostFrameCallback(
      (_) => SchedulerBinding.instance.addPostFrameCallback((_) => center()),
    );
  }

  void selectTab(int index) {
    if (index < 0 || index >= tabs.length || index == activeIndex) return;
    activeIndex = index;
    notifyListeners();
  }

  /// 탭을 끌어서 순서를 바꾼다. [newIndex]는 옮긴 뒤의 자리다. 보고 있던 탭은 그대로 보고 있는다.
  void moveTab(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= tabs.length) return;
    newIndex = newIndex.clamp(0, tabs.length - 1);
    if (newIndex == oldIndex) return;
    final active = activeTab;
    tabs.insert(newIndex, tabs.removeAt(oldIndex));
    if (active != null) activeIndex = tabs.indexOf(active);
    notifyListeners();
  }

  void closeTab(int index) {
    if (index < 0 || index >= tabs.length) return;
    final tab = tabs.removeAt(index);
    _lspTimers.remove(tab)?.cancel();
    if (!tab.isUntitled) lsp?.closed(tab.path);
    if (activeIndex > index || activeIndex >= tabs.length) activeIndex -= 1;
    if (tabs.isEmpty) activeIndex = -1;
    notifyListeners();
    // 편집기 위젯이 이 탭을 내려놓은 다음에 정리한다.
    Future<void>.microtask(tab.dispose);
  }

  /// 수정 여부가 바뀔 때만 화면을 다시 그린다 (커서 이동·글자 입력마다 전체를 그리지 않는다).
  void _watch(EditorTab tab) {
    var wasDirty = false;
    var lines = tab.controller.codeLines;
    void moveCursor() {
      final at = tab.controller.selection;
      tab.cursor.value = (at.extentIndex, at.extentOffset);
    }

    tab.controller.addListener(() {
      _afterBuild(() {
        if (tabs.contains(tab)) moveCursor();
      });
      tab.scheduleChanges();
      if (!identical(lines, tab.controller.codeLines)) {
        lines = tab.controller.codeLines;
        _scheduleLsp(tab);
      }
      final now = tab.dirty;
      if (now == wasDirty) return;
      wasDirty = now;
      _notifySafely();
    });
  }

  /// 편집기가 그려지는 도중(초기화·선택 영역 정리)에 값이 바뀌면 그 프레임이 끝난 뒤에 알린다.
  void _notifySafely() => _afterBuild(notifyListeners);

  void _afterBuild(VoidCallback run) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) run();
      });
    } else {
      run();
    }
  }

  // --- 저장 ----------------------------------------------------------------

  /// 탭의 글을 파일에 쓴다. 디스크의 파일이 따로 바뀐 상태면 덮어쓰지 않고 false.
  Future<bool> save(EditorTab tab) async {
    if (tab.isUntitled) {
      final picked = await pickSavePath?.call(tab);
      if (picked == null || !tabs.contains(tab)) return false; // 이름 묻기를 취소했다
      tab.bindToPath(picked);
      lsp?.opened(picked, tab.controller.text);
      fileSystemRevision++;
      lastChangedPath = picked;
    }
    if (tab.external == ExternalChange.modified) {
      message = const EditorMessage(EditorMessageKind.diskChangedSaveBlocked);
      notifyListeners();
      return false;
    }
    if (formatOnSave?.call() ?? false) {
      // 문법 오류 등으로 정렬하지 못해도 저장은 한다 — 정렬은 덤이다.
      final r = await _formatted(tab);
      if (r != null && r.ok) _applyFormatted(tab, r.text!);
    }
    try {
      await File(tab.path).writeAsString(tab.controller.text);
      tab.savedText = tab.controller.text;
      tab.stamp = await _stampOf(tab.path);
      tab.external = ExternalChange.none;
      symbols?.invalidate();
      flushLsp(tab);
      lsp?.saved(tab.path);
      notifyListeners();
      onSaved?.call(tab.path);
      return true;
    } on FileSystemException catch (e) {
      message = EditorMessage(EditorMessageKind.saveFailed, e.message);
      notifyListeners();
      return false;
    }
  }

  /// 고친 탭을 모두 저장한다. 하나라도 저장하지 못하면 false.
  Future<bool> saveAll() async {
    var ok = true;
    for (final t in List.of(tabs)) {
      if (t.dirty && !await save(t)) ok = false;
    }
    return ok;
  }

  bool get hasUnsaved => tabs.any((t) => t.dirty);

  /// [path] (파일이거나 폴더) 안에 저장하지 않은 수정이 있는 탭이 있는가.
  bool hasUnsavedUnder(String path) {
    final key = pathKey(path);
    return tabs.any((t) {
      if (!t.dirty || t.isUntitled) return false;
      final k = pathKey(t.path);
      return k == key || k.startsWith('$key/');
    });
  }

  // --- 디스크 변경 감지 -------------------------------------------------------
  // Claude Code 가 같은 파일을 고치는 동안 그 파일이 열려 있으면 낡은 글이 보이고, 거기서 저장하면 그 수정을
  // 덮어쓴다. 열린 탭의 수정 시각·크기를 주기적으로 확인한다.

  Timer? _timer;
  bool _checking = false;

  /// 열린 탭을 [interval]마다 확인하기 시작한다. 창이 다시 활성화될 때는 바로 [checkExternalChanges]를 부른다.
  void startWatching({Duration interval = const Duration(seconds: 1)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => checkExternalChanges());
  }

  void stopWatching() {
    _timer?.cancel();
    _timer = null;
  }

  Future<FileStamp?> _stampOf(String path) async {
    final stat = await FileStat.stat(path);
    return stat.type == FileSystemEntityType.notFound
        ? null
        : FileStamp(stat.modified, stat.size);
  }

  /// 열린 탭마다 디스크의 파일이 바뀌었는지 보고 처리한다.
  /// 수정하지 않은 탭은 조용히 다시 읽고, 수정 중인 탭은 사용자가 고르도록 표시만 한다.
  ///
  /// [afterHeadChange]가 true 면 브랜치 전환·병합·pull 같은 HEAD 변화 직후의 정리다 (§1.10): 파일별 알림 대신 **한 번의
  /// 요약**(다시 읽음·닫음·수정 중이라 남김 개수)만 남기고, 이 브랜치에 없는 파일의 **고치지 않은 탭은 닫는다**
  /// (보기만 하던 탭이라 잃을 것이 없다). 고치던 탭은 어느 경우에도 닫거나 덮어쓰지 않는다.
  Future<void> checkExternalChanges({bool afterHeadChange = false}) async {
    if (_checking || _disposed) return;
    _checking = true;
    try {
      var changed = false;
      var reloaded = 0, closed = 0, kept = 0;
      for (final tab in List.of(tabs)) {
        final now = await _stampOf(tab.path);
        if (_disposed || !tabs.contains(tab)) continue;
        if (now == null) {
          if (afterHeadChange && !tab.dirty) {
            tabs.remove(tab);
            Future<void>.microtask(tab.dispose);
            closed++;
            changed = true;
            continue;
          }
          if (tab.external != ExternalChange.deleted) {
            tab.external = ExternalChange.deleted;
            tab.stamp = null;
            changed = true;
            if (afterHeadChange) kept++;
          }
          continue;
        }
        if (now == tab.stamp && tab.external != ExternalChange.deleted) {
          continue;
        }
        switch (await _applyDiskChange(tab, now, quiet: afterHeadChange)) {
          case _DiskOutcome.none:
            break;
          case _DiskOutcome.redraw:
            changed = true;
          case _DiskOutcome.reloaded:
            changed = true;
            reloaded++;
          case _DiskOutcome.keptMine:
            changed = true;
            kept++;
        }
      }
      if (afterHeadChange) {
        if (tabs.isEmpty) {
          activeIndex = -1;
        } else if (activeIndex < 0 || activeIndex >= tabs.length) {
          activeIndex = tabs.length - 1;
        }
        if (reloaded + closed + kept > 0) {
          message = EditorMessage(EditorMessageKind.headChanged, '', [
            reloaded,
            closed,
            kept,
          ]);
        }
      }
      if (changed) notifyListeners();
    } finally {
      _checking = false;
    }
  }

  /// 브랜치·커밋이 바뀐 직후에 부른다 — 열린 파일을 바로(주기 확인을 기다리지 않고) 정리한다.
  /// 확인 중이던 것이 있으면 끝난 뒤 한 번 더 한다.
  Future<void> handleHeadChange() async {
    while (_checking && !_disposed) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    await checkExternalChanges(afterHeadChange: true);
    // 커밋·브랜치 전환으로 HEAD 글이 바뀌었다 — 변경 표시의 기준을 다시 읽는다.
    symbols?.invalidate();
    await Future.wait([for (final t in List.of(tabs)) loadBase(t)]);
  }

  // --- HEAD 비교 (변경 표시) --------------------------------------------------

  /// [tab]의 HEAD 글을 다시 읽어 변경 표시를 새로 한다.
  Future<void> loadBase(EditorTab tab) async {
    final read = baseTextOf;
    if (read == null || tab.isUntitled) return;
    final path = tab.path;
    String? text;
    try {
      text = await read(path);
    } on Object {
      text = null;
    }
    if (_disposed || !tabs.contains(tab) || tab.path != path) return;
    tab.setBase(text);
  }

  /// [hunk]를 HEAD 의 글로 되돌린다 (되돌리기 한 번으로 취소할 수 있다).
  void revertHunk(EditorTab tab, DiffHunk hunk) {
    final base = tab.baseLines;
    if (base == null) return;
    final c = tab.controller;
    final lines = c.codeLines;
    final old = base.sublist(hunk.oldStart, hunk.oldStart + hunk.oldCount);
    final n = lines.length;
    CodeLineSelection range;
    String text;
    if (hunk.isDelete) {
      // 지워진 줄을 [newStart] 앞에 다시 넣는다. 끝에서 지워졌으면 마지막 줄 뒤에 붙인다.
      if (hunk.newStart < n) {
        range = CodeLineSelection.collapsed(index: hunk.newStart, offset: 0);
        text = '${old.join('\n')}\n';
      } else {
        range = CodeLineSelection.collapsed(index: n - 1, offset: lines[n - 1].text.length);
        text = '\n${old.join('\n')}';
      }
    } else {
      final first = hunk.newStart;
      final last = hunk.newStart + hunk.newCount - 1;
      if (hunk.isAdd) {
        // 더해진 줄을 줄바꿈째 지운다.
        if (last + 1 < n) {
          range = CodeLineSelection(baseIndex: first, baseOffset: 0, extentIndex: last + 1, extentOffset: 0);
        } else if (first > 0) {
          range = CodeLineSelection(
            baseIndex: first - 1,
            baseOffset: lines[first - 1].text.length,
            extentIndex: last,
            extentOffset: lines[last].text.length,
          );
        } else {
          range = CodeLineSelection(baseIndex: 0, baseOffset: 0, extentIndex: last, extentOffset: lines[last].text.length);
        }
        text = '';
      } else {
        range = CodeLineSelection(baseIndex: first, baseOffset: 0, extentIndex: last, extentOffset: lines[last].text.length);
        text = old.join('\n');
      }
    }
    c.replaceSelection(text, range);
    c.selection = CodeLineSelection.collapsed(index: hunk.newStart.clamp(0, c.codeLines.length - 1), offset: 0);
    tab.updateChanges();
  }

  /// 커서 다음(또는 이전) 바뀐 곳으로 간다 (끝에서는 처음으로 돈다). 바뀐 곳이 없으면 알린다.
  DiffHunk? goToChange(EditorTab tab, {required bool forward}) {
    tab.updateChanges();
    final list = tab.changes.value;
    if (list.isEmpty) {
      message = const EditorMessage(EditorMessageKind.noChanges);
      notifyListeners();
      return null;
    }
    final at = tab.controller.selection.extentIndex;
    DiffHunk pick;
    if (forward) {
      pick = list.firstWhere((h) => h.newStart > at, orElse: () => list.first);
    } else {
      pick = list.lastWhere((h) => h.newStart < at && h.newStart + (h.newCount == 0 ? 1 : h.newCount) <= at,
          orElse: () => list.last);
    }
    goTo(tab, pick.newStart + 1, 1);
    return pick;
  }

  // --- 정의로 이동 · 짝 파일 ------------------------------------------------

  /// 커서 자리의 정의 후보. 찾지 못했으면 [message]를 남기고 빈 목록.
  Future<List<NavTarget>> definitionsAt(EditorTab tab) async {
    final sel = tab.controller.selection;
    // 언어 서버가 있으면 그쪽이 먼저 (정확하다). 서버가 없거나 못 찾으면 정규식 색인으로.
    final l = lsp;
    if (l != null && !tab.isUntitled) {
      flushLsp(tab);
      final found = await l.definition(tab.path, sel.extentIndex, sel.extentOffset);
      if (found != null && found.isNotEmpty) {
        return [
          for (final f in found) NavTarget(f.path, f.range.start.line + 1, f.range.start.character + 1),
        ];
      }
    }
    final root = rootOf?.call();
    final index = symbols;
    final targets = await findDefinitions(
      path: tab.path,
      text: tab.controller.text,
      lineIndex: sel.extentIndex,
      offset: sel.extentOffset,
      root: root,
      projectSymbols: root == null || index == null ? null : () => index.symbols(root),
    );
    if (targets.isEmpty) {
      final line = tab.controller.codeLines[sel.extentIndex].text;
      message = EditorMessage(EditorMessageKind.noDefinition, wordAt(line, sel.extentOffset) ?? '');
      notifyListeners();
    }
    return targets;
  }

  /// [tab]의 짝 파일(axaml↔cs, 코드↔테스트, 헤더↔구현)을 연다. 없으면 알린다.
  Future<void> openCompanion(EditorTab tab) async {
    final other = tab.isUntitled ? null : companionOf(tab.path);
    if (other == null) {
      message = const EditorMessage(EditorMessageKind.noCompanion);
      notifyListeners();
      return;
    }
    await openFile(other);
  }

  /// 디스크의 글이 달라졌을 때의 처리. [quiet]이면 파일별 알림을 남기지 않는다(요약이 대신한다).
  Future<_DiskOutcome> _applyDiskChange(
    EditorTab tab,
    FileStamp now, {
    bool quiet = false,
  }) async {
    String disk;
    try {
      disk = utf8.decode(await File(tab.path).readAsBytes());
    } on FormatException {
      tab.stamp = now;
      tab.external = ExternalChange.modified;
      if (!quiet) {
        message = EditorMessage(EditorMessageKind.changedNotUtf8, tab.name);
      }
      return quiet ? _DiskOutcome.keptMine : _DiskOutcome.redraw;
    } on FileSystemException {
      return _DiskOutcome.none; // 쓰는 도중이었을 수 있다 — 다음 확인 때 다시 본다.
    }
    tab.stamp = now;
    final wasExternal = tab.external != ExternalChange.none;
    // 시각만 바뀌고 글이 같으면 없던 일로 한다 (줄 끝 차이도 같은 글로 본다).
    if (_sameText(tab, disk)) {
      tab.external = ExternalChange.none;
      return wasExternal ? _DiskOutcome.redraw : _DiskOutcome.none;
    }
    if (tab.dirty) {
      tab.external = ExternalChange.modified;
      return quiet ? _DiskOutcome.keptMine : _DiskOutcome.redraw;
    }
    _replaceText(tab, disk);
    tab.external = ExternalChange.none;
    if (!quiet) {
      message = EditorMessage(EditorMessageKind.changedReloaded, tab.name);
    }
    return _DiskOutcome.reloaded;
  }

  bool _sameText(EditorTab tab, String disk) =>
      disk.replaceAll('\r\n', '\n') == tab.savedText.replaceAll('\r\n', '\n');

  /// 편집기 글을 [text]로 바꾸고 그것을 저장된 상태로 삼는다. 커서가 있던 줄은 가능한 한 유지한다.
  void _replaceText(EditorTab tab, String text) {
    final line = tab.controller.selection.extentIndex;
    tab.controller.text = text;
    tab.savedText = tab.controller.text;
    final last = tab.controller.codeLines.length - 1;
    tab.controller.selection = CodeLineSelection.collapsed(
      index: line > last ? last : line,
      offset: 0,
    );
  }

  /// 내 수정을 버리고 디스크의 글을 다시 읽는다.
  Future<void> reloadFromDisk(EditorTab tab) async {
    try {
      final disk = utf8.decode(await File(tab.path).readAsBytes());
      _replaceText(tab, disk);
      tab.stamp = await _stampOf(tab.path);
      tab.external = ExternalChange.none;
      message = EditorMessage(EditorMessageKind.reloadedFromDisk, tab.name);
    } on FormatException {
      message = const EditorMessage(EditorMessageKind.notUtf8Reload);
    } on FileSystemException catch (e) {
      message = EditorMessage(EditorMessageKind.readFailed, e.message);
    }
    notifyListeners();
  }

  /// 내 글을 유지한다. 다음에 저장하면 디스크의 파일을 내 글로 덮어쓰거나(바뀐 경우) 다시 만든다(삭제된 경우).
  void keepMine(EditorTab tab) {
    tab.external = ExternalChange.none;
    notifyListeners();
  }

  // --- 정렬 · 미리보기 -------------------------------------------------------

  /// 이 탭의 글을 정렬할 수 있는가 (Dart · JSON · ARB).
  bool canFormat(EditorTab tab) => tab.language.isDart || tab.language.isJson;

  Future<FormatResult?> _formatted(EditorTab tab) async {
    if (tab.language.isJson) return formatJson(tab.controller.text);
    final format = formatDart;
    if (tab.language.isDart && format != null) {
      return format(tab.path, tab.controller.text);
    }
    return null;
  }

  /// 정렬한 글로 편집기 글을 바꾼다 (실행 취소할 수 있다). 바꿨으면 true.
  bool _applyFormatted(EditorTab tab, String text) {
    if (text == tab.controller.text) return false;
    final line = tab.controller.selection.extentIndex;
    tab.controller.runRevocableOp(() => tab.controller.text = text);
    final last = tab.controller.codeLines.length - 1;
    tab.controller.selection = CodeLineSelection.collapsed(
      index: line > last ? last : line,
      offset: 0,
    );
    return true;
  }

  /// 파일이 있는 탭들의 지금 글 (경로 → 글). 프로젝트 검색이 디스크 대신 편집 중인 글에서 찾게 한다.
  Map<String, String> openTexts() => {
    for (final t in tabs)
      if (!t.isUntitled) t.path: t.controller.text,
  };

  /// 프로젝트 바꾸기: 열린 탭 [path]의 글을 [text]로 바꾼다. 저장하지 않고 "수정됨"으로 남기며 실행 취소할 수 있다.
  /// 그 파일이 열려 있지 않으면 false.
  bool replaceOpenText(String path, String text) {
    final tab = tabFor(path);
    if (tab == null) return false;
    if (_applyFormatted(tab, text)) notifyListeners();
    return true;
  }

  /// 지금 탭의 글을 정렬한다. 성공하면 편집기 글을 바꾸되 실행 취소할 수 있다.
  Future<void> formatActive() async {
    final tab = activeTab;
    if (tab == null) return;
    final r = await _formatted(tab);
    if (r == null) return;
    final failure = r.failure;
    if (failure != null) {
      message = EditorMessage(switch (failure.kind) {
        FormatFailureKind.noDart => EditorMessageKind.formatNoDart,
        FormatFailureKind.tempWriteFailed =>
          EditorMessageKind.formatTempWriteFailed,
        FormatFailureKind.failed => EditorMessageKind.formatFailed,
        FormatFailureKind.failedDetail => EditorMessageKind.formatFailedDetail,
        FormatFailureKind.jsonInvalid => EditorMessageKind.formatJsonInvalid,
      }, failure.detail);
    } else if (_applyFormatted(tab, r.text!)) {
      message = const EditorMessage(EditorMessageKind.formatted);
    } else {
      message = const EditorMessage(EditorMessageKind.alreadyFormatted);
    }
    notifyListeners();
  }

  /// Markdown 탭의 편집 ↔ 보기를 바꾼다.
  void togglePreview(EditorTab tab) {
    tab.preview = !tab.preview;
    notifyListeners();
  }

  void clearMessage() {
    message = null;
  }

  // --- 언어 서버 ---------------------------------------------------------------

  void _scheduleLsp(EditorTab tab) {
    if (lsp == null || tab.isUntitled) return;
    _lspTimers.remove(tab)?.cancel();
    _lspTimers[tab] = Timer(lspChangeDelay, () => flushLsp(tab));
  }

  /// 아직 알리지 않은 글을 지금 서버에 알린다 (묻기 전에).
  void flushLsp(EditorTab tab) {
    _lspTimers.remove(tab)?.cancel();
    if (tab.isUntitled || !tabs.contains(tab)) return;
    lsp?.changed(tab.path, tab.controller.text);
  }

  /// 이 탭을 맡는 언어 서버 (없으면 null). 띄우지는 않는다.
  LspServer? serverOf(EditorTab tab) => tab.isUntitled ? null : lsp?.existingServerFor(tab.path);

  /// [line]·[column](0부터) 자리의 호버 글.
  Future<LspHover?> hoverAt(EditorTab tab, int line, int column) async {
    final l = lsp;
    if (l == null || tab.isUntitled) return null;
    flushLsp(tab);
    return l.hover(tab.path, line, column);
  }

  /// 커서 자리의 완성 후보. 서버가 없으면 null.
  Future<LspCompletionList?> completionAt(EditorTab tab, int line, int column, {String? trigger}) async {
    final l = lsp;
    if (l == null || tab.isUntitled) return null;
    flushLsp(tab);
    return l.completion(tab.path, line, column, trigger: trigger);
  }

  /// 커서 자리의 이름을 [newName]으로 바꾼다 (언어 서버). 열린 탭은 편집 중인 글에(되돌리기 가능), 아닌 파일은 디스크에.
  Future<bool> renameAt(EditorTab tab, String newName) async {
    final l = lsp;
    final sel = tab.controller.selection;
    if (l == null || tab.isUntitled) {
      message = const EditorMessage(EditorMessageKind.renameUnavailable);
      notifyListeners();
      return false;
    }
    flushLsp(tab);
    final edit = await l.rename(tab.path, sel.extentIndex, sel.extentOffset, newName);
    if (edit == null || edit.changes.isEmpty) {
      message = const EditorMessage(EditorMessageKind.renameUnavailable);
      notifyListeners();
      return false;
    }
    try {
      await applyWorkspaceEdit(edit);
    } on FileSystemException catch (e) {
      message = EditorMessage(EditorMessageKind.renameFailed, e.message);
      notifyListeners();
      return false;
    }
    message = EditorMessage(EditorMessageKind.renamed, newName, [edit.editCount, edit.changes.length]);
    notifyListeners();
    return true;
  }

  /// 여러 파일에 걸친 편집을 적용한다. 열린 탭은 그 글을(저장하지 않는다 — 수정됨으로 남는다), 아닌 파일은 디스크를 고친다.
  Future<void> applyWorkspaceEdit(LspWorkspaceEdit edit) async {
    for (final e in edit.changes.entries) {
      final tab = tabFor(e.key);
      if (tab != null) {
        final c = tab.controller;
        final sel = c.selection;
        final updated = applyTextEdits(c.text, e.value);
        if (updated == c.text) continue;
        c.runRevocableOp(() => c.text = updated);
        final last = c.codeLines.length - 1;
        final line = sel.extentIndex.clamp(0, last);
        c.selection = CodeLineSelection.collapsed(index: line, offset: sel.extentOffset.clamp(0, c.codeLines[line].text.length));
        flushLsp(tab);
      } else {
        final file = File(e.key);
        final text = await file.readAsString();
        final updated = applyTextEdits(text, e.value);
        if (updated != text) await file.writeAsString(updated);
        fileSystemRevision++;
      }
    }
    symbols?.invalidate();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    for (final t in _lspTimers.values) {
      t.cancel();
    }
    for (final t in tabs) {
      t.dispose();
    }
    super.dispose();
  }
}
