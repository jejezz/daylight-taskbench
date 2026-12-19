// GitHub 관리: 응답 해석·과금 분류·조회 흐름·화면 (docs/GITHUB_USAGE.md §8). 네트워크 없이 가짜 gh 로.

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/github_admin/cleanup_plan.dart';
import 'package:daylight_taskbench/github_admin/ui/admin_screen.dart';
import 'package:daylight_taskbench/github_admin/ui/usage_line.dart';
import 'package:daylight_taskbench/github_admin/usage_api.dart';
import 'package:daylight_taskbench/github_admin/usage_models.dart';
import 'package:daylight_taskbench/github_admin/usage_store.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test_support.dart';

const _gb = 1024 * 1024 * 1024;

class _FakeGh extends CommandRunner {
  _FakeGh({this.failPath, this.failField, this.failText = 'gh: Not Found (HTTP 404)'}) : super(log: CommandLog(), path: '');

  /// 이 `-F` 값으로 바꾸는 호출은 실패한다.
  final String? failField;

  final String? failPath;
  final String failText;
  final calls = <List<String>>[];

  @override
  Future<CommandResult> run(
    List<String> args, {
    String? workingDirectory,
    Map<String, String> environment = const {},
    bool quiet = false,
    String? stdin,
    RunHandle? handle,
    RunHandle? cancel,
    bool keepStdinOpen = false,
    void Function(String chunk)? onOutput,
  }) async {
    calls.add(args);
    // PATCH 는 끝이 `-F 값`이라 경로가 뒤에서 세 번째다.
    final path = args.contains('PATCH') ? args[args.length - 3] : args.last;
    if (failField != null && args.last == failField) return CommandResult(1, '', failText);
    if (path == failPath) return CommandResult(1, '', failText);
    Object body = {};
    if (path == 'user/repos') {
      body = [
        [_repo('me/secret', private: true)],
        [_repo('me/open', private: false, archived: true)],
      ];
    } else if (path.endsWith('/actions/artifacts')) {
      body = [
        {
          'artifacts': [
            {'id': 7, 'name': 'build', 'size_in_bytes': _gb, 'expired': false},
            {'id': 8, 'name': 'old', 'size_in_bytes': 7 * _gb, 'expired': true},
          ],
        },
      ];
    } else if (path.endsWith('/releases')) {
      body = [
        [
          {
            'assets': [
              {'size': 2 * _gb},
              {'size': _gb},
            ],
          },
        ],
      ];
    } else if (path.endsWith('/cache/usage')) {
      body = {'active_caches_size_in_bytes': 12 * _gb};
    } else if (path == 'repos/me/secret') {
      body = _repo('me/secret', private: true, archived: true);
    } else if (path.endsWith('/actions/runs')) {
      body = [
        {'workflow_runs': <Object>[]},
      ];
    } else if (path == 'rate_limit') {
      body = {
        'resources': {
          'core': {'reset': 1800000000},
        },
      };
    }
    return CommandResult(0, jsonEncode(body), '');
  }

  static Map<String, Object> _repo(String name, {required bool private, bool archived = false}) =>
      {'full_name': name, 'private': private, 'archived': archived, 'html_url': 'https://github.com/$name', 'pushed_at': '2026-01-01T00:00:00Z'};
}

void main() {
  const ready = EnvironmentStatus(ghVersion: '2.90.0', ghLogins: {'github.com': 'me'}, checked: true);

  Future<void> pumpScreen(WidgetTester tester, UsageStore store, [EnvironmentStatus env = ready]) async {
    tester.view.physicalSize = const Size(960, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GithubAdminScreen(store: store, environment: () => env),
    ));
    await tester.pumpAndSettle();
  }

  test('과금 대상은 비공개 artifact 뿐이고, 만료된 artifact 는 빼며, 캐시는 10 GB까지만 무료 합계에 넣는다', () async {
    final gh = _FakeGh();
    final store = UsageStore(UsageApi(gh));
    await store.refresh();
    expect(store.rows.map((r) => r.repo.fullName), ['me/secret', 'me/open']);
    final secret = store.rows.first;
    expect(secret.billedBytes, _gb);
    expect(secret.freeBytes, 3 * _gb + includedCacheBytes);
    expect(secret.cacheOverIncluded, isTrue);
    expect(store.rows.last.billedBytes, 0);
    expect(store.billedBytes, _gb);
    expect(store.incomplete, 0);
    // 읽기만 한다. Windows 의 cmd 가 잘라 먹는 글자도 넣지 않는다.
    for (final args in gh.calls) {
      expect(args.sublist(0, 4), ['gh', 'api', '--method', 'GET']);
      expect(args.join(' '), isNot(anyOf(contains('&'), contains('|'))));
    }
  });

  RepoInfo info({bool private = true, bool archived = false}) =>
      RepoInfo(fullName: 'me/secret', isPrivate: private, isArchived: archived, url: '');

  test('artifact 계획: 만료·실행 중 run·기간 미만은 뺀다', () {
    final now = DateTime.utc(2026, 12, 31);
    Map<String, dynamic> a(int id, {String at = '2026-01-01T00:00:00Z', bool expired = false, int? run}) =>
        {'id': id, 'name': 'a$id', 'created_at': at, 'expired': expired, 'size_in_bytes': 1, 'workflow_run': {'id': run ?? 0}};
    final r = planArtifacts(info(), [a(1), a(2, expired: true), a(3, run: 9), a(4, at: '2026-12-30T00:00:00Z')], {9}, olderThanDays: 30, now: now);
    expect(r.items.map((i) => i.id), [1]);
    expect(r.items.single.billed, isTrue);
    expect(r.skippedRunning, 1);
    expect(planArtifacts(info(), [a(1), a(4, at: '2026-12-30T00:00:00Z')], {}, now: now).items, hasLength(2));
  });

  test('asset 계획: 최신 N개·Latest·초안은 남긴다', () {
    Map<String, dynamic> r(int id, int month, {bool draft = false}) => {
          'id': id,
          'tag_name': 'v$id',
          'draft': draft,
          'published_at': draft ? null : '2026-${month.toString().padLeft(2, '0')}-01T00:00:00Z',
          'created_at': '2026-12-01T00:00:00Z',
          'assets': [
            {'id': id * 10, 'name': 'f$id', 'size': 5},
          ],
        };
    final releases = [r(1, 1), r(2, 2), r(3, 3), r(4, 4), r(5, 5, draft: true)];
    expect(planAssets(info(), releases, null, keep: 2).map((i) => i.id), [20, 10]);
    expect(planAssets(info(), releases, 1, keep: 2).map((i) => i.id), [20]);
    expect(planAssets(info(), releases, null, keep: 4), isEmpty);
  });

  test('판단에 필요한 조회가 실패한 저장소는 아무것도 지우지 않고, archive 는 asset 에서 뺀다', () async {
    final api = UsageApi(_FakeGh(failPath: 'repos/me/secret/actions/runs'));
    final plan = await buildCleanupPlan(api, [info()], CleanupKind.artifacts);
    expect(plan.items, isEmpty);
    expect(plan.errors.keys, ['me/secret']);
    final assets = await buildCleanupPlan(api, [info(archived: true)], CleanupKind.assets);
    expect(assets.skippedArchived, ['me/secret']);
  });

  CleanupItem item(int id, [CleanupKind kind = CleanupKind.artifacts]) =>
      CleanupItem(kind: kind, repo: 'me/secret', id: id, name: 'f$id', group: '', bytes: 10, billed: true);

  test('삭제는 계획의 id 만, 두 종류의 경로로만 부른다', () async {
    final gh = _FakeGh(failPath: 'repos/me/secret/actions/artifacts/2');
    final r = await runCleanup(UsageApi(gh), [item(1), item(2), item(3, CleanupKind.assets)], pause: Duration.zero);
    expect(gh.calls.map((c) => c.join(' ')), [
      'gh api --method DELETE repos/me/secret/actions/artifacts/1',
      'gh api --method DELETE repos/me/secret/actions/artifacts/2',
      'gh api --method DELETE repos/me/secret/releases/assets/3',
    ]);
    expect(r.deleted, 2);
    expect(r.gone, 1); // 404
    expect(r.deletedBytes, 20);
  });

  test('호출 한도에 걸리거나 중단하면 남은 것은 부르지 않는다', () async {
    final gh = _FakeGh(failPath: 'repos/me/secret/actions/artifacts/1', failText: 'gh: API rate limit exceeded (HTTP 403)');
    final limited = await runCleanup(UsageApi(gh), [item(1), item(2)], pause: Duration.zero);
    expect(gh.calls, hasLength(1));
    expect(limited.remaining, 1);
    expect(limited.failed, hasLength(1));
    final stopped = await runCleanup(UsageApi(_FakeGh()), [item(1), item(2)], pause: Duration.zero, isCancelled: () => true);
    expect(stopped.remaining, 2);
  });

  testWidgets('고른 저장소의 정리는 목록을 확인해야 지운다', (tester) async {
    tester.view.physicalSize = const Size(960, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final gh = _FakeGh();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GithubAdminScreen(store: UsageStore(UsageApi(gh)), environment: () => ready, focusRepo: 'me/secret'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('1개 선택'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'artifact 정리'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('지울 목록 보기'));
    await tester.pumpAndSettle();
    bool deleted() => gh.calls.any((c) => c.contains('DELETE'));
    expect(find.text('삭제 1개 · 1.0 GB'), findsOneWidget);
    expect(deleted(), isFalse);
    await tester.tap(find.text('삭제 1개 · 1.0 GB'));
    await tester.pumpAndSettle();
    expect(deleted(), isTrue);
    expect(find.text('1개 삭제 · 1.0 GB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  CleanupItem asset(int id) => CleanupItem(kind: CleanupKind.assets, repo: 'me/secret', id: id, name: 'f$id', group: 'v1', bytes: 1, billed: false);

  test('archive 저장소는 동의해야 계획에 넣고, 해제 → 삭제 → 다시 archive 순서다', () async {
    final gh = _FakeGh();
    final api = UsageApi(gh);
    final plan = await buildCleanupPlan(api, [info(archived: true)], CleanupKind.assets, allowUnarchive: true, keep: 1);
    expect(plan.skippedArchived, isEmpty);
    gh.calls.clear();
    final pending = <(String, bool)>[];
    await runCleanup(api, [asset(1)], unarchive: {'me/secret'}, pause: Duration.zero, onPending: (r, p) async => pending.add((r, p)));
    expect(gh.calls.map((c) => c.skip(3).join(' ')), [
      'PATCH repos/me/secret -F archived=false',
      'DELETE repos/me/secret/releases/assets/1',
      'PATCH repos/me/secret -F archived=true',
    ]);
    expect(pending, [('me/secret', true), ('me/secret', false)]);
  });

  test('삭제가 실패해도 다시 archive 하고, 다시 archive 하지 못하면 적어 둔 것을 남긴다', () async {
    final failing = _FakeGh(failPath: 'repos/me/secret/releases/assets/1', failText: 'gh: boom (HTTP 500)');
    await runCleanup(UsageApi(failing), [asset(1)], unarchive: {'me/secret'}, pause: Duration.zero);
    expect(failing.calls.last.join(' '), endsWith('archived=true'));

    final stuck = _FakeGh(failField: 'archived=true');
    final pending = <(String, bool)>[];
    final r = await runCleanup(UsageApi(stuck), [asset(1)], unarchive: {'me/secret'}, pause: Duration.zero, onPending: (r, p) async => pending.add((r, p)));
    expect(r.rearchiveFailed, ['me/secret']);
    expect(pending, [('me/secret', true)]);
  });

  Future<void> pumpRepos(WidgetTester tester, UsageStore store) async {
    await pumpScreen(tester, store);
    await tester.tap(find.text('저장소').first);
    await tester.pumpAndSettle();
  }

  testWidgets('공개 전환은 저장소 이름을 정확히 입력해야 부른다', (tester) async {
    final gh = _FakeGh();
    await pumpRepos(tester, UsageStore(UsageApi(gh)));
    await tester.tap(find.widgetWithText(TextButton, '공개로 전환'));
    await tester.pumpAndSettle();
    bool patched() => gh.calls.any((c) => c.contains('PATCH'));
    final button = find.widgetWithText(FilledButton, '공개로 전환');
    await tester.enterText(find.byType(TextField).last, 'secre');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(patched(), isFalse);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(gh.calls.last.skip(3).join(' '), 'PATCH repos/me/secret -F private=false');
    expect(find.widgetWithText(TextButton, '공개로 전환'), findsNothing);
  });

  testWidgets('해제해 둔 채 남은 저장소는 다음에 열 때 다시 archive 할지 묻는다', (tester) async {
    SharedPreferences.setMockInitialValues({
      UsageStore.rearchiveKey: ['me/secret'],
    });
    final prefs = await SharedPreferences.getInstance();
    final gh = _FakeGh();
    final store = UsageStore(UsageApi(gh), prefs: prefs);
    await pumpScreen(tester, store);
    expect(find.text('그대로 두기'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, '다시 archive'));
    await tester.pumpAndSettle();
    expect(gh.calls.any((c) => c.join(' ').endsWith('repos/me/secret -F archived=true')), isTrue);
    expect(store.pendingRearchive, isEmpty);
  });

  test('목록을 만드는 동안 저장소를 알리고, 지울 것이 없으면 run 을 묻지 않는다', () async {
    final gh = _FakeGh();
    final seen = <PlanProgress>[];
    await buildCleanupPlan(UsageApi(gh), [info()], CleanupKind.artifacts, onProgress: seen.add);
    expect(seen.map((p) => (p.repo, p.index, p.total, p.checkingRuns)), [('me/secret', 0, 1, false), ('me/secret', 0, 1, true)]);
    gh.calls.clear();
    await buildCleanupPlan(UsageApi(gh), [info()], CleanupKind.artifacts, olderThanDays: 100000);
    expect(gh.calls.any((c) => c.join(' ').contains('actions/runs')), isFalse);
  });

  test('읽지 못한 값은 0 이 아니라 null 이다', () async {
    final store = UsageStore(UsageApi(_FakeGh(failPath: 'repos/me/secret/releases')));
    await store.refresh();
    final sizes = store.rows.first.sizes!;
    expect(sizes.assets, isNull);
    expect(sizes.artifacts, _gb);
    expect(sizes.error, contains('404'));
    expect(store.incomplete, 1);
  });

  test('연결이 끊기면 다시 부르고, GitHub 가 거절한 응답은 다시 부르지 않는다', () async {
    final dropped = _FakeGh(failPath: 'user/repos', failText: 'error connecting to api.github.com');
    await UsageStore(UsageApi(dropped)).refresh();
    expect(dropped.calls, hasLength(3));
    final refused = _FakeGh(failPath: 'user/repos');
    await UsageStore(UsageApi(refused)).refresh();
    expect(refused.calls, hasLength(1));
  });

  test('호출 한도에 걸리면 멈추고 풀리는 시각을 남긴다', () async {
    final store = UsageStore(UsageApi(_FakeGh(failPath: 'user/repos', failText: 'gh: API rate limit exceeded (HTTP 403)')));
    await store.refresh();
    expect(store.rateLimited, isTrue);
    expect(store.rateLimitReset, isNotNull);
    expect(store.listError, contains('rate limit'));
    expect(store.loading, isFalse);
  });

  test('크기는 1024 단위로 적는다', () {
    expect(formatBytes(0), '0 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(_gb), '1.0 GB');
    expect(formatBytes(1024 * 1024 - 1), '1.0 MB');
  });

  test('큰 출력의 한글이 조각 경계에서 깨지지 않는다', () async {
    final dir = await makeRepo('utf8');
    addTearDown(() => dir.delete(recursive: true));
    final text = '가나다라마바사 릴리스 노트\n' * 20000;
    File('${dir.path}/k.txt').writeAsBytesSync(utf8.encode(text));
    await git(dir.path, ['-c', 'core.autocrlf=false', 'add', 'k.txt']);
    final runner = CommandRunner(log: CommandLog(), path: Platform.environment['PATH'] ?? '');
    final r = await runner.run(['git', 'show', ':k.txt'], workingDirectory: dir.path, quiet: true);
    expect(r.ok, isTrue);
    expect(r.stdout, text);
  });

  testWidgets('960px 에서 넘치지 않고, 저장소와 과금 표시가 보이며, 걸러낼 수 있다', (tester) async {
    await pumpScreen(tester, UsageStore(UsageApi(_FakeGh())), ready);
    expect(tester.takeException(), isNull);
    expect(find.text('secret'), findsOneWidget);
    expect(find.text('open'), findsOneWidget);
    expect(find.text('● 1.0 GB'), findsOneWidget); // 비공개 artifact 에만
    await tester.tap(find.widgetWithText(FilterChip, '과금 대상만'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsNothing);
    expect(find.text('secret'), findsOneWidget);
  });

  testWidgets('원격 탭 한 줄은 그 저장소만 읽고, 관리는 그 저장소를 넘긴다 (380px)', (tester) async {
    tester.view.physicalSize = const Size(380, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final gh = _FakeGh();
    String? opened;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: GithubAdminScope(store: UsageStore(UsageApi(gh)), open: (r) => opened = r, child: const UsageLine(repo: 'me/secret')),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // artifact 1 + asset 3 + 캐시 12
    expect(find.text('저장 공간 16.0 GB · 과금 대상 1.0 GB'), findsOneWidget);
    expect(gh.calls.map((c) => c.last), everyElement(startsWith('repos/me/secret')));
    await tester.tap(find.text('관리'));
    expect(opened, 'me/secret');
  });

  testWidgets('저장소를 걸러서 열고, 걸러내기를 풀면 전체가 보인다', (tester) async {
    tester.view.physicalSize = const Size(960, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('ko'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GithubAdminScreen(store: UsageStore(UsageApi(_FakeGh())), environment: () => ready, focusRepo: 'me/secret'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('secret'), findsOneWidget);
    expect(find.text('open'), findsNothing);
    await tester.tap(find.byTooltip('전체 보기'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });

  testWidgets('로그인하지 않았으면 조회하지 않고 안내한다', (tester) async {
    final gh = _FakeGh();
    await pumpScreen(tester, UsageStore(UsageApi(gh)), const EnvironmentStatus(ghVersion: '2.90.0', checked: true));
    expect(find.text('GitHub에 로그인해야 합니다'), findsOneWidget);
    expect(gh.calls, isEmpty);
  });
}
