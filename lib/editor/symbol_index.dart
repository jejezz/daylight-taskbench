// 프로젝트 심볼 색인 (PLAN.md 단계 20): 프로젝트의 코드 파일에서 선언을 모아 둔다. "정의로 이동"과 빠른 열기의 `#`이 쓴다.
// 다른 isolate 에서 만들고, 저장·파일 변화가 있으면 버렸다가 다음에 필요할 때 다시 만든다.

import 'dart:io';
import 'dart:isolate';

import '../explorer/project_files.dart';
import 'file_language.dart';
import 'symbols.dart';

/// 색인의 심볼 하나: 파일(루트 기준 `/` 경로) + 심볼.
class IndexedSymbol {
  const IndexedSymbol(this.path, this.symbol);

  /// 루트 기준 경로 (`/` 구분).
  final String path;
  final CodeSymbol symbol;
}

/// 색인이 읽는 파일의 최대 크기. 이보다 크면 생성된 파일일 가능성이 크다.
const maxIndexedFileBytes = 512 * 1024;

/// 색인 전체의 최대 심볼 수.
const maxIndexedSymbols = 200000;

/// 프로젝트 색인에 넣지 않는 언어 — 설정 키·문서 제목은 "정의"가 아니고 너무 많다.
const _notIndexed = {'markdown', 'json', 'yaml', 'properties'};

/// [root] 아래 파일의 선언을 모은다 (다른 isolate 에서).
Future<List<IndexedSymbol>> indexProject(String root) => Isolate.run(() => indexProjectSync(root));

List<IndexedSymbol> indexProjectSync(String root) {
  final out = <IndexedSymbol>[];
  final sep = Platform.pathSeparator;
  for (final rel in listProjectFilesSync(root)) {
    final id = FileLanguage.of(rel).id;
    if (_notIndexed.contains(id) || !hasSymbols(id)) continue;
    // TOML 은 Gradle 버전 카탈로그만 (그 밖의 ini 는 키가 많고 정의가 아니다).
    if (id == 'ini' && !rel.endsWith('.versions.toml')) continue;
    final file = File('$root$sep${rel.replaceAll('/', sep)}');
    try {
      if (file.lengthSync() > maxIndexedFileBytes) continue;
      final text = file.readAsStringSync();
      for (final s in extractSymbols(text, id)) {
        out.add(IndexedSymbol(rel, s));
      }
    } on Object {
      continue; // 읽을 수 없거나 UTF-8 이 아니다
    }
    if (out.length >= maxIndexedSymbols) break;
  }
  return out;
}

/// 루트별로 색인을 한 번 만들어 두고 [invalidate]가 불리거나 [maxAge]가 지나면 버린다.
/// (앱 밖에서 — 터미널의 Claude Code 등 — 고친 파일은 알 수 없어서 오래된 색인은 다시 만든다.)
class SymbolIndex {
  SymbolIndex({
    Future<List<IndexedSymbol>> Function(String root)? build,
    this.maxAge = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _build = build ?? indexProject,
       _now = now ?? DateTime.now;

  final Future<List<IndexedSymbol>> Function(String root) _build;
  final Duration maxAge;
  final DateTime Function() _now;
  String? _root;
  Future<List<IndexedSymbol>>? _symbols;
  DateTime? _builtAt;

  /// [root]의 색인. 만든 지 오래되지 않았으면 그것을 준다.
  Future<List<IndexedSymbol>> symbols(String root) {
    final now = _now();
    final stale = _builtAt == null || now.difference(_builtAt!) > maxAge;
    if (_root != root || _symbols == null || stale) {
      _root = root;
      _builtAt = now;
      _symbols = _build(root);
    }
    return _symbols!;
  }

  /// 파일이 저장되거나 생기거나 지워졌다 — 다음에 필요할 때 다시 만든다.
  void invalidate() => _symbols = null;
}
