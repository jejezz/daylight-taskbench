// 일괄 정리: 지울 목록 만들기(순수 함수)와 실행 (docs/GITHUB_USAGE.md §5).
//
// 지우는 것은 artifact 와 릴리스 asset 둘뿐이다 — 릴리스·태그·노트·저장소를 지우는 호출은 여기에도 API 에도 없다.

import 'usage_api.dart';
import 'usage_models.dart';

enum CleanupKind { artifacts, assets }

class CleanupItem {
  const CleanupItem({
    required this.kind,
    required this.repo,
    required this.id,
    required this.name,
    required this.group,
    required this.bytes,
    required this.billed,
  });

  final CleanupKind kind;

  /// `owner/name`.
  final String repo;
  final int id;
  final String name;

  /// artifact 는 만든 날짜, asset 은 릴리스 태그.
  final String group;
  final int bytes;

  /// 요금이 걸리는 것(비공개 저장소의 artifact).
  final bool billed;
}

class CleanupPlan {
  const CleanupPlan({
    required this.items,
    this.errors = const {},
    this.skippedRunning = 0,
    this.skippedArchived = const [],
    this.unarchive = const {},
  });

  /// 지우려면 archive 를 해제했다가 다시 해야 하는 저장소 (사용자가 동의한 경우만).
  final Set<String> unarchive;

  final List<CleanupItem> items;

  /// 목록을 만들지 못한 저장소와 이유 — 그 저장소는 아무것도 지우지 않는다.
  final Map<String, String> errors;

  /// 실행 중인 워크플로 run 의 것이라 뺀 artifact 수.
  final int skippedRunning;

  /// 읽기 전용이라 asset 을 지울 수 없어 뺀 저장소.
  final List<String> skippedArchived;
}

/// 만료되지 않았고, 실행 중인 run 의 것이 아닌 artifact. [olderThanDays]가 있으면 그보다 오래된 것만.
({List<CleanupItem> items, int skippedRunning}) planArtifacts(
  RepoInfo repo,
  Iterable<Map<String, dynamic>> artifacts,
  Set<int> activeRuns, {
  int? olderThanDays,
  required DateTime now,
}) {
  final items = <CleanupItem>[];
  var skipped = 0;
  for (final a in artifacts) {
    if (a['expired'] == true) continue;
    final created = DateTime.tryParse(a['created_at'] as String? ?? '');
    if (olderThanDays != null && (created == null || now.difference(created).inDays < olderThanDays)) continue;
    final run = (a['workflow_run'] as Map<String, dynamic>?)?['id'] as int?;
    if (run != null && activeRuns.contains(run)) {
      skipped++;
      continue;
    }
    items.add(CleanupItem(
      kind: CleanupKind.artifacts,
      repo: repo.fullName,
      id: a['id'] as int,
      name: a['name'] as String? ?? '',
      group: created == null ? '' : _date(created),
      bytes: a['size_in_bytes'] as int? ?? 0,
      billed: repo.isPrivate,
    ));
  }
  return (items: items, skippedRunning: skipped);
}

/// 최신 [keep]개 릴리스와 Latest([latestId])를 뺀 릴리스의 asset. 초안은 세지도 지우지도 않는다.
List<CleanupItem> planAssets(
  RepoInfo repo,
  Iterable<Map<String, dynamic>> releases,
  int? latestId, {
  required int keep,
}) {
  assert(keep >= 1);
  DateTime at(Map<String, dynamic> r) =>
      DateTime.tryParse(r['published_at'] as String? ?? r['created_at'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
  final published = [
    for (final r in releases)
      if (r['draft'] != true) r,
  ]..sort((a, b) => at(b).compareTo(at(a)));
  return [
    for (final r in published.skip(keep < 1 ? 1 : keep))
      if (r['id'] != latestId)
        for (final a in (r['assets'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>())
          CleanupItem(
            kind: CleanupKind.assets,
            repo: repo.fullName,
            id: a['id'] as int,
            name: a['name'] as String? ?? '',
            group: r['tag_name'] as String? ?? '',
            bytes: a['size'] as int? ?? 0,
            billed: false,
          ),
  ];
}

/// 목록을 만드는 중인 저장소. [index]는 0 부터, [found]는 지금까지 찾은 항목 수.
/// [checkingRuns]는 지울 artifact 가 있어 실행 중인 워크플로를 확인하는 중.
typedef PlanProgress = ({int index, int total, String repo, int found, bool checkingRuns});

/// 지금 상태를 다시 읽어 지울 목록을 확정한다.
Future<CleanupPlan> buildCleanupPlan(
  UsageApi api,
  List<RepoInfo> repos,
  CleanupKind kind, {
  int? olderThanDays,
  int keep = 3,
  bool allowUnarchive = false,
  DateTime? now,
  bool Function()? isCancelled,
  void Function(PlanProgress progress)? onProgress,
}) async {
  final items = <CleanupItem>[];
  final errors = <String, String>{};
  final archived = <String>[];
  final unarchive = <String>{};
  var skippedRunning = 0;
  for (final (index, repo) in repos.indexed) {
    if (isCancelled?.call() ?? false) break;
    void report({bool checkingRuns = false}) => onProgress?.call(
      (index: index, total: repos.length, repo: repo.fullName, found: items.length, checkingRuns: checkingRuns),
    );
    report();
    if (kind == CleanupKind.assets && repo.isArchived && !allowUnarchive) {
      archived.add(repo.fullName);
      continue;
    }
    try {
      // 지금도 archive 인지 다시 확인한다 — 그 사이에 해제한 저장소를 다시 archive 하지 않게.
      if (repo.isArchived && allowUnarchive && (await api.repo(repo.fullName)).isArchived) unarchive.add(repo.fullName);
      if (kind == CleanupKind.artifacts) {
        // artifact 를 먼저 읽고 run 을 나중에 읽는다 — 그 사이에 시작한 run 의 것이 섞이지 않는다.
        final artifacts = await api.artifacts(repo.fullName);
        final at = now ?? DateTime.now();
        var result = planArtifacts(repo, artifacts, const {}, olderThanDays: olderThanDays, now: at);
        // 지울 것이 없으면 run 을 묻지 않는다 — 상태마다 한 번씩이라 저장소당 5번이다.
        if (result.items.isNotEmpty) {
          report(checkingRuns: true);
          result = planArtifacts(repo, artifacts, await api.activeRunIds(repo.fullName), olderThanDays: olderThanDays, now: at);
        }
        items.addAll(result.items);
        skippedRunning += result.skippedRunning;
      } else {
        final releases = await api.releases(repo.fullName);
        items.addAll(planAssets(repo, releases, await api.latestReleaseId(repo.fullName), keep: keep));
      }
    } on Object catch (e) {
      errors[repo.fullName] = '$e';
    }
  }
  return CleanupPlan(
    items: items,
    errors: errors,
    skippedRunning: skippedRunning,
    skippedArchived: archived,
    unarchive: {for (final r in unarchive) if (items.any((i) => i.repo == r)) r},
  );
}

class CleanupResult {
  int deleted = 0;

  /// 지우려 할 때 이미 없던 것.
  int gone = 0;
  int deletedBytes = 0;
  final failed = <({CleanupItem item, String error})>[];

  /// 중단·호출 한도로 시도하지 않은 것.
  int remaining = 0;
  bool rateLimited = false;

  /// 해제한 뒤 다시 archive 하지 못한 저장소.
  final rearchiveFailed = <String>[];
}

/// [items]에 있는 것만 하나씩 지운다. GitHub 권장대로 변경 호출 사이에 [pause]를 둔다.
///
/// [unarchive]의 저장소는 해제 → 삭제 → 다시 archive 한다. 중단·실패해도 다시 archive 를 시도하며,
/// 도중에 앱이 꺼질 수 있어 해제하기 **전에** [onPending]으로 적어 둔다.
Future<CleanupResult> runCleanup(
  UsageApi api,
  List<CleanupItem> items, {
  Set<String> unarchive = const {},
  Future<void> Function(String repo, bool pending)? onPending,
  Duration pause = const Duration(seconds: 1),
  bool Function()? isCancelled,
  void Function(int done)? onProgress,
}) async {
  final result = CleanupResult();
  var done = 0;
  bool stopped() => result.rateLimited || (isCancelled?.call() ?? false);
  final byRepo = <String, List<CleanupItem>>{};
  for (final i in items) {
    (byRepo[i.repo] ??= []).add(i);
  }

  Future<void> deleteAll(List<CleanupItem> list) async {
    for (final item in list) {
      if (stopped()) {
        result.remaining++;
        continue;
      }
      if (done > 0) await Future<void>.delayed(pause);
      try {
        if (await api.delete(item.kind, item.repo, item.id)) {
          result.deleted++;
          result.deletedBytes += item.bytes;
        } else {
          result.gone++;
        }
      } on GhApiException catch (e) {
        result.failed.add((item: item, error: e.message));
        result.rateLimited = e.rateLimited;
      } on Object catch (e) {
        result.failed.add((item: item, error: '$e'));
      }
      onProgress?.call(++done);
    }
  }

  for (final MapEntry(key: repo, value: list) in byRepo.entries) {
    if (!unarchive.contains(repo) || stopped()) {
      await deleteAll(list);
      continue;
    }
    await onPending?.call(repo, true);
    try {
      await api.setArchived(repo, false);
      await deleteAll(list);
    } on Object catch (e) {
      result.failed.addAll([for (final item in list) (item: item, error: '$e')]);
    } finally {
      // 해제가 실패했어도 부른다 — 응답만 못 받았을 수 있고, 이미 archive 면 그대로다.
      try {
        await api.setArchived(repo, true);
        await onPending?.call(repo, false);
      } on Object {
        result.rearchiveFailed.add(repo);
      }
    }
  }
  return result;
}

String _date(DateTime t) {
  final l = t.toLocal();
  return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
}
