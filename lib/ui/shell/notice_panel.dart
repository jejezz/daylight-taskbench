// 알림 패널 (docs/SIDEBAR_LAYOUT.md §2.6): 지나간 실패·경고·완료를 최근 것부터 보인다. 보이는 동안은 모두 읽은 것으로 본다.

import 'package:flutter/material.dart';

import '../../core/notice_center.dart';
import '../../docks/branch/ui/widgets.dart' show CopyButton;
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../style/status_pill.dart' show Tone, toneColor;
import 'panels/panel_header.dart';

class NoticePanel extends StatefulWidget {
  const NoticePanel({super.key, required this.notices, this.onClose});

  final NoticeCenter notices;

  /// 머리줄의 닫기. 돌아갈 패널이 없는 시작 화면에서만 넘긴다.
  final VoidCallback? onClose;

  @override
  State<NoticePanel> createState() => _NoticePanelState();
}

class _NoticePanelState extends State<NoticePanel> {
  /// 원문을 펴 둔 알림. 줄이 아니라 여기서 쥐어야 새 알림이 와서 자리가 밀리거나 스크롤해도 남는다.
  final _open = <int>{};

  @override
  void initState() {
    super.initState();
    widget.notices.addListener(_readSoon);
    _readSoon();
  }

  @override
  void dispose() {
    widget.notices.removeListener(_readSoon);
    super.dispose();
  }

  /// 화면을 그리는 중이나 알림을 보내는 중에 다시 알리지 않도록 잠시 뒤에 한다.
  void _readSoon() => Future<void>.microtask(() {
    if (mounted) widget.notices.markAllRead();
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.notices,
      builder: (context, _) {
        final items = widget.notices.items;
        return Column(
          children: [
            PanelHeader(
              children: [
                Icon(Icons.notifications_outlined, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(l10n.noticesTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall),
                ),
                IconButton(
                  tooltip: l10n.noticesClear,
                  style: panelHeaderButtonStyle,
                  iconSize: 18,
                  icon: const Icon(Icons.clear_all_rounded),
                  onPressed: items.isEmpty ? null : widget.notices.clear,
                ),
                if (widget.onClose case final close?) PanelCloseButton(onPressed: close),
              ],
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(l10n.noticesEmpty, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) => _NoticeTile(
                        key: ValueKey('notice.${items[i].id}'),
                        notice: items[i],
                        open: _open.contains(items[i].id),
                        onToggle: () => setState(() {
                          if (!_open.remove(items[i].id)) _open.add(items[i].id);
                        }),
                        onRemove: () => widget.notices.remove(items[i].id),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({
    super.key,
    required this.notice,
    required this.open,
    required this.onToggle,
    required this.onRemove,
  });

  final Notice notice;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final n = notice;
    final (icon, tone, kind) = switch (n.kind) {
      NoticeKind.failure => (Icons.error_outline_rounded, Tone.danger, l10n.noticeFailure),
      NoticeKind.warning => (Icons.warning_amber_rounded, Tone.warning, l10n.noticeWarning),
      NoticeKind.done => (Icons.check_circle_outline_rounded, Tone.success, l10n.noticeDone),
    };
    final local = MaterialLocalizations.of(context);
    final today = DateUtils.isSameDay(n.time, DateTime.now());
    final time = local.formatTimeOfDay(TimeOfDay.fromDateTime(n.time), alwaysUse24HourFormat: true);
    final meta = [
      kind,
      if (n.project.isNotEmpty) n.project,
      today ? time : '${local.formatShortMonthDay(n.time)} $time',
      if (n.count > 1) l10n.noticeCount(n.count),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.xs, AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icon, size: 18, color: toneColor(context, tone)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.text, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 2),
                Text(meta, style: theme.textTheme.bodySmall),
                if (n.detail.isNotEmpty)
                  Row(
                    children: [
                      Flexible(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18),
                          label: Text(
                            open ? l10n.noticeHideDetail : l10n.noticeShowDetail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: onToggle,
                        ),
                      ),
                      CopyButton(text: n.detail),
                    ],
                  ),
                if (open && n.detail.isNotEmpty)
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 260),
                    margin: const EdgeInsets.only(top: 4, right: AppSpacing.sm),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    // 실패한 이유는 대개 끝에 있으므로 끝부터 보인다.
                    child: SingleChildScrollView(
                      reverse: true,
                      child: SelectableText(n.detail, style: AppFonts.mono.copyWith(fontSize: 11.5)),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.noticeRemove,
            style: panelHeaderButtonStyle,
            iconSize: 16,
            icon: const Icon(Icons.close_rounded),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
