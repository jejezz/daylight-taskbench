// 첫 화면의 세 줄: 실행 확인 · 베타 · 릴리스, 그리고 실행한 뒤의 [확인함].

import 'package:flutter/material.dart';

import '../../../docks/branch/repo/repo_controller.dart';
import '../../../docks/branch/ui/widgets.dart' show relativeTime;
import '../../../docks/dock_module.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../workspace/workspace.dart';
import 'make_history.dart';
import 'make_records.dart';

/// 기록을 읽어 [builder]에 준다. 커밋·태그·기록이 달라지면 다시 읽는다. 처음 읽는 동안은 null.
class MakeHistoryLoader extends StatefulWidget {
  const MakeHistoryLoader({
    super.key,
    required this.repo,
    required this.refName,
    required this.tip,
    required this.dock,
    required this.workspace,
    required this.records,
    required this.builder,
  });

  final RepoController? repo;

  /// 볼 브랜치. null이면 지금 커밋.
  final String? refName;

  /// 그 브랜치의 끝이 달라졌는지 알아보는 값.
  final Object? tip;
  final DockModule? dock;
  final Workspace workspace;
  final MakeRecords records;
  final Widget Function(BuildContext context, MakeHistory? history) builder;

  @override
  State<MakeHistoryLoader> createState() => _MakeHistoryLoaderState();
}

class _MakeHistoryLoaderState extends State<MakeHistoryLoader> {
  MakeHistory? _history;
  Object? _key;
  int _generation = 0;

  Object get _now {
    final d = widget.dock, tags = widget.repo?.tags;
    return (
      widget.repo,
      widget.refName,
      widget.tip,
      d?.id,
      d?.projectPath(widget.workspace),
      d?.busy(widget.workspace),
      widget.records.tried(d)?.encode(),
      (tags?.length, tags?.firstOrNull?.name),
    );
  }

  void _check() {
    final now = _now, repo = widget.repo;
    if (now == _key) return;
    // 다른 브랜치나 프로젝트의 기록을 잠깐이라도 이 커밋의 것으로 보이지 않게 비운다.
    _history = null;
    _key = now;
    final gen = ++_generation;
    if (repo == null) return;
    () async {
      final beta = await widget.dock?.lastBeta(widget.workspace);
      if (!mounted || gen != _generation) return;
      final h = await MakeHistory.load(
        repo,
        widget.refName ?? 'HEAD',
        tried: widget.records.tried(widget.dock),
        beta: beta,
      );
      if (mounted && gen == _generation) setState(() => _history = h);
    }();
  }

  @override
  Widget build(BuildContext context) {
    _check();
    return widget.builder(context, _history);
  }
}

class MakeHistoryRows extends StatelessWidget {
  const MakeHistoryRows({super.key, required this.history, required this.canRun, required this.canBeta, this.onConfirm});

  final MakeHistory history;
  final bool canRun;
  final bool canBeta;

  /// 이 커밋을 실행했고 아직 확인하지 않았다.
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final h = history;

    String text(RecordAge? a) {
      if (a == null) return l10n.makeHistoryNotYet;
      final r = a.record;
      final label = [r.label, relativeTime(l10n, r.at)].where((s) => s.isNotEmpty).join(' · ');
      return switch (a.behind) {
        null => l10n.makeHistoryElsewhere(label),
        0 => r.dirty ? l10n.makeHistoryDirty(label) : label,
        final n => l10n.makeHistoryBehind(n, label),
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canRun)
          _Row(
            done: h.tried?.done ?? false,
            title: l10n.makeHistoryTried,
            text: text(h.tried),
            action: onConfirm == null ? null : TextButton(onPressed: onConfirm, child: Text(l10n.makeConfirm)),
          ),
        if (canBeta) _Row(done: h.beta?.done ?? false, title: l10n.makeHistoryBeta, text: text(h.beta)),
        _Row(
          done: h.releasedIn != null,
          title: l10n.makeHistoryRelease,
          text: h.releasedIn != null
              ? l10n.makeHistoryReleased(h.releasedIn!)
              : h.lastTag != null
              ? l10n.makeHistorySinceTag(h.lastTag!, h.sinceTag)
              : l10n.makeHistoryNoTag,
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.done, required this.title, required this.text, this.action});

  final bool done;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      checked: done,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              size: 16,
              color: done ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: title, style: theme.textTheme.labelMedium),
                    TextSpan(text: '  $text', style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

/// 실행 화면 아래의 한 줄: 잘 되는지 봤는가.
class ConfirmRunBar extends StatelessWidget {
  const ConfirmRunBar({super.key, required this.pending, required this.onConfirm});

  final PendingRun pending;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.md, AppSpacing.sm),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.dividerColor))),
      child: Row(
        children: [
          Expanded(
            child: Text(
              pending.record.dirty ? l10n.makeConfirmAskDirty : l10n.makeConfirmAsk,
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton(
            key: const ValueKey('make.confirm'),
            onPressed: onConfirm,
            child: Text(l10n.makeConfirm),
          ),
        ],
      ),
    );
  }
}
