// daylight-workbench 의 studio/file_language.dart 를 옮겼다.
// [Taskbench에서 달라진 곳] 번역 도우미(CurrentL10n)가 없어서 일반 텍스트의 이름 번역은 화면이 맡는다.
// [Taskbench에서 달라진 곳] Avalonia(.NET)·Gradle(Java·버전 카탈로그) 파일과 주석 기호를 더했다 (PLAN.md 단계 18).

import 'package:re_highlight/languages/bash.dart';
import 'package:re_highlight/languages/cmake.dart';
import 'package:re_highlight/languages/cpp.dart';
import 'package:re_highlight/languages/csharp.dart';
import 'package:re_highlight/languages/css.dart';
import 'package:re_highlight/languages/diff.dart';
import 'package:re_highlight/languages/dockerfile.dart';
import 'package:re_highlight/languages/go.dart';
import 'package:re_highlight/languages/gradle.dart';
import 'package:re_highlight/languages/groovy.dart';
import 'package:re_highlight/languages/ini.dart';
import 'package:re_highlight/languages/java.dart';
import 'package:re_highlight/languages/javascript.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/languages/kotlin.dart';
import 'package:re_highlight/languages/makefile.dart';
import 'package:re_highlight/languages/markdown.dart';
import 'package:re_highlight/languages/objectivec.dart';
import 'package:re_highlight/languages/powershell.dart';
import 'package:re_highlight/languages/properties.dart';
import 'package:re_highlight/languages/protobuf.dart';
import 'package:re_highlight/languages/python.dart';
import 'package:re_highlight/languages/ruby.dart';
import 'package:re_highlight/languages/rust.dart';
import 'package:re_highlight/languages/scss.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/languages/swift.dart';
import 'package:re_highlight/languages/typescript.dart';
import 'package:re_highlight/languages/xml.dart';
import 'package:re_highlight/languages/yaml.dart';
import 'package:re_highlight/re_highlight.dart';

import 'dart_highlight.dart';

/// 파일 하나의 언어: 구문 강조 규칙과 접기·정렬·주석 방식을 정한다.
class FileLanguage {
  const FileLanguage(
    this.id,
    this._label,
    this.mode, {
    this.lineComment,
    this.blockComment,
  });

  final String id;
  final String _label;

  /// 화면에 보일 이름. 일반 텍스트(`plain`)는 번역이 필요하므로 화면에서 `languagePlain`을 쓴다.
  String get label => _label;

  /// 구문 강조 규칙. 모르는 파일이면 null (색 없이 보여 준다).
  final Mode? mode;

  /// 한 줄 주석 기호 (예: `//`, `#`). 없는 언어(XML·JSON 등)는 null.
  final String? lineComment;

  /// 여러 줄 주석의 여는·닫는 기호 (예: `/*`·`*/`, `<!--`·`-->`). 없으면 null.
  final (String, String)? blockComment;

  bool get isDart => id == 'dart';
  bool get isMarkdown => id == 'markdown';
  bool get isJson => id == 'json';

  /// 주석 토글(⌘/Ctrl+/)을 할 수 있는가.
  bool get canComment => lineComment != null || blockComment != null;

  static const _slash = '//';
  static const _hash = '#';
  static const _cBlock = ('/*', '*/');
  static const _xmlBlock = ('<!--', '-->');

  static final _dart = FileLanguage('dart', 'Dart', langDartRich, lineComment: _slash, blockComment: _cBlock);
  static final _markdown = FileLanguage('markdown', 'Markdown', langMarkdown, blockComment: _xmlBlock);
  static final _yaml = FileLanguage('yaml', 'YAML', langYaml, lineComment: _hash);
  static final _json = FileLanguage('json', 'JSON', langJson);
  static final _xml = FileLanguage('xml', 'XML', langXml, blockComment: _xmlBlock);
  static final _html = FileLanguage('xml', 'HTML', langXml, blockComment: _xmlBlock);
  static final _axaml = FileLanguage('xml', 'AXAML', langXml, blockComment: _xmlBlock);
  static final _xaml = FileLanguage('xml', 'XAML', langXml, blockComment: _xmlBlock);
  static final _msbuild = FileLanguage('xml', 'MSBuild', langXml, blockComment: _xmlBlock);
  static final _kotlin = FileLanguage('kotlin', 'Kotlin', langKotlin, lineComment: _slash, blockComment: _cBlock);
  static final _java = FileLanguage('java', 'Java', langJava, lineComment: _slash, blockComment: _cBlock);
  static final _csharp = FileLanguage('csharp', 'C#', langCsharp, lineComment: _slash, blockComment: _cBlock);
  static final _swift = FileLanguage('swift', 'Swift', langSwift, lineComment: _slash, blockComment: _cBlock);
  static final _objc = FileLanguage('objectivec', 'Objective-C', langObjectivec, lineComment: _slash, blockComment: _cBlock);
  static final _gradle = FileLanguage('gradle', 'Gradle', langGradle, lineComment: _slash, blockComment: _cBlock);
  static final _groovy = FileLanguage('groovy', 'Groovy', langGroovy, lineComment: _slash, blockComment: _cBlock);
  static final _toml = FileLanguage('ini', 'TOML', langIni, lineComment: _hash);
  static final _ini = FileLanguage('ini', 'INI', langIni, lineComment: ';');
  static final _properties = FileLanguage('properties', 'Properties', langProperties, lineComment: _hash);
  static final _cmake = FileLanguage('cmake', 'CMake', langCmake, lineComment: _hash);
  static final _bash = FileLanguage('bash', 'Shell', langBash, lineComment: _hash);
  static final _powershell = FileLanguage('powershell', 'PowerShell', langPowershell, lineComment: _hash, blockComment: ('<#', '#>'));
  static final _cpp = FileLanguage('cpp', 'C/C++', langCpp, lineComment: _slash, blockComment: _cBlock);
  static final _js = FileLanguage('javascript', 'JavaScript', langJavascript, lineComment: _slash, blockComment: _cBlock);
  static final _ts = FileLanguage('typescript', 'TypeScript', langTypescript, lineComment: _slash, blockComment: _cBlock);
  static final _python = FileLanguage('python', 'Python', langPython, lineComment: _hash);
  static final _ruby = FileLanguage('ruby', 'Ruby', langRuby, lineComment: _hash);
  static final _rust = FileLanguage('rust', 'Rust', langRust, lineComment: _slash, blockComment: _cBlock);
  static final _go = FileLanguage('go', 'Go', langGo, lineComment: _slash, blockComment: _cBlock);
  static final _css = FileLanguage('css', 'CSS', langCss, blockComment: _cBlock);
  static final _scss = FileLanguage('scss', 'SCSS', langScss, lineComment: _slash, blockComment: _cBlock);
  static final _sql = FileLanguage('sql', 'SQL', langSql, lineComment: '--', blockComment: _cBlock);
  static final _proto = FileLanguage('protobuf', 'Protobuf', langProtobuf, lineComment: _slash, blockComment: _cBlock);
  static final _makefile = FileLanguage('makefile', 'Makefile', langMakefile, lineComment: _hash);
  static final _diff = FileLanguage('diff', 'Diff', langDiff);
  static final _dockerfile = FileLanguage('dockerfile', 'Dockerfile', langDockerfile, lineComment: _hash);

  /// 강조 규칙은 없지만 `#` 주석을 쓰는 설정 파일 (ProGuard 규칙, .gitignore 등).
  static const _hashText = FileLanguage('plain', 'Text', null, lineComment: _hash);

  static final _byExtension = <String, FileLanguage>{
    'dart': _dart,
    'md': _markdown,
    'markdown': _markdown,
    'yaml': _yaml,
    'yml': _yaml,
    'json': _json,
    'arb': _json,
    'xml': _xml,
    'plist': _xml,
    'svg': _xml,
    'html': _html,
    'htm': _html,
    // Avalonia·.NET
    'cs': _csharp,
    'csx': _csharp,
    'axaml': _axaml,
    'xaml': _xaml,
    'csproj': _msbuild,
    'fsproj': _msbuild,
    'vbproj': _msbuild,
    'props': _msbuild,
    'targets': _msbuild,
    'slnx': _msbuild,
    'resx': _xml,
    'nuspec': _xml,
    'config': _xml,
    'manifest': _xml,
    'appxmanifest': _xml,
    // Gradle·Android·JVM
    'kt': _kotlin,
    'kts': _kotlin,
    'java': _java,
    'gradle': _gradle,
    'groovy': _groovy,
    'toml': _toml,
    'pro': _hashText,
    'properties': _properties,
    // Apple·네이티브
    'swift': _swift,
    'm': _objc,
    'mm': _objc,
    'c': _cpp,
    'h': _cpp,
    'cc': _cpp,
    'cpp': _cpp,
    'hpp': _cpp,
    'cmake': _cmake,
    'rs': _rust,
    'go': _go,
    // 스크립트·웹
    'sh': _bash,
    'bash': _bash,
    'zsh': _bash,
    'ps1': _powershell,
    'psm1': _powershell,
    'js': _js,
    'mjs': _js,
    'cjs': _js,
    'jsx': _js,
    'ts': _ts,
    'tsx': _ts,
    'mts': _ts,
    'py': _python,
    'rb': _ruby,
    'css': _css,
    'scss': _scss,
    'sql': _sql,
    'proto': _proto,
    'ini': _ini,
    'diff': _diff,
    'patch': _diff,
  };

  /// 확장자가 아니라 파일 이름 전체로 정하는 것.
  static final _byName = <String, FileLanguage>{
    'CMakeLists.txt': _cmake,
    'Dockerfile': _dockerfile,
    'Makefile': _makefile,
    'Podfile': _ruby,
    'Gemfile': _ruby,
    'Fastfile': _ruby,
    'Appfile': _ruby,
    'gradlew': _bash,
    '.gitignore': _hashText,
    '.gitattributes': _hashText,
    '.editorconfig': _ini,
    'Directory.Build.props': _msbuild,
    'Directory.Build.targets': _msbuild,
    'Directory.Packages.props': _msbuild,
  };

  static const plain = FileLanguage('plain', 'Text', null);

  /// 파일 경로로 언어를 정한다. 이름 전체(`CMakeLists.txt`, `Dockerfile` …)가 먼저, 나머지는 확장자로.
  static FileLanguage of(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final named = _byName[name];
    if (named != null) return named;
    final dot = name.lastIndexOf('.');
    if (dot < 0) return plain;
    return _byExtension[name.substring(dot + 1).toLowerCase()] ?? plain;
  }
}
