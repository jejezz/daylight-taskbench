// Node 프로젝트 감지 (docs/NODE_RUNNER.md §3.1). 한 폴더만 본다 — depth 0 → 1 규칙은 `findWithDepth` 가 한다.
// 폴더 바로 아래의 `package.json` 이 읽을 수 있는 JSON 객체이고, 스크립트가 있거나 알려진 의존성이 있으면 켠다.

import 'dart:convert';
import 'dart:io';

import '../../../workspace/project_detector.dart';
import 'node_project.dart';

/// 산출물·의존성 폴더 안의 `package.json` 은 프로젝트가 아니다 (공통 건너뛰기 규칙과 별개로 폴더 이름도 본다).
const _excludedNames = {'node_modules', 'dist', 'build', 'out', 'release', '.git'};

class NodeDetector extends ProjectDetector {
  const NodeDetector();

  @override
  String get kind => 'node';

  @override
  Future<DetectedProject?> detectAt(String dir) async {
    final sep = Platform.pathSeparator;
    final folder = dir.split(RegExp(r'[\\/]')).last;
    if (_excludedNames.contains(folder)) return null;
    final file = File('$dir${sep}package.json');
    if (!await file.exists()) return null;
    // Flutter 프로젝트 루트의 도구용 package.json 은 Flutter Runner 의 몫이다.
    if (await File('$dir${sep}pubspec.yaml').exists()) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(await file.readAsString());
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final p = parsePackageJson(dir, decoded, fallbackName: folder);
    if (p.scripts.isEmpty && !hasKnownDependency(_depNames(decoded))) return null;
    return DetectedProject(kind: kind, path: dir, name: p.name, version: p.version);
  }

  static Set<String> _depNames(Map<String, dynamic> json) => {
        for (final k in const ['dependencies', 'devDependencies'])
          if (json[k] is Map) ...(json[k] as Map).keys.map((e) => '$e'),
      };
}
