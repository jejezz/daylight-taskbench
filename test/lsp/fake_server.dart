// 메모리 안의 가짜 언어 서버 (테스트용). 받은 메시지를 [received]에 남기고, [handlers]로 답한다.

import 'dart:async';

import 'package:daylight_taskbench/lsp/lsp_client.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';

class FakeLspServer {
  FakeLspServer({Map<String, Object? Function(Object? params)>? handlers, this.capabilities = const {}})
    : handlers = {...?handlers};

  final Map<String, Object? Function(Object? params)> handlers;
  final Map<String, Object?> capabilities;
  final received = <Map<String, dynamic>>[];
  final _toClient = StreamController<List<int>>();
  final _decoder = LspFrameDecoder();
  bool killed = false;

  List<String> get methods => [for (final m in received) '${m['method']}'];

  LspTransport transport() => LspTransport(
    input: _toClient.stream,
    output: (bytes) {
      for (final m in _decoder.add(bytes)) {
        received.add(m);
        _handle(m);
      }
    },
    kill: () async {
      killed = true;
      if (!_toClient.isClosed) await _toClient.close();
    },
    stderrTail: () => 'fake stderr',
  );

  void _handle(Map<String, dynamic> m) {
    final id = m['id'];
    final method = m['method'] as String?;
    if (id == null || method == null) return;
    Object? result;
    if (method == 'initialize') {
      result = {'capabilities': capabilities};
    } else if (method == 'shutdown') {
      result = null;
    } else {
      result = handlers[method]?.call(m['params']);
    }
    send({'jsonrpc': '2.0', 'id': id, 'result': result});
  }

  void send(Map<String, Object?> m) {
    if (!_toClient.isClosed) _toClient.add(encodeLspFrame(m));
  }

  void notify(String method, Object? params) => send({'jsonrpc': '2.0', 'method': method, 'params': params});

  /// 서버가 죽는다.
  Future<void> crash() => _toClient.close();
}
