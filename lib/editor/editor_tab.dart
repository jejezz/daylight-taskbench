// 편집기 탭 하나 (daylight-workbench 의 studio_controller.dart 에서 EditorTab 을 줄여 옮겼다).
// [Taskbench에서 달라진 곳] git HEAD 비교는 셸이 준 HEAD 글([baseLines])과 줄 단위로 비교한다 (단계 20, line_diff.dart).

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:re_editor/re_editor.dart';

import 'file_language.dart';
import 'line_diff.dart';

/// 파일의 마지막 수정 시각과 크기 — 디스크에서 바뀌었는지 가볍게 확인하는 데 쓴다.
class FileStamp {
  const FileStamp(this.modified, this.size);

  final DateTime modified;
  final int size;

  @override
  bool operator ==(Object other) =>
      other is FileStamp && other.modified == modified && other.size == size;

  @override
  int get hashCode => Object.hash(modified, size);
}

/// 열려 있는 파일이 디스크에서 어떻게 달라졌는가.
enum ExternalChange {
  none,

  /// 내가 수정 중인데 디스크의 파일도 바뀌었다 — 저장하면 그쪽 수정을 덮어쓴다.
  modified,

  /// 디스크에서 파일이 사라졌다 (삭제·이름 변경·worktree 정리).
  deleted,
}

/// 저장된 글과 지금 글을 비교해 수정 여부를 아는 탭.
class EditorTab {
  EditorTab(String path, String text, {this.untitledNumber = 0})
    : path = path,
      id = _nextId++,
      language = FileLanguage.of(path),
      controller = CodeLineEditingController.fromText(
        text,
        CodeLineOptions(
          lineBreak: text.contains('\r\n')
              ? TextLineBreak.crlf
              : TextLineBreak.lf,
        ),
      ) {
    // 줄 끝이 섞인 파일을 열자마자 "수정됨"으로 보이지 않게, 편집기가 정리한 글을 기준으로 삼는다.
    savedText = controller.text;
  }

  static int _nextId = 0;

  /// 탭을 구별하는 번호. 경로는 처음 저장할 때 생기거나 이름을 바꾸면 달라지므로 위젯 키로 쓰지 않는다.
  final int id;

  /// 저장하지 않은 새 파일이면 1부터의 번호(탭 이름 "제목 없음 N"), 아니면 0. 이 탭은 아직 [path]가 없다.
  int untitledNumber;

  /// 파일 경로. 새 파일(제목 없음)은 처음 저장하기 전까지 빈 문자열.
  String path;
  FileLanguage language;
  late String savedText;
  final CodeLineEditingController controller;

  /// 커서가 있는 줄과 칸 (0부터). 상태 막대처럼 편집기 밖에서 보이는 곳은 [controller] 대신 이것을 듣는다 —
  /// [controller]는 편집기가 화면에 올라오는(그리는) 도중에도 알려서, 그때 다시 그리려 하면 화면이 깨진다.
  final ValueNotifier<(int, int)> cursor = ValueNotifier((0, 0));

  /// 디스크에서 마지막으로 확인한 상태. 파일이 없으면 null.
  FileStamp? stamp;

  /// 사용자가 골라야 하는 외부 변경. [ExternalChange.none]이면 아무 일도 없다.
  ExternalChange external = ExternalChange.none;

  /// Markdown 만: 렌더링된 모양으로 보는 중인가 (아니면 글을 편집하는 중).
  bool preview = false;

  /// 편집기가 만든 접기 제어. 편집기가 화면에 올라온 뒤에 채워진다.
  CodeChunkController? chunks;

  /// 이 탭의 찾기·바꾸기 제어. 탭이 들고 있어서 메뉴가 포커스와 상관없이 바로 찾기 줄을 열 수 있다.
  late final CodeFindController find = CodeFindController(controller);

  /// 편집기의 포커스. 다른 곳(탐색기·오류 목록)에서 이 탭으로 이동했을 때 커서가 보이게 포커스를 옮기는 데 쓴다.
  final FocusNode focusNode = FocusNode(debugLabel: 'editor');

  /// 아직 파일이 없는 새 탭인가.
  bool get isUntitled => untitledNumber > 0;

  /// 저장하지 않은 수정이 있는가. 제목 없는 탭은 글이 있을 때만 — 빈 새 탭은 잃을 것이 없다.
  bool get dirty => isUntitled
      ? controller.text.isNotEmpty
      : controller.text != savedText;

  /// 파일 이름. 제목 없는 탭은 영어 임시 이름이다 — 화면에는 번역된 이름(`tabTitle`)을 보인다.
  String get name => isUntitled ? 'Untitled-$untitledNumber' : path.split(RegExp(r'[/\\]')).last;

  /// 처음 저장되어 파일이 생겼다 — 경로와 언어를 정하고 제목 없음 표시를 뗀다.
  void bindToPath(String newPath) {
    path = newPath;
    language = FileLanguage.of(newPath);
    untitledNumber = 0;
  }

  // --- HEAD 와 비교 (변경 표시) ----------------------------------------------

  /// 커밋된(HEAD) 글의 줄. Git 저장소가 아니거나 커밋되지 않은 파일이면 null — 변경 표시가 없다.
  List<String>? baseLines;

  /// HEAD 와 지금 글의 바뀐 덩어리 (앞에서부터). 글을 고치면 잠시 뒤에 다시 계산한다.
  final ValueNotifier<List<DiffHunk>> changes = ValueNotifier(const []);

  Timer? _diffTimer;
  Object? _diffedLines;

  /// HEAD 글을 정한다 (null 이면 표시를 지운다) 그리고 바로 비교한다.
  void setBase(String? text) {
    baseLines = text == null ? null : splitLines(text);
    _diffedLines = null;
    updateChanges();
  }

  /// 글이 바뀌었으면 [delay] 뒤에 비교한다 (입력 중에 매 글자마다 하지 않게). 선택만 바뀐 것은 무시한다.
  void scheduleChanges({Duration delay = const Duration(milliseconds: 200)}) {
    if (baseLines == null || identical(controller.codeLines, _diffedLines)) return;
    _diffTimer?.cancel();
    _diffTimer = Timer(delay, updateChanges);
  }

  /// 지금 비교한다.
  void updateChanges() {
    _diffTimer?.cancel();
    final base = baseLines;
    if (base == null) {
      changes.value = const [];
      return;
    }
    final lines = controller.codeLines;
    _diffedLines = lines;
    final now = [for (var i = 0; i < lines.length; i++) lines[i].text];
    // 너무 많이 바뀌어 비교를 포기하면 표시하지 않는다.
    changes.value = diffLines(base, now) ?? const [];
  }

  void dispose() {
    _diffTimer?.cancel();
    changes.dispose();
    cursor.dispose();
    find.dispose();
    focusNode.dispose();
    controller.dispose();
  }
}
