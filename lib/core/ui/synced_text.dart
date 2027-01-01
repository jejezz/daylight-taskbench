// 같은 값을 두 화면(Runner 와 만들기 위저드)에서 고칠 수 있는 입력 칸. 다른 쪽에서 바뀌면 따라간다 —
// 안 그러면 낡은 글이 남아 있다가 다음에 고칠 때 새 값을 덮어쓴다.

import 'package:flutter/widgets.dart';

class SyncedText {
  SyncedText(this._source, this._read) : text = TextEditingController(text: _read()) {
    _source.addListener(_sync);
  }

  final Listenable _source;
  final String Function() _read;
  final TextEditingController text;

  /// 쓰고 있는 칸은 건드리지 않는다.
  final focus = FocusNode();

  void _sync() {
    final next = _read();
    if (!focus.hasFocus && text.text != next) text.text = next;
  }

  void dispose() {
    _source.removeListener(_sync);
    text.dispose();
    focus.dispose();
  }
}
