// "GitHub 관리": 저장소를 열지 않아도 쓰는, 설정처럼 따로 여는 공간 (docs/GITHUB_USAGE.md §3.1).
// 셸 위에 덮는 화면이라 아래의 칸·터미널·실행 중인 빌드는 그대로 살아 있다.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../docks/branch/repo/environment.dart';
import '../../docks/branch/ui/widgets.dart' show EmptyState;
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../usage_store.dart';
import 'repo_dialogs.dart';
import 'repos_section.dart';
import 'storage_section.dart';

/// 구역 목록의 폭.
const double _railWidth = 160;

class GithubAdminScreen extends StatefulWidget {
  const GithubAdminScreen({
    super.key,
    required this.store,
    required this.environment,
    this.onLogin,
    this.focusRepo,
  });

  /// 이 저장소(`owner/name`)만 걸러서 연다 (원격 탭의 `관리`).
  final String? focusRepo;

  final UsageStore store;

  /// gh 를 쓸 수 있는지. 로그인하면 바뀌므로 볼 때마다 읽는다.
  final EnvironmentStatus Function() environment;

  /// 로그인 시트를 연다.
  final Future<void> Function(BuildContext context)? onLogin;

  @override
  State<GithubAdminScreen> createState() => _GithubAdminScreenState();
}

class _GithubAdminScreenState extends State<GithubAdminScreen> {
  /// 0 저장 공간, 1 저장소.
  int _section = 0;

  @override
  void initState() {
    super.initState();
    _loadOnce();
    // 지난번에 archive 를 해제해 둔 채 끝난 저장소가 있으면 먼저 묻는다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.environment().ghReady && widget.store.pendingRearchive.isNotEmpty) {
        showRearchiveDialog(context, store: widget.store);
      }
    });
  }

  void _loadOnce() {
    final store = widget.store;
    if (widget.environment().ghReady && store.updatedAt == null && !store.loading) {
      // 첫 프레임 뒤에 — 알림이 빌드 중에 가지 않게.
      WidgetsBinding.instance.addPostFrameCallback((_) => store.refresh());
    }
  }

  Future<void> _login() async {
    await widget.onLogin?.call(context);
    if (!mounted) return;
    setState(() {});
    _loadOnce();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final env = widget.environment();
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: widget.store,
              builder: (context, _) {
                final store = widget.store;
                return Column(
                  children: [
                    // 제목 표시줄과 이어지는 윗줄이라 앱 바와 같은 색이다 (title-bar.md §1).
                    Container(
                      color: theme.appBarTheme.backgroundColor,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                      child: Row(
                        children: [
                          Expanded(child: Text(l10n.ghAdminTitle, style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
                          if (store.updatedAt case final t?)
                            Text(l10n.ghAdminUpdatedAt(TimeOfDay.fromDateTime(t).format(context)), style: theme.textTheme.bodySmall),
                          const SizedBox(width: AppSpacing.sm),
                          if (store.loading)
                            IconButton(
                              tooltip: l10n.ghAdminStop,
                              icon: const Icon(Icons.stop_circle_outlined),
                              onPressed: store.cancel,
                            )
                          else
                            IconButton(
                              tooltip: l10n.refreshTooltip,
                              icon: const Icon(Icons.refresh_rounded),
                              onPressed: env.ghReady ? store.refresh : null,
                            ),
                          IconButton(
                            tooltip: l10n.commonClose,
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            width: _railWidth,
                            child: ListView(
                              children: [
                                for (final (i, icon, label) in [
                                  (0, Icons.data_usage_rounded, l10n.ghAdminStorage),
                                  (1, Icons.inventory_2_outlined, l10n.ghAdminRepos),
                                ])
                                  _RailTile(icon: icon, label: label, selected: i == _section, onTap: () => setState(() => _section = i)),
                              ],
                            ),
                          ),
                          const VerticalDivider(width: 1),
                          Expanded(
                            child: env.ghReady
                                // 구역을 오가도 고른 것과 걸러내기가 남는다.
                                ? IndexedStack(
                                    index: _section,
                                    children: [
                                      StorageSection(store: store, focusRepo: widget.focusRepo),
                                      ReposSection(store: store),
                                    ],
                                  )
                                : Center(
                                    child: EmptyState(
                                      icon: Icons.lock_outline_rounded,
                                      title: env.hasGh ? l10n.ghAdminNeedLogin : l10n.ghAdminNeedGh,
                                      action: env.hasGh && widget.onLogin != null
                                          ? FilledButton(onPressed: _login, child: Text(l10n.ghAdminLogin))
                                          : null,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// 구역 하나 — 고른 것은 설정 창과 같이 왼쪽 굵은 선으로 표시한다.
class _RailTile extends StatelessWidget {
  const _RailTile({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 3)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}
