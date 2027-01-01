// 지나간 메시지 (docs/SIDEBAR_LAYOUT.md §2.6): 잠깐 떴다 사라지는 실패·경고·완료를 모아 둔다.
// 메모리에만 둔다 — 명령 출력에 주소나 토큰이 섞일 수 있어 파일에 쓰지 않고, 앱을 끄면 사라진다.

import 'package:flutter/foundation.dart';

enum NoticeKind { failure, warning, done }

@immutable
class Notice {
  const Notice({
    required this.id,
    required this.kind,
    required this.text,
    required this.time,
    this.detail = '',
    this.project = '',
    this.count = 1,
    this.read = false,
  });

  final int id;
  final NoticeKind kind;
  final String text;

  /// 명령 출력 원문. 없으면 빈 글.
  final String detail;

  /// 어느 프로젝트의 일인가 (폴더 이름). 모르면 빈 글.
  final String project;

  /// 마지막으로 일어난 때.
  final DateTime time;

  /// 같은 메시지가 잇따라 나온 횟수.
  final int count;
  final bool read;

  Notice _copy({DateTime? time, String? detail, int? count, bool? read}) => Notice(
    id: id,
    kind: kind,
    text: text,
    project: project,
    time: time ?? this.time,
    detail: detail ?? this.detail,
    count: count ?? this.count,
    read: read ?? this.read,
  );
}

class NoticeCenter extends ChangeNotifier {
  NoticeCenter({DateTime Function()? now}) : _now = now ?? DateTime.now;

  static const capacity = 100;

  /// 원문은 끝부분만 남긴다 — 실패한 이유는 대개 끝에 있고, 긴 빌드 출력 100건이 메모리를 차지하지 않게 한다.
  static const maxDetailChars = 20000;

  final DateTime Function() _now;
  final List<Notice> _items = [];
  int _nextId = 0;

  /// 최근 것이 앞.
  List<Notice> get items => List.unmodifiable(_items);
  int get unread => _items.where((n) => !n.read).length;

  /// 바로 앞의 것과 같은 메시지면 새로 쌓지 않고 횟수만 늘린다.
  void add(NoticeKind kind, String text, {String detail = '', String project = ''}) {
    final trimmed = detail.trim();
    final kept = trimmed.length > maxDetailChars ? trimmed.substring(trimmed.length - maxDetailChars) : trimmed;
    final last = _items.firstOrNull;
    if (last != null && last.kind == kind && last.text == text && last.project == project) {
      _items[0] = last._copy(time: _now(), detail: kept, count: last.count + 1, read: false);
    } else {
      _items.insert(0, Notice(id: _nextId++, kind: kind, text: text, time: _now(), detail: kept, project: project));
      if (_items.length > capacity) _items.removeLast();
    }
    notifyListeners();
  }

  void markAllRead() {
    if (unread == 0) return;
    for (final (i, n) in _items.indexed) {
      if (!n.read) _items[i] = n._copy(read: true);
    }
    notifyListeners();
  }

  void remove(int id) {
    final before = _items.length;
    _items.removeWhere((n) => n.id == id);
    if (_items.length != before) notifyListeners();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    notifyListeners();
  }
}
