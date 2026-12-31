// 언어 서버 띄우기·문서 맞추기·묻기 (PLAN.md 단계 21).
// - 파일 확장자로 맡을 서버([LanguageServerSpec])를 고르고, (서버 id, 루트)마다 하나를 처음 필요할 때 띄운다.
// - 에디터가 열고·고치고·저장하고·닫은 글을 서버에 알린다(전체 글로 — 모든 서버가 받는다).
// - 정의·호버·완성·이름 바꾸기를 묻는다. 서버가 없거나 준비되지 않았거나 실패하면 null — 에디터는 정규식 쪽으로 돌아간다.
// - 서버가 죽으면 다음에 필요할 때 다시 띄운다 (세 번까지).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'language_server_spec.dart';
import 'lsp_client.dart';
import 'lsp_types.dart';

/// 서버와 주고받는 길. 실제로는 프로세스의 표준 입출력, 테스트에서는 메모리 안의 가짜 서버.
class LspTransport {
  LspTransport({required this.input, required this.output, required this.kill, this.stderrTail, this.initializationOptions});

  /// 이번에 고른 명령의 initialize 값 ([LanguageServerSpec.initializationOptions] 대신).
  final Object? initializationOptions;

  final Stream<List<int>> input;
  final void Function(List<int> bytes) output;
  final Future<void> Function() kill;

  /// 서버가 표준 오류에 남긴 마지막 글 (실패 이유를 보일 때).
  final String Function()? stderrTail;

  /// 프로세스로 만든다.
  static LspTransport fromProcess(Process p, {Object? initializationOptions}) {
    final tail = StringBuffer();
    p.stderr.listen((b) {
      tail.write(utf8.decode(b, allowMalformed: true));
      if (tail.length > 4000) {
        final s = tail.toString();
        tail
          ..clear()
          ..write(s.substring(s.length - 2000));
      }
    });
    return LspTransport(
      input: p.stdout,
      output: p.stdin.add,
      kill: () async {
        p.kill();
      },
      stderrTail: () => tail.toString(),
      initializationOptions: initializationOptions,
    );
  }
}

/// 실행 파일을 찾지 못했다 — 설치 안내를 보인다.
class LspServerMissing implements Exception {
  const LspServerMissing(this.command);

  final String command;
}

enum LspState { starting, ready, failed, missing, stopped }

/// 서버 하나 (한 언어, 한 루트).
class LspServer {
  LspServer({
    required this.spec,
    required this.root,
    required Future<LspTransport> Function() connect,
    this.onDiagnostics,
    this.onState,
    this.initializeTimeout = const Duration(seconds: 60),
  }) : _connect = connect;

  final LanguageServerSpec spec;
  final String root;
  final Future<LspTransport> Function() _connect;
  final void Function(String path, List<LspDiagnostic> diagnostics)? onDiagnostics;
  final VoidCallback? onState;
  final Duration initializeTimeout;

  LspState state = LspState.stopped;

  /// 실패했으면 그 까닭 (서버의 표준 오류 끝부분 등).
  String? error;

  /// 서버가 완성을 여는 글자 (`.` 등).
  List<String> completionTriggers = const [];
  bool renameSupported = false;

  /// 진단을 물어서 받는 서버 (LSP 3.17 pull — TypeScript 7). 아니면 서버가 보내 준다(publishDiagnostics).
  bool pullDiagnostics = false;
  Timer? _pullTimer;

  /// 글을 고친 뒤 진단을 묻기까지.
  static const pullDelay = Duration(milliseconds: 300);

  LspConnection? _conn;
  LspTransport? _transport;
  Completer<bool>? _ready;
  final _docs = <String, _Doc>{};
  final _published = <String>{};
  bool _stopping = false;

  /// 서버가 진단을 낸 파일들.
  Set<String> get publishedPaths => _published;

  bool get isReady => state == LspState.ready;

  Future<bool> start() {
    final existing = _ready;
    if (existing != null && (state == LspState.starting || state == LspState.ready)) return existing.future;
    final ready = _ready = Completer<bool>();
    _setState(LspState.starting);
    error = null;
    _stopping = false;
    () async {
      try {
        final t = _transport = await _connect();
        final conn = _conn = LspConnection(
          input: t.input,
          output: t.output,
          onNotification: _onNotification,
          onRequest: _onRequest,
          onClosed: () => _onClosed(t),
        );
        final result = await conn.request('initialize', {
          'processId': pid,
          'clientInfo': {'name': 'Daylight Taskbench'},
          'rootUri': pathToUri(root),
          'rootPath': root,
          'workspaceFolders': [
            {'uri': pathToUri(root), 'name': root.split(RegExp(r'[/\\]')).last},
          ],
          'initializationOptions': ?(t.initializationOptions ?? spec.initializationOptions),
          'capabilities': _clientCapabilities,
        }).timeout(initializeTimeout);
        final caps = result is Map ? result['capabilities'] : null;
        if (caps is Map) {
          final completion = caps['completionProvider'];
          if (completion is Map && completion['triggerCharacters'] is List) {
            completionTriggers = [for (final c in completion['triggerCharacters'] as List) '$c'];
          }
          final rename = caps['renameProvider'];
          renameSupported = rename == true || rename is Map;
          pullDiagnostics = caps['diagnosticProvider'] is Map;
        }
        conn.notify('initialized', <String, Object>{});
        _setState(LspState.ready);
        for (final d in _docs.values) {
          _sendOpen(d);
        }
        if (_docs.isNotEmpty) _pullSoon();
        if (!ready.isCompleted) ready.complete(true);
      } on LspServerMissing {
        _setState(LspState.missing);
        if (!ready.isCompleted) ready.complete(false);
      } on Object catch (e) {
        error = _transport?.stderrTail?.call().trim().split('\n').lastOrNull ?? '$e';
        if (error!.isEmpty) error = '$e';
        await _transport?.kill();
        _setState(LspState.failed);
        if (!ready.isCompleted) ready.complete(false);
      }
    }();
    return ready.future;
  }

  static const _clientCapabilities = {
    'general': {
      'positionEncodings': ['utf-16'],
    },
    'textDocument': {
      'synchronization': {'didSave': true, 'dynamicRegistration': false},
      'completion': {
        'completionItem': {
          'snippetSupport': true,
          'documentationFormat': ['plaintext', 'markdown'],
          'insertReplaceSupport': false,
        },
        'contextSupport': true,
      },
      'hover': {
        'contentFormat': ['plaintext', 'markdown'],
      },
      'definition': {'linkSupport': true},
      'rename': {'prepareSupport': false},
      'publishDiagnostics': {'relatedInformation': false},
      'diagnostic': {'dynamicRegistration': false, 'relatedDocumentSupport': false},
    },
    'workspace': {
      'workspaceFolders': true,
      'configuration': true,
      'workspaceEdit': {'documentChanges': true},
    },
    'window': {'workDoneProgress': false},
  };

  void _setState(LspState s) {
    if (state == s) return;
    state = s;
    onState?.call();
  }

  void _onNotification(String method, Object? params) {
    if (method != 'textDocument/publishDiagnostics' || params is! Map) return;
    final path = uriToPath('${params['uri']}');
    if (path == null) return;
    _setDiagnostics(path, params['diagnostics']);
  }

  void _setDiagnostics(String path, Object? items) {
    final list = [
      for (final d in (items is List ? items : const []))
        if (d is Map) LspDiagnostic.fromJson(d),
    ];
    if (list.isEmpty) {
      _published.remove(path);
    } else {
      _published.add(path);
    }
    onDiagnostics?.call(path, list);
  }

  Object? _onRequest(String method, Object? params) {
    switch (method) {
      case 'workspace/configuration':
        final items = params is Map ? params['items'] : null;
        return [for (final _ in (items is List ? items : const [])) null];
      case 'workspace/workspaceFolders':
        return [
          {'uri': pathToUri(root), 'name': root.split(RegExp(r'[/\\]')).last},
        ];
      case 'workspace/applyEdit':
        return {'applied': false};
      case 'workspace/diagnostic/refresh':
        _pullSoon();
        return null;
      default:
        return null; // client/registerCapability, window/workDoneProgress/create …
    }
  }

  void _onClosed(LspTransport t) {
    if (!identical(t, _transport)) return;
    _conn = null;
    _pullTimer?.cancel();
    _clearDiagnostics();
    if (_stopping) {
      _setState(LspState.stopped);
    } else {
      error ??= t.stderrTail?.call().trim().split('\n').lastOrNull;
      _setState(LspState.failed);
    }
    final ready = _ready;
    if (ready != null && !ready.isCompleted) ready.complete(false);
  }

  void _clearDiagnostics() {
    for (final p in _published.toList()) {
      onDiagnostics?.call(p, const []);
    }
    _published.clear();
  }

  // --- 문서 ---------------------------------------------------------------

  void open(String path, String languageId, String text) {
    final key = lspPathKey(path);
    final existing = _docs[key];
    if (existing != null) {
      if (existing.text != text) change(path, text);
      return;
    }
    final d = _docs[key] = _Doc(pathToUri(path), languageId, text);
    if (isReady) {
      _sendOpen(d);
      _pullSoon();
    }
  }

  /// 진단을 묻는 서버면 잠시 뒤 열린 글 모두의 진단을 묻는다 (한 파일을 고치면 다른 파일의 진단도 바뀐다).
  void _pullSoon() {
    if (!pullDiagnostics) return;
    _pullTimer?.cancel();
    _pullTimer = Timer(pullDelay, () {
      for (final d in _docs.values.toList()) {
        unawaited(_pull(d));
      }
    });
  }

  Future<void> _pull(_Doc d) async {
    final conn = _conn;
    if (!isReady || conn == null) return;
    final version = d.version;
    Object? result;
    try {
      result = await conn.request('textDocument/diagnostic', {
        'textDocument': {'uri': d.uri},
        'previousResultId': ?d.resultId,
      }).timeout(const Duration(seconds: 30));
    } on Object {
      return; // 취소·시간 넘김: 다음 고침에 다시 묻는다.
    }
    if (result is! Map || !identical(_docs[lspPathKey(uriToPath(d.uri) ?? '')], d) || d.version != version) return;
    if (result['kind'] == 'unchanged') return;
    d.resultId = result['resultId'] as String?;
    final path = uriToPath(d.uri);
    if (path != null) _setDiagnostics(path, result['items']);
  }

  void _sendOpen(_Doc d) => _conn?.notify('textDocument/didOpen', {
    'textDocument': {'uri': d.uri, 'languageId': d.languageId, 'version': d.version, 'text': d.text},
  });

  void change(String path, String text) {
    final d = _docs[lspPathKey(path)];
    if (d == null || d.text == text) return;
    d
      ..text = text
      ..version += 1;
    if (!isReady) return;
    _conn?.notify('textDocument/didChange', {
      'textDocument': {'uri': d.uri, 'version': d.version},
      'contentChanges': [
        {'text': text},
      ],
    });
    _pullSoon();
  }

  void save(String path) {
    final d = _docs[lspPathKey(path)];
    if (d == null || !isReady) return;
    _conn?.notify('textDocument/didSave', {
      'textDocument': {'uri': d.uri},
      'text': d.text,
    });
    _pullSoon();
  }

  void close(String path) {
    final d = _docs.remove(lspPathKey(path));
    if (d == null || !isReady) return;
    _conn?.notify('textDocument/didClose', {
      'textDocument': {'uri': d.uri},
    });
    // 물어서 받은 진단은 닫으면 아무도 고쳐 주지 않는다 — 지운다 (VS Code 와 같다).
    // 탭의 경로와 서버가 준 경로는 표기(구분자·대소문자)가 다를 수 있다.
    if (!pullDiagnostics) return;
    final key = lspPathKey(path);
    for (final p in _published.where((p) => lspPathKey(p) == key).toList()) {
      _setDiagnostics(p, const []);
    }
  }

  bool isOpen(String path) => _docs.containsKey(lspPathKey(path));

  // --- 묻기 ---------------------------------------------------------------

  /// 준비되기를 기다렸다가 묻는다. 준비되지 못했거나 실패하면 null.
  Future<Object?> ask(String method, Map<String, Object?> params, {Duration timeout = const Duration(seconds: 10)}) async {
    if (state == LspState.starting) await _ready?.future;
    final conn = _conn;
    if (!isReady || conn == null) return null;
    try {
      return await conn.request(method, params).timeout(timeout);
    } on Object {
      return null;
    }
  }

  Map<String, Object?> position(String path, int line, int character) => {
    'textDocument': {'uri': pathToUri(path)},
    'position': {'line': line, 'character': character},
  };

  Future<void> stop() async {
    _stopping = true;
    _pullTimer?.cancel();
    final conn = _conn;
    if (conn != null && isReady) {
      try {
        await conn.request('shutdown').timeout(const Duration(seconds: 2));
        conn.notify('exit');
      } on Object {
        // 답이 없으면 끝낸다.
      }
    }
    await _transport?.kill();
    await conn?.close();
    _clearDiagnostics();
    _docs.clear();
    _setState(LspState.stopped);
  }
}

class _Doc {
  _Doc(this.uri, this.languageId, this.text);

  final String uri;
  final String languageId;
  String text;
  int version = 1;

  /// 지난번 물어서 받은 진단의 id (pull 진단).
  String? resultId;
}

/// 언어 서버들. 셸이 하나 쥐고 에디터에 꽂는다.
class LspManager extends ChangeNotifier {
  LspManager({
    required this.specsOf,
    required this.rootOf,
    required this.connect,
    this.onDiagnostics,
    this.enabled,
    this.maxRestarts = 3,
  });

  /// 지금 쓸 수 있는 서버 종류 (칸들이 내놓은 것).
  final List<LanguageServerSpec> Function() specsOf;

  /// 지금 쓸 수 있는 서버 종류.
  List<LanguageServerSpec> get specs => specsOf();

  /// 저장소 루트. 없으면 서버를 띄우지 않는다.
  final String? Function() rootOf;

  /// 서버를 띄운다. 실행 파일이 없으면 [LspServerMissing]을 던진다.
  final Future<LspTransport> Function(LanguageServerSpec spec, String root) connect;

  /// 서버가 진단을 냈다 (빈 목록이면 그 파일의 진단을 지운다).
  final void Function(LanguageServerSpec spec, String path, List<LspDiagnostic> diagnostics)? onDiagnostics;

  /// 설정 "언어 서버 사용". 꺼져 있으면 아무것도 띄우지 않는다.
  final bool Function()? enabled;

  final int maxRestarts;

  final _servers = <String, LspServer>{};
  final _restarts = <String, int>{};

  /// 띄운 서버들 (화면의 상태 표시용).
  Iterable<LspServer> get servers => _servers.values;

  LanguageServerSpec? specFor(String path) {
    for (final s in specsOf()) {
      if (s.languageIdOf(path) != null) return s;
    }
    return null;
  }

  /// [path]를 맡는 서버. 처음이면 띄운다. 맡을 서버가 없거나 쓸 수 없으면 null.
  LspServer? serverFor(String path, {bool create = true}) {
    if (!(enabled?.call() ?? true)) return null;
    final root = rootOf();
    final spec = specFor(path);
    if (root == null || spec == null) return null;
    final serverRoot = spec.rootFor?.call(path, root) ?? root;
    final key = '${spec.id}|${lspPathKey(serverRoot)}';
    var server = _servers[key];
    if (server == null) {
      if (!create) return null;
      server = _servers[key] = LspServer(
        spec: spec,
        root: serverRoot,
        connect: () => connect(spec, serverRoot),
        onDiagnostics: (p, d) => onDiagnostics?.call(spec, p, d),
        onState: _notify,
      );
      server.start();
    } else if (server.state == LspState.failed && create) {
      final n = _restarts[key] ?? 0;
      if (n >= maxRestarts) return null;
      _restarts[key] = n + 1;
      server.start();
    }
    if (server.state == LspState.missing) return null;
    return server;
  }

  /// [path]를 맡는 서버의 상태 (없으면 null). 띄우지는 않는다.
  LspServer? existingServerFor(String path) {
    final root = rootOf();
    final spec = specFor(path);
    if (root == null || spec == null) return null;
    final serverRoot = spec.rootFor?.call(path, root) ?? root;
    return _servers['${spec.id}|${lspPathKey(serverRoot)}'];
  }

  // --- 문서 ---------------------------------------------------------------

  void opened(String path, String text) {
    final server = serverFor(path);
    final languageId = server?.spec.languageIdOf(path);
    if (server == null || languageId == null) return;
    server.open(path, languageId, text);
  }

  void changed(String path, String text) {
    final server = serverFor(path, create: false);
    if (server == null) return;
    if (!server.isOpen(path)) {
      final id = server.spec.languageIdOf(path);
      if (id != null) server.open(path, id, text);
      return;
    }
    server.change(path, text);
  }

  void saved(String path) => serverFor(path, create: false)?.save(path);

  void closed(String path) => existingServerFor(path)?.close(path);

  // --- 묻기 ---------------------------------------------------------------

  Future<List<LspLocation>?> definition(String path, int line, int character) async {
    final s = serverFor(path);
    if (s == null) return null;
    final r = await s.ask('textDocument/definition', s.position(path, line, character));
    if (!s.isReady) return null;
    return LspLocation.listFromJson(r);
  }

  Future<LspHover?> hover(String path, int line, int character) async {
    final s = serverFor(path);
    if (s == null) return null;
    return LspHover.fromJson(await s.ask('textDocument/hover', s.position(path, line, character)));
  }

  Future<LspCompletionList?> completion(String path, int line, int character, {String? trigger}) async {
    final s = serverFor(path);
    if (s == null) return null;
    final params = s.position(path, line, character);
    params['context'] = trigger == null
        ? {'triggerKind': 1}
        : {'triggerKind': 2, 'triggerCharacter': trigger};
    final r = await s.ask('textDocument/completion', params);
    if (r == null && !s.isReady) return null;
    return LspCompletionList.fromJson(r);
  }

  Future<LspWorkspaceEdit?> rename(String path, int line, int character, String newName) async {
    final s = serverFor(path);
    if (s == null || (s.isReady && !s.renameSupported)) return null;
    final params = s.position(path, line, character)..['newName'] = newName;
    final r = await s.ask('textDocument/rename', params, timeout: const Duration(seconds: 30));
    if (r == null) return null;
    return LspWorkspaceEdit.fromJson(r);
  }

  /// 완성을 여는 글자인가 ([path]의 서버가 알린 것).
  bool isCompletionTrigger(String path, String char) =>
      existingServerFor(path)?.completionTriggers.contains(char) ?? false;

  /// 모두 끝낸다 (저장소가 바뀌었거나 설정을 껐다).
  Future<void> reset() async {
    final all = _servers.values.toList();
    _servers.clear();
    _restarts.clear();
    _notify();
    await Future.wait([for (final s in all) s.stop()]);
  }

  bool _disposed = false;

  /// 끝낸 뒤에도 서버는 잠시 멈추는 중이다 — 그때 바뀐 상태는 알리지 않는다.
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    unawaited(reset());
    _disposed = true;
    super.dispose();
  }
}
