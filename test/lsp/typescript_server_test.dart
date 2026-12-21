// 진짜 TypeScript 언어 서버(typescript-language-server)와 주고받기 (PLAN.md 단계 21). 없으면 건너뛴다.
// 설치: npm install --global typescript — 7 이면 tsc --lsp, 6 이하면 typescript-language-server 도 (known_servers.dart)

import 'dart:io';

import 'package:daylight_taskbench/lsp/known_servers.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';
import 'package:daylight_taskbench/lsp/lsp_types.dart';
import 'package:flutter_test/flutter_test.dart';

String? _find(String name) {
  final sep = Platform.pathSeparator;
  final dirs = [...?Platform.environment['PATH']?.split(Platform.isWindows ? ';' : ':'), '/opt/homebrew/bin', '/usr/local/bin'];
  for (final d in dirs) {
    for (final n in Platform.isWindows ? ['$name.cmd', '$name.exe'] : [name]) {
      final f = File('$d$sep$n');
      if (f.existsSync()) return f.path;
    }
  }
  return null;
}

void main() {
  final launch = typescriptLanguageServer.launchFor(Directory.systemTemp.path, _find);

  test('진단·정의·호버·완성·이름 바꾸기', () async {
    final dir = Directory.systemTemp.createTempSync('lsp_ts_');
    final root = dir.resolveSymbolicLinksSync();
    final sep = Platform.pathSeparator;
    String p(String rel) => '$root$sep$rel';
    File(p('tsconfig.json')).writeAsStringSync('{"compilerOptions":{"strict":true,"target":"es2022","module":"es2022"}}\n');
    File(p('model.ts')).writeAsStringSync('export class User {\n  greet(): string {\n    return "hi";\n  }\n}\n');
    const text = 'import { User } from "./model";\n\nconst u = new User();\nconsole.log(u.greet());\nconst x: number = missing;\n';
    final main = p('main.ts');
    File(main).writeAsStringSync(text);
    final diags = <String, List<LspDiagnostic>>{};
    final lsp = LspManager(
      specsOf: () => [typescriptLanguageServer],
      rootOf: () => root,
      connect: (spec, r) async {
        final l = spec.launchFor(r, _find)!;
        return LspTransport.fromProcess(
          await Process.start(l.command.first, l.command.sublist(1), workingDirectory: r, runInShell: Platform.isWindows),
          initializationOptions: l.initializationOptions,
        );
      },
      onDiagnostics: (spec, path, list) => diags[path] = list,
    );
    addTearDown(() async {
      await lsp.reset();
      dir.deleteSync(recursive: true);
    });
    Future<void> until(bool Function() ok, String what) async {
      final end = DateTime.now().add(const Duration(seconds: 90));
      while (!ok()) {
        if (DateTime.now().isAfter(end)) fail('timed out: $what (${lsp.existingServerFor(main)?.state} ${lsp.existingServerFor(main)?.error})');
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }

    lsp.opened(main, text);
    await until(() => (diags[main] ?? const []).any((d) => d.message.contains('missing')), 'diagnostics');

    final def = await lsp.definition(main, 2, 15);
    expect(def!.first.path, p('model.ts'));
    expect(def.first.range.start.line, 0);

    final hover = await lsp.hover(main, 3, 16);
    expect(hover?.text, contains('greet'));

    final completion = await lsp.completion(main, 3, 14, trigger: '.');
    expect(completion!.items.map((i) => i.label), contains('greet'));

    // 가져온 이름을 쓰는 곳에서 바꾸면 TypeScript 는 그 파일의 import 만 고친다(`{ User as Person }`) —
    // 두 파일을 바꾸려면 선언에서 바꾼다.
    final local = await lsp.rename(main, 2, 15, 'Person');
    expect(local!.changes.keys, [main]);
    final model = p('model.ts');
    lsp.opened(model, File(model).readAsStringSync());
    final edit = await lsp.rename(model, 0, 14, 'Person');
    expect(edit, isNotNull);
    expect(edit!.changes.keys, containsAll([main, model]));
  }, skip: launch == null ? 'TypeScript 언어 서버 없음' : false, timeout: const Timeout(Duration(minutes: 3)));
}
