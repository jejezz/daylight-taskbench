// 정리 창: 옵션 → 지울 목록 확인 → 실행 → 결과 (docs/GITHUB_USAGE.md §5.1).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../cleanup_plan.dart';
import '../usage_models.dart';
import '../usage_store.dart';

Future<void> showCleanupDialog(
  BuildContext context, {
  required UsageStore store,
  required List<RepoInfo> repos,
  required CleanupKind kind,
  Duration pause = const Duration(seconds: 1),
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) => CleanupDialog(store: store, repos: repos, kind: kind, pause: pause),
);

enum _Phase { options, planning, review, running, done }

class CleanupDialog extends StatefulWidget {
  const CleanupDialog({super.key, required this.store, required this.repos, required this.kind, required this.pause});

  final UsageStore store;
  final List<RepoInfo> repos;
  final CleanupKind kind;
  final Duration pause;

  @override
  State<CleanupDialog> createState() => _CleanupDialogState();
}

class _CleanupDialogState extends State<CleanupDialog> {
  _Phase _phase = _Phase.options;
  bool _olderOnly = false;

  /// archive 된 저장소를 해제해서 정리하는 데 동의했는가. 기본은 아니오.
  bool _unarchive = false;
  final _days = TextEditingController(text: '30');
  int _keep = 3;
  CleanupPlan? _plan;

  /// 체크를 푼 항목.
  final _excluded = <CleanupItem>{};
  int _progress = 0;

  /// 목록을 만드는 중의 진행.
  PlanProgress? _planning;
  bool _stop = false;
  CleanupResult? _result;

  bool get _artifacts => widget.kind == CleanupKind.artifacts;

  List<CleanupItem> get _selected => [
    for (final i in _plan!.items)
      if (!_excluded.contains(i)) i,
  ];

  @override
  void dispose() {
    // 창이 닫히면 남은 삭제를 하지 않는다.
    _stop = true;
    _days.dispose();
    super.dispose();
  }

  Future<void> _makePlan() async {
    final days = _olderOnly ? int.tryParse(_days.text.trim()) : null;
    if (_olderOnly && (days == null || days < 1)) return;
    setState(() {
      _phase = _Phase.planning;
      _planning = null;
      _stop = false;
      _excluded.clear();
    });
    final plan = await buildCleanupPlan(widget.store.api, widget.repos, widget.kind,
        olderThanDays: days, keep: _keep, allowUnarchive: _unarchive,
        isCancelled: () => _stop,
        onProgress: (p) {
          if (mounted) setState(() => _planning = p);
        });
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _phase = _Phase.review;
    });
  }

  Future<void> _run() async {
    final items = _selected;
    setState(() {
      _phase = _Phase.running;
      _progress = 0;
      _stop = false;
    });
    final result = await runCleanup(widget.store.api, items,
        unarchive: _plan!.unarchive,
        onPending: widget.store.setPendingRearchive,
        pause: widget.pause,
        isCancelled: () => _stop, onProgress: (n) {
      if (mounted) setState(() => _progress = n);
    });
    // 바뀐 저장소만 다시 읽는다 (기다리지 않는다).
    for (final repo in {for (final i in items) i.repo}) {
      widget.store.loadRepo(repo, force: true);
    }
    if (!mounted) return;
    setState(() {
      _result = result;
      _phase = _Phase.done;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final close = TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonClose));
    final actions = switch (_phase) {
      _Phase.options => [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _makePlan, child: Text(l10n.ghAdminMakeList)),
      ],
      _Phase.planning => [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel))],
      _Phase.review => [
        TextButton(onPressed: () => setState(() => _phase = _Phase.options), child: Text(l10n.ghAdminBack)),
        // 기본 포커스는 취소 — Enter 로 지워지지 않는다.
        TextButton(autofocus: true, onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
          onPressed: _selected.isEmpty ? null : _run,
          child: Text(l10n.ghAdminDelete(_selected.length, formatBytes(_selected.fold(0, (a, i) => a + i.bytes)))),
        ),
      ],
      _Phase.running => [TextButton(onPressed: () => setState(() => _stop = true), child: Text(l10n.ghAdminStopDelete))],
      _Phase.done => [close],
    };
    return PopScope(
      // 지우는 동안에는 Esc 로 닫히지 않는다.
      canPop: _phase != _Phase.running,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        title: Text(_artifacts ? l10n.ghAdminCleanArtifacts : l10n.ghAdminCleanAssets),
        content: SizedBox(
          width: math.min(560.0, screen.width - 32),
          height: (screen.height - 200).clamp(200.0, 440.0),
          child: switch (_phase) {
            _Phase.options => _options(context),
            _Phase.planning => _planningView(context),
            _Phase.review => _review(context),
            _Phase.running => _running(context),
            _Phase.done => _done(context),
          },
        ),
        actions: actions,
      ),
    );
  }

  Widget _options(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.ghAdminRepoCount(widget.repos.length), style: theme.textTheme.titleSmall),
          Text(widget.repos.map((r) => r.fullName).join(', '), style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.lg),
          if (_artifacts) ...[
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                ChoiceChip(label: Text(l10n.ghAdminAllArtifacts), selected: !_olderOnly, onSelected: (_) => setState(() => _olderOnly = false)),
                ChoiceChip(label: Text(l10n.ghAdminOldArtifacts), selected: _olderOnly, onSelected: (_) => setState(() => _olderOnly = true)),
              ],
            ),
            if (_olderOnly)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _days,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(isDense: true, labelText: l10n.ghAdminDays),
                  ),
                ),
              ),
          ] else ...[
            Row(
              children: [
                Flexible(child: Text(l10n.ghAdminKeepReleases)),
                IconButton(
                  tooltip: l10n.ghAdminKeepLess,
                  icon: const Icon(Icons.remove_rounded),
                  onPressed: _keep > 1 ? () => setState(() => _keep--) : null,
                ),
                Text('$_keep', style: theme.textTheme.titleMedium),
                IconButton(tooltip: l10n.ghAdminKeepMore, icon: const Icon(Icons.add_rounded), onPressed: () => setState(() => _keep++)),
              ],
            ),
            Text(l10n.ghAdminKeepNote, style: theme.textTheme.bodySmall),
          ],
          if (widget.repos.any((r) => r.isArchived))
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _unarchive,
              onChanged: (v) => setState(() => _unarchive = v ?? false),
              title: Text(l10n.ghAdminAllowUnarchive),
              subtitle: Text(widget.repos.where((r) => r.isArchived).map((r) => r.fullName).join(', ')),
            ),
        ],
      ),
    );
  }

  Widget _planningView(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = _planning;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        LinearProgressIndicator(value: p == null ? null : p.index / p.total),
        if (p != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(l10n.ghAdminChecking(p.repo), textAlign: TextAlign.center, style: theme.textTheme.titleSmall),
          Text(
            p.checkingRuns ? l10n.ghAdminCheckingRuns : (_artifacts ? l10n.ghAdminReadingArtifacts : l10n.ghAdminReadingReleases),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.ghAdminCheckProgress(p.index + 1, p.total, p.found), style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }

  Widget _review(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = _plan!;
    final selected = _selected;
    final billed = selected.where((i) => i.billed).fold(0, (a, i) => a + i.bytes);
    final repos = <String, List<CleanupItem>>{};
    for (final i in plan.items) {
      (repos[i.repo] ??= []).add(i);
    }
    // 저장소 머리(String)와 항목(CleanupItem)을 한 줄씩.
    final lines = <Object>[
      for (final e in repos.entries) ...[e.key, ...e.value],
    ];
    final notes = [
      for (final e in plan.errors.entries) l10n.ghAdminPlanFailed(e.key, e.value),
      if (plan.skippedRunning > 0) l10n.ghAdminSkippedRunning(plan.skippedRunning),
      if (plan.unarchive.isNotEmpty) l10n.ghAdminWillUnarchive(plan.unarchive.join(', ')),
      if (plan.skippedArchived.isNotEmpty) l10n.ghAdminSkippedArchived(plan.skippedArchived.join(', ')),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (notes.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 64),
            child: SingleChildScrollView(child: Text(notes.join('\n'), style: theme.textTheme.bodySmall)),
          ),
        Expanded(
          child: lines.isEmpty
              ? Center(child: Text(l10n.ghAdminNothing))
              : ListView.builder(
                  itemCount: lines.length,
                  itemBuilder: (context, i) => switch (lines[i]) {
                    final CleanupItem item => CheckboxListTile(
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      value: !_excluded.contains(item),
                      onChanged: (v) => setState(() => v == true ? _excluded.remove(item) : _excluded.add(item)),
                      title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(item.group),
                      secondary: Text(formatBytes(item.bytes)),
                    ),
                    final repo => Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text('$repo', style: theme.textTheme.titleSmall),
                    ),
                  },
                ),
        ),
        if (selected.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            color: theme.colorScheme.errorContainer,
            child: Text(
              [
                l10n.ghAdminIrreversible,
                if (billed > 0) l10n.ghAdminBilledRemoved(formatBytes(billed)),
                _artifacts ? l10n.ghAdminAccrued : l10n.ghAdminLinksBreak,
              ].join(' '),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onErrorContainer),
            ),
          ),
      ],
    );
  }

  Widget _running(BuildContext context) {
    // 실행과 같은 순서(저장소별로 묶음)라 [_progress]번째가 지금 지우는 것이다.
    final byRepo = <String, List<CleanupItem>>{};
    for (final i in _selected) {
      (byRepo[i.repo] ??= []).add(i);
    }
    final ordered = [for (final list in byRepo.values) ...list];
    final total = ordered.length;
    final current = _progress < total ? ordered[_progress] : null;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        LinearProgressIndicator(value: total == 0 ? 0 : _progress / total),
        const SizedBox(height: AppSpacing.md),
        Text('$_progress / $total'),
        if (current != null)
          Text(
            AppLocalizations.of(context).ghAdminDeleting(current.repo, current.name),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }

  Widget _done(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = _result!;
    return ListView(
      children: [
        Text(l10n.ghAdminDeleted(r.deleted, formatBytes(r.deletedBytes)), style: theme.textTheme.titleSmall),
        if (r.rearchiveFailed.isNotEmpty)
          Text(l10n.ghAdminRearchiveFailed(r.rearchiveFailed.join(', ')), style: TextStyle(color: theme.colorScheme.error)),
        if (r.gone > 0) Text(l10n.ghAdminGone(r.gone)),
        if (r.remaining > 0) Text(l10n.ghAdminRemaining(r.remaining)),
        if (r.failed.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.ghAdminFailedCount(r.failed.length), style: TextStyle(color: theme.colorScheme.error)),
          for (final f in r.failed)
            Text('${f.item.repo} · ${f.item.name}: ${f.error}', style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}
