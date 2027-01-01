// 베타 번호 `beta.1 · 2 · 3` 의 규칙과 저장 모양 (docs/RELEASE_WIZARD.md §2 "베타 번호").

import 'dart:convert';

/// 한 버전(series)에서 마지막으로 만든 베타.
class BetaMark {
  const BetaMark({required this.number, this.commit, this.dirty = false});

  final int number;

  /// 만든 커밋. 알 수 없었으면 null.
  final String? commit;

  /// 커밋하지 않은 변경을 담아 만들었다.
  final bool dirty;
}

/// 다음 베타의 번호. 같은 커밋을 그대로 다시 만들 때만 번호가 그대로다.
int nextBetaNumber(BetaMark? last, {required String? commit, required bool dirty}) {
  if (last == null) return 1;
  final same = commit != null && commit == last.commit && !dirty && !last.dirty;
  return same ? last.number : last.number + 1;
}

/// 버전별 마지막 베타. 저장하는 글은 JSON 이고, 오래된 버전은 버린다.
class BetaNumbers {
  const BetaNumbers([this._marks = const {}]);

  static const _keep = 10;

  final Map<String, BetaMark> _marks;

  BetaMark? operator [](String series) => _marks[series];

  BetaNumbers record(String series, BetaMark mark) {
    final entries = [...{..._marks}.entries.where((e) => e.key != series), MapEntry(series, mark)];
    return BetaNumbers(Map.fromEntries(entries.skip(entries.length > _keep ? entries.length - _keep : 0)));
  }

  String encode() => jsonEncode({
    for (final e in _marks.entries) e.key: {'n': e.value.number, 'commit': ?e.value.commit, if (e.value.dirty) 'dirty': true},
  });

  /// 읽을 수 없는 값은 없는 것으로 본다.
  static BetaNumbers decode(String? text) {
    if (text == null) return const BetaNumbers();
    try {
      final map = jsonDecode(text) as Map<String, dynamic>;
      return BetaNumbers({
        for (final e in map.entries)
          if (e.value case {'n': final int n} && final Map<String, dynamic> m when n > 0)
            e.key: BetaMark(number: n, commit: m['commit'] as String?, dirty: m['dirty'] == true),
      });
    } on Object {
      return const BetaNumbers();
    }
  }
}
