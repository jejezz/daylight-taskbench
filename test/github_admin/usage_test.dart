// GitHub 관리: 응답 해석·과금 분류·조회 흐름·화면 (docs/GITHUB_USAGE.md §8). 네트워크 없이 가짜 gh 로.

import 'dart:convert';
import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/repo/environment.dart';
import 'package:daylight_taskbench/github_admin/ui/admin_screen.dart';
import 'package:daylight_taskbench/github_admin/ui/usage_line.dart';
import 'package:daylight_taskbench/github_admin/usage_api.dart';
import 'package:daylight_taskbench/github_admin/usage_models.dart';
import 'package:daylight_taskbench/github_admin/usage_store.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_support.dart';

const _gb = 1024 * 1024 * 1024;

class _FakeGh extends CommandRunner {
  _FakeGh({this.failPath, this.failText = 'gh: Not Found (HTTP 404)'}) : super(log: CommandLog(), path: '');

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
    final path = args.last;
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
            {'size_in_bytes': _gb, 'expired': false},
            {'size_in_bytes': 7 * _gb, 'expired': true},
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
      body = _repo('me/secret', private: true);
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

  Future<void> pumpScreen(WidgetTester tester, UsageStore store, EnvironmentStatus env) async {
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

  const ready = EnvironmentStatus(ghVersion: '2.90.0', ghLogins: {'github.com': 'me'}, checked: true);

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
