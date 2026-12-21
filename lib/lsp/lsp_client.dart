// 언어 서버(LSP) 클라이언트 (PLAN.md 단계 21): 표준 입출력으로 JSON-RPC 를 주고받는다. 언어와 무관하다 —
// 어떤 서버를 띄울지는 칸(runner)이 [LanguageServerSpec]으로 알려 주고, 에디터는 [LspManager]를 거쳐서만 쓴다.
//
// 메시지 틀: `Content-Length: N\r\n\r\n` + UTF-8 JSON N 바이트. 위치(줄·칸)는 0부터, 칸은 UTF-16 단위다 —
// Dart 문자열의 인덱스와 같아서 바꿀 필요가 없다.

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

/// 서버가 오류로 답했다.
class LspError implements Exception {
  const LspError(this.code, this.message);

  final int code;
  final String message;

  @override
  String toString() => 'LspError($code, $message)';
}

/// 바이트 흐름에서 `Content-Length` 틀을 풀어 JSON 메시지를 하나씩 낸다.
class LspFrameDecoder {
  final _buffer = BytesBuilder(copy: false);
  Uint8List _pending = Uint8List(0);

  /// [bytes]를 더하고 다 모인 메시지들을 돌려준다.
  List<Map<String, dynamic>> add(List<int> bytes) {
    _buffer.add(_pending);
    _buffer.add(bytes);
    var data = _buffer.takeBytes();
    final out = <Map<String, dynamic>>[];
    var start = 0;
    while (true) {
      final headerEnd = _indexOf(data, const [13, 10, 13, 10], start);
      if (headerEnd < 0) break;
      final header = ascii.decode(data.sublist(start, headerEnd), allowInvalid: true);
      final m = RegExp(r'Content-Length:\s*(\d+)', caseSensitive: false).firstMatch(header);
      if (m == null) {
        // 틀이 깨졌다 — 이 머리를 버리고 다음을 찾는다.
        start = headerEnd + 4;
        continue;
      }
      final length = int.parse(m.group(1)!);
      final bodyStart = headerEnd + 4;
      if (data.length - bodyStart < length) break;
      final body = utf8.decode(data.sublist(bodyStart, bodyStart + length), allowMalformed: true);
      start = bodyStart + length;
      try {
        final json = jsonDecode(body);
        if (json is Map<String, dynamic>) out.add(json);
      } on FormatException {
        // 읽을 수 없는 메시지는 버린다.
      }
    }
    _pending = Uint8List.sublistView(data, start);
    if (_pending.isNotEmpty) _pending = Uint8List.fromList(_pending);
    return out;
  }

  static int _indexOf(Uint8List data, List<int> pattern, int from) {
    outer:
    for (var i = from; i <= data.length - pattern.length; i++) {
      for (var j = 0; j < pattern.length; j++) {
        if (data[i + j] != pattern[j]) continue outer;
      }
      return i;
    }
    return -1;
  }
}

/// 메시지 하나를 틀에 담는다.
List<int> encodeLspFrame(Map<String, dynamic> message) {
  final body = utf8.encode(jsonEncode(message));
  return [...ascii.encode('Content-Length: ${body.length}\r\n\r\n'), ...body];
}

/// JSON-RPC 한 연결. [input]은 서버의 표준 출력, [output]은 서버의 표준 입력에 쓰는 함수.
class LspConnection {
  LspConnection({
    required Stream<List<int>> input,
    required void Function(List<int> bytes) output,
    this.onNotification,
    this.onRequest,
    this.onClosed,
  }) : _output = output {
    _subscription = input.listen(
      (bytes) {
        for (final m in _decoder.add(bytes)) {
          _handle(m);
        }
      },
      onDone: _closed,
      onError: (Object _) => _closed(),
      cancelOnError: true,
    );
  }

  final void Function(List<int> bytes) _output;
  final _decoder = LspFrameDecoder();
  late final StreamSubscription<List<int>> _subscription;
  final _pending = <int, Completer<Object?>>{};
  var _nextId = 1;
  bool _isClosed = false;

  /// 서버가 보낸 알림 (method, params).
  void Function(String method, Object? params)? onNotification;

  /// 서버가 보낸 요청 (`workspace/configuration` 등). 돌려준 값으로 답한다. 없으면 null 로 답한다.
  FutureOr<Object?> Function(String method, Object? params)? onRequest;

  /// 연결이 끊겼다 (서버가 끝났다).
  void Function()? onClosed;

  bool get isClosed => _isClosed;

  /// 요청을 보내고 답을 기다린다. 서버가 오류로 답하면 [LspError], 연결이 끊기면 [StateError].
  Future<Object?> request(String method, [Object? params]) {
    if (_isClosed) return Future.error(StateError('language server is not running'));
    final id = _nextId++;
    final c = Completer<Object?>();
    _pending[id] = c;
    _send({'jsonrpc': '2.0', 'id': id, 'method': method, 'params': ?params});
    return c.future;
  }

  /// 답이 필요 없는 알림을 보낸다.
  void notify(String method, [Object? params]) {
    if (_isClosed) return;
    _send({'jsonrpc': '2.0', 'method': method, 'params': ?params});
  }

  void _send(Map<String, dynamic> m) {
    try {
      _output(encodeLspFrame(m));
    } on Object {
      _closed();
    }
  }

  Future<void> _handle(Map<String, dynamic> m) async {
    final id = m['id'];
    final method = m['method'];
    if (method is String) {
      if (id == null) {
        onNotification?.call(method, m['params']);
        return;
      }
      // 서버가 보낸 요청.
      Object? result;
      try {
        result = await onRequest?.call(method, m['params']);
      } on Object {
        result = null;
      }
      _send({'jsonrpc': '2.0', 'id': id, 'result': result});
      return;
    }
    if (id is int) {
      final c = _pending.remove(id);
      if (c == null) return;
      final error = m['error'];
      if (error is Map) {
        c.completeError(LspError((error['code'] as num?)?.toInt() ?? 0, '${error['message']}'));
      } else {
        c.complete(m['result']);
      }
    }
  }

  void _closed() {
    if (_isClosed) return;
    _isClosed = true;
    for (final c in _pending.values) {
      c.completeError(StateError('language server stopped'));
    }
    _pending.clear();
    onClosed?.call();
  }

  Future<void> close() async {
    await _subscription.cancel();
    _closed();
  }
}
