// 언어 서버 설치 점검 (PLAN.md 단계 21 뒤 "언어 서버" 설정 칸): 서버마다 필요한 실행 파일을 찾고, 판을 읽고,
// 이 컴퓨터에 맞는 설치 명령을 고른다. 설치는 하지 않는다 — 명령을 보이고, 사용자가 터미널에서 돌린다.
// 칸도 에디터도 모른다: 실행 파일 찾기·명령 출력 읽기는 [SetupProbe]로 받는다.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'known_servers.dart';
import 'language_server_spec.dart';
import 'lsp_manager.dart';

/// 점검에 쓰는 바깥 기능.
class SetupProbe {
  const SetupProbe({required this.root, required this.locate, required this.output});

  /// 서버를 띄울 폴더 (저장소 루트).
  final String root;

  /// 실행 이름 → 전체 경로 (도구 경로 설정·PATH). 없으면 null.
  final String? Function(String name) locate;

  /// 명령을 돌려 표준 출력(실패하면 null). 첫 항목은 전체 경로.
  final Future<String?> Function(List<String> command) output;
}

/// 점검한 실행 파일 하나.
@immutable
class SetupTool {
  const SetupTool(this.name, this.label, {this.path, this.version, this.optional = false});

  /// 실행 이름 (도구 경로 설정의 키).
  final String name;
  final String label;
  final String? path;
  final String? version;

  /// 없어도 되는 것 (예: TypeScript 7 이면 typescript-language-server).
  final bool optional;

  bool get found => path != null;
}

/// 화면에 보일 안내 (글은 화면이 번역한다).
enum SetupHint {
  /// Dart 는 Flutter SDK 에 들어 있다.
  dartWithFlutter,

  /// .NET SDK 를 먼저 설치해야 한다.
  needDotnet,

  /// csharp-ls 최신판은 이 .NET SDK 에서 돌지 않아 판을 고정했다 ([ServerSetup.arg]: SDK 큰 판).
  csharpPinned,

  /// .NET SDK 가 너무 오래되어 csharp-ls 가 없다.
  dotnetTooOld,

  /// .NET 전역 도구 폴더가 PATH 에 없다는 설치 경고는 무시해도 된다.
  dotnetPathWarning,

  /// Node.js 를 먼저 설치해야 한다.
  needNode,

  /// TypeScript 7 은 언어 서버가 들어 있다 (`tsc --lsp`).
  tsNative,

  /// TypeScript 6 이하는 typescript-language-server 가 따로 필요하다.
  tsNeedsServer,
}

/// 서버 하나의 점검 결과.
@immutable
class ServerSetup {
  const ServerSetup({required this.tools, required this.ready, this.command, this.hints = const [], this.arg});

  final List<SetupTool> tools;

  /// 서버를 띄울 수 있다.
  final bool ready;

  /// 이 컴퓨터에 맞는 설치 명령 (터미널 한 줄). 없으면 null (설치할 것이 없거나, 앞의 것을 먼저 설치해야 한다).
  final String? command;
  final List<SetupHint> hints;

  /// 안내에 넣을 값 (예: .NET SDK 큰 판).
  final String? arg;
}

typedef SetupCheck = Future<ServerSetup> Function(SetupProbe probe);

/// `a.b.c` 꼴의 첫 판 번호.
String? versionIn(String? text) => text == null ? null : RegExp(r'\d+\.\d+(\.\d+)?').firstMatch(text)?.group(0);

int? majorOf(String? version) => version == null ? null : int.tryParse(version.split('.').first);

Future<SetupTool> _tool(SetupProbe probe, String name, String label, {List<String> versionArgs = const ['--version'], bool optional = false}) async {
  final path = probe.locate(name);
  final version = path == null ? null : versionIn(await probe.output([path, ...versionArgs]));
  return SetupTool(name, label, path: path, version: version, optional: optional);
}

/// 점검이 따로 없는 서버: 명령의 실행 파일만 본다.
Future<ServerSetup> defaultSetupCheck(LanguageServerSpec spec, SetupProbe probe) async {
  final name = spec.command.first;
  final tool = await _tool(probe, name, name);
  return ServerSetup(tools: [tool], ready: tool.found, command: tool.found ? null : spec.installHint);
}

/// Dart: `dart`는 Flutter SDK 의 bin 에 있다 — 따로 설치할 명령이 없다.
Future<ServerSetup> checkDartServer(SetupProbe probe) async {
  final dart = await _tool(probe, 'dart', 'dart (Dart SDK)');
  return ServerSetup(tools: [dart], ready: dart.found, hints: dart.found ? const [] : const [SetupHint.dartWithFlutter]);
}

/// csharp-ls 의 마지막 판 — .NET SDK 큰 판마다 (NuGet 패키지의 tools/netX.0 폴더, 2026-12-21 확인).
/// 0.29 부터는 net11.0 만 있다.
String? csharpLsVersionFor(int sdkMajor) => switch (sdkMajor) {
  >= 11 => null, // 최신판
  10 => '0.28.0',
  9 => '0.20.0',
  8 => '0.16.0',
  _ => '',
};

/// C#: .NET SDK 판에 맞는 csharp-ls.
Future<ServerSetup> checkCsharpServer(SetupProbe probe) async {
  final dotnet = await _tool(probe, 'dotnet', 'dotnet (.NET SDK)');
  final server = await _tool(probe, 'csharp-ls', 'csharp-ls');
  final tools = [dotnet, server];
  if (!dotnet.found) return ServerSetup(tools: tools, ready: false, hints: const [SetupHint.needDotnet]);
  final major = majorOf(dotnet.version) ?? 0;
  if (server.found) return ServerSetup(tools: tools, ready: true);
  final pin = csharpLsVersionFor(major);
  if (pin == '') {
    return ServerSetup(tools: tools, ready: false, hints: const [SetupHint.dotnetTooOld], arg: '$major');
  }
  return ServerSetup(
    tools: tools,
    ready: false,
    command: 'dotnet tool install --global csharp-ls${pin == null ? '' : ' --version $pin'}',
    hints: [if (pin != null) SetupHint.csharpPinned, SetupHint.dotnetPathWarning],
    arg: '$major',
  );
}

/// TypeScript: 7 이상은 `tsc --lsp`, 6 이하는 typescript-language-server ([resolveTypescriptServer]와 같은 규칙).
Future<ServerSetup> checkTypescriptServer(SetupProbe probe) async {
  final node = await _tool(probe, 'node', 'node (Node.js)');
  final tscPath = probe.locate('tsc');
  final package = tscPath == null ? null : typescriptPackageOf(tscPath);
  final tsc = SetupTool('tsc', 'typescript (tsc)', path: tscPath, version: package == null ? null : typescriptVersion(package));
  final tlsPath = probe.locate('typescript-language-server');
  final launch = resolveTypescriptServer(probe.root, probe.locate);
  final native = launch != null && launch.command.contains('--lsp');
  final tls = SetupTool(
    'typescript-language-server',
    'typescript-language-server',
    path: tlsPath,
    version: tlsPath == null ? null : versionIn(await probe.output([tlsPath, '--version'])),
    optional: native || (majorOf(tsc.version) ?? 0) >= 7,
  );
  final tools = [node, tsc, tls];
  if (launch != null) {
    return ServerSetup(tools: tools, ready: true, hints: [if (native) SetupHint.tsNative]);
  }
  if (!node.found) return ServerSetup(tools: tools, ready: false, hints: const [SetupHint.needNode]);
  if (!tsc.found || (majorOf(tsc.version) ?? 0) >= 7) {
    return ServerSetup(tools: tools, ready: false, command: 'npm install --global typescript', hints: const [SetupHint.tsNative]);
  }
  return ServerSetup(
    tools: tools,
    ready: false,
    command: 'npm install --global typescript-language-server',
    hints: const [SetupHint.tsNeedsServer],
  );
}

/// 서버마다 점검을 고른다.
Future<ServerSetup> checkServer(LanguageServerSpec spec, SetupProbe probe) => switch (spec.id) {
  'dart' => checkDartServer(probe),
  'csharp' => checkCsharpServer(probe),
  'typescript' => checkTypescriptServer(probe),
  _ => defaultSetupCheck(spec, probe),
};

/// "언어 서버" 설정 칸의 상태. 셸이 하나 쥐고 [LanguageServerSetupScope]로 내린다.
class LanguageServerSetup extends ChangeNotifier {
  LanguageServerSetup({required this.lsp, required this.probe, this.runInTerminal, this.restart, this.check = checkServer});

  final LspManager lsp;

  /// 지금 저장소의 점검 기능 (저장소가 없으면 null).
  final SetupProbe? Function() probe;

  /// 명령을 앱의 터미널에서 돌린다. 터미널을 쓸 수 없으면 false.
  final Future<bool> Function(String command)? runInTerminal;

  /// 서버를 모두 끝내고 열린 글로 다시 띄운다 (설치한 뒤).
  final Future<void> Function()? restart;

  final Future<ServerSetup> Function(LanguageServerSpec spec, SetupProbe probe) check;

  /// 지금 보이는 칸이 내놓은 서버.
  List<LanguageServerSpec> get specs => lsp.specs;

  final results = <String, ServerSetup>{};
  bool checking = false;
  int _generation = 0;

  /// 모든 서버를 점검한다.
  Future<void> refresh() async {
    final p = probe();
    final gen = ++_generation;
    checking = true;
    notifyListeners();
    final found = <String, ServerSetup>{};
    if (p != null) {
      for (final s in specs) {
        try {
          found[s.id] = await check(s, p);
        } on Object catch (e) {
          debugPrint('language server check failed (${s.id}): $e');
        }
      }
    }
    if (gen != _generation) return;
    results
      ..clear()
      ..addAll(found);
    checking = false;
    notifyListeners();
  }

  /// 설치한 뒤: 서버를 다시 띄우고 다시 점검한다.
  Future<void> recheck() async {
    await restart?.call();
    await refresh();
  }
}

/// [LanguageServerSetup]을 아래로 내린다 (설정 창은 이것이 있을 때만 "언어 서버" 칸을 보인다).
class LanguageServerSetupScope extends InheritedWidget {
  const LanguageServerSetupScope({super.key, required this.setup, required super.child});

  final LanguageServerSetup setup;

  static LanguageServerSetup? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageServerSetupScope>()?.setup;

  @override
  bool updateShouldNotify(LanguageServerSetupScope old) => !identical(setup, old.setup);
}
