// LSP 클라이언트의 조각들 (PLAN.md 단계 21): 틀 풀기, 편집 적용, snippet, 완성 거르기·넣기, 서버 관리(가짜 서버).

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/editor/completion.dart';
import 'package:daylight_taskbench/lsp/known_servers.dart';
import 'package:daylight_taskbench/lsp/language_server_spec.dart';
import 'package:daylight_taskbench/lsp/lsp_client.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';
import 'package:daylight_taskbench/lsp/lsp_types.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';

import '../os_screen.dart';
import '../path_support.dart';
import 'fake_server.dart';

const _spec = LanguageServerSpec(id: 'x', label: 'X', languageIdByExtension: {'.x': 'xlang'}, command: ['x-ls']);

LspCompletionItem _item(String label, {String? sort, String? insert, LspTextEdit? edit, bool snippet = false}) =>
    LspCompletionItem(label: label, sortText: sort, insertText: insert, textEdit: edit, snippet: snippet);

void main() {
  group('틀', () {
    test('여러 메시지가 한 덩어리로, 한 메시지가 여러 조각으로 (여러 바이트 글자가 잘려도)', () {
      final a = encodeLspFrame({'id': 1, 'result': '가나다'});
      final b = encodeLspFrame({'method': 'x', 'params': [1, 2]});
      final all = [...a, ...b];
      final d = LspFrameDecoder();
      final out = <Map<String, dynamic>>[];
      for (var i = 0; i < all.length; i += 7) {
        out.addAll(d.add(all.sublist(i, (i + 7).clamp(0, all.length))));
      }
      expect(out.map(jsonEncode), [jsonEncode({'id': 1, 'result': '가나다'}), jsonEncode({'method': 'x', 'params': [1, 2]})]);
      expect(d.add(a + a), hasLength(2));
    });
  });

  group('편집', () {
    test('applyTextEdits: 뒤에서부터, 여러 줄', () {
      const text = 'class User {\n  User();\n}\nUser u;\n';
      LspTextEdit e(int l, int c, int l2, int c2, String t) => LspTextEdit(LspRange(LspPosition(l, c), LspPosition(l2, c2)), t);
      expect(applyTextEdits(text, [e(0, 6, 0, 10, 'Person'), e(1, 2, 1, 6, 'Person'), e(3, 0, 3, 4, 'Person')]),
          'class Person {\n  Person();\n}\nPerson u;\n');
      expect(applyTextEdits('ab', [e(0, 1, 0, 1, 'X'), e(5, 0, 5, 0, '!')]), 'aXb!');
    });

    test('snippet: 자리표를 글로 바꾸고 첫 자리표에 커서', () {
      expect(expandSnippet(r'greet(${1:name}, ${2:age})$0'), ('greet(name, age)', 6));
      expect(expandSnippet(r'build($1)'), ('build()', 6));
      expect(expandSnippet(r'price \$5'), (r'price $5', null));
      expect(expandSnippet('plain'), ('plain', null));
    });

    test('WorkspaceEdit: changes·documentChanges 둘 다', () {
      final e = LspWorkspaceEdit.fromJson({
        'changes': {
          'file:///a/x.dart': [
            {'range': {'start': {'line': 0, 'character': 0}, 'end': {'line': 0, 'character': 1}}, 'newText': 'y'},
          ],
        },
        'documentChanges': [
          {
            'textDocument': {'uri': 'file:///a/y.dart', 'version': 1},
            'edits': [
              {'range': {'start': {'line': 0, 'character': 0}, 'end': {'line': 0, 'character': 0}}, 'newText': 'z'},
            ],
          },
          {'kind': 'create', 'uri': 'file:///a/new.dart'},
        ],
      });
      expect(e.changes.keys.map(slashed), ['/a/x.dart', '/a/y.dart']);
      expect(e.editCount, 2);
    });

    test('Location·LocationLink', () {
      expect(LspLocation.listFromJson(null), isEmpty);
      final l = LspLocation.listFromJson([
        {
          'targetUri': 'file:///a/b.dart',
          'targetRange': {'start': {'line': 0, 'character': 0}, 'end': {'line': 9, 'character': 0}},
          'targetSelectionRange': {'start': {'line': 2, 'character': 6}, 'end': {'line': 2, 'character': 10}},
        },
      ]);
      expect((slashed(l.single.path), l.single.range.start), ('/a/b.dart', const LspPosition(2, 6)));
    });

    test('호버 글: MarkupContent·문자열·목록, Markdown 정리', () {
      expect(LspHover.fromJson({'contents': {'kind': 'markdown', 'value': '```dart\nint x\n```\n**Doc** _here_'}})!.text,
          contains('int x'));
      expect(cleanMarkdown('```dart\nint x\n```\n**Doc** _here_ a\\_b'), 'int x\n\nDoc here a_b');
      expect(LspHover.fromJson({'contents': ['a', {'language': 'dart', 'value': 'b'}]})!.text, 'a\n\nb');
      expect(LspHover.fromJson({'contents': ''}), isNull);
    });
  });

  group('완성', () {
    test('wordStartOf', () {
      expect(wordStartOf('  user.na', 9), 7);
      expect(wordStartOf('  user.', 7), 7);
      expect(wordStartOf(r'$foo', 4), 0);
    });

    test('거르기: 대소문자 맞는 앞부분 → 무시한 앞부분 → 글자 차례, 같은 무리는 sortText 순', () {
      final m = CompletionModel(
        [_item('toString', sort: 'b'), _item('TODO', sort: 'a'), _item('total', sort: 'c'), _item('setState', sort: 'a'), _item('isTop')],
        line: 0,
        wordStart: 0,
      );
      expect(m.filtered('to').map((e) => e.label), ['toString', 'total', 'TODO', 'isTop']);
      expect(m.filtered('').first.label, anyOf('TODO', 'setState'));
      expect(m.filtered('zz'), isEmpty);
    });

    test('넣을 글: 낱말 앞부분을 바꾸고, 뒤에 이어지는 낱말 글자도 덮는다, textEdit 는 그 범위 + 더 친 글자', () {
      final plain = completionEdit(_item('greeting'), '  u.gre', 4, 7);
      expect((plain.start, plain.end, plain.text, plain.cursor), (4, 7, 'greeting', 8));
      final middle = completionEdit(_item('greeting'), '  u.grexx;', 4, 7);
      expect(middle.end, 9);
      final edit = completionEdit(
        _item('name', edit: const LspTextEdit(LspRange(LspPosition(0, 4), LspPosition(0, 5)), 'name')),
        '  u.nam',
        4,
        7,
      );
      expect((edit.start, edit.end), (4, 7));
      final snip = completionEdit(_item('greet()', insert: r'greet(${1:x})', snippet: true), 'u.gr', 2, 4);
      expect((snip.text, snip.cursor), ('greet(x)', 6));
    });

    test('applyCompletion 은 편집기에 넣고 커서를 옮긴다 (되돌리기 한 번)', () {
      TestWidgetsFlutterBinding.ensureInitialized();
      final c = CodeLineEditingController.fromText('final x = u.gr;\n');
      c.selection = const CodeLineSelection.collapsed(index: 0, offset: 14);
      applyCompletion(c, _item('greet()', insert: r'greet($1)', snippet: true), 0, 12);
      expect(c.text, 'final x = u.greet();\n');
      expect(c.selection.extentOffset, 18);
      c.undo();
      expect(c.text, 'final x = u.gr;\n');
    });
  });

  group('서버 관리 (가짜 서버)', () {
    test('확장자로 서버를 고르고, 처음 열 때 띄워 didOpen 을 보내고, 바꾸기·저장·닫기를 알린다', () async {
      final fake = FakeLspServer(capabilities: {'completionProvider': {'triggerCharacters': ['.']}});
      var connects = 0;
      final m = LspManager(specsOf: () => [_spec], rootOf: () => '/r', connect: (s, r) async {
        connects++;
        return fake.transport();
      });
      m.opened('/r/a.txt', 'no server');
      expect(connects, 0);
      m.opened('/r/a.x', 'one');
      await pumpEventQueue();
      expect(m.existingServerFor('/r/a.x')!.state, LspState.ready);
      m.changed('/r/a.x', 'two');
      m.saved('/r/a.x');
      m.closed('/r/a.x');
      await pumpEventQueue();
      expect(fake.methods, ['initialize', 'initialized', 'textDocument/didOpen', 'textDocument/didChange', 'textDocument/didSave', 'textDocument/didClose']);
      final change = fake.received[3]['params'] as Map;
      expect((change['textDocument'] as Map)['version'], 2);
      expect(m.isCompletionTrigger('/r/a.x', '.'), isTrue);
      await m.reset();
      expect(fake.methods.last, 'exit');
      expect(fake.killed, isTrue);
    });

    test('준비 전에 연 글은 준비된 뒤 보낸다, 진단은 받아서 넘기고, 서버가 죽으면 지우고 다음에 다시 띄운다', () async {
      final fakes = <FakeLspServer>[];
      final diags = <String, int>{};
      final m = LspManager(
        specsOf: () => [_spec],
        rootOf: () => '/r',
        connect: (s, r) async => (fakes..add(FakeLspServer())).last.transport(),
        onDiagnostics: (s, p, d) => diags[slashed(p)] = d.length,
      );
      m.opened('/r/a.x', 'one');
      await pumpEventQueue();
      fakes.last.notify('textDocument/publishDiagnostics', {
        'uri': 'file:///r/a.x',
        'diagnostics': [
          {'range': {'start': {'line': 0, 'character': 0}, 'end': {'line': 0, 'character': 1}}, 'severity': 1, 'message': 'bad'},
        ],
      });
      await pumpEventQueue();
      expect(diags['/r/a.x'], 1);
      await fakes.last.crash();
      await pumpEventQueue();
      final server = m.existingServerFor('/r/a.x')!;
      expect(server.state, LspState.failed);
      expect(server.error, 'fake stderr');
      expect(diags['/r/a.x'], 0, reason: '죽은 서버의 진단은 지운다');
      expect(await m.definition('/r/a.x', 0, 0), isNotNull, reason: '다음에 물으면 다시 띄운다');
      expect(fakes, hasLength(2));
      expect(fakes.last.methods, containsAllInOrder(['initialize', 'initialized', 'textDocument/didOpen', 'textDocument/definition']));
      await m.reset();
    });

    test('세 번 넘게 죽으면 더 띄우지 않는다, 설정을 끄면 아무것도 하지 않는다', () async {
      var connects = 0;
      final m = LspManager(specsOf: () => [_spec], rootOf: () => '/r', connect: (s, r) async {
        connects++;
        throw StateError('boom');
      });
      for (var i = 0; i < 6; i++) {
        await m.definition('/r/a.x', 0, 0);
      }
      expect(connects, 4); // 처음 + 다시 세 번
      await m.reset();
      var on = false;
      final off = LspManager(specsOf: () => [_spec], rootOf: () => '/r', enabled: () => on, connect: (s, r) async {
        fail('띄우면 안 된다');
      });
      off.opened('/r/a.x', '');
      expect(await off.definition('/r/a.x', 0, 0), isNull);
      on = true;
      await off.reset();
    });

    test('루트 고르기: 같은 언어도 루트가 다르면 서버가 따로', () async {
      final roots = <String>[];
      final spec = LanguageServerSpec(
        id: 'cs',
        label: 'C#',
        languageIdByExtension: const {'.cs': 'csharp'},
        command: const ['csharp-ls'],
        rootFor: (f, r) => f.startsWith('/r/a/') ? '/r/a' : '/r/b',
      );
      final m = LspManager(specsOf: () => [spec], rootOf: () => '/r', connect: (s, r) async {
        roots.add(r);
        return FakeLspServer().transport();
      });
      m.opened('/r/a/X.cs', '');
      m.opened('/r/a/Y.cs', '');
      m.opened('/r/b/Z.cs', '');
      await pumpEventQueue();
      expect(roots, ['/r/a', '/r/b']);
      await m.reset();
    });
  });

  group('진단 묻기 (pull)', () {
    test('diagnosticProvider 가 있으면 열고·고친 뒤 묻고, unchanged 면 그대로, 닫으면 지운다, refresh 에 다시 묻는다', () async {
      var n = 0;
      final fake = FakeLspServer(
        capabilities: {'diagnosticProvider': {'interFileDependencies': true}},
        handlers: {
          'textDocument/diagnostic': (params) {
            n++;
            if ((params as Map)['previousResultId'] == 'r2') return {'kind': 'unchanged', 'resultId': 'r2'};
            return {
              'kind': 'full',
              'resultId': 'r$n',
              'items': [
                for (var i = 0; i < n; i++)
                  {'range': {'start': {'line': i, 'character': 0}, 'end': {'line': i, 'character': 1}}, 'severity': 1, 'message': 'e$i'},
              ],
            };
          },
        },
      );
      final diags = <String, int>{};
      final m = LspManager(
        specsOf: () => [_spec],
        rootOf: () => '/r',
        connect: (s, r) async => fake.transport(),
        onDiagnostics: (s, p, d) => diags[slashed(p)] = d.length,
      );
      m.opened('/r/a.x', 'one');
      await Future<void>.delayed(LspServer.pullDelay + const Duration(milliseconds: 100));
      expect(diags['/r/a.x'], 1);
      m.changed('/r/a.x', 'two');
      m.changed('/r/a.x', 'three');
      await Future<void>.delayed(LspServer.pullDelay + const Duration(milliseconds: 100));
      expect((n, diags['/r/a.x']), (2, 2), reason: '고침을 모아 한 번 묻는다');
      fake.send({'jsonrpc': '2.0', 'id': 99, 'method': 'workspace/diagnostic/refresh'});
      await Future<void>.delayed(LspServer.pullDelay + const Duration(milliseconds: 100));
      expect((n, diags['/r/a.x']), (3, 2), reason: 'unchanged 면 그대로');
      m.closed('/r/a.x');
      await pumpEventQueue();
      expect(diags['/r/a.x'], 0);
      await m.reset();
    });
  });

  group('TypeScript 서버 고르기', () {
    late Directory dir;
    late String root;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('ts_pick_');
      root = dir.resolveSymbolicLinksSync();
    });
    tearDown(() => dir.deleteSync(recursive: true));
    String pkg(String at, String version) {
      File('$at/package.json')
        ..createSync(recursive: true)
        ..writeAsStringSync('{"name":"typescript","version":"$version"}');
      return at;
    }

    String exe(String path) => (File(path)..createSync(recursive: true)).path;

    test('프로젝트 7 → 그 tsc --lsp, 프로젝트 5 → typescript-language-server', () {
      pkg('$root/app/node_modules/typescript', '7.1.0');
      final bin = exe('$root/app/node_modules/.bin/tsc${Platform.isWindows ? '.cmd' : ''}');
      final tls = exe('$root/g/typescript-language-server');
      String? locate(String n) => n == 'typescript-language-server' ? tls : null;
      expect(resolveTypescriptServer('$root/app', locate)!.command.map(slashed), [slashed(bin), '--lsp', '--stdio']);
      pkg('$root/app/node_modules/typescript', '5.6.2');
      final l = resolveTypescriptServer('$root/app', locate)!;
      expect(l.command, [tls, '--stdio']);
      expect(l.initializationOptions, isNull);
    });

    test('macOS 전역(링크): 7 → tsc --lsp, 5 → typescript-language-server 에 tsserver 경로, 아무것도 없으면 null', () {
      final global = pkg('$root/lib/node_modules/typescript', '7.0.0');
      final real = exe('$global/bin/tsc');
      Directory('$root/bin').createSync();
      final link = Link('$root/bin/tsc')..createSync(real);
      final tls = exe('$root/bin/typescript-language-server');
      String? locate(String n) => {'tsc': link.path, 'typescript-language-server': tls}[n];
      expect(resolveTypescriptServer('$root/app', locate)!.command, [link.path, '--lsp', '--stdio']);
      pkg(global, '5.9.3');
      exe('$global/lib/tsserver.js');
      final l = resolveTypescriptServer('$root/app', locate)!;
      expect(l.command, [tls, '--stdio']);
      final tsserver = (l.initializationOptions as Map)['tsserver'] as Map;
      expect(slashed(tsserver['path'] as String), slashed('$global/lib/tsserver.js'));
      expect(resolveTypescriptServer('$root/app', (_) => null), isNull);
      expect(typescriptLanguageServer.launchFor('$root/app', (_) => null), isNull);
    }, skip: macOnly);

    test('Windows 전역(npm 폴더의 tsc.cmd): 7 → tsc --lsp, 5 → typescript-language-server 에 tsserver 경로, 아무것도 없으면 null', () {
      final global = pkg('$root/npm/node_modules/typescript', '7.0.0');
      final tsc = exe('$root/npm/tsc.cmd');
      final tls = exe('$root/npm/typescript-language-server.cmd');
      String? locate(String n) => {'tsc': tsc, 'typescript-language-server': tls}[n];
      expect(resolveTypescriptServer('$root/app', locate)!.command, [tsc, '--lsp', '--stdio']);
      pkg(global, '5.9.3');
      exe('$global/lib/tsserver.js');
      final l = resolveTypescriptServer('$root/app', locate)!;
      expect(l.command, [tls, '--stdio']);
      final tsserver = (l.initializationOptions as Map)['tsserver'] as Map;
      expect(slashed(tsserver['path'] as String), slashed('$global/lib/tsserver.js'));
      expect(resolveTypescriptServer('$root/app', (_) => null), isNull);
      expect(typescriptLanguageServer.launchFor('$root/app', (_) => null), isNull);
    }, skip: windowsOnly);
  });
}
