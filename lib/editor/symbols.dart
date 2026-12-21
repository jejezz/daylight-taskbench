// 파일 개요·심볼 (PLAN.md 단계 20): 정규식으로 줄마다 선언을 찾는다. LSP(묶음 D) 전까지의 가벼운 대신이다.
// 틀릴 수 있다 — 여러 줄에 걸친 선언, 문자열 안의 글은 놓치거나 잘못 잡는다. 개요·정의로 이동·빠른 열기의 `@`·`#`이 쓴다.

/// 심볼의 종류. 아이콘과 "정의로 이동"의 우선순위에 쓴다.
enum SymbolKind {
  /// 클래스·인터페이스·구조체·enum·mixin·extension·typedef·object.
  type,
  function,

  /// 메서드·생성자 (클래스 안의 함수).
  method,

  /// 필드·속성·최상위 변수·상수.
  field,

  /// 문서 제목 (Markdown).
  heading,

  /// 설정 키 (YAML·TOML·JSON·properties).
  key,

  /// UI·리소스 이름 (XAML `x:Name`·`x:Key`, Android `name="…"`·`@+id/…`).
  resource,
}

class CodeSymbol {
  const CodeSymbol({
    required this.name,
    required this.kind,
    required this.line,
    required this.column,
    this.container,
  });

  final String name;
  final SymbolKind kind;

  /// 1부터.
  final int line;

  /// 1부터 (이름이 시작하는 칸).
  final int column;

  /// 들어 있는 타입·제목 (예: 메서드의 클래스). 없으면 null.
  final String? container;

  @override
  String toString() => 'CodeSymbol($name, $kind, $line:$column${container == null ? '' : ' in $container'})';
}

/// 이 언어의 심볼을 찾을 수 있는가 (프로젝트 색인이 볼 파일을 고르는 데 쓴다).
bool hasSymbols(String languageId) => _rules.containsKey(languageId) || _special.contains(languageId);

/// [text]에서 [languageId](FileLanguage.id) 의 선언을 줄 순으로 찾는다.
List<CodeSymbol> extractSymbols(String text, String languageId) {
  final lines = text.split('\n');
  switch (languageId) {
    case 'markdown':
      return _markdown(lines);
    case 'yaml':
      return _indentedKeys(lines, RegExp(r'^(\s*)([A-Za-z_][\w.\-/]*)\s*:(?:\s|$)'), maxDepth: 2);
    case 'json':
      return _indentedKeys(lines, RegExp(r'^(\s*)"([^"]+)"\s*:'), maxDepth: 2, skipFirstLevel: true);
    case 'ini':
      return _ini(lines);
    case 'properties':
      return _simple(lines, [_Rule(RegExp(r'^\s*([A-Za-z_][\w.\-]*)\s*[=:]'), SymbolKind.key)]);
  }
  final rules = _rules[languageId];
  if (rules == null) return const [];
  return _scan(lines, rules, _members[languageId] ?? const []);
}

class _Rule {
  const _Rule(this.pattern, this.kind, {this.container = false});

  /// 이름이 든 묶음 번호 (모든 규칙이 첫 묶음에 이름을 둔다).
  int get group => 1;

  final RegExp pattern;
  final SymbolKind kind;

  /// 이 선언이 뒤따르는(더 깊이 들여 쓴) 선언을 품는가 (타입).
  final bool container;
}

/// 이름처럼 보여도 선언이 아닌 낱말 (제어문·연산자 키워드).
const _notNames = {
  'if', 'for', 'while', 'switch', 'catch', 'return', 'new', 'throw', 'await', 'else', 'do', 'try',
  'using', 'lock', 'foreach', 'sizeof', 'typeof', 'nameof', 'when', 'assert', 'super', 'this', 'print',
  'yield', 'case', 'default', 'in', 'is', 'as', 'not', 'and', 'or', 'fixed', 'checked', 'unchecked',
};

final _dartType = RegExp(
  r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:abstract|sealed|base|final|interface|mixin|macro|augment)\s+)*'
  r'(?:class|mixin|enum|extension\s+type|extension|typedef)\s+([A-Za-z_$][\w$]*)',
);

const _csMods =
    r'(?:(?:public|private|protected|internal|static|virtual|override|async|abstract|sealed|partial|extern|unsafe|new|readonly|required|const|volatile|file)\s+)';

final Map<String, List<_Rule>> _rules = {
  'dart': [
    _Rule(_dartType, SymbolKind.type, container: true),
    // 함수·메서드·getter·setter·생성자: [반환형] 이름 [<T>] ( — 반환형이 없는 생성자도 잡는다.
    _Rule(
      RegExp(
        r'^\s*(?:@\w+\s+)*(?:(?:static|external|factory|const|abstract)\s+)*'
        r'(?:[\w$<>?,.\[\] ]+?\s+)?(?:get\s+|set\s+|operator\s*)?([A-Za-z_$][\w$]*(?:\.[A-Za-z_$][\w$]*)?)\s*(?:<[^>()]*>)?\s*\(',
      ),
      SymbolKind.function,
    ),
    _Rule(
      RegExp(r'^\s*(?:@\w+\s+)*(?:(?:static|external)\s+)*(?:[\w$<>?,.\[\] ]+?\s+)?get\s+([A-Za-z_$][\w$]*)\s*(?:=>|\{|async)'),
      SymbolKind.field,
    ),
    _Rule(
      RegExp(
        r'^\s*(?:@\w+\s+)*(?:(?:static|late|external|abstract|covariant)\s+)*(?:final|const|var)\s+(?:[\w$<>?,.\[\] ]+?\s+)?([A-Za-z_$][\w$]*)\s*[=;]',
      ),
      SymbolKind.field,
    ),
  ],
  'csharp': [
    _Rule(
      RegExp('^\\s*(?:\\[[^\\]]*\\]\\s*)*$_csMods*(?:class|interface|struct|record(?:\\s+(?:class|struct))?|enum)\\s+([A-Za-z_]\\w*)'),
      SymbolKind.type,
      container: true,
    ),
    _Rule(
      RegExp('^\\s*$_csMods+(?:[\\w<>\\[\\],?.]+(?:\\s*<[^>]*>)?\\s+)?([A-Za-z_]\\w*)\\s*(?:<[^>()]*>)?\\s*\\('),
      SymbolKind.function,
    ),
    _Rule(
      RegExp('^\\s*$_csMods+[\\w<>\\[\\],?.]+(?:\\s*<[^>]*>)?\\s+([A-Za-z_]\\w*)\\s*(?:\\{|=>|=(?!=)|;)'),
      SymbolKind.field,
    ),
  ],
  'java': [
    _Rule(
      RegExp(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|protected|static|final|abstract|sealed|non-sealed|strictfp)\s+)*(?:class|interface|enum|record|@interface)\s+([A-Za-z_]\w*)'),
      SymbolKind.type,
      container: true,
    ),
    _Rule(
      RegExp(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|protected|static|final|abstract|synchronized|native|default)\s+)*(?:<[^>]*>\s+)?(?:[\w<>\[\],?.]+\s+)?([A-Za-z_]\w*)\s*\([^;]*$'),
      SymbolKind.function,
    ),
    _Rule(
      RegExp(r'^\s*(?:(?:public|private|protected|static|final|transient|volatile)\s+)+[\w<>\[\],?.]+\s+([A-Za-z_]\w*)\s*[=;]'),
      SymbolKind.field,
    ),
  ],
  'kotlin': [
    _Rule(
      RegExp(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|protected|internal|open|abstract|sealed|data|inner|enum|annotation|value|inline|expect|actual|companion|fun)\s+)*(?:class|interface|object)\s+([A-Za-z_]\w*)'),
      SymbolKind.type,
      container: true,
    ),
    _Rule(
      RegExp(r'^\s*(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|private|protected|internal|open|abstract|override|suspend|inline|operator|infix|tailrec|external|actual|expect)\s+)*fun\s+(?:<[^>]*>\s*)?(?:[\w.<>?]+\.)?([A-Za-z_]\w*)'),
      SymbolKind.function,
    ),
    _Rule(
      RegExp(r'^\s*(?:(?:public|private|protected|internal|open|abstract|override|const|lateinit|actual|expect)\s+)*(?:val|var)\s+(?:<[^>]*>\s*)?(?:[\w.<>?]+\.)?([A-Za-z_]\w*)'),
      SymbolKind.field,
    ),
  ],
  'swift': [
    _Rule(
      RegExp(r'^\s*(?:@\w+\s+)*(?:(?:public|private|fileprivate|internal|open|final|indirect)\s+)*(?:class|struct|enum|protocol|extension|actor)\s+([A-Za-z_]\w*)'),
      SymbolKind.type,
      container: true,
    ),
    _Rule(
      RegExp(r'^\s*(?:@\w+\s+)*(?:(?:public|private|fileprivate|internal|open|final|static|class|override|mutating|nonmutating)\s+)*func\s+([A-Za-z_]\w*)'),
      SymbolKind.function,
    ),
    _Rule(
      RegExp(r'^\s*(?:@\w+\s+)*(?:(?:public|private|fileprivate|internal|open|final|static|class|override|lazy|weak)\s+)*(?:let|var)\s+([A-Za-z_]\w*)'),
      SymbolKind.field,
    ),
  ],
  'typescript': _tsRules,
  'javascript': _tsRules,
  'gradle': _groovyRules,
  'groovy': _groovyRules,
  'rust': [
    _Rule(RegExp(r'^\s*(?:pub(?:\([^)]*\))?\s+)?(?:struct|enum|trait|type|union|mod)\s+([A-Za-z_]\w*)'), SymbolKind.type, container: true),
    _Rule(RegExp(r'^\s*impl(?:<[^>]*>)?\s+(?:[\w:<>]+\s+for\s+)?([A-Za-z_]\w*)'), SymbolKind.type, container: true),
    _Rule(RegExp(r'^\s*(?:pub(?:\([^)]*\))?\s+)?(?:(?:async|const|unsafe|extern\s+"[^"]*")\s+)*fn\s+([A-Za-z_]\w*)'), SymbolKind.function),
    _Rule(RegExp(r'^\s*(?:pub(?:\([^)]*\))?\s+)?(?:const|static)\s+(?:mut\s+)?([A-Za-z_]\w*)'), SymbolKind.field),
  ],
  'go': [
    _Rule(RegExp(r'^type\s+([A-Za-z_]\w*)'), SymbolKind.type),
    _Rule(RegExp(r'^func\s+(?:\([^)]*\)\s*)?([A-Za-z_]\w*)'), SymbolKind.function),
    _Rule(RegExp(r'^(?:var|const)\s+([A-Za-z_]\w*)'), SymbolKind.field),
  ],
  'python': [
    _Rule(RegExp(r'^\s*class\s+([A-Za-z_]\w*)'), SymbolKind.type, container: true),
    _Rule(RegExp(r'^\s*(?:async\s+)?def\s+([A-Za-z_]\w*)'), SymbolKind.function),
  ],
  'cpp': _cRules,
  'objectivec': [
    ..._cRules,
    _Rule(RegExp(r'^\s*@(?:interface|implementation|protocol)\s+([A-Za-z_]\w*)'), SymbolKind.type),
    _Rule(RegExp(r'^\s*[-+]\s*\([^)]*\)\s*([A-Za-z_]\w*)'), SymbolKind.method),
  ],
  'xml': [
    _Rule(RegExp(r'''x:(?:Name|Key)\s*=\s*"([^"{}]+)"'''), SymbolKind.resource),
    _Rule(RegExp(r'''android:id\s*=\s*"@\+id/(\w+)"'''), SymbolKind.resource),
    _Rule(
      RegExp(r'''<(?:string|color|dimen|style|bool|integer|string-array|integer-array|array|plurals|attr|declare-styleable|item)\b[^>]*\bname\s*=\s*"([^"]+)"'''),
      SymbolKind.resource,
    ),
    // MSBuild: <PropertyGroup> 의 속성, <Target Name="…">.
    _Rule(RegExp(r'''<Target\b[^>]*\bName\s*=\s*"([^"]+)"'''), SymbolKind.function),
  ],
  'bash': [
    _Rule(RegExp(r'^\s*(?:function\s+)?([A-Za-z_][\w-]*)\s*\(\)\s*\{?'), SymbolKind.function),
  ],
  'makefile': [
    _Rule(RegExp(r'^([A-Za-z_][\w.\-/]*)\s*:(?!=)'), SymbolKind.function),
  ],
  'cmake': [
    _Rule(RegExp(r'^\s*(?:function|macro)\s*\(\s*([A-Za-z_]\w*)', caseSensitive: false), SymbolKind.function),
  ],
  'protobuf': [
    _Rule(RegExp(r'^\s*(?:message|enum|service)\s+([A-Za-z_]\w*)'), SymbolKind.type, container: true),
    _Rule(RegExp(r'^\s*rpc\s+([A-Za-z_]\w*)'), SymbolKind.method),
  ],
  'sql': [
    _Rule(
      RegExp(r'^\s*create\s+(?:or\s+replace\s+)?(?:table|view|index|function|procedure|trigger)\s+(?:if\s+not\s+exists\s+)?([\w."]+)', caseSensitive: false),
      SymbolKind.type,
    ),
  ],
};

/// 특별 처리하는 언어 (규칙표 밖).
const _special = {'markdown', 'yaml', 'json', 'ini', 'properties'};

/// 타입 안에서만 의미 있는 선언 (규칙표에 더해 본다). 지금은 없음 — 자리만.
const Map<String, List<_Rule>> _members = {};

final _tsRules = [
  _Rule(
    RegExp(r'^\s*(?:export\s+)?(?:default\s+)?(?:declare\s+)?(?:abstract\s+)?(?:class|interface|enum|type|namespace)\s+([A-Za-z_$][\w$]*)'),
    SymbolKind.type,
    container: true,
  ),
  _Rule(RegExp(r'^\s*(?:export\s+)?(?:default\s+)?(?:async\s+)?function\s*\*?\s*([A-Za-z_$][\w$]*)'), SymbolKind.function),
  _Rule(
    RegExp(r'^\s*(?:export\s+)?(?:const|let|var)\s+([A-Za-z_$][\w$]*)\s*(?::[^=]+)?=\s*(?:async\s+)?(?:function|\([^)]*\)\s*(?::[^=]+)?=>|[A-Za-z_$][\w$]*\s*=>)'),
    SymbolKind.function,
  ),
  _Rule(
    RegExp(r'^\s+(?:(?:public|private|protected|static|readonly|async|override|get|set)\s+)*([A-Za-z_$][\w$]*)\s*(?:<[^>]*>)?\s*\([^)]*\)\s*(?::\s*[^{]+)?\{'),
    SymbolKind.method,
  ),
  _Rule(RegExp(r'^\s*(?:export\s+)?(?:const|let|var)\s+([A-Za-z_$][\w$]*)'), SymbolKind.field),
];

final _groovyRules = [
  _Rule(RegExp(r'^\s*(?:(?:public|private|protected|abstract|static|final)\s+)*(?:class|interface|enum|trait)\s+([A-Za-z_]\w*)'), SymbolKind.type, container: true),
  // Gradle 작업: task foo, tasks.register("foo"), tasks.register<Copy>("foo"), val foo by tasks.registering
  _Rule(RegExp(r'''^\s*task\b\s*\(?\s*['"]?([A-Za-z_][\w-]*)'''), SymbolKind.function),
  _Rule(RegExp(r'''tasks\.(?:register|create)\s*(?:<[^>]*>)?\s*\(\s*['"]([^'"]+)['"]'''), SymbolKind.function),
  _Rule(RegExp(r'^\s*(?:val|def)\s+([A-Za-z_]\w*)\s+by\s+tasks\.'), SymbolKind.function),
  _Rule(RegExp(r'^\s*(?:(?:private|public|static)\s+)*def\s+([A-Za-z_]\w*)\s*\('), SymbolKind.function),
  _Rule(RegExp(r'^\s*fun\s+(?:[\w.<>]+\.)?([A-Za-z_]\w*)\s*\('), SymbolKind.function),
  _Rule(RegExp(r'^\s*(?:val|var|def|ext\.)\s*([A-Za-z_]\w*)\s*='), SymbolKind.field),
];

final _cRules = [
  _Rule(RegExp(r'^\s*(?:typedef\s+)?(?:class|struct|enum(?:\s+class)?|union|namespace)\s+([A-Za-z_]\w*)\s*(?:[:{]|$)'), SymbolKind.type, container: true),
  _Rule(RegExp(r'^\s*(?:static\s+|inline\s+|virtual\s+|extern\s+)*[\w:<>*&\s]+?[\s*&]([A-Za-z_][\w:~]*)\s*\([^;]*$'), SymbolKind.function),
  _Rule(RegExp(r'^\s*#define\s+([A-Za-z_]\w*)'), SymbolKind.field),
];

int _indentOf(String line) {
  var i = 0;
  while (i < line.length && (line[i] == ' ' || line[i] == '\t')) {
    i++;
  }
  return i;
}

List<CodeSymbol> _scan(List<String> lines, List<_Rule> rules, List<_Rule> members) {
  final out = <CodeSymbol>[];
  // 들여쓰기로 품은 범위를 쫓는다: (들여쓰기, 타입 이름). 이름이 null 이면 함수 본문 — 그 안(지역 변수·호출)은 보지 않는다.
  final stack = <(int, String?)>[];
  var inBlockComment = false;
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i];
    if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
    final trimmed = line.trimLeft();
    if (inBlockComment) {
      if (trimmed.contains('*/')) inBlockComment = false;
      continue;
    }
    if (trimmed.startsWith('/*')) {
      if (!trimmed.contains('*/')) inBlockComment = true;
      continue;
    }
    if (trimmed.isEmpty || trimmed.startsWith('//') || trimmed.startsWith('#') && !trimmed.startsWith('#define') ||
        trimmed.startsWith('*')) {
      continue;
    }
    final indent = _indentOf(line);
    // 다음 줄에 여는 괄호를 두는 꼴(C#)의 `{` 줄은 범위를 끝내지 않는다.
    if (trimmed.startsWith('{')) continue;
    // 타입의 들여쓰기 이하로 돌아온 줄(닫는 `}`, 다음 선언)은 그 타입을 끝낸다.
    while (stack.isNotEmpty && indent <= stack.last.$1) {
      stack.removeLast();
    }
    if (trimmed.startsWith('}')) continue;
    if (stack.isNotEmpty && stack.last.$2 == null) continue; // 함수 본문 안
    for (final rule in rules) {
      final m = rule.pattern.firstMatch(line);
      if (m == null) continue;
      final name = m.group(rule.group);
      if (name == null || _notNames.contains(name)) continue;
      // 함수 규칙이 호출문(`foo(x);`)·대입을 잡지 않게: 줄이 `;`로 끝나는 짧은 호출은 버린다.
      final container = stack.isEmpty ? null : stack.last.$2;
      if (rule.kind == SymbolKind.function && name != container && _looksLikeCall(trimmed, name)) continue;
      final kind = rule.kind == SymbolKind.function && container != null ? SymbolKind.method : rule.kind;
      out.add(CodeSymbol(
        name: name,
        kind: kind,
        line: i + 1,
        column: m.start + m.group(0)!.lastIndexOf(name) + 1,
        container: container,
      ));
      if (rule.container) stack.add((indent, name));
      if (rule.kind == SymbolKind.function) stack.add((indent, null));
      // 한 줄에서 여러 이름을 잡는 것은 XAML·리소스뿐이다.
      if (rule.kind != SymbolKind.resource) break;
    }
  }
  return out;
}

final _declKeyword = RegExp(r'^(?:[\w@]+(?:\([^)]*\))?\s+)*(?:fun|func|def|function|fn)\b');

/// `foo(bar);`·`return foo(x)`·`x = foo()` 처럼 선언이 아니라 부르는 줄인가.
bool _looksLikeCall(String trimmed, String name) {
  // 선언 키워드(`fun`·`func`·`def`·`function`·`fn`)로 시작하면 호출이 아니다 (`fun <T> List<T>.second()`).
  if (_declKeyword.hasMatch(trimmed)) return false;
  final at = trimmed.indexOf('$name(') >= 0 ? trimmed.indexOf('$name(') : trimmed.indexOf(name);
  final before = trimmed.substring(0, at < 0 ? 0 : at).trimRight();
  if (before.isEmpty) {
    // 앞에 반환형이 없다: 생성자이거나 호출이다. `{`·`=>`·`:`(초기화 목록)로 이어지면 선언, `;`로 끝나면 호출.
    return trimmed.endsWith(';') && !trimmed.contains('=>');
  }
  if (before.endsWith('=') || before.endsWith('.') || before.endsWith('(') || before.endsWith(',') ||
      before.endsWith('return') || before.endsWith('await') || before.endsWith('new') || before.endsWith('?') ||
      before.endsWith(':') || before.endsWith('&&') || before.endsWith('||') || before.endsWith('!')) {
    return true;
  }
  return false;
}

List<CodeSymbol> _simple(List<String> lines, List<_Rule> rules) {
  final out = <CodeSymbol>[];
  for (var i = 0; i < lines.length; i++) {
    for (final rule in rules) {
      final m = rule.pattern.firstMatch(lines[i]);
      if (m == null) continue;
      final name = m.group(rule.group)!;
      out.add(CodeSymbol(name: name, kind: rule.kind, line: i + 1, column: lines[i].indexOf(name) + 1));
      break;
    }
  }
  return out;
}

List<CodeSymbol> _markdown(List<String> lines) {
  final out = <CodeSymbol>[];
  final heading = RegExp(r'^(#{1,6})\s+(.+?)\s*#*\s*$');
  var fence = false;
  final parents = <int, String>{};
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.trimLeft().startsWith('```') || line.trimLeft().startsWith('~~~')) fence = !fence;
    if (fence) continue;
    final m = heading.firstMatch(line);
    if (m == null) continue;
    final level = m.group(1)!.length;
    final name = m.group(2)!;
    String? container;
    for (var l = level - 1; l >= 1; l--) {
      if (parents[l] != null) {
        container = parents[l];
        break;
      }
    }
    parents[level] = name;
    parents.removeWhere((k, _) => k > level);
    out.add(CodeSymbol(name: name, kind: SymbolKind.heading, line: i + 1, column: level + 2, container: container));
  }
  return out;
}

/// 들여쓰기로 깊이를 아는 키 (YAML·JSON). [maxDepth]까지. JSON 은 바깥 `{`의 단계를 건너뛴다.
List<CodeSymbol> _indentedKeys(List<String> lines, RegExp pattern, {required int maxDepth, bool skipFirstLevel = false}) {
  final out = <CodeSymbol>[];
  final indents = <int>[];
  final names = <String>[];
  var inBlock = false; // YAML 의 `|`·`>` 글 묶음
  var blockIndent = 0;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    final indent = _indentOf(line);
    if (inBlock) {
      if (indent > blockIndent) continue;
      inBlock = false;
    }
    final m = pattern.firstMatch(line);
    if (m == null) continue;
    while (indents.isNotEmpty && indent <= indents.last) {
      indents.removeLast();
      names.removeLast();
    }
    final depth = indents.length + 1;
    final name = m.group(2)!;
    indents.add(indent);
    names.add(name);
    if (RegExp(r':\s*[|>][+-]?\s*$').hasMatch(line)) {
      inBlock = true;
      blockIndent = indent;
    }
    final shownDepth = skipFirstLevel && indent == 0 ? 0 : depth;
    if (shownDepth == 0 || shownDepth > maxDepth) continue;
    out.add(CodeSymbol(
      name: name,
      kind: SymbolKind.key,
      line: i + 1,
      column: m.start + m.group(0)!.indexOf(name) + 1,
      container: names.length > 1 ? names[names.length - 2] : null,
    ));
  }
  return out;
}

/// TOML·INI: `[표]`와 그 안의 키.
List<CodeSymbol> _ini(List<String> lines) {
  final out = <CodeSymbol>[];
  final table = RegExp(r'^\s*\[\[?\s*([^\]]+?)\s*\]\]?');
  final key = RegExp(r'''^\s*("[^"]+"|[A-Za-z0-9_.\-]+)\s*=''');
  String? current;
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final t = table.firstMatch(line);
    if (t != null) {
      current = t.group(1);
      out.add(CodeSymbol(name: current!, kind: SymbolKind.type, line: i + 1, column: line.indexOf(current) + 1));
      continue;
    }
    final k = key.firstMatch(line);
    if (k == null) continue;
    var name = k.group(1)!;
    final column = line.indexOf(name) + 1 + (name.startsWith('"') ? 1 : 0);
    if (name.startsWith('"')) name = name.substring(1, name.length - 1);
    out.add(CodeSymbol(name: name, kind: SymbolKind.key, line: i + 1, column: column, container: current));
  }
  return out;
}
