// 탐색기 패널의 "검색" 쪽 (PLAN.md 단계 18): 검색어·바꿀 글·설정 + 파일별로 묶은 결과.
// 결과를 누르면 [onOpenAt]으로 그 줄·칸을 연다 (내장 에디터 또는 외부 편집기 — 셸이 정한다).

import 'package:flutter/material.dart';
import '../core/notice_center.dart';
import '../workspace/workspace_scope.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'file_icons.dart';
import 'file_kind.dart';
import 'project_search.dart';
import 'project_search_controller.dart';

class ProjectSearchView extends StatefulWidget {
  const ProjectSearchView({
    super.key,
    required this.controller,
    required this.onOpenAt,
  });

  final ProjectSearchController controller;
  final void Function(String path, int line, int column) onOpenAt;

  @override
  State<ProjectSearchView> createState() => _ProjectSearchViewState();
}

class _ProjectSearchViewState extends State<ProjectSearchView> {
  /// 접어 둔 파일 (절대 경로).
  final _collapsed = <String>{};

  ProjectSearchController get _c => widget.controller;

  Future<void> _replaceAll() async {
    final l10n = AppLocalizations.of(context);
    final r = _c.result;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.searchReplaceConfirmTitle),
        content: Text(
          l10n.searchReplaceConfirmBody(r.total, r.files.length, _c.replacement.text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.searchReplaceAll),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    final outcome = await _c.replaceAll();
    if (!mounted) return;
    final text = outcome.skipped.isEmpty
        ? l10n.searchReplaceDone(outcome.count, outcome.files)
        : '${l10n.searchReplaceDone(outcome.count, outcome.files)} · '
              '${l10n.searchReplaceSkipped(outcome.skipped.length, outcome.skipped.join(', '))}';
    recordNotice(context, outcome.skipped.isEmpty ? NoticeKind.done : NoticeKind.warning, text);
    messenger?.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _inputs(context),
          _status(context),
          const Divider(height: 1),
          Expanded(child: _results(context)),
        ],
      ),
    );
  }

  Widget _inputs(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final o = _c.options;
    Widget toggle(String label, String tooltip, bool on, SearchOptions next) =>
        Tooltip(
          message: tooltip,
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: () => _c.setOptions(next),
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                color: on ? Theme.of(context).colorScheme.primaryContainer : null,
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: on ? Theme.of(context).colorScheme.onPrimaryContainer : null,
                ),
              ),
            ),
          ),
        );

    InputDecoration deco(String hint) => InputDecoration(
      isDense: true,
      hintText: hint,
      border: const OutlineInputBorder(),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.sm, AppSpacing.sm, AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            tooltip: l10n.searchToggleReplace,
            iconSize: 16,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              _c.replaceOpen ? Icons.expand_more_rounded : Icons.chevron_right_rounded,
            ),
            onPressed: _c.toggleReplace,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.enter): _c.rerun,
                  },
                  child: TextField(
                    key: const ValueKey('projectSearchQuery'),
                    controller: _c.query,
                    focusNode: _c.queryFocus,
                    style: Theme.of(context).textTheme.bodySmall,
                    decoration: deco(l10n.searchQueryHint),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 2,
                  children: [
                    toggle('Aa', l10n.searchMatchCase, o.matchCase, o.copyWith(matchCase: !o.matchCase)),
                    toggle('ab', l10n.searchWholeWord, o.wholeWord, o.copyWith(wholeWord: !o.wholeWord)),
                    toggle('.*', l10n.searchRegex, o.regex, o.copyWith(regex: !o.regex)),
                  ],
                ),
                if (_c.replaceOpen) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('projectSearchReplace'),
                          controller: _c.replacement,
                          style: Theme.of(context).textTheme.bodySmall,
                          decoration: deco(l10n.searchReplaceHint),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.searchReplaceAll,
                        iconSize: 18,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.find_replace_rounded),
                        onPressed: _c.result.files.isEmpty || _c.replacing || _c.searching
                            ? null
                            : _replaceAll,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _status(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = _c.result;
    final String? text;
    var error = false;
    if (_c.searching) {
      text = l10n.searchSearching;
    } else if (r.error != null) {
      text = l10n.searchInvalidRegex(r.error!);
      error = true;
    } else if (_c.query.text.isEmpty) {
      text = null;
    } else if (r.files.isEmpty) {
      text = l10n.searchNoResults;
    } else {
      text = r.truncated
          ? l10n.searchTruncated(r.total)
          : l10n.searchSummary(r.total, r.files.length);
    }
    if (text == null) return const SizedBox(height: AppSpacing.xs);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.sm, AppSpacing.xs),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: error ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final files = _c.result.files;
    // 파일 머리줄과 일치 줄을 한 목록으로 편다 (접힌 파일은 머리줄만).
    final rows = <(FileMatches, SearchMatch?)>[
      for (final f in files) ...[
        (f, null),
        if (!_collapsed.contains(f.path))
          for (final m in f.matches) (f, m),
      ],
    ];
    return ListView.builder(
      itemCount: rows.length,
      itemExtent: 24,
      itemBuilder: (context, i) {
        final (f, m) = rows[i];
        return m == null ? _fileRow(context, f) : _matchRow(context, f, m);
      },
    );
  }

  Widget _fileRow(BuildContext context, FileMatches f) {
    final theme = Theme.of(context);
    final collapsed = _collapsed.contains(f.path);
    final icon = context.fileIcon(fileKindOf(f.path));
    final slash = f.relative.lastIndexOf('/');
    final name = f.relative.substring(slash + 1);
    final dir = slash < 0 ? '' : f.relative.substring(0, slash);
    return InkWell(
      onTap: () => setState(() {
        if (!_collapsed.remove(f.path)) _collapsed.add(f.path);
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(
          children: [
            Icon(
              collapsed ? Icons.chevron_right_rounded : Icons.expand_more_rounded,
              size: 16,
            ),
            Icon(icon.icon, size: 14, color: icon.color),
            const SizedBox(width: 4),
            Flexible(
              child: Tooltip(
                message: f.relative,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: name, style: theme.textTheme.bodySmall),
                      if (dir.isNotEmpty)
                        TextSpan(
                          text: '  $dir',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${f.matches.length}',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _matchRow(BuildContext context, FileMatches f, SearchMatch m) {
    final theme = Theme.of(context);
    final base = theme.textTheme.bodySmall;
    final p = m.preview;
    final start = m.previewStart.clamp(0, p.length);
    final end = (start + m.length).clamp(start, p.length);
    return InkWell(
      onTap: () => widget.onOpenAt(f.path, m.line, m.column),
      child: Padding(
        padding: const EdgeInsets.only(left: 36, right: AppSpacing.sm),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              style: base,
              children: [
                TextSpan(text: p.substring(0, start)),
                TextSpan(
                  text: p.substring(start, end),
                  style: TextStyle(
                    backgroundColor: theme.colorScheme.tertiaryContainer,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                ),
                TextSpan(text: p.substring(end)),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
