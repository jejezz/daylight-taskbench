// 진짜 C# 언어 서버(csharp-ls)와 주고받기 (PLAN.md 단계 21). 없으면 건너뛴다 — 설치: dotnet tool install --global csharp-ls
// csharp-ls 0.29 부터는 .NET 11 SDK 가 있어야 깔린다(.NET 10 이면 --version 0.28.0).

import 'dart:io';

import 'package:daylight_taskbench/lsp/known_servers.dart';
import 'package:daylight_taskbench/lsp/lsp_manager.dart';
import 'package:daylight_taskbench/lsp/lsp_types.dart';
import 'package:flutter_test/flutter_test.dart';

String? _find(String name) {
  final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'];
  final sep = Platform.pathSeparator;
  final dirs = [...?Platform.environment['PATH']?.split(Platform.isWindows ? ';' : ':'), if (home != null) '$home$sep.dotnet${sep}tools'];
  for (final d in dirs) {
    for (final n in Platform.isWindows ? ['$name.exe', '$name.cmd'] : [name]) {
      final f = File('$d$sep$n');
      if (f.existsSync()) return f.path;
    }
  }
  return null;
}

void main() {
  final exe = _find('csharp-ls');
  final hasDotnet = _find('dotnet') != null || File('/usr/local/share/dotnet/dotnet').existsSync();

  test('진단·정의·호버·완성·이름 바꾸기', () async {
    final dir = Directory.systemTemp.createTempSync('lsp_cs_');
    final root = dir.resolveSymbolicLinksSync();
    final sep = Platform.pathSeparator;
    String p(String rel) => '$root$sep$rel';
    File(p('App.csproj')).writeAsStringSync(
        '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><OutputType>Exe</OutputType><TargetFramework>net10.0</TargetFramework></PropertyGroup></Project>\n');
    File(p('Model.cs')).writeAsStringSync('namespace App;\n\npublic class User\n{\n    public string Greet() => "hi";\n}\n');
    var text = 'namespace App;\n\npublic static class Program\n{\n    public static void Main()\n    {\n        var u = new User();\n        System.Console.WriteLine(u.Greet());\n        int x = missing;\n    }\n}\n';
    final main = p('Program.cs');
    File(main).writeAsStringSync(text);
    final diags = <String, List<LspDiagnostic>>{};
    final lsp = LspManager(
      specsOf: () => [csharpLanguageServer],
      rootOf: () => root,
      connect: (spec, r) async => LspTransport.fromProcess(await Process.start(exe!, spec.command.sublist(1), workingDirectory: r)),
      onDiagnostics: (spec, path, list) => diags[path] = list,
    );
    addTearDown(() async {
      await lsp.reset();
      dir.deleteSync(recursive: true);
    });
    Future<void> until(bool Function() ok, String what) async {
      final end = DateTime.now().add(const Duration(seconds: 120));
      while (!ok()) {
        if (DateTime.now().isAfter(end)) fail('timed out: $what (state ${lsp.existingServerFor(main)?.state}, ${lsp.existingServerFor(main)?.error})');
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }

    lsp.opened(main, text);
    await until(() => lsp.existingServerFor(main)?.state == LspState.ready, 'ready');

    // 솔루션을 읽는 데 시간이 걸린다 — 정의가 답할 때까지 기다린다.
    List<LspLocation>? def;
    await until(() {
      lsp.definition(main, 6, 22).then((v) => def = v);
      return def != null && def!.isNotEmpty;
    }, 'definition');
    expect(def!.first.path, p('Model.cs'));
    expect(def!.first.range.start.line, 2);

    final hover = await lsp.hover(main, 7, 37);
    expect(hover?.text, contains('Greet'));

    final completion = await lsp.completion(main, 7, 35, trigger: '.');
    expect(completion!.items.map((i) => i.label), contains('Greet'));

    // csharp-ls 는 진단을 push(publishDiagnostics) 로 보내기도, pull 로만 주기도 한다 — 오면 확인한다.
    await Future<void>.delayed(const Duration(seconds: 5));
    final got = diags[main];
    if (got != null && got.isNotEmpty) {
      expect(got.any((d) => d.message.contains('missing')), isTrue);
    } else {
      markTestSkipped('csharp-ls 가 publishDiagnostics 를 보내지 않았다 (pull 진단만)');
    }

    final edit = await lsp.rename(main, 6, 22, 'Person');
    expect(edit, isNotNull);
    expect(edit!.changes.keys, containsAll([main, p('Model.cs')]));
  }, skip: exe == null || !hasDotnet ? 'csharp-ls 없음' : false, timeout: const Timeout(Duration(minutes: 4)));
}
