// 정식을 고른 브랜치가 기본 브랜치가 아닐 때 (docs/RELEASE_WIZARD.md "종류와 브랜치가 맞지 않을 때"):
// 아직 기본 브랜치에 없는 커밋 수와 남은 길(PR 만들기 · 병합 · 대신 베타)을 보인다.

import 'package:flutter/material.dart';

import '../../../core/ui/blocked_note.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../git/commands.dart';
import '../git/refs.dart';
import '../github/models.dart';
import '../release/release_flow.dart';
import 'repo_actions.dart';
import 'tabs/pr_tab.dart';

class ReleaseGap extends StatefulWidget {
  const ReleaseGap({super.key, required this.flow, required this.branch, this.onBeta});

  final ReleaseFlow flow;
  final Branch branch;

  /// 베타로 바꾼다. 베타를 만들 수 없는 프로젝트면 null.
  final VoidCallback? onBeta;

  @override
  State<ReleaseGap> createState() => _ReleaseGapState();
}

class _ReleaseGapState extends State<ReleaseGap> {
  bool _loading = true;
  WaitingBranch? _gap;
  PullRequest? _pr;
  int _generation = 0;

  /// 읽을 때 gh를 쓸 수 있었는가. 앱을 막 켰을 때는 gh 확인이 나중에 끝난다 — 그러면 열린 PR을 다시 찾는다.
  bool? _github;

  ReleaseFlow get flow => widget.flow;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ReleaseGap old) {
    super.didUpdateWidget(old);
    final a = old.branch, b = widget.branch;
    if (_github != flow.github || old.flow != widget.flow || a.name != b.name || a.subject != b.subject || a.lastCommit != b.lastCommit) _load();
  }

  Future<void> _load({bool fetch = false}) async {
    final gen = ++_generation;
    _github = flow.github;
    if (!_loading) setState(() => _loading = true);
    final repo = flow.repo;
    if (fetch) await repo.fetch();
    final gap = await flow.waitingOn(widget.branch.shortName, widget.branch.name);
    PullRequest? pr;
    if (gap?.prNumber case final number?) {
      final r = await repo.read(GhCommands.prView('$number', PullRequest.jsonFields));
      if (r.ok) pr = PullRequest.parse(r.stdout);
    }
    if (!mounted || gen != _generation) return;
    setState(() {
      _gap = gap;
      _pr = pr;
      _loading = false;
    });
  }

  void _reload() {
    if (mounted) _load(fetch: true);
  }

  Future<void> _createPr(WaitingBranch gap) async {
    final commits = await loadPrCommits(flow.repo, gap.ref, flow.defaultBranch, flow.remote);
    if (!mounted) return;
    await showCreatePrSheetWith(context, flow.repo, head: gap.name, commits: commits, onCreated: _reload);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    final gap = _gap, pr = _pr, base = flow.defaultBranch, branch = widget.branch;
    if (_loading && gap == null) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (gap == null) return Text(l10n.makeReleaseGapNone(branch.shortName, base), style: small);
    final busy = flow.repo.busy || _loading;
    final canPush = branch.current && flow.repo.status.hasUpstream;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockedNote(
          l10n.makeReleaseGap(gap.name, gap.count, base),
          actions: [
            if (flow.github && gap.prNumber == null)
              BlockedAction(l10n.makeReleaseGapPr(gap.name, base), busy ? null : () => _createPr(gap)),
            if (widget.onBeta != null) BlockedAction(l10n.makeReleaseAsBeta, widget.onBeta),
            BlockedAction(l10n.bdEnvRecheck, busy ? null : _reload),
          ],
        ),
        if (!flow.github) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.makeReleaseGapNoGh(base), style: small),
        ],
        if (gap.prNumber != null && branch.ahead > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          BlockedNote(
            l10n.makeReleaseUnpushed(branch.ahead),
            actions: [
              if (canPush)
                BlockedAction(
                  l10n.bdHeaderPush,
                  busy
                      ? null
                      : () async {
                          await RepoActions.push(context, flow.repo);
                          _reload();
                        },
                ),
            ],
          ),
        ],
        if (pr != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.makeReleaseGapMerge, style: small),
          const SizedBox(height: AppSpacing.xs),
          // staging처럼 계속 쓰는 브랜치가 많다 — 지우기는 직접 고를 때만.
          PrCard(key: ValueKey(pr.number), pr: pr, repo: flow.repo, deleteBranch: false, onChanged: _reload),
        ],
      ],
    );
  }
}
