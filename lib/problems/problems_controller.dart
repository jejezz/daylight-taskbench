// 문제 목록 (PLAN.md 단계 19). 앱이 돌린 빌드 명령의 출력([CommandLog])을 지켜보다가 오류·경고를 모은다.
// 러너 칸(Flutter·Gradle·Avalonia·Node)이 따로 알려 줄 필요가 없다 — 모든 명령이 같은 기록을 지나기 때문이다.
// `dart analyze`도 이 컨트롤러가 기록을 거쳐 돌리므로 같은 길로 들어온다.
//
// 규칙
// - 문제는 **명령별로** 쥔다. 같은 명령(인자·폴더가 같다)을 다시 돌리면 앞 결과를 버린다 — 고친 오류가 남지 않게.
// - `flutter run`처럼 계속 도는 명령은 출력이 올 때마다 읽고, hot reload·restart 가 시작되면 그 명령의 문제를 비운다.
// - 출력의 경로는 명령을 돌린 폴더 → 선택한 폴더 → 저장소 루트 순으로 풀고, 실제로 있는 파일만 남긴다.
// - 이 모듈은 에디터·도크를 모른다 (에디터가 이것을 읽는 한 방향).

import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:flutter/widgets.dart';

import '../core/command_log.dart';
import '../core/command_runner.dart';
import '../core/output_links.dart';
import 'diagnostics.dart';

export 'diagnostics.dart' show Severity;

/// 실제 파일로 풀린 문제.
class Diagnostic {
  const Diagnostic({
    required this.path,
    required this.line,
    required this.column,
    required this.severity,
    required this.message,
    this.code,
    required this.source,
  });

  /// 절대 경로.
  final String path;
  final int line;
  final int column;
  final Severity severity;
  final String message;
  final String? code;

  /// 어느 명령에서 왔나 (`dart analyze`, `flutter`, `dotnet` …).
  final String source;

  String get _key => '$path|$line|$column|${severity.index}|$message';
}

/// 오류·경고를 읽을 명령 (실행 파일 이름, 확장자 없이).
const buildTools = {
  'flutter', 'dart', 'dotnet', 'gradle', 'gradlew', 'java', 'javac', 'kotlinc',
  'npm', 'npx', 'yarn', 'pnpm', 'node', 'tsc', 'cargo', 'xcodebuild', 'msbuild',
  'swift', 'swiftc', 'cmake', 'make', 'ninja', 'clang', 'gcc',
};

/// 명령 하나가 몇 개까지 쥘 수 있나 — 오류가 쏟아지는 빌드에서도 화면이 버티게.
const maxDiagnosticsPerCommand = 1000;

/// 결과를 쥐고 있는 명령의 수. 넘으면 오래된 것부터 버린다.
const maxTrackedCommands = 12;

class _Tracked {
  _Tracked(this.signature, this.source);

  final String signature;
  final String source;
  int offset = 0;
  String pending = ''; // 아직 줄바꿈이 오지 않은 끝 조각
  final List<Diagnostic> items = [];
  final Set<String> keys = {};
}

class ProblemsController extends ChangeNotifier {
  ProblemsController({
    required this.log,
    required this.basesOf,
    this.runner,
    bool Function(String path)? exists,
    this.analyzeDelay = const Duration(milliseconds: 800),
  }) : _exists = exists ?? ((p) => File(p).existsSync()) {
    log.addListener(_onLog);
    _onLog();
  }

  final CommandLog log;

  /// 상대 경로를 풀 때 명령 폴더 다음으로 볼 곳 (선택한 폴더, 저장소 루트).
  final List<String> Function() basesOf;

  /// `dart analyze`를 돌릴 때 쓴다. null 이면 분석하지 않는다.
  final CommandRunner? runner;
  final bool Function(String path) _exists;
  final Duration analyzeDelay;

  final _tracked = LinkedHashMap<CommandLogEntry, _Tracked>.identity();
  final _resolved = <String, String?>{};

  List<Diagnostic>? _all;

  /// 모든 문제: 오류 → 경고 → 정보, 같은 등급 안에서는 파일·줄 순. 같은 자리·같은 문구는 한 번만.
  List<Diagnostic> get all => _all ??= _collect();

  int get errorCount => all.where((d) => d.severity == Severity.error).length;
  int get warningCount => all.where((d) => d.severity == Severity.warning).length;

  /// [path] 파일의 문제 (줄 순).
  List<Diagnostic> forFile(String path) {
    final key = _norm(path);
    return [for (final d in all) if (_norm(d.path) == key) d]
      ..sort((a, b) => a.line != b.line ? a.line - b.line : a.column - b.column);
  }

  /// 목록을 비운다. 지켜보던 명령은 계속 지켜본다(새 출력의 문제는 다시 들어온다).
  void clear() {
    for (final t in _tracked.values) {
      t.items.clear();
      t.keys.clear();
    }
    _live.clear();
    _changed();
  }

  // --- 언어 서버의 진단 (단계 21) ---------------------------------------------
  // 언어 서버는 입력하는 동안 파일별로 진단을 보낸다. 명령 출력과 따로 쥐고, 같은 언어의 "명령으로 얻은" 결과
  // ([replaces], 예: Dart 서버가 있으면 `dart analyze`)는 숨긴다 — 낡은 결과가 섞이지 않게.

  /// 출처 → 파일 키 → 진단.
  final _live = <String, Map<String, List<Diagnostic>>>{};
  final _liveReplaces = <String, String>{};

  /// 언어 서버 [source]가 [path]에 대해 낸 진단 (빈 목록이면 지운다). [replaces]는 숨길 명령 출처.
  void setLive(String source, String path, List<Diagnostic> diagnostics, {String? replaces}) {
    final files = _live.putIfAbsent(source, () => {});
    if (replaces != null) _liveReplaces[source] = replaces;
    final key = _norm(path);
    if (diagnostics.isEmpty) {
      if (files.remove(key) == null) return;
    } else {
      files[key] = diagnostics;
    }
    _changed();
  }

  /// [source]의 진단을 모두 지운다 (서버가 끝났다).
  void clearLive(String source) {
    final had = _live.remove(source) != null;
    _liveReplaces.remove(source);
    if (had) _changed();
  }

  List<Diagnostic> _collect() {
    final seen = <String>{};
    final out = <Diagnostic>[];
    for (final files in _live.values) {
      for (final list in files.values) {
        for (final d in list) {
          if (seen.add(d._key)) out.add(d);
        }
      }
    }
    final hidden = _liveReplaces.values.toSet();
    for (final t in _tracked.values.toList().reversed) {
      for (final d in t.items) {
        if (hidden.contains(d.source)) continue;
        if (seen.add(d._key)) out.add(d);
      }
    }
    out.sort((a, b) {
      if (a.severity != b.severity) return a.severity.index - b.severity.index;
      final p = a.path.compareTo(b.path);
      if (p != 0) return p;
      return a.line != b.line ? a.line - b.line : a.column - b.column;
    });
    return out;
  }

  void _changed() {
    _all = null;
    notifyListeners();
  }

  void _onLog() {
    var changed = false;
    for (final entry in log.entries) {
      if (_tracked.containsKey(entry)) continue;
      final source = _toolOf(entry.args);
      if (source == null) continue;
      final signature = '${entry.workingDirectory}|${entry.args.join('\u0000')}';
      // 같은 명령의 앞 결과는 버린다.
      final stale = [
        for (final e in _tracked.entries)
          if (e.value.signature == signature) e.key,
      ];
      for (final e in stale) {
        if (_tracked.remove(e)!.items.isNotEmpty) changed = true;
      }
      _tracked[entry] = _Tracked(signature, source);
    }
    while (_tracked.length > maxTrackedCommands) {
      if (_tracked.remove(_tracked.keys.first)!.items.isNotEmpty) changed = true;
    }
    for (final e in _tracked.entries) {
      if (_read(e.key, e.value)) changed = true;
    }
    if (changed) _changed();
  }

  /// [entry]의 새 출력을 읽는다. 문제가 바뀌었으면 true.
  bool _read(CommandLogEntry entry, _Tracked t) {
    final total = entry.totalChars;
    if (total == t.offset && (entry.running || t.pending.isEmpty)) return false;
    final text = t.pending + entry.outputFrom(t.offset);
    t.offset = total;
    final lines = text.split('\n');
    // 도는 중이면 마지막 조각은 줄이 끝나지 않았을 수 있다 — 다음에 이어 읽는다.
    t.pending = entry.running ? lines.removeLast() : '';
    var changed = false;
    for (final line in lines) {
      if (isDiagnosticsReset(line)) {
        if (t.items.isNotEmpty) changed = true;
        t.items.clear();
        t.keys.clear();
        continue;
      }
      if (t.items.length >= maxDiagnosticsPerCommand) continue;
      final raw = parseDiagnosticLine(line);
      if (raw == null) continue;
      final path = _resolve(raw.path, entry.workingDirectory);
      if (path == null) continue;
      final d = Diagnostic(
        path: path,
        line: raw.line,
        column: raw.column,
        severity: raw.severity,
        message: raw.message,
        code: raw.code,
        source: t.source,
      );
      if (t.keys.add(d._key)) {
        t.items.add(d);
        changed = true;
      }
    }
    return changed;
  }

  String? _resolve(String path, String? cwd) {
    final key = '$cwd|$path';
    if (_resolved.containsKey(key)) return _resolved[key];
    final link = OutputLink(start: 0, end: 0, path: path, line: 1);
    final bases = [?cwd, ...basesOf()];
    final r = resolveOutputLink(link, bases, exists: _exists);
    if (_resolved.length > 5000) _resolved.clear();
    return _resolved[key] = r;
  }

  // ── dart analyze ─────────────────────────────────────────────────────────

  final _analyzeTimers = <String, Timer>{};
  final _analyzing = <String>{};
  final _again = <String>{};

  /// 지금 `dart analyze`가 도는 프로젝트가 있나.
  bool get analyzing => _analyzing.isNotEmpty;

  /// [path](저장한 `.dart` 파일)가 든 Dart 프로젝트(가장 가까운 `pubspec.yaml`)를 잠시 뒤에 분석한다.
  /// 연달아 저장하면 한 번만, 분석 중에 또 저장하면 끝난 뒤 한 번 더 돈다. Dart 파일이 아니거나 프로젝트를 못 찾으면 무시.
  void analyzeSoon(String path) {
    if (runner == null || !path.endsWith('.dart')) return;
    final dir = dartProjectOf(path, stopAt: basesOf().lastOrNull);
    if (dir == null) return;
    _analyzeTimers[dir]?.cancel();
    _analyzeTimers[dir] = Timer(analyzeDelay, () => analyze(dir));
  }

  /// [dir](Dart 프로젝트 폴더)을 지금 분석한다. 결과는 기록을 거쳐 이 목록에 들어온다.
  Future<void> analyze(String dir) async {
    final r = runner;
    if (r == null) return;
    _analyzeTimers.remove(dir)?.cancel();
    if (!_analyzing.add(dir)) {
      _again.add(dir);
      return;
    }
    notifyListeners();
    try {
      await r.run(
        ['dart', 'analyze', '--format=machine', '.'],
        workingDirectory: dir,
      );
    } on Object {
      // dart 가 없으면 기록에 실패로 남는다. 목록은 그대로.
    } finally {
      _analyzing.remove(dir);
      notifyListeners();
    }
    if (_again.remove(dir)) await analyze(dir);
  }

  /// 저장소 안의 Dart 프로젝트들(문제 목록의 "다시 분석" 단추가 쓴다): 저장소 루트와 선택한 폴더에서 가까운 것.
  Future<void> analyzeAll() async {
    final dirs = <String>{
      for (final base in basesOf())
        ?dartProjectOf('$base${Platform.pathSeparator}pubspec.yaml', stopAt: basesOf().lastOrNull),
    };
    for (final d in dirs) {
      await analyze(d);
    }
  }

  @override
  void dispose() {
    log.removeListener(_onLog);
    for (final t in _analyzeTimers.values) {
      t.cancel();
    }
    super.dispose();
  }
}

/// [path]에서 위로 올라가며 `pubspec.yaml`이 있는 첫 폴더. [stopAt](저장소 루트)을 넘어가지 않는다.
String? dartProjectOf(String path, {String? stopAt}) {
  var dir = File(path).parent;
  for (var i = 0; i < 40; i++) {
    if (File('${dir.path}${Platform.pathSeparator}pubspec.yaml').existsSync()) {
      return dir.path;
    }
    if (stopAt != null && _norm(dir.path) == _norm(stopAt)) return null;
    final up = dir.parent;
    if (up.path == dir.path) return null;
    dir = up;
  }
  return null;
}

/// 명령이 오류를 읽을 빌드 도구면 그 이름(`dart analyze`, `flutter`, `dotnet` …), 아니면 null.
String? _toolOf(List<String> args) {
  if (args.isEmpty) return null;
  var name = args.first.split(RegExp(r'[/\\]')).last.toLowerCase();
  name = name.replaceFirst(RegExp(r'\.(exe|bat|cmd)$'), '');
  if (!buildTools.contains(name)) return null;
  if (name == 'dart' && args.length > 1 && args[1] == 'analyze') return 'dart analyze';
  return name;
}

String _norm(String p) {
  final s = p.replaceAll('\\', '/');
  return Platform.isWindows || Platform.isMacOS ? s.toLowerCase() : s;
}

/// 문제 목록을 화면 아래로 내려보낸다 (에디터의 줄 표시, 탐색기의 문제 쪽). 범위 밖이면 null.
class ProblemsScope extends InheritedNotifier<ProblemsController> {
  const ProblemsScope({
    super.key,
    required ProblemsController controller,
    required super.child,
  }) : super(notifier: controller);

  static ProblemsController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProblemsScope>()?.notifier;
}
