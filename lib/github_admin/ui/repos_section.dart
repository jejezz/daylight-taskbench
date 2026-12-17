// 저장소 구역: archive/해제와 비공개 → 공개 전환 (docs/GITHUB_USAGE.md §6).

import 'package:flutter/material.dart';

import '../../docks/branch/ui/widgets.dart' show relativeTime;
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../usage_models.dart';
import '../usage_store.dart';
import 'repo_dialogs.dart';

class ReposSection extends StatefulWidget {
  const ReposSection({super.key, required this.store});

  final UsageStore store;

  @override
  State<ReposSection> createState() => _ReposSectionState();
}

class _ReposSectionState extends State<ReposSection> {
  String _query = '';
  final _picked = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final store = widget.store;
    if (store.rows.isEmpty) {
      return Center(child: store.loading ? const CircularProgressIndicator() : Text(store.listError ?? l10n.ghAdminEmpty));
    }
    final q = _query.trim().toLowerCase();
    final rows = [
      for (final r in store.rows)
        if (q.isEmpty || r.repo.fullName.toLowerCase().contains(q)) r,
    ]..sort((a, b) => a.repo.fullName.toLowerCase().compareTo(b.repo.fullName.toLowerCase()));
    // 조회 중에는 바꾸지 않는다 — 진행 중인 조회가 바뀐 상태를 옛 값으로 덮을 수 있다.
    final enabled = !store.loading;
    // 보이는 것에만 적용한다.
    final picked = [
      for (final r in rows)
        if (_picked.contains(r.repo.fullName)) r,
    ];
    final toArchive = [for (final r in picked) if (!r.repo.isArchived) r];
    final toRestore = [for (final r in picked) if (r.repo.isArchived) r];
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 240,
            child: TextField(
              decoration: InputDecoration(isDense: true, hintText: l10n.ghAdminSearch, prefixIcon: const Icon(Icons.search_rounded, size: 18)),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: ListView.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) => _row(context, rows[i], enabled),
            ),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l10n.ghAdminPicked(picked.length), style: theme.textTheme.bodySmall),
              OutlinedButton(
                onPressed: enabled && toArchive.isNotEmpty ? () => showArchiveDialog(context, store: store, targets: toArchive, archive: true) : null,
                child: Text(l10n.ghAdminArchive),
              ),
              OutlinedButton(
                onPressed: enabled && toRestore.isNotEmpty ? () => showArchiveDialog(context, store: store, targets: toRestore, archive: false) : null,
                child: Text(l10n.ghAdminUnarchive),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, RepoUsage r, bool enabled) {
    final l10n = AppLocalizations.of(context);
    final muted = Theme.of(context).textTheme.bodySmall;
    final repo = r.repo;
    return Padding(
      key: ValueKey(repo.fullName),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Checkbox(
            value: _picked.contains(repo.fullName),
            visualDensity: VisualDensity.compact,
            onChanged: (v) => setState(() => v == true ? _picked.add(repo.fullName) : _picked.remove(repo.fullName)),
          ),
          Expanded(flex: 4, child: Text(repo.name, overflow: TextOverflow.ellipsis)),
          Expanded(flex: 2, child: Text(repo.isPrivate ? l10n.ghAdminPrivate : l10n.ghAdminPublic, style: muted)),
          Expanded(flex: 2, child: Text(repo.isArchived ? l10n.ghAdminArchived : '', style: muted)),
          Expanded(flex: 2, child: Text(relativeTime(l10n, repo.pushedAt), style: muted, overflow: TextOverflow.ellipsis)),
          TextButton(
            onPressed: enabled ? () => showArchiveDialog(context, store: widget.store, targets: [r], archive: !repo.isArchived) : null,
            child: Text(repo.isArchived ? l10n.ghAdminUnarchive : l10n.ghAdminArchive),
          ),
          SizedBox(
            width: 120,
            child: repo.isPrivate
                ? TextButton(
                    onPressed: enabled ? () => showMakePublicDialog(context, store: widget.store, repo: repo) : null,
                    child: Text(l10n.ghAdminMakePublic),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
