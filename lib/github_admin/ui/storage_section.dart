// 저장 공간 구역: 합계, 걸러내기, 전체 저장소 표, 고른 저장소의 정리 (docs/GITHUB_USAGE.md §3.1, §5).

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../docks/branch/ui/widgets.dart' show EmptyState, relativeTime;
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../cleanup_plan.dart';
import '../usage_models.dart';
import '../usage_store.dart';
import 'cleanup_dialog.dart';

enum _Filter { all, private, public, archived }

enum _Column { name, visibility, pushed, artifacts, assets, cache }

class StorageSection extends StatefulWidget {
  const StorageSection({super.key, required this.store, this.focusRepo});

  /// 처음에 이 저장소(`owner/name`)만 보인다. 걸러내기를 풀면 전체가 보인다.
  final String? focusRepo;

  final UsageStore store;

  @override
  State<StorageSection> createState() => _StorageSectionState();
}

class _StorageSectionState extends State<StorageSection> {
  late String? _focus = widget.focusRepo?.toLowerCase();

  /// 고른 저장소 (소문자 `owner/name`). `관리`로 열면 그 저장소를 고른 채 시작한다.
  late final _picked = <String>{?_focus};
  _Filter _filter = _Filter.all;
  bool _billedOnly = false;
  String _query = '';

  /// null 이면 기본 순서: 과금 대상 크기 → 나머지 크기 내림차순.
  _Column? _sort;
  bool _ascending = false;

  List<RepoUsage> _visible() {
    final q = _query.trim().toLowerCase();
    final rows = [
      for (final r in widget.store.rows)
        if ((_focus == null || r.repo.fullName.toLowerCase() == _focus) &&
            switch (_filter) {
              _Filter.all => true,
              _Filter.private => r.repo.isPrivate,
              _Filter.public => !r.repo.isPrivate,
              _Filter.archived => r.repo.isArchived,
            } &&
            (!_billedOnly || r.billedBytes > 0) &&
            (q.isEmpty || r.repo.fullName.toLowerCase().contains(q)))
          r,
    ];
    int size(int? v) => v ?? -1;
    int compare(RepoUsage a, RepoUsage b) => switch (_sort) {
      null => a.billedBytes != b.billedBytes ? a.billedBytes.compareTo(b.billedBytes) : a.freeBytes.compareTo(b.freeBytes),
      _Column.name => a.repo.fullName.toLowerCase().compareTo(b.repo.fullName.toLowerCase()),
      _Column.visibility => (a.repo.isPrivate ? 1 : 0).compareTo(b.repo.isPrivate ? 1 : 0),
      _Column.pushed => size(a.repo.pushedAt?.millisecondsSinceEpoch).compareTo(size(b.repo.pushedAt?.millisecondsSinceEpoch)),
      _Column.artifacts => size(a.sizes?.artifacts).compareTo(size(b.sizes?.artifacts)),
      _Column.assets => size(a.sizes?.assets).compareTo(size(b.sizes?.assets)),
      _Column.cache => size(a.sizes?.cache).compareTo(size(b.sizes?.cache)),
    };
    return rows..sort((a, b) => _ascending ? compare(a, b) : compare(b, a));
  }

  void _sortBy(_Column column) => setState(() {
    if (_sort == column) {
      _ascending = !_ascending;
    } else {
      _sort = column;
      _ascending = column == _Column.name;
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final store = widget.store;
    if (store.rows.isEmpty) {
      if (store.loading) return const Center(child: CircularProgressIndicator());
      return Center(
        child: EmptyState(
          icon: store.listError == null ? Icons.inventory_2_outlined : Icons.error_outline_rounded,
          title: store.listError == null ? l10n.ghAdminEmpty : l10n.ghAdminListFailed,
          message: store.listError,
        ),
      );
    }
    final rows = _visible();
    final failed = store.rows.where((r) => r.sizes?.error != null).length;
    final reset = store.rateLimitReset;
    final banner = store.rateLimited
        ? l10n.ghAdminRateLimited(reset == null ? '—' : TimeOfDay.fromDateTime(reset).format(context))
        : store.listError != null
        ? '${l10n.ghAdminListFailed} ${store.listError}'
        : failed > 0
        ? l10n.ghAdminPartial(failed)
        : null;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xl,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _Total(label: l10n.ghAdminBilled, bytes: store.billedBytes, strong: true),
              _Total(label: l10n.ghAdminFree, bytes: store.freeBytes, strong: false),
              if (store.loading) Text(l10n.ghAdminProgress(store.done, store.rows.length), style: theme.textTheme.bodySmall),
              if (!store.loading && store.incomplete > 0)
                Text(l10n.ghAdminExcluded(store.incomplete), style: theme.textTheme.bodySmall),
            ],
          ),
          if (banner != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.sm),
              color: theme.colorScheme.errorContainer,
              child: Text(banner, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onErrorContainer)),
            ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (_focus != null)
                      InputChip(
                        label: Text(widget.focusRepo!),
                        onDeleted: () => setState(() => _focus = null),
                        deleteButtonTooltipMessage: l10n.ghAdminShowAll,
                      ),
                    for (final (f, label) in [
                      (_Filter.all, l10n.ghAdminFilterAll),
                      (_Filter.private, l10n.ghAdminPrivate),
                      (_Filter.public, l10n.ghAdminPublic),
                      (_Filter.archived, l10n.ghAdminArchived),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        selected: _filter == f,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    FilterChip(
                      label: Text(l10n.ghAdminBilledOnly),
                      selected: _billedOnly,
                      onSelected: (v) => setState(() => _billedOnly = v),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 200,
                child: TextField(
                  decoration: InputDecoration(isDense: true, hintText: l10n.ghAdminSearch, prefixIcon: const Icon(Icons.search_rounded, size: 18)),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _Line(
            check: Checkbox(
              value: _checkedState(rows),
              tristate: true,
              onChanged: rows.isEmpty
                  ? null
                  : (_) => setState(() {
                      final all = _checkedState(rows) == true;
                      for (final r in rows) {
                        all ? _picked.remove(_key(r)) : _picked.add(_key(r));
                      }
                    }),
            ),
            name: _header(l10n.ghAdminColRepo, _Column.name),
            visibility: _header(l10n.ghAdminColVisibility, _Column.visibility),
            pushed: _header(l10n.ghAdminColPushed, _Column.pushed, end: true),
            artifacts: _header(l10n.ghAdminColArtifacts, _Column.artifacts, end: true),
            assets: _header(l10n.ghAdminColAssets, _Column.assets, end: true),
            cache: _header(l10n.ghAdminColCache, _Column.cache, end: true),
          ),
          const Divider(height: 1),
          Expanded(
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      _focus != null && !store.loading && !store.rows.any((r) => r.repo.fullName.toLowerCase() == _focus)
                          ? l10n.ghAdminNotOwned
                          : l10n.ghAdminNoMatch,
                      style: theme.textTheme.bodySmall,
                    ),
                  )
                : ListView.builder(itemCount: rows.length, itemBuilder: (context, i) => _row(context, rows[i])),
          ),
          const SizedBox(height: AppSpacing.xs),
          _actions(context, rows),
          Text(l10n.ghAdminFootnote, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }

  static String _key(RepoUsage r) => r.repo.fullName.toLowerCase();

  bool? _checkedState(List<RepoUsage> rows) {
    final n = rows.where((r) => _picked.contains(_key(r))).length;
    return n == 0 ? false : (n == rows.length ? true : null);
  }

  /// 고른 것 가운데 **지금 보이는** 저장소에만 적용한다 — 걸러내기에 가려진 것은 건드리지 않는다.
  Widget _actions(BuildContext context, List<RepoUsage> rows) {
    final l10n = AppLocalizations.of(context);
    final repos = [
      for (final r in rows)
        if (_picked.contains(_key(r))) r.repo,
    ];
    void open(CleanupKind kind) => showCleanupDialog(context, store: widget.store, repos: repos, kind: kind);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Wrap(
        spacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(l10n.ghAdminPicked(repos.length), style: Theme.of(context).textTheme.bodySmall),
          OutlinedButton(onPressed: repos.isEmpty ? null : () => open(CleanupKind.artifacts), child: Text(l10n.ghAdminCleanArtifacts)),
          OutlinedButton(onPressed: repos.isEmpty ? null : () => open(CleanupKind.assets), child: Text(l10n.ghAdminCleanAssets)),
        ],
      ),
    );
  }

  Widget _header(String label, _Column column, {bool end = false}) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => _sortBy(column),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          mainAxisAlignment: end ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            Flexible(child: Text(label, style: theme.textTheme.labelMedium, overflow: TextOverflow.ellipsis)),
            if (_sort == column) Icon(_ascending ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded, size: 14),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, RepoUsage r) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall;
    final sizes = r.sizes;
    Widget size(int? bytes, {bool billed = false, String? note}) {
      if (sizes == null) return Text('…', style: muted, textAlign: TextAlign.end);
      if (bytes == null) {
        return Tooltip(message: sizes.error ?? '', child: Text('—', style: muted, textAlign: TextAlign.end));
      }
      final text = Text(
        '${billed && bytes > 0 ? '● ' : ''}${bytes == 0 ? '0' : formatBytes(bytes)}',
        textAlign: TextAlign.end,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: bytes == 0
            ? muted
            : theme.textTheme.bodyMedium?.copyWith(
                color: billed ? theme.colorScheme.error : null,
                fontWeight: billed ? FontWeight.w700 : null,
              ),
      );
      final tip = note ?? (billed && bytes > 0 ? l10n.ghAdminBilled : null);
      return tip == null ? text : Tooltip(message: tip, child: text);
    }

    return InkWell(
      key: ValueKey(r.repo.fullName),
      onTap: r.repo.url.isEmpty ? null : () => launchUrl(Uri.parse(r.repo.url)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: _Line(
          check: Checkbox(
            value: _picked.contains(_key(r)),
            visualDensity: VisualDensity.compact,
            onChanged: (v) => setState(() => v == true ? _picked.add(_key(r)) : _picked.remove(_key(r))),
          ),
          name: Row(
            children: [
              Flexible(child: Tooltip(message: l10n.ghAdminOpenOnGithub(r.repo.fullName), child: Text(r.repo.name, overflow: TextOverflow.ellipsis))),
              if (r.repo.isArchived)
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.xs),
                  child: Icon(Icons.inventory_2_outlined, size: 14, color: theme.colorScheme.onSurfaceVariant, semanticLabel: l10n.ghAdminArchived),
                ),
            ],
          ),
          visibility: Text(r.repo.isPrivate ? l10n.ghAdminPrivate : l10n.ghAdminPublic, style: muted, overflow: TextOverflow.ellipsis),
          pushed: Text(relativeTime(l10n, r.repo.pushedAt), style: muted, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis),
          artifacts: size(sizes?.artifacts, billed: r.repo.isPrivate),
          assets: size(sizes?.assets),
          cache: size(sizes?.cache, note: r.cacheOverIncluded ? l10n.ghAdminCacheOver : null),
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.bytes, required this.strong});

  final String label;
  final int bytes;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        Text(
          formatBytes(bytes),
          style: strong
              ? theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.error, fontWeight: FontWeight.w700)
              : theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// 표의 한 줄 — 머리글과 내용이 같은 폭을 쓴다.
class _Line extends StatelessWidget {
  const _Line({
    required this.check,
    required this.name,
    required this.visibility,
    required this.pushed,
    required this.artifacts,
    required this.assets,
    required this.cache,
  });

  final Widget check, name, visibility, pushed, artifacts, assets, cache;

  @override
  Widget build(BuildContext context) {
    Widget cell(int flex, Widget child) => Expanded(
      flex: flex,
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs), child: child),
    );
    return Row(
      children: [
        SizedBox(width: 40, child: check),
        cell(6, name),
        cell(2, visibility),
        cell(3, pushed),
        cell(3, artifacts),
        cell(3, assets),
        cell(3, cache),
      ],
    );
  }
}
