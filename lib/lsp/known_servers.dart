// 칸들이 내놓는 언어 서버 (PLAN.md 단계 21). 명령·확장자·루트 고르기만 — 띄우는 것은 LspManager.

import 'dart:io';

import 'language_server_spec.dart';

/// Dart·Flutter: SDK 에 든 분석 서버. 저장소 하나에 서버 하나 (여러 패키지를 함께 본다).
const dartLanguageServer = LanguageServerSpec(
  id: 'dart',
  label: 'Dart',
  languageIdByExtension: {'.dart': 'dart'},
  command: ['dart', 'language-server', '--protocol=lsp', '--client-id=daylight-taskbench'],
);

/// C# (Avalonia·.NET): csharp-ls. 파일에서 가장 가까운 솔루션(.sln·.slnx), 없으면 프로젝트(.csproj) 폴더를 루트로.
final csharpLanguageServer = LanguageServerSpec(
  id: 'csharp',
  label: 'C#',
  languageIdByExtension: const {'.cs': 'csharp'},
  command: const ['csharp-ls'],
  // 0.29 부터는 .NET 11 SDK 용으로만 나온다 — .NET 10 에서는 0.28.0 (2026-12-21 확인).
  installHint: 'dotnet tool install --global csharp-ls (.NET 10 SDK: --version 0.28.0)',
  rootFor: (file, root) {
    bool has(Directory d, List<String> exts) {
      try {
        return d.listSync(followLinks: false).any((e) => e is File && exts.any(e.path.toLowerCase().endsWith));
      } on FileSystemException {
        return false;
      }
    }

    final dir = File(file).parent.path;
    return findUp(dir, root, (d) => has(d, const ['.sln', '.slnx'])) ??
        findUp(dir, root, (d) => has(d, const ['.csproj'])) ??
        root;
  },
);

/// TypeScript·JavaScript (Node·Electron): typescript-language-server.
const typescriptLanguageServer = LanguageServerSpec(
  id: 'typescript',
  label: 'TypeScript',
  languageIdByExtension: {
    '.ts': 'typescript',
    '.tsx': 'typescriptreact',
    '.mts': 'typescript',
    '.cts': 'typescript',
    '.js': 'javascript',
    '.jsx': 'javascriptreact',
    '.mjs': 'javascript',
    '.cjs': 'javascript',
  },
  command: ['typescript-language-server', '--stdio'],
  installHint: 'npm install --global typescript (6 이하면 typescript-language-server 도)',
  resolve: resolveTypescriptServer,
);

/// TypeScript 서버 고르기 (2026-12-21 확인).
/// TypeScript 7 은 Go 로 새로 쓴 판이라 `tsserver.js`가 없고 `tsc --lsp --stdio`가 언어 서버다.
/// 6 이하는 typescript-language-server 가 `tsserver.js`를 부른다 — 그런데 전역 typescript 는 스스로 찾지 못한다.
/// 순서: 프로젝트의 node_modules/typescript → 전역 typescript (`tsc`가 가리키는 패키지).
LanguageServerLaunch? resolveTypescriptServer(String root, String? Function(String name) locate) {
  final sep = Platform.pathSeparator;
  final local = '$root${sep}node_modules${sep}typescript';
  final localMajor = typescriptMajor(local);
  if (localMajor != null) {
    if (localMajor >= 7) {
      final bin = '$root${sep}node_modules$sep.bin${sep}tsc${Platform.isWindows ? '.cmd' : ''}';
      if (File(bin).existsSync()) return LanguageServerLaunch([bin, '--lsp', '--stdio']);
    } else {
      final tls = locate('typescript-language-server');
      // 프로젝트의 typescript 는 typescript-language-server 가 스스로 찾는다.
      if (tls != null) return LanguageServerLaunch([tls, '--stdio']);
    }
  }
  final tsc = locate('tsc');
  final global = tsc == null ? null : typescriptPackageOf(tsc);
  final globalMajor = global == null ? null : typescriptMajor(global);
  if (tsc != null && globalMajor != null && globalMajor >= 7) {
    return LanguageServerLaunch([tsc, '--lsp', '--stdio']);
  }
  final tls = locate('typescript-language-server');
  if (tls == null) return null;
  final tsserver = global == null ? null : '$global${sep}lib${sep}tsserver.js';
  return LanguageServerLaunch([
    tls,
    '--stdio',
  ], tsserver != null && File(tsserver).existsSync() ? {'tsserver': {'path': tsserver}} : null);
}

/// typescript 패키지 폴더의 판 (package.json 의 version). 없으면 null.
String? typescriptVersion(String packageDir) {
  try {
    final text = File('$packageDir${Platform.pathSeparator}package.json').readAsStringSync();
    return RegExp(r'"version"\s*:\s*"([^"]+)"').firstMatch(text)?.group(1);
  } on FileSystemException {
    return null;
  }
}

/// typescript 패키지 폴더의 큰 판 번호. 없으면 null.
int? typescriptMajor(String packageDir) {
  final v = typescriptVersion(packageDir);
  return v == null ? null : int.tryParse(v.split('.').first);
}

/// `tsc` 실행 파일이 속한 typescript 패키지 폴더. macOS·Linux 는 `bin/tsc` → `../lib/node_modules/typescript/bin/tsc`
/// 링크, Windows npm 은 `%APPDATA%\npm\tsc.cmd` 옆의 `node_modules\typescript`.
String? typescriptPackageOf(String tscPath) {
  final sep = Platform.pathSeparator;
  final candidates = <String>[];
  try {
    final real = File(tscPath).resolveSymbolicLinksSync();
    candidates.add(File(real).parent.parent.path); // …/typescript/bin/tsc
  } on FileSystemException {
    // 링크가 깨졌으면 아래로.
  }
  candidates.add('${File(tscPath).parent.path}${sep}node_modules${sep}typescript');
  for (final c in candidates) {
    if (typescriptMajor(c) != null) return c;
  }
  return null;
}
