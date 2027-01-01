// 어느 커밋으로 무엇을 했는가 — "실행해 봤다"와 "베타를 만들었다"의 기록 (docs/RELEASE_WIZARD.md §3).

import 'dart:convert';

class BuildRecord {
  const BuildRecord({required this.commit, required this.label, required this.at, this.dirty = false});

  final String commit;

  /// 실행한 기기나 만든 버전.
  final String label;
  final DateTime at;

  /// 커밋하지 않은 변경을 담았다 — 그 커밋 그대로는 아니다.
  final bool dirty;

  String encode() => jsonEncode({
    'commit': commit,
    'label': label,
    'at': at.toUtc().toIso8601String(),
    if (dirty) 'dirty': true,
  });

  /// 읽을 수 없는 값은 없는 것으로 본다.
  static BuildRecord? decode(String? text) {
    if (text == null) return null;
    try {
      final m = jsonDecode(text) as Map<String, dynamic>;
      return BuildRecord(
        commit: m['commit'] as String,
        label: m['label'] as String,
        at: DateTime.parse(m['at'] as String).toLocal(),
        dirty: m['dirty'] == true,
      );
    } on Object {
      return null;
    }
  }
}
