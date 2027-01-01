// 커밋별 기록 (docs/RELEASE_WIZARD.md §3, 4단계): 무엇을 실행했는지, 얼마나 지났는지, 다음에 무엇을 할지.

import 'dart:io';

import 'package:daylight_taskbench/core/build_record.dart';
import 'package:daylight_taskbench/core/run_session.dart';
import 'package:daylight_taskbench/docks/dock_module.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/ui/shell/make/make_history.dart';
import 'package:daylight_taskbench/ui/shell/make/make_records.dart';
import 'package:daylight_taskbench/workspace/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'os_screen.dart';
import 'test_support.dart';

class _Dock extends DockModule {
  _Dock(this.folder);
  String folder;
  LocalRun? run;

  void set(LocalRun? value) {
    run = value;
    notifyListeners();
  }

  @override
  String get id => 'a';
  @override
  IconData get icon => Icons.science_outlined;
  @override
  String title(AppLocalizations l10n) => id;
  @override
  Widget summary(BuildContext context, Workspace w) => const SizedBox.shrink();
  @override
  Widget body(BuildContext context, Workspace w) => const SizedBox.shrink();
  @override
  LocalRun? localRun(Workspace w) => run;
  @override
  String? projectPath(Workspace w) => folder;
}

void main() {
  late Directory dir;
  late Workspace ws;
  late _Dock dock;
  late MakeRecords records;

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 250));
  Future<String> head() async => (await ws.repo!.read(['git', 'rev-parse', 'HEAD'])).stdout.trim();
  Future<void> commit(String text) async {
    File('${dir.path}/a.txt').writeAsStringSync(text);
    await git(dir.path, ['commit', '-qam', 'fix: $text']);
    await ws.repo!.refresh();
  }

  LocalRun run({bool builds = true, bool launches = true}) =>
      LocalRun(folder: dir.path, target: 'Mac', builds: builds, launches: launches);

  /// 시작했다가 끝낸다. [ok]가 null이면 사용자가 멈춘 것.
  Future<void> play(LocalRun r, {bool? ok = true}) async {
    dock.set(r);
    await wait();
    dock.set(null);
    if (ok != null) records.ended('a', RunEnd(ok: ok, what: 'x', run: r));
    await wait();
  }

  setUp(() async {
    dir = await makeRepo('records');
    ws = await makeWorkspace();
    await ws.open(dir.path);
    dock = _Dock(dir.path);
    records = MakeRecords(ws, [dock]);
  });

  tearDown(() async {
    records.dispose();
    ws.dispose();
    await wait();
    deleteTemp(dir);
  });

  test('실행만으로는 적지 않고, 확인하면 시작할 때의 커밋으로 적는다', () async {
    final first = await head();
    await play(run());
    expect(records.tried(dock), isNull);
    await commit('b'); // 확인하기 전에 새로 커밋했다
    await records.confirm();
    expect(records.tried(dock)!.commit, first);
    expect(records.tried(dock)!.dirty, isFalse);
    expect(records.pending, isNull);
  });

  test('실패한 실행과 앱을 띄우지 않는 일은 확인할 것이 없고, 멈춘 실행은 확인할 수 있다', () async {
    await play(run(), ok: false);
    expect(records.pending, isNull);
    await play(run(launches: false));
    expect(records.pending, isNull);
    await play(run(), ok: null);
    expect(records.pendingFor(dock), isNotNull);
    dock.folder = '${dir.path}/other'; // 다른 프로젝트로 바꿨다
    expect(records.pendingFor(dock), isNull);
  });

  test('실행만 하면 전에 빌드한 커밋으로 적고, 끝까지 빌드한 것이 없으면 묻지 않는다', () async {
    await play(run(builds: false));
    expect(records.pending, isNull);
    await play(run(launches: false), ok: null); // 빌드하다 멈췄다
    await play(run(builds: false));
    expect(records.pending, isNull);

    final built = await head();
    await play(run(launches: false));
    await commit('b');
    await play(run(builds: false));
    expect(records.pending!.record.commit, built);
  });

  test('커밋하지 않은 변경을 담아 실행한 것은 그 커밋을 확인한 것이 아니다', () async {
    await play(run());
    await records.confirm();
    final clean = records.tried(dock)!;
    File('${dir.path}/a.txt').writeAsStringSync('changed');
    await play(run());
    expect(records.pending!.record.dirty, isTrue);
    await records.confirm();
    // 같은 커밋을 그대로 확인한 기록은 지키고
    expect(records.tried(dock)!.at, clean.at);
    await commit('changed');
    // 도는 동안 고친 것도 변경을 담은 것으로 본다.
    dock.set(run());
    await wait();
    File('${dir.path}/a.txt').writeAsStringSync('hot reload');
    await records.confirm();
    expect(records.tried(dock)!.dirty, isTrue);
  });

  test('worktree 끼리는 기록을 함께 쓴다', () {
    expect(MakeRecords.repoKey('/r/.git/worktrees/x'), '/r/.git');
    expect(MakeRecords.repoKey('/r/.git'), '/r/.git');
    expect(MakeRecords.repoKey(r'C:\r\.git\worktrees\x'), 'C:/r/.git');
    expect(BuildRecord.decode('{"commit":1}'), isNull);
  });

  test('기록과 커밋 사이의 거리, 태그', () async {
    final first = BuildRecord(commit: await head(), label: 'Mac', at: DateTime.now());
    await git(dir.path, ['tag', 'v1.0.0']);
    var h = await MakeHistory.load(ws.repo!, 'HEAD', tried: first);
    expect((h.tried!.done, h.beta, h.releasedIn), (true, null, 'v1.0.0'));
    await git(dir.path, ['branch', 'old']);
    await commit('b');
    await commit('c');
    h = await MakeHistory.load(ws.repo!, 'HEAD', tried: first);
    expect((h.tried!.done, h.tried!.behind, h.releasedIn, h.lastTag, h.sinceTag), (false, 2, null, 'v1.0.0', 2));
    final now = BuildRecord(commit: await head(), label: 'Mac', at: DateTime.now());
    h = await MakeHistory.load(ws.repo!, 'old', tried: now);
    expect(h.tried!.behind, isNull);
    // 그 커밋이 더 이상 없어도 (rebase 뒤 정리) 오류가 아니다.
    h = await MakeHistory.load(ws.repo!, 'HEAD', tried: BuildRecord(commit: 'f' * 40, label: '', at: DateTime.now()));
    expect(h.tried!.behind, isNull);
  });

  test('다음 할 일: 실행 → 베타 → 정식, 릴리스했으면 없다', () {
    RecordAge age({int? behind = 0, bool dirty = false}) =>
        RecordAge(BuildRecord(commit: 'a', label: '', at: DateTime(2027), dirty: dirty), behind);
    MakeKind? next(MakeHistory h, {bool canRun = true, bool canBeta = true, bool changed = false}) =>
        h.next(canRun: canRun, canBeta: canBeta, changed: changed);
    expect(next(const MakeHistory()), MakeKind.local);
    expect(next(MakeHistory(tried: age(behind: 1))), MakeKind.local);
    expect(next(MakeHistory(tried: age(dirty: true))), MakeKind.local);
    expect(next(MakeHistory(tried: age())), MakeKind.beta);
    expect(next(MakeHistory(tried: age()), canBeta: false), MakeKind.release);
    expect(next(MakeHistory(tried: age(), beta: age())), MakeKind.release);
    expect(next(const MakeHistory(releasedIn: 'v1')), isNull);
    expect(next(const MakeHistory(releasedIn: 'v1'), changed: true), MakeKind.local);
    expect(next(const MakeHistory(), canRun: false, canBeta: false), MakeKind.release);
  });
}
