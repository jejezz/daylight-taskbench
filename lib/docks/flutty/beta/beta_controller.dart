// 베타 설치 파일 만들기의 상태: 사실(git·키체인·도구) 읽기 → 계획 → 실행 → 결과 파일.
// 계획(무슨 명령을 실행할지)은 beta_plan.dart 가 정한다.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/build_record.dart';
import '../../../core/command_runner.dart';
import '../../../core/run_session.dart';
import '../flutter/flutter_project.dart';
import '../install/build_options.dart';
import '../install/install_plan.dart' show FailureHint, explainFailure;
import 'beta_build_cache.dart';
import 'beta_number.dart';
import 'beta_plan.dart';

/// 베타 실행이 실패한 이유 중 따로 안내할 것.
enum BetaFailure { notary, other }

/// 건너뛸 것을 한 번에 고르는 묶음.
enum BetaPreset {
  /// 서명·공증 없이, Windows는 zip으로.
  quick,

  /// 다른 사람이 바로 열 수 있게 할 수 있는 것을 모두.
  share,
}

class BetaController extends ChangeNotifier {
  BetaController({
    required this.runner,
    required this.hostIsMac,
    required this.hostIsWindows,
    this.windowsArch = 'x64',
    this.isBusyElsewhere,
    this.stopElsewhere,
    this.onRunEnded,
    this.watchPubspec = true,
  });

  /// 구역이 보이는 동안 `pubspec.yaml`이 바뀌면 다시 읽을지. 테스트가 단추만으로 읽는지 볼 때 끈다.
  final bool watchPubspec;

  static const _notarizeKey = 'flutty.beta_notarize';
  static const _targetKey = 'flutty.beta_target';
  static const _signKey = 'flutty.beta_sign';
  static const _zipKey = 'flutty.beta_zip';
  static const _numbersKey = 'flutty.beta_numbers:';
  static const _lastBetaKey = 'flutty.last_beta:';

  final CommandRunner runner;
  final bool hostIsMac;
  final bool hostIsWindows;
  final String windowsArch;

  /// 같은 칸의 다른 일(빌드·실행·정리)이 도는 중이면 true — 그동안은 시작하지 않는다.
  final bool Function()? isBusyElsewhere;

  /// 그 다른 일을 멈춘다.
  final VoidCallback? stopElsewhere;

  /// 같은 칸의 다른 일 때문에 지금은 시작할 수 없다.
  bool get blockedByOther => !running && (isBusyElsewhere?.call() ?? false);

  /// 만들기가 끝났다 (사용자가 멈춘 것은 빼고).
  final void Function(RunEnd? end)? onRunEnded;

  late final RunSession _session = RunSession(runner);

  FlutterProject? project;
  BuildOptions options = const BuildOptions();
  BetaFacts? facts;
  bool loading = false;

  /// 고른 대상. 그 대상을 프로젝트가 지원하지 않으면 [target]이 지원하는 쪽으로 바꿔 쓴다.
  BetaTarget _chosen = BetaTarget.desktop;

  /// 이 OS의 데스크톱 앱 베타를 만들 수 있는지 (프로젝트에 `macos/`·`windows/`가 있음).
  bool get desktopAvailable => _desktopFor(project);

  bool _desktopFor(FlutterProject? p) => p != null && (hostIsMac && p.hasMacos || hostIsWindows && p.hasWindows);

  /// Android APK 베타를 만들 수 있는지 (프로젝트에 `android/`가 있음). 기기 연결과는 상관없다.
  bool get androidAvailable => project?.hasAndroid ?? false;

  /// 지금 만들 대상: 고른 것이 되면 그것, 아니면 되는 쪽.
  BetaTarget get target => switch (_chosen) {
    BetaTarget.desktop when !desktopAvailable && androidAvailable => BetaTarget.android,
    BetaTarget.android when !androidAvailable && desktopAvailable => BetaTarget.desktop,
    _ => _chosen,
  };

  /// 둘 다 만들 수 있어 고르는 칸을 보여야 하는지.
  bool get canChooseTarget => desktopAvailable && androidAvailable;

  void setTarget(BetaTarget value) {
    if (running || value == target) return;
    _chosen = value;
    _prefs?.setString(_targetKey, value.name);
    _clearResult();
    notifyListeners();
  }

  void _clearResult() {
    statuses = const [];
    output = null;
    failure = null;
    hint = null;
    missingCommand = null;
    _made = null;
    notarized = false;
  }

  /// Developer ID로 서명할지 (인증서가 있을 때만 의미가 있다). 끄면 공증도 건너뛴다.
  bool sign = true;

  /// Windows: 설치 프로그램 대신 zip으로 묶을지. Inno Setup이 없어도 만들 수 있다.
  bool zip = false;

  /// 버전을 읽을 수 없을 때 `0.0.0-beta`로 만들기로 사용자가 골랐다. 이 프로젝트를 보는 동안만.
  bool useFallbackVersion = false;

  /// 지난 빌드가 그대로 남아 있으면 빌드를 건너뛸지.
  bool reuseBuild = true;

  /// 사용자가 직접 정한 번호와 그 버전. 한 번 만들면 지운다.
  ({String series, int number})? _numberChoice;

  /// 이번 베타의 번호를 직접 정한다.
  Future<void> setNumber(int number) async {
    final series = facts?.version.series;
    if (running || series == null || number < 1) return;
    _numberChoice = (series: series, number: number);
    await refresh();
  }

  /// 서명이나 설치 프로그램을 건너뛸 수 있어 묶음을 고를 만하다.
  bool get canChoosePreset =>
      target == BetaTarget.desktop &&
      (hostIsMac && facts?.signIdentity != null || hostIsWindows && facts?.innoScript != null);

  /// 지금 선택과 같은 묶음. 하나씩 바꿔 둔 것이면 null.
  BetaPreset? get preset {
    if (hostIsWindows) return zip ? BetaPreset.quick : BetaPreset.share;
    if (!sign) return BetaPreset.quick;
    return notarize ? BetaPreset.share : null;
  }

  void setPreset(BetaPreset value) {
    final share = value == BetaPreset.share;
    if (hostIsWindows) {
      setZip(!share);
      return;
    }
    setSign(share);
    if (share) setNotarize(true);
  }

  /// 지난 빌드를 다시 쓸 수 있다 (쓰기로 했는지와 상관없이).
  bool get canReuseBuild => _planWith(reuse: true)?.reused ?? false;

  void setReuseBuild(bool value) {
    if (running || value == reuseBuild) return;
    reuseBuild = value;
    statuses = const []; // 지난 실행의 단계가 아니라 이제 할 단계를 보인다
    notifyListeners();
  }

  /// 공증까지 할지 (Developer ID 인증서가 있을 때만 의미가 있다). 기본은 켬 — 다른 Mac에서 바로 열린다.
  bool notarize = true;

  bool running = false;
  List<StepStatus> statuses = const [];

  /// 마지막으로 만든 설치 파일. 다시 시작하면 지워진다. 공증만 실패했거나 건너뛰었으면 그대로 남는다.
  String? output;

  /// [output]이 공증까지 끝났다.
  bool notarized = false;

  /// [output]을 만든 계획 — 공증만 다시 할 때 쓴다.
  BetaPlan? _made;

  /// 만들어 둔 파일에 공증만 (다시) 할 수 있다.
  bool get canNotarizeOnly => !running && output != null && !notarized && _made?.notarizeIndex != null;

  /// 지금 공증하는 중이다 — 설치 파일은 이미 만들어졌으므로 여기서 멈춰도 쓸 수 있다.
  bool get notarizing {
    final i = _made?.notarizeIndex;
    return running && i != null && i < statuses.length && statuses.skip(i).contains(StepStatus.running);
  }
  BetaFailure? failure;
  FailureHint? hint;
  String? missingCommand;

  /// 화면에 베타 구역이 한 번이라도 보였는지. 보이기 전에는 git·키체인을 읽지 않는다 (칸을 펼치기만 해도 명령이 돌지 않게).
  bool shown = false;

  /// 구역이 처음 보일 때 부른다.
  void show() {
    if (shown) return;
    shown = true;
    _watchPubspec();
    // 화면이 그려지는 중에 불리므로 알림은 그 뒤로 미룬다.
    if (facts == null && available) Future.microtask(refresh);
  }

  StreamSubscription<FileSystemEvent>? _pubspecWatch;
  Timer? _pubspecSettle;

  /// 구역이 보인 뒤로는 프로젝트의 `pubspec.yaml`을 지켜본다 — 버전을 고치면 베타 버전도 바로 바뀐다.
  /// 편집기가 파일을 바꿔치기해 저장해도(지우고 새로 만듦) 놓치지 않게 파일이 아니라 폴더를 본다.
  void _watchPubspec() {
    _pubspecWatch?.cancel();
    _pubspecWatch = null;
    final p = project;
    if (!watchPubspec || !shown || p == null || !available) return;
    try {
      _pubspecWatch = Directory(p.path).watch().listen((e) {
        if (e.path.split(RegExp(r'[\\/]')).last != 'pubspec.yaml') return;
        // 저장 한 번에 이벤트가 여럿 온다 — 잠잠해지면 한 번만 읽는다.
        _pubspecSettle?.cancel();
        _pubspecSettle = Timer(const Duration(milliseconds: 300), () {
          if (!running) refresh();
        });
      }, onError: (Object _) {});
    } on Object {
      // 지켜볼 수 없으면 "다시 읽기"와 시작할 때 읽는 것으로 충분하다.
    }
  }

  int _generation = 0;
  bool _disposed = false;
  SharedPreferences? _prefs;

  /// 베타를 하나라도 만들 수 있는지 — 이 OS의 데스크톱이나 Android를 프로젝트가 지원한다.
  bool get available => desktopAvailable || androidAvailable;

  BetaPlan? get plan => _planWith(reuse: reuseBuild);

  /// 화면에 보일 단계: 방금 돌린 것이 지금 계획과 같은 일이면 그 단계(다시 쓰기가 되어 계획에서 빌드가 빠져도), 아니면 지금 계획.
  List<BetaStep> get shownSteps {
    final now = plan?.steps ?? const <BetaStep>[];
    final made = _made?.steps;
    if (made == null || statuses.length != made.length) return now;
    String kinds(List<BetaStep> steps) =>
        [for (final s in steps) if (s.kind != BetaStepKind.build) s.kind.name].join(',');
    return running || kinds(made) == kinds(now) ? made : now;
  }

  BetaPlan? _planWith({required bool reuse}) {
    final p = project, f = facts;
    if (p == null || f == null) return null;
    return buildBetaPlan(
      project: p,
      facts: f,
      hostIsMac: hostIsMac,
      hostIsWindows: hostIsWindows,
      options: options,
      sign: sign,
      notarize: notarize,
      zip: zip,
      windowsArch: windowsArch,
      target: target,
      reuse: reuse,
    );
  }

  /// 칸의 프로젝트·빌드 옵션이 바뀌었다. 프로젝트가 바뀌면 사실을 다시 읽는다.
  void update(FlutterProject? next, BuildOptions nextOptions) {
    final changed = next?.path != project?.path || next?.version != project?.version;
    final watchedPath = project?.path;
    project = next;
    options = nextOptions;
    if (changed) {
      if (!running) _clearResult();
      if (next?.path != watchedPath) {
        // 건너뛸 것은 프로젝트마다 기억한다 — 다른 프로젝트의 선택을 물려받지 않는다.
        useFallbackVersion = false;
        _numberChoice = null;
        reuseBuild = true;
        sign = true;
        zip = false;
        notarize = true;
      }
      facts = null;
      if (next?.path != watchedPath) _watchPubspec();
      if (shown && available) refresh();
    }
    notifyListeners();
  }

  void setNotarize(bool value) {
    if (running || value == notarize) return;
    notarize = value;
    _save(_notarizeKey, value);
    notifyListeners();
  }

  void setSign(bool value) {
    if (running || value == sign) return;
    sign = value;
    _save(_signKey, value);
    notifyListeners();
  }

  void setZip(bool value) {
    if (running || value == zip) return;
    zip = value;
    _save(_zipKey, value);
    notifyListeners();
  }

  void _save(String key, bool value) {
    final p = project;
    if (p != null) _prefs?.setBool('$key:${p.path}', value);
  }

  /// 버전을 읽을 수 없어도 `0.0.0-beta+<커밋>`으로 만든다.
  Future<void> acceptFallbackVersion() {
    useFallbackVersion = true;
    return refresh();
  }

  /// git(커밋·변경·태그)과 서명 인증서·설치 프로그램 도구를 다시 읽는다.
  Future<void> refresh() async {
    final p = project;
    if (p == null || !available || _disposed) return;
    final gen = ++_generation;
    loading = true;
    notifyListeners();
    try {
      _prefs ??= await SharedPreferences.getInstance();
      bool? saved(String key) => _prefs!.getBool('$key:${p.path}');
      // 공증은 예전에 앱 전체로 기억했다 — 프로젝트의 선택이 없으면 그 값을 쓴다.
      notarize = saved(_notarizeKey) ?? _prefs!.getBool(_notarizeKey) ?? notarize;
      sign = saved(_signKey) ?? sign;
      zip = saved(_zipKey) ?? zip;
      _chosen = BetaTarget.values.asNameMap()[_prefs!.getString(_targetKey)] ?? _chosen;
    } on Object {
      // 기억해 둔 값은 편의일 뿐이다.
    }
    final read = await readFacts(p);
    if (gen != _generation || _disposed) return;
    facts = read;
    loading = false;
    notifyListeners();
  }

  Future<String?> _out(List<String> args, String dir) async {
    try {
      final r = await runner.run(args, workingDirectory: dir, quiet: true);
      return r.ok ? r.stdout.trim() : null;
    } on Object {
      return null;
    }
  }

  static const _gitCommonDir = ['git', 'rev-parse', '--path-format=absolute', '--git-common-dir'];
  static const _gitPrefix = ['git', 'rev-parse', '--show-prefix'];

  static String _numbersKeyOf(String dir, String? repo, String? prefix) =>
      '$_numbersKey${(repo ?? '').isEmpty ? dir : '$repo|${prefix ?? ''}'}';

  Future<String?> _stored(String keyPrefix) async {
    final dir = project?.path;
    if (dir == null) return null;
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    final r = await Future.wait([_out(_gitCommonDir, dir), _out(_gitPrefix, dir)]);
    return prefs.getString(_numbersKeyOf(dir, r[0], r[1]).replaceFirst(_numbersKey, keyPrefix));
  }

  /// 이 컴퓨터에서 [series]로 마지막에 만든 베타의 번호. 없으면 0.
  Future<int> lastNumber(String series) async => BetaNumbers.decode(await _stored(_numbersKey))[series]?.number ?? 0;

  /// 이 컴퓨터에서 마지막으로 만든 베타. 없으면 null.
  Future<BuildRecord?> lastBeta() async => BuildRecord.decode(await _stored(_lastBetaKey));

  /// 계획에 필요한 사실을 읽는다. 버전을 읽을 수 없으면 null.
  @visibleForTesting
  Future<BetaFacts?> readFacts(FlutterProject p) async {
    final dir = p.path;
    // 프로젝트를 감지할 때 읽어 둔 버전은 폴더·브랜치가 바뀔 때만 새로 읽힌다 — pubspec을 고친 뒤에도 맞게 매번 읽는다.
    var pubspecVersion = p.version;
    try {
      pubspecVersion = parsePubspecField(await File('$dir/pubspec.yaml').readAsString(), 'version');
    } on FileSystemException {
      // 못 읽으면 감지할 때의 값을 쓴다.
    }
    final base = RegExp(r'^[^+\s]+').firstMatch(pubspecVersion ?? '')?[0];
    final results = await Future.wait([
      _out(['git', 'rev-parse', '--short', 'HEAD'], dir),
      _out(['git', 'status', '--porcelain'], dir),
      base == null ? Future.value(null) : _out(['git', 'tag', '--list', 'v$base'], dir),
      _out(['git', 'rev-parse', '--show-toplevel'], dir),
      _out(_gitCommonDir, dir),
      _out(_gitPrefix, dir),
    ]);
    final commit = (results[0] ?? '').isEmpty ? null : results[0];
    final changes = results[1]?.split('\n').where((l) => l.trim().isNotEmpty).toList();
    final dirty = changes?.any((l) => !l.startsWith('??')) ?? false;
    // 번호는 저장소와 그 안의 프로젝트마다 센다 — worktree끼리는 저장소가 같다.
    final numbersKey = _numbersKeyOf(dir, results[4], results[5]);
    final numbers = BetaNumbers.decode(_prefs?.getString(numbersKey));
    int? number;
    int numberOf(String series, int atLeast) {
      final chosen = _numberChoice;
      return number = chosen != null && chosen.series == series
          ? chosen.number
          : math.max(atLeast, nextBetaNumber(numbers[series], commit: commit, dirty: dirty));
    }

    final version =
        betaVersionFor(
          pubspecVersion,
          tagged: (results[2] ?? '').isNotEmpty,
          sha: commit,
          dirty: dirty,
          numberOf: numberOf,
        ) ??
        (useFallbackVersion ? fallbackBetaVersion(sha: commit, dirty: dirty, numberOf: numberOf) : null);
    if (version == null) return null;
    final last = version.series == null ? null : numbers[version.series!];
    final since = last?.commit == null || commit == null
        ? null
        : last!.commit == commit
        ? 0
        : int.tryParse(await _out(['git', 'rev-list', '--count', '${last.commit}..HEAD'], dir) ?? '');
    final pristine = commit != null && changes != null && changes.isEmpty;

    var display = p.macosAppName;
    if (display == null) {
      final identity = File('$dir/lib/app_identity.dart');
      if (identity.existsSync()) display = parseIdentityDisplayName(identity.readAsStringSync());
    }
    display ??= p.windowsBinaryName ?? p.name;

    String? identity, iss, iscc;
    if (hostIsMac && _desktopFor(p)) {
      final out = await _out(['security', 'find-identity', '-v', '-p', 'codesigning'], dir);
      identity = out == null ? null : parseDeveloperIdIdentity(out);
    }
    if (hostIsWindows && _desktopFor(p)) {
      final root = results[3];
      for (final d in [dir, ?root]) {
        final f = File('$d/installer/windows/app.iss');
        if (f.existsSync()) {
          iss = f.path;
          break;
        }
      }
      if (iss != null) iscc = runner.locate('iscc');
    }
    var debugSigned = false;
    if (p.hasAndroid) {
      for (final name in ['build.gradle.kts', 'build.gradle']) {
        final f = File('$dir/android/app/$name');
        if (f.existsSync()) {
          debugSigned = parseAndroidDebugSigned(f.readAsStringSync());
          break;
        }
      }
    }
    return BetaFacts(
      version: version,
      displayName: display,
      signIdentity: identity,
      innoScript: iss,
      iscc: iscc,
      androidDebugSigned: debugSigned,
      commit: commit,
      dirty: dirty,
      pristine: pristine,
      number: number,
      last: last,
      commitsSinceLast: since,
      numbersKey: numbersKey,
      builds: pristine ? await readBetaBuilds(dir, commit: commit) : const [],
    );
  }

  /// 사실을 새로 읽고(버전·변경 여부가 지금 것이게) 계획을 차례로 실행한다.
  Future<void> start() async {
    if (running || (isBusyElsewhere?.call() ?? false) || project == null) return;
    running = true;
    final folder = project!.path;
    _clearResult();
    notifyListeners();
    await refresh();
    final p = plan;
    if (p == null || !p.runnable) {
      running = false;
      notifyListeners();
      return;
    }
    statuses = List.filled(p.steps.length, StepStatus.pending);
    notifyListeners();
    try {
      await _prepare(p);
    } on FileSystemException {
      failure = BetaFailure.other;
      running = false;
      notifyListeners();
      return;
    }
    await _run(p, folder, from: 0, made: facts);
  }

  /// 이미 만든 설치 파일에 공증만 한다. 빌드·서명·묶기는 다시 하지 않는다.
  Future<void> notarizeOnly() async {
    final p = _made;
    if (!canNotarizeOnly || (isBusyElsewhere?.call() ?? false) || p == null || project == null) return;
    running = true;
    failure = null;
    hint = null;
    missingCommand = null;
    final from = p.notarizeIndex!;
    statuses = [for (var i = 0; i < p.steps.length; i++) i < from ? StepStatus.done : StepStatus.pending];
    notifyListeners();
    await _run(p, project!.path, from: from);
  }

  Future<void> _run(BetaPlan p, String folder, {required int from, BetaFacts? made}) async {
    _made = p;
    final result = await _session.run(
      p.steps,
      [for (var i = from; i < p.steps.length; i++) i],
      onStatus: (i, s) {
        // 도는 중에 프로젝트가 바뀌었으면 단계 목록이 비어 있다.
        if (i < statuses.length) statuses[i] = s;
        notifyListeners();
      },
    );
    if (made != null) await _rememberBuild(p, made, folder);
    final failed = result.failedIndex;
    if (failed != null) {
      final r = result.failedResult!;
      final step = p.steps[failed];
      if (r.exitCode == 127) missingCommand = step.args.first;
      failure = step.kind == BetaStepKind.notarize || step.kind == BetaStepKind.staple
          ? BetaFailure.notary
          : BetaFailure.other;
      hint = explainFailure(r.combined);
    } else if (result.ok) {
      try {
        // APK는 빌드 폴더에 고정된 이름으로 생긴다 — 베타 버전을 붙인 이름으로 `build/beta/`에 복사한다.
        final from = p.copyFrom;
        if (from != null) await File(from).copy(p.output!);
        output = p.output;
      } on FileSystemException {
        failure = BetaFailure.other;
      }
      notarized = failure == null && p.notarizeIndex != null;
    }
    // 공증 앞까지 끝났으면 설치 파일은 이미 있다 — 공증이 실패하거나 멈춰도 버리지 않는다.
    final packaged = p.notarizeIndex;
    if (!result.ok && packaged != null && (from == packaged || _doneUpTo(packaged))) output = p.output;
    if (made != null && output != null) await _rememberNumber(made);
    running = false;
    notifyListeners();
    final file = output?.split(RegExp(r'[\\/]')).last;
    // 명령은 다 됐는데 파일을 옮기지 못한 것도 실패다.
    onRunEnded?.call(
      result.ok && failure != null
          ? RunEnd(ok: false, what: p.output?.split(RegExp(r'[\\/]')).last ?? '', folder: folder)
          : RunEnd.of(result, p.steps, folder: folder, done: file),
    );
    // 다음 베타의 번호와 다시 쓸 수 있는 빌드가 달라졌다.
    if (made != null && output != null) await refresh();
  }

  /// 빌드까지 됐으면 무엇으로 만들었는지 적어 둔다. 내용이 바뀔 수 있는 값 파일을 쓰는 빌드는 적지 않는다.
  Future<void> _rememberBuild(BetaPlan p, BetaFacts f, String folder) async {
    final artifact = p.artifact, commit = f.commit;
    if (artifact == null || commit == null || !f.pristine) return;
    if (p.buildArgs.any((a) => a.startsWith('--dart-define-from-file'))) return;
    StepStatus? of(BetaStepKind kind) {
      final i = p.steps.indexWhere((s) => s.kind == kind);
      return i < 0 || i >= statuses.length ? null : statuses[i];
    }

    if (!p.reused && of(BetaStepKind.build) != StepStatus.done) return;
    // 빌드하는 동안 파일을 고쳤거나 커밋했으면 이 커밋의 빌드라고 할 수 없다.
    final now = await Future.wait([
      _out(['git', 'rev-parse', '--short', 'HEAD'], folder),
      _out(['git', 'status', '--porcelain'], folder),
    ]);
    if (now[0] != commit || now[1] != '') return;
    final signing = of(BetaStepKind.sign);
    final before = f.builds.any((b) => b.artifact == artifact && b.signed);
    await writeBetaBuild(
      folder,
      commit: commit,
      args: p.buildArgs,
      artifact: artifact,
      signed: p.reused && before || signing != null && signing != StepStatus.pending,
    );
  }

  /// 파일이 나왔으면 그 번호를 쓴 것이다.
  Future<void> _rememberNumber(BetaFacts f) async {
    final series = f.version.series, number = f.number, key = f.numbersKey, prefs = _prefs;
    _numberChoice = null;
    if (f.commit case final commit? when key != null && prefs != null) {
      final made = BuildRecord(
        commit: commit,
        dirty: f.dirty,
        label: f.version.full.split('+').first,
        at: DateTime.now(),
      );
      await prefs.setString(key.replaceFirst(_numbersKey, _lastBetaKey), made.encode());
    }
    if (series == null || number == null || key == null || prefs == null) return;
    final mark = BetaMark(number: number, commit: f.commit, dirty: f.dirty);
    await prefs.setString(key, BetaNumbers.decode(prefs.getString(key)).record(series, mark).encode());
  }

  bool _doneUpTo(int index) =>
      statuses.length >= index && statuses.take(index).every((s) => s == StepStatus.done);

  /// 결과 폴더를 만들고, macOS면 DMG에 담을 폴더를 비운 뒤 `/Applications` 바로가기를 넣는다.
  Future<void> _prepare(BetaPlan p) async {
    final out = p.output;
    if (out != null) {
      await File(out).parent.create(recursive: true);
      final old = File(out);
      if (await old.exists()) await old.delete();
    }
    final stage = p.stageDir;
    if (stage != null) {
      final d = Directory(stage);
      if (await d.exists()) await d.delete(recursive: true);
      await d.create(recursive: true);
      await Link('$stage/Applications').create('/Applications');
    }
  }

  void cancel() => _session.cancel();

  @override
  void dispose() {
    _disposed = true;
    _pubspecWatch?.cancel();
    _pubspecSettle?.cancel();
    super.dispose();
  }
}
