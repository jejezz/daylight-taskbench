// 진짜 Dart 언어 서버와 주고받기 (PLAN.md 단계 21): 진단·정의·호버·완성·이름 바꾸기·서버 끝내기.

import 'dart:async';
import 'dart:io';

import 'package:daylight_taskbench/lsp/language_server_spec.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';
import 'package:daylight_taskbench/lsp/lsp_types.dart';
import 'package:flutter_test/flutter_test.dart';

const dartSpec = LanguageServerSpec(
  id: 'dart',
  label: 'Dart',
  languageIdByExtension: {'.dart': 'dart'},
  command: ['dart', 'language-server', '--protocol=lsp'],
);

void main() {
  late Directory dir;
  late String root;
  late LspManager lsp;
  final diags = <String, List<LspDiagnostic>>{};
  final sep = Platform.pathSeparator;
  String p(String rel) => '$root$sep${rel.replaceAll('/', sep)}';

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lsp_dart_');
    root = dir.resolveSymbolicLinksSync();
    File(p('pubspec.yaml')).writeAsStringSync('name: p\nenvironment:\n  sdk: ^3.0.0\n');
    File(p('lib/model.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('class User {\n  User(this.name);\n  final String name;\n  String greet() => "hi \$name";\n}\n');
    diags.clear();
    lsp = LspManager(
      specsOf: () => [dartSpec],
      rootOf: () => root,
      connect: (spec, r) async => LspTransport.fromProcess(
        await Process.start(spec.command.first, spec.command.sublist(1), workingDirectory: r, runInShell: Platform.isWindows),
      ),
      onDiagnostics: (spec, path, list) => diags[path] = list,
    );
  });
  tearDown(() async {
    await lsp.reset();
    // Windows 는 서버 프로세스가 완전히 끝나야 그 작업 폴더를 지울 수 있다.
    final end = DateTime.now().add(const Duration(seconds: 15));
    while (true) {
      try {
        dir.deleteSync(recursive: true);
        break;
      } on FileSystemException {
        if (DateTime.now().isAfter(end)) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
  });

  Future<void> until(bool Function() ok, {Duration timeout = const Duration(seconds: 60)}) async {
    final end = DateTime.now().add(timeout);
    while (!ok()) {
      if (DateTime.now().isAfter(end)) fail('timed out');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  test('열면 진단, 고치면 사라지고, 정의·호버·완성·이름 바꾸기가 된다', () async {
    final main = p('lib/main.dart');
    var text = "import 'model.dart';\n\nvoid main() {\n  final u = User('a');\n  print(u.greet());\n  print(missing);\n}\n";
    File(main).writeAsStringSync(text);
    lsp.opened(main, text);
    await until(() => (diags[main] ?? const []).any((d) => d.message.contains('missing')));
    final d = diags[main]!.firstWhere((d) => d.message.contains('missing'));
    expect((d.severity, d.range.start.line, d.range.start.character), (1, 5, 8));
    expect(lsp.existingServerFor(main)!.state, LspState.ready);

    // 글을 고치면(저장 전) 진단이 사라진다.
    text = text.replaceFirst('  print(missing);\n', '');
    lsp.changed(main, text);
    await until(() => !(diags[main] ?? const []).any((d) => d.message.contains('missing')));

    // 정의: User( → model.dart 의 클래스(또는 생성자).
    final def = await lsp.definition(main, 3, 13);
    expect(def, isNotNull);
    expect(def!.single.path, p('lib/model.dart'));
    expect(def.single.range.start.line, anyOf(0, 1));

    // 호버: greet 의 형.
    final hover = await lsp.hover(main, 4, 11);
    expect(hover?.text, contains('greet'));

    // 완성: `u.` 뒤.
    text = text.replaceFirst('  print(u.greet());\n', '  print(u.greet());\n  u.\n');
    lsp.changed(main, text);
    final list = await lsp.completion(main, 5, 4, trigger: '.');
    expect(list!.items.map((e) => e.label), containsAll(['greet()', 'name']));

    // 이름 바꾸기: User → Person, 두 파일에 걸친 편집.
    final edit = await lsp.rename(main, 3, 13, 'Person');
    expect(edit, isNotNull);
    expect(edit!.changes.keys.map(lspPathKey).toSet(), containsAll([lspPathKey(main), lspPathKey(p('lib/model.dart'))]));
    final newModel = applyTextEdits(File(p('lib/model.dart')).readAsStringSync(), edit.changes.entries.firstWhere((e) => lspPathKey(e.key) == lspPathKey(p('lib/model.dart'))).value);
    expect(newModel, startsWith('class Person {\n  Person(this.name);'));
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('reset 은 서버를 끝내고 그 서버의 진단을 지운다', () async {
    final main = p('lib/main.dart');
    const text = 'void main() { print(nope); }\n';
    File(main).writeAsStringSync(text);
    lsp.opened(main, text);
    await until(() => (diags[main] ?? const []).isNotEmpty);
    final server = lsp.existingServerFor(main)!;
    await lsp.reset();
    expect(server.state, LspState.stopped);
    expect(diags[main], isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('실행 파일이 없으면 missing, 묻기는 null', () async {
    final m = LspManager(
      specsOf: () => [dartSpec],
      rootOf: () => root,
      connect: (spec, r) async => throw const LspServerMissing('dart'),
    );
    final main = p('lib/a.dart');
    m.opened(main, '');
    await Future<void>.delayed(Duration.zero);
    expect(m.existingServerFor(main)!.state, LspState.missing);
    expect(await m.definition(main, 0, 0), isNull);
    await m.reset();
  });
}
