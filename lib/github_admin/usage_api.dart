// `gh api` 호출과 응답 해석 (docs/GITHUB_USAGE.md §4). 인증은 gh 만 쓴다. 지우는 호출은 [UsageApi.delete], 설정 변경은 [UsageApi.setArchived]·[UsageApi.makePublic] 뿐이다.
//
// Windows 는 명령이 cmd 를 거치므로 인자에 `&`·`|` 를 넣지 않는다: 쿼리는 `-f 이름=값`, 걸러내기는 여기서 한다.

import 'dart:convert';

import '../core/command_runner.dart';
import 'cleanup_plan.dart' show CleanupKind;
import 'usage_models.dart';

class GhApiException implements Exception {
  const GhApiException(this.message, {this.rateLimited = false});

  final String message;

  /// 호출 한도에 걸렸다 — 남은 조회를 멈춰야 한다.
  final bool rateLimited;

  @override
  String toString() => message;
}

class UsageApi {
  const UsageApi(this.runner);

  final CommandRunner runner;

  static final _connectionError = RegExp(r'error connecting to|wsarecv|wsasend|connection (reset|aborted|refused)|TLS handshake|i/o timeout|unexpected EOF', caseSensitive: false);

  static final _repoName = RegExp(r'^[\w.-]+/[\w.-]+$');

  static GhApiException _error(String text) => GhApiException(
    text.split('\n').first,
    rateLimited: text.toLowerCase().contains('rate limit') || text.contains('HTTP 429'),
  );

  Future<dynamic> _get(String path, {Map<String, String> query = const {}, bool paginate = false}) async {
    final args = [
      'gh', 'api', '--method', 'GET',
      if (paginate) ...['--paginate', '--slurp'],
      for (final e in query.entries) ...['-f', '${e.key}=${e.value}'],
      path,
    ];
    var r = await runner.run(args, quiet: true);
    // 연결이 끊긴 것은 읽기라서 다시 불러도 안전하다 (GitHub 가 거절한 응답은 다시 부르지 않는다).
    for (var retry = 0; retry < 2 && !r.ok && _connectionError.hasMatch(r.stderr); retry++) {
      r = await runner.run(args, quiet: true);
    }
    if (!r.ok) {
      final text = r.stderr.trim().isNotEmpty ? r.stderr.trim() : r.stdout.trim();
      throw _error(text);
    }
    try {
      return jsonDecode(r.stdout);
    } on FormatException {
      throw GhApiException('unexpected response: $path');
    }
  }

  /// `--slurp` 결과(페이지의 배열)에서 항목을 모은다. [key]가 있으면 페이지 객체의 그 배열이다.
  Iterable<Map<String, dynamic>> _items(dynamic pages, [String? key]) sync* {
    for (final page in pages as List<dynamic>) {
      final list = key == null ? page : (page as Map<String, dynamic>)[key];
      yield* (list as List<dynamic>).cast<Map<String, dynamic>>();
    }
  }

  /// 내가 소유한 저장소.
  Future<List<RepoInfo>> repos() async {
    final pages = await _get('user/repos', query: {'affiliation': 'owner', 'per_page': '100'}, paginate: true);
    return [for (final m in _items(pages)) RepoInfo.fromJson(m)];
  }

  /// 저장소 하나의 정보.
  Future<RepoInfo> repo(String fullName) async => RepoInfo.fromJson(await _get('repos/$fullName') as Map<String, dynamic>);

  Future<int> artifactBytes(String repo) async {
    final pages = await _get('repos/$repo/actions/artifacts', query: {'per_page': '100'}, paginate: true);
    var sum = 0;
    for (final a in _items(pages, 'artifacts')) {
      if (a['expired'] != true) sum += a['size_in_bytes'] as int? ?? 0;
    }
    return sum;
  }

  Future<int> assetBytes(String repo) async {
    final pages = await _get('repos/$repo/releases', query: {'per_page': '100'}, paginate: true);
    var sum = 0;
    for (final release in _items(pages)) {
      for (final a in (release['assets'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>()) {
        sum += a['size'] as int? ?? 0;
      }
    }
    return sum;
  }

  Future<int> cacheBytes(String repo) async {
    final m = await _get('repos/$repo/actions/cache/usage') as Map<String, dynamic>;
    return m['active_caches_size_in_bytes'] as int? ?? 0;
  }

  Future<List<Map<String, dynamic>>> artifacts(String repo) async {
    final pages = await _get('repos/$repo/actions/artifacts', query: {'per_page': '100'}, paginate: true);
    return _items(pages, 'artifacts').toList();
  }

  Future<List<Map<String, dynamic>>> releases(String repo) async {
    final pages = await _get('repos/$repo/releases', query: {'per_page': '100'}, paginate: true);
    return _items(pages).toList();
  }

  /// 끝나지 않은 워크플로 run.
  Future<Set<int>> activeRunIds(String repo) async {
    final ids = <int>{};
    for (final status in const ['queued', 'in_progress', 'waiting', 'pending', 'requested']) {
      final pages = await _get('repos/$repo/actions/runs', query: {'status': status, 'per_page': '100'}, paginate: true);
      ids.addAll(_items(pages, 'workflow_runs').map((r) => r['id'] as int));
    }
    return ids;
  }

  /// GitHub 가 "Latest"로 표시하는 릴리스. 없으면 null.
  Future<int?> latestReleaseId(String repo) async {
    try {
      final m = await _get('repos/$repo/releases/latest') as Map<String, dynamic>;
      return m['id'] as int;
    } on GhApiException catch (e) {
      if (e.message.contains('HTTP 404')) return null;
      rethrow;
    }
  }

  /// artifact 또는 릴리스 asset 하나를 지운다. 이미 없으면 false. 명령 로그에 남고, 실패해도 다시 부르지 않는다.
  Future<bool> delete(CleanupKind kind, String repo, int id) async {
    if (!_repoName.hasMatch(repo)) throw GhApiException('invalid repository name: $repo');
    final path = switch (kind) {
      CleanupKind.artifacts => 'repos/$repo/actions/artifacts/$id',
      CleanupKind.assets => 'repos/$repo/releases/assets/$id',
    };
    final r = await runner.run(['gh', 'api', '--method', 'DELETE', path]);
    if (r.ok) return true;
    final text = r.stderr.trim().isNotEmpty ? r.stderr.trim() : r.stdout.trim();
    if (text.contains('HTTP 404')) return false;
    throw _error(text);
  }

  Future<void> setArchived(String repo, bool archived) => _patch(repo, 'archived=$archived');

  /// 비공개 → 공개. 반대 방향은 만들지 않는다.
  Future<void> makePublic(String repo) => _patch(repo, 'private=false');

  Future<void> _patch(String repo, String field) async {
    if (!_repoName.hasMatch(repo)) throw GhApiException('invalid repository name: $repo');
    final r = await runner.run(['gh', 'api', '--method', 'PATCH', 'repos/$repo', '-F', field]);
    if (!r.ok) throw _error(r.stderr.trim().isNotEmpty ? r.stderr.trim() : r.stdout.trim());
  }

  /// 호출 한도가 풀리는 시각. 못 읽으면 null (이 조회는 한도를 쓰지 않는다).
  Future<DateTime?> rateLimitReset() async {
    try {
      final m = await _get('rate_limit') as Map<String, dynamic>;
      final reset = ((m['resources'] as Map<String, dynamic>)['core'] as Map<String, dynamic>)['reset'] as int;
      return DateTime.fromMillisecondsSinceEpoch(reset * 1000);
    } on Object {
      return null;
    }
  }
}
