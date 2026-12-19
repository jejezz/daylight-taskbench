// 원격 탭의 "저장 공간" 한 줄과 `관리` 바로가기 (docs/GITHUB_USAGE.md §3.2). 지금 저장소만 읽는다.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../usage_models.dart';
import '../usage_store.dart';

/// 셸이 조회 결과([store])와 GitHub 관리 열기를 칸에 내려 준다.
class GithubAdminScope extends InheritedWidget {
  const GithubAdminScope({super.key, required this.store, required this.open, required super.child});

  final UsageStore store;

  /// GitHub 관리를 [repo](`owner/name`)만 걸러서 연다.
  final void Function(String repo) open;

  static GithubAdminScope? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<GithubAdminScope>();

  @override
  bool updateShouldNotify(GithubAdminScope old) => old.store != store;
}

class UsageLine extends StatefulWidget {
  const UsageLine({super.key, required this.repo});

  /// `owner/name`.
  final String repo;

  @override
  State<UsageLine> createState() => _UsageLineState();
}

class _UsageLineState extends State<UsageLine> {
  String? _requested;

  void _load(UsageStore store) {
    if (_requested == widget.repo) return;
    _requested = widget.repo;
    // 첫 프레임 뒤에 — 알림이 빌드 중에 가지 않게.
    WidgetsBinding.instance.addPostFrameCallback((_) => store.loadRepo(widget.repo));
  }

  @override
  Widget build(BuildContext context) {
    final scope = GithubAdminScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    final store = scope.store;
    _load(store);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final usage = store.usageFor(widget.repo);
        final sizes = usage?.sizes;
        final error = store.errorFor(widget.repo) ?? sizes?.error;
        final reading = store.isReading(widget.repo);
        final String text;
        if (sizes != null && sizes.complete) {
          final total = formatBytes(sizes.artifacts! + sizes.assets! + sizes.cache!);
          text = usage!.billedBytes > 0
              ? l10n.ghAdminLineBilled(total, formatBytes(usage.billedBytes))
              : l10n.ghAdminLine(total);
        } else {
          text = l10n.ghAdminLine(reading ? '…' : '—');
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
          child: Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: error ?? widget.repo,
                  child: Text(text, style: theme.textTheme.bodySmall),
                ),
              ),
              IconButton(
                tooltip: l10n.refreshTooltip,
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.refresh_rounded),
                onPressed: reading ? null : () => store.loadRepo(widget.repo, force: true),
              ),
              TextButton(onPressed: () => scope.open(widget.repo), child: Text(l10n.ghAdminManage)),
            ],
          ),
        );
      },
    );
  }
}
