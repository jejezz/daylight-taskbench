// 저장소 설정 변경의 확인 창: archive/해제, 공개 전환, 해제해 둔 저장소 다시 archive (docs/GITHUB_USAGE.md §6).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../usage_models.dart';
import '../usage_store.dart';

/// 여러 저장소를 한 번에 archive 하거나 해제한다.
Future<void> showArchiveDialog(
  BuildContext context, {
  required UsageStore store,
  required List<RepoUsage> targets,
  required bool archive,
  Duration pause = const Duration(seconds: 1),
}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ApplyDialog(
      title: archive ? l10n.ghAdminArchive : l10n.ghAdminUnarchive,
      note: archive ? l10n.ghAdminArchiveNote : null,
      lines: [
        for (final r in targets)
          if (archive && r.sizes != null)
            '${r.repo.fullName} · ${formatBytes(r.billedBytes + r.freeBytes)}'
          else
            r.repo.fullName,
      ],
      targets: [for (final r in targets) r.repo.fullName],
      apply: (repo) async {
        await store.setArchived(repo, archive);
        // 사용자가 직접 정한 상태가 우선이다.
        await store.setPendingRearchive(repo, false);
      },
      pause: pause,
    ),
  );
}

/// 정리하다 중단돼 archive 가 해제된 채 남은 저장소를 다시 archive 할지 묻는다.
Future<void> showRearchiveDialog(BuildContext context, {required UsageStore store}) {
  final l10n = AppLocalizations.of(context);
  final repos = store.pendingRearchive;
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ApplyDialog(
      title: l10n.ghAdminRearchiveTitle,
      note: l10n.ghAdminRearchiveNote,
      lines: repos,
      targets: repos,
      apply: (repo) async {
        await store.setArchived(repo, true);
        await store.setPendingRearchive(repo, false);
      },
      // "그대로 두기"는 적어 둔 것을 지운다.
      declineLabel: l10n.ghAdminLeave,
      onDecline: () async {
        for (final repo in repos) {
          await store.setPendingRearchive(repo, false);
        }
      },
      pause: const Duration(seconds: 1),
    ),
  );
}

class _ApplyDialog extends StatefulWidget {
  const _ApplyDialog({
    required this.title,
    required this.lines,
    required this.targets,
    required this.apply,
    required this.pause,
    this.note,
    this.declineLabel,
    this.onDecline,
  });

  final String title;
  final String? note;
  final List<String> lines;
  final List<String> targets;
  final Future<void> Function(String repo) apply;
  final Duration pause;
  final String? declineLabel;
  final Future<void> Function()? onDecline;

  @override
  State<_ApplyDialog> createState() => _ApplyDialogState();
}

class _ApplyDialogState extends State<_ApplyDialog> {
  bool _running = false;
  List<String>? _errors;

  Future<void> _run() async {
    setState(() => _running = true);
    final errors = <String>[];
    for (final (i, repo) in widget.targets.indexed) {
      if (i > 0) await Future<void>.delayed(widget.pause);
      try {
        await widget.apply(repo);
      } on Object catch (e) {
        errors.add('$repo: $e');
      }
    }
    if (!mounted) return;
    if (errors.isEmpty) {
      Navigator.pop(context);
    } else {
      setState(() {
        _errors = errors;
        _running = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final errors = _errors;
    return PopScope(
      canPop: !_running,
      child: AlertDialog(
        title: Text(widget.title),
        content: SizedBox(
          width: math.min(480.0, MediaQuery.sizeOf(context).width - 32),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in errors ?? widget.lines)
                  Text(line, style: errors == null ? null : TextStyle(color: theme.colorScheme.error)),
                if (widget.note case final note? when errors == null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(note, style: theme.textTheme.bodySmall),
                ],
                if (_running) ...[const SizedBox(height: AppSpacing.md), const LinearProgressIndicator()],
              ],
            ),
          ),
        ),
        actions: errors != null
            ? [TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonClose))]
            : [
                TextButton(
                  autofocus: true,
                  onPressed: _running
                      ? null
                      : () async {
                          await widget.onDecline?.call();
                          if (context.mounted) Navigator.pop(context);
                        },
                  child: Text(widget.declineLabel ?? l10n.commonCancel),
                ),
                FilledButton(onPressed: _running ? null : _run, child: Text(widget.title)),
              ],
      ),
    );
  }
}

/// 비공개 → 공개. 한 번에 한 저장소, 이름을 직접 입력해야 단추가 켜진다.
Future<void> showMakePublicDialog(BuildContext context, {required UsageStore store, required RepoInfo repo}) =>
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MakePublicDialog(store: store, repo: repo),
    );

class _MakePublicDialog extends StatefulWidget {
  const _MakePublicDialog({required this.store, required this.repo});

  final UsageStore store;
  final RepoInfo repo;

  @override
  State<_MakePublicDialog> createState() => _MakePublicDialogState();
}

class _MakePublicDialogState extends State<_MakePublicDialog> {
  final _name = TextEditingController();
  bool _running = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      await widget.store.makePublic(widget.repo.fullName);
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _running = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final matches = _name.text == widget.repo.name;
    return PopScope(
      canPop: !_running,
      child: AlertDialog(
        title: Text(l10n.ghAdminMakePublicTitle(widget.repo.fullName)),
        content: SizedBox(
          width: math.min(480.0, MediaQuery.sizeOf(context).width - 32),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in [
                  l10n.ghAdminPublicCode,
                  l10n.ghAdminPublicLogs,
                  l10n.ghAdminPublicRules,
                  l10n.ghAdminPublicStars,
                  l10n.ghAdminPublicForks,
                ])
                  Text('• $line'),
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  color: scheme.errorContainer,
                  child: Text(l10n.ghAdminPublicNoRecall, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer)),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _name,
                  autofocus: true,
                  enabled: !_running,
                  decoration: InputDecoration(labelText: l10n.ghAdminTypeName(widget.repo.name)),
                  onChanged: (_) => setState(() {}),
                ),
                if (_error case final error?) Text(error, style: TextStyle(color: scheme.error)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: _running ? null : () => Navigator.pop(context), child: Text(l10n.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: matches && !_running ? _run : null,
            child: Text(l10n.ghAdminMakePublic),
          ),
        ],
      ),
    );
  }
}
