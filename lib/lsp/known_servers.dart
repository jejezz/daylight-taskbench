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
  installHint: 'dotnet tool install --global csharp-ls',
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
  installHint: 'npm install --global typescript typescript-language-server',
);
