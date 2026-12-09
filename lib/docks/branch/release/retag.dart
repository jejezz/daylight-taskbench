/// 게시된 적 없는 릴리스를 같은 버전으로 다시 릴리스하기 — 초안을 지우고 태그를 현재 커밋으로 옮긴다.
///
/// 규약(tagging.md): 이미 푸시한 태그는 옮기거나 지우지 않는다. 예외는 릴리스가 한 번도 게시되지
/// 않은 경우(GitHub 릴리스가 없거나 초안)다. 게시된 릴리스는 이 파일의 어떤 경로로도 건드리지 않는다.
library;

import 'package:daylight_taskbench/core/command_runner.dart';

import '../git/commands.dart';
import '../github/models.dart';
import '../repo/repo_controller.dart';

/// 다시 태그할 수 없는 이유.
enum RetagRefusal {
  /// GitHub 저장소가 아니거나 gh를 쓸 수 없어 게시 여부를 확인할 수 없다.
  noGithub,

  /// 이미 게시된 릴리스. 절대 옮기지 않는다.
  published,

  /// 릴리스 상태를 읽지 못했다(네트워크·인증). 확인할 수 없으면 막는다.
  unknownState,

  /// 태그가 로컬에도 원격에도 없다.
  tagMissing,

  /// 옮길 대상 커밋(원격 기본 브랜치 끝)을 찾지 못했다.
  targetMissing,

  /// 태그가 이미 대상 커밋에 있다.
  alreadyThere,
}

class RetagPlan {
  const RetagPlan({
    required this.tag,
    required this.remote,
    required this.targetRef,
    required this.fromCommit,
    required this.toCommit,
    required this.fromLabel,
    required this.toLabel,
    required this.message,
    required this.release,
    required this.localTag,
    required this.remoteTag,
  });

  final String tag;
  final String remote;

  /// 옮길 곳을 가리키는 이름 (`origin/main`).
  final String targetRef;
  final String fromCommit;
  final String toCommit;

  /// 확인 창에 보여 줄 `abc1234 제목`.
  final String fromLabel;
  final String toLabel;

  /// 새 주석 태그의 메시지 (`<표시 이름> <버전>`).
  final String message;

  /// 지울 초안. 릴리스가 없으면 null.
  final GitHubRelease? release;
  final bool localTag;
  final bool remoteTag;

  /// 지우고 다시 달고 푸시하는 명령. 순서가 중요하다 — 릴리스 → 원격 태그 → 로컬 태그 → 새 태그 → 푸시.
  List<List<String>> get commands => retagCommands(
        tag: tag,
        remote: remote,
        message: message,
        target: toCommit,
        deleteRelease: release != null,
        deleteRemoteTag: remoteTag,
        deleteLocalTag: localTag,
      );

  /// 초안이 있었다면 같은 제목·노트로 다시 만드는 명령 (노트는 stdin). 없으면 null.
  List<String>? get recreateDraft => release == null
      ? null
      : GhCommands.releaseCreate(tag, title: release!.name.isEmpty ? tag : release!.name, prerelease: release!.prerelease, draft: true);

  /// 확인 창에 보일 전체 명령 (다시 만들기 포함).
  List<List<String>> get previewCommands => [...commands, ?recreateDraft];
}

List<List<String>> retagCommands({
  required String tag,
  required String remote,
  required String message,
  required String target,
  bool deleteRelease = true,
  bool deleteRemoteTag = true,
  bool deleteLocalTag = true,
}) =>
    [
      if (deleteRelease) GhCommands.releaseDelete(tag),
      if (deleteRemoteTag) GitCommands.deleteRemoteTag(remote, tag),
      if (deleteLocalTag) GitCommands.deleteTag(tag),
      GitCommands.createTag(tag, message: message, target: target),
      GitCommands.pushTags(remote, [tag]),
    ];

/// 새 태그 메시지: 표시 이름 + 접두어 `v`를 뗀 버전 (릴리스 마법사·태그 탭과 같다).
String retagMessage(String displayName, String tag) => '$displayName ${tag.replaceFirst('v', '')}';

/// `gh release view`가 "릴리스 없음"으로 실패했는가 (다른 실패와 구별한다).
bool isReleaseNotFound(CommandResult r) => !r.ok && RegExp(r'release not found', caseSensitive: false).hasMatch(r.combined);

/// 다시 태그할 수 있는지 읽어서 계획을 만든다. 막히면 [RetagRefusal].
/// 원격을 fetch하고 릴리스 상태를 gh로 확인한다. 아무것도 바꾸지 않는다.
Future<({RetagPlan? plan, RetagRefusal? refusal})> planRetag(
  RepoController repo,
  String tag, {
  required String remote,
  required String displayName,
}) async {
  if (repo.githubRemote == null) return (plan: null, refusal: RetagRefusal.noGithub);
  final view = await repo.read(GhCommands.releaseView(tag));
  GitHubRelease? release;
  if (view.ok) {
    release = GitHubRelease.parse(view.stdout);
    if (release == null) return (plan: null, refusal: RetagRefusal.unknownState);
    if (!release.draft) return (plan: null, refusal: RetagRefusal.published);
  } else if (!isReleaseNotFound(view)) {
    return (plan: null, refusal: RetagRefusal.unknownState);
  }

  await repo.fetch(remote: remote);
  final branch = repo.defaultBranch ?? 'main';
  final targetRef = '$remote/$branch';
  final to = await repo.read(['git', 'rev-list', '-n', '1', targetRef]);
  if (!to.ok || to.stdout.trim().isEmpty) return (plan: null, refusal: RetagRefusal.targetMissing);

  // 원격 태그를 확인하고, 로컬에 없으면 받아 온다.
  await repo.loadRemoteTags();
  final remoteTag = repo.remoteTagNames?.contains(tag) ?? false;
  var localTag = repo.tags.any((t) => t.name == tag);
  final ref = 'refs/tags/$tag';
  if (!localTag && remoteTag) {
    await repo.read(['git', 'fetch', '-q', remote, '$ref:$ref']);
    localTag = (await repo.read(['git', 'rev-parse', '-q', '--verify', ref])).ok;
  }
  if (!localTag && !remoteTag) return (plan: null, refusal: RetagRefusal.tagMissing);
  final from = await repo.read(['git', 'rev-list', '-n', '1', ref]);
  final fromCommit = from.ok ? from.stdout.trim() : '';
  final toCommit = to.stdout.trim();
  if (fromCommit == toCommit) return (plan: null, refusal: RetagRefusal.alreadyThere);

  Future<String> label(String sha) async {
    if (sha.isEmpty) return '?';
    final r = await repo.read(['git', 'log', '-1', '--format=%h %s', sha]);
    return r.ok ? r.stdout.trim() : sha;
  }

  return (
    plan: RetagPlan(
      tag: tag,
      remote: remote,
      targetRef: targetRef,
      fromCommit: fromCommit,
      toCommit: toCommit,
      fromLabel: await label(fromCommit),
      toLabel: await label(toCommit),
      message: retagMessage(displayName, tag),
      release: release,
      localTag: localTag,
      remoteTag: remoteTag,
    ),
    refusal: null,
  );
}

/// 계획을 실행한다. 지우기·푸시는 되돌릴 수 없으므로 호출 전에 확인을 받아야 한다.
/// 초안이 있었으면 같은 제목·노트로 다시 만들어, 이어서 패키지를 올릴 수 있게 한다.
Future<CommandResult> performRetag(RepoController repo, RetagPlan plan) async {
  var r = await repo.executeAll(plan.commands);
  if (r.ok) {
    final recreate = plan.recreateDraft;
    if (recreate != null) r = await repo.execute(recreate, stdin: plan.release!.body);
  }
  await repo.loadRemoteTags();
  return r;
}
