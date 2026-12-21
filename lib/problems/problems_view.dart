// 탐색기 패널의 "문제" 쪽 (PLAN.md 단계 19): 파일별로 묶은 오류·경고. 누르면 그 줄·칸을 연다.

import 'package:flutter/material.dart';

import '../editor/problem_marks.dart';
import '../explorer/file_icons.dart';
import '../explorer/file_kind.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'problems_controller.dart';

class ProblemsView extends StatefulWidget {
  const ProblemsView({
    super.key,
    required this.controller,
    required this.root,
    required this.onOpenAt,
  });

  final ProblemsController controller;

  /// 저장소 루트 — 파일 이름 옆에 보일 상대 폴더를 만든다.
  final String root;
  final void Function(String path, int line, int column) onOpenAt;

  @override
  State<ProblemsView> createState() => _ProblemsViewState();
}

class _ProblemsViewState extends State<ProblemsView> {
  final _collapsed = <String>{};

  String _relative(String path) {
    final root = widget.root.replaceAll('\\', '/');
    final p = path.replaceAll('\\', '/');
    return p.startsWith('$root/') ? p.substring(root.length + 1) : p;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final all = c.all;
        final byFile = <String, List<Diagnostic>>{};
        for (final d in all) {
          (byFile[d.path] ??= []).add(d);
        }
        // 파일 순서: 오류가 있는 파일 먼저, 그다음 이름 순.
        final files = byFile.keys.toList()
          ..sort((a, b) {
            int worst(String f) => byFile[f]!.map((d) => d.severity.index).reduce((x, y) => x < y ? x : y);
            final w = worst(a) - worst(b);
            return w != 0 ? w : _relative(a).compareTo(_relative(b));
          });
        final rows = <(String, Diagnostic?)>[
          for (final f in files) ...[
            (f, null),
            if (!_collapsed.contains(f))
              for (final d in byFile[f]!..sort((a, b) => a.line - b.line)) (f, d),
          ],
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.xs, AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.analyzing
                          ? l10n.problemsAnalyzing
                          : l10n.problemsSummary(c.errorCount, c.warningCount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (c.runner != null)
                    IconButton(
                      tooltip: l10n.problemsAnalyze,
                      iconSize: 18,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.playlist_play_rounded),
                      onPressed: c.analyzing ? null : c.analyzeAll,
                    ),
                  IconButton(
                    tooltip: l10n.problemsClear,
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.clear_all_rounded),
                    onPressed: all.isEmpty ? null : c.clear,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: all.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          l10n.problemsEmpty,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: rows.length,
                      itemExtent: 24,
                      itemBuilder: (context, i) {
                        final (f, d) = rows[i];
                        return d == null ? _fileRow(context, f, byFile[f]!.length) : _row(context, d);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _fileRow(BuildContext context, String path, int count) {
    final theme = Theme.of(context);
    final rel = _relative(path);
    final slash = rel.lastIndexOf('/');
    final name = rel.substring(slash + 1);
    final dir = slash < 0 ? '' : rel.substring(0, slash);
    final icon = context.fileIcon(fileKindOf(path));
    final collapsed = _collapsed.contains(path);
    return InkWell(
      onTap: () => setState(() {
        if (!_collapsed.remove(path)) _collapsed.add(path);
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(
          children: [
            Icon(collapsed ? Icons.chevron_right_rounded : Icons.expand_more_rounded, size: 16),
            Icon(icon.icon, size: 14, color: icon.color),
            const SizedBox(width: 4),
            Flexible(
              child: Tooltip(
                message: rel,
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
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Diagnostic d) {
    final theme = Theme.of(context);
    final icon = switch (d.severity) {
      Severity.error => Icons.error_outline_rounded,
      Severity.warning => Icons.warning_amber_rounded,
      Severity.info => Icons.info_outline_rounded,
    };
    final tooltip = [
      d.message,
      [if (d.code != null) d.code!, d.source, '${d.line}:${d.column}'].join(' · '),
    ].join('\n');
    return InkWell(
      onTap: () => widget.onOpenAt(d.path, d.line, d.column),
      child: Tooltip(
        message: tooltip,
        waitDuration: const Duration(milliseconds: 600),
        child: Padding(
          padding: const EdgeInsets.only(left: 24, right: AppSpacing.sm),
          child: Row(
            children: [
              Icon(icon, size: 14, color: ProblemMarks.colorOf(context, d.severity)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  d.message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${d.line}:${d.column}',
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
