// GitHub 저장소 사용량의 값과 과금 분류 (docs/GITHUB_USAGE.md §2). 화면도 명령 실행도 없다.

/// 저장소당 요금 없이 쓰는 Actions 캐시.
const int includedCacheBytes = 10 * 1024 * 1024 * 1024;

class RepoInfo {
  const RepoInfo({
    required this.fullName,
    required this.isPrivate,
    required this.isArchived,
    required this.url,
    this.pushedAt,
  });

  factory RepoInfo.fromJson(Map<String, dynamic> m) => RepoInfo(
    fullName: m['full_name'] as String,
    isPrivate: m['private'] as bool? ?? false,
    isArchived: m['archived'] as bool? ?? false,
    url: m['html_url'] as String? ?? '',
    pushedAt: DateTime.tryParse(m['pushed_at'] as String? ?? ''),
  );

  /// `owner/name`.
  final String fullName;
  final bool isPrivate;
  final bool isArchived;
  final String url;
  final DateTime? pushedAt;

  String get name => fullName.substring(fullName.indexOf('/') + 1);

  RepoInfo copyWith({bool? isPrivate, bool? isArchived}) => RepoInfo(
    fullName: fullName,
    isPrivate: isPrivate ?? this.isPrivate,
    isArchived: isArchived ?? this.isArchived,
    url: url,
    pushedAt: pushedAt,
  );
}

/// 저장소 하나의 크기. 읽지 못한 값은 null 이다 (0 과 다르다).
class RepoSizes {
  const RepoSizes({this.artifacts, this.assets, this.cache, this.error});

  /// 만료되지 않은 artifact 합계.
  final int? artifacts;

  /// 릴리스 asset 합계 (초안 포함).
  final int? assets;

  /// Actions 캐시 합계.
  final int? cache;

  /// 일부라도 읽지 못했을 때의 첫 오류 문구.
  final String? error;

  bool get complete => artifacts != null && assets != null && cache != null;
}

class RepoUsage {
  const RepoUsage(this.repo, [this.sizes]);

  final RepoInfo repo;

  /// 아직 읽지 않았으면 null.
  final RepoSizes? sizes;

  /// 요금이 걸리는 양: 비공개 저장소의 artifact (§2.1).
  int get billedBytes => repo.isPrivate ? (sizes?.artifacts ?? 0) : 0;

  /// 요금이 걸리지 않는 양: 공개 저장소의 artifact, 릴리스 asset, 포함분 안의 캐시.
  int get freeBytes {
    final s = sizes;
    if (s == null) return 0;
    final cache = s.cache ?? 0;
    return (repo.isPrivate ? 0 : (s.artifacts ?? 0)) +
        (s.assets ?? 0) +
        (cache > includedCacheBytes ? includedCacheBytes : cache);
  }

  /// 캐시가 포함분을 넘었다 — 한도를 올려 둔 저장소라면 초과분이 과금된다.
  bool get cacheOverIncluded => (sizes?.cache ?? 0) > includedCacheBytes;
}

/// 1 KB = 1024 바이트 (GitHub 결제 기준과 같다).
String formatBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes / 1024;
  var i = 0;
  while (v >= 1023.95 && i < units.length - 1) {
    v /= 1024;
    i++;
  }
  return '${v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1)} ${units[i]}';
}
