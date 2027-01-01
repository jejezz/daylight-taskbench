// 고른 브랜치의 마지막 커밋으로 어디까지 했는가: 실행 확인 · 베타 · 릴리스 (docs/RELEASE_WIZARD.md §3).

import '../../../core/build_record.dart';
import '../../../docks/branch/git/tags.dart' show SemVer;
import '../../../docks/branch/repo/repo_controller.dart';
import '../../../docks/dock_module.dart' show MakeKind;

/// 기록 하나와, 그 뒤로 생긴 커밋 수.
class RecordAge {
  const RecordAge(this.record, this.behind);

  final BuildRecord record;

  /// 0이면 바로 이 커밋이다. 이 브랜치에 없는 커밋이면 null.
  final int? behind;

  /// 이 커밋 그대로 했다.
  bool get done => behind == 0 && !record.dirty;
}

class MakeHistory {
  const MakeHistory({this.tried, this.beta, this.releasedIn, this.lastTag, this.sinceTag = 0});

  final RecordAge? tried;
  final RecordAge? beta;

  /// 이 커밋이 들어 있는 첫 버전 태그.
  final String? releasedIn;

  /// 이 커밋 앞의 마지막 태그와 그 뒤의 커밋 수.
  final String? lastTag;
  final int sinceTag;

  /// 다음에 할 만한 일. 이미 릴리스한 커밋이면 null.
  /// [changed]면 아직 커밋하지 않은 것이 있어 기록과 상관없이 실행부터다.
  MakeKind? next({required bool canRun, required bool canBeta, required bool changed}) {
    if (canRun && changed) return MakeKind.local;
    if (releasedIn != null) return null;
    if (canRun && !(tried?.done ?? false)) return MakeKind.local;
    if (canBeta && !(beta?.done ?? false)) return MakeKind.beta;
    return MakeKind.release;
  }

  static Future<MakeHistory> load(RepoController repo, String ref, {BuildRecord? tried, BuildRecord? beta}) async {
    Future<int> count(String since) async =>
        int.tryParse((await repo.read(['git', 'rev-list', '--count', '$since..$ref'])).stdout.trim()) ?? 0;
    Future<RecordAge?> age(BuildRecord? r) async {
      if (r == null) return null;
      final inside = await repo.read(['git', 'merge-base', '--is-ancestor', r.commit, ref]);
      return RecordAge(r, inside.ok ? await count(r.commit) : null);
    }

    Future<String?> released() async {
      final r = await repo.read([
        'git', 'for-each-ref', 'refs/tags', '--contains', ref, '--sort=version:refname', '--format=%(refname:short)',
      ]);
      return r.ok ? r.stdout.split('\n').map((t) => t.trim()).where((t) => SemVer.tryParse(t) != null).firstOrNull : null;
    }

    Future<(String, int)?> last() async {
      final r = await repo.read(['git', 'describe', '--tags', '--abbrev=0', ref]);
      final tag = r.stdout.trim();
      return r.ok && tag.isNotEmpty ? (tag, await count(tag)) : null;
    }

    final (t, b, inTag, before) = await (age(tried), age(beta), released(), last()).wait;
    return MakeHistory(tried: t, beta: b, releasedIn: inTag, lastTag: before?.$1, sinceTag: before?.$2 ?? 0);
  }
}
