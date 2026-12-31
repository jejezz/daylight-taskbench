// "원격 PC": Windows PC 를 켜고(WOL), 켜졌는지 보고, 원격 화면으로 붙는 공간.
// GitHub 관리처럼 셸 위에 덮는 화면이라 아래의 칸·터미널·실행 중인 빌드는 그대로 살아 있다.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/notice_banner.dart';
import '../../docks/branch/ui/widgets.dart' show EmptyState;
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../ui/style/status_pill.dart';
import '../remote_pc_controller.dart';
import '../remote_pc_settings.dart';
import 'remote_pc_dialog.dart';
import 'web_pane.dart';

/// 아래쪽에 보이는 웹 화면.
enum _Page { routerLan, routerWan, screen }

class RemotePcScreen extends StatefulWidget {
  const RemotePcScreen({super.key, required this.controller, this.embedWeb});

  final RemotePcController controller;

  /// 웹 화면을 창 안에 띄울지. 기본은 지원하는 OS(macOS)에서만.
  final bool? embedWeb;

  @override
  State<RemotePcScreen> createState() => _RemotePcScreenState();
}

class _RemotePcScreenState extends State<RemotePcScreen> {
  _Page? _page;

  /// 사용자가 직접 골랐으면 자동으로 바꾸지 않는다.
  bool _picked = false;

  RemotePcController get _pc => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pc.check();
      _pickRouter();
    });
  }

  /// 집 안 주소의 공유기가 답하면 그쪽, 아니면 밖에서 쓰는 주소로 연다.
  Future<void> _pickRouter() async {
    final s = _pc.settings;
    final hasLan = s.routerLan.isNotEmpty, hasWan = s.routerWan.isNotEmpty;
    final page = switch ((hasLan, hasWan)) {
      (true, true) => await _pc.routerIsLocal() ? _Page.routerLan : _Page.routerWan,
      (true, false) => _Page.routerLan,
      (false, true) => _Page.routerWan,
      _ => null,
    };
    if (mounted && !_picked) setState(() => _page = page);
  }

  Uri? _uriOf(_Page page) => switch (page) {
    _Page.routerLan => parseWebAddress(_pc.settings.routerLan),
    _Page.routerWan => parseWebAddress(_pc.settings.routerWan),
    _Page.screen => _pc.settings.host.isEmpty ? null : browserStreamUri(_pc.settings.host),
  };

  Future<void> _edit() async {
    final next = await showRemotePcDialog(context, _pc.settings);
    if (next == null) return;
    await _pc.save(next);
    if (!mounted) return;
    setState(() {
      _picked = false;
      _page = null;
    });
    await _pickRouter();
  }

  String _noticeText(AppLocalizations l10n, PcNotice notice) => switch (notice) {
    PcNotice.wakeSent => l10n.pcWakeSent,
    PcNotice.wakeFailed => l10n.pcWakeFailed(_pc.noticeDetail),
    PcNotice.wakeTimeout => l10n.pcWakeTimeout,
    PcNotice.appMissing => l10n.pcAppMissing(_pc.noticeDetail),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(
              listenable: _pc,
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 제목 표시줄과 이어지는 윗줄이라 앱 바와 같은 색이다 (title-bar.md §1).
                  Container(
                    color: theme.appBarTheme.backgroundColor,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                    child: Row(
                      children: [
                        Expanded(child: Text(l10n.pcTitle, style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
                        IconButton(tooltip: l10n.pcSettingsTitle, icon: const Icon(Icons.tune_rounded), onPressed: _edit),
                        IconButton(
                          tooltip: l10n.commonClose,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  if (_pc.settings.isEmpty)
                    Expanded(
                      child: EmptyState(
                        icon: Icons.desktop_windows_outlined,
                        title: l10n.pcEmpty,
                        message: l10n.pcEmptyHelp,
                        action: FilledButton(onPressed: _edit, child: Text(l10n.pcSetUp)),
                      ),
                    )
                  else ...[
                    if (_pc.notice case final n?) NoticeBanner(text: _noticeText(l10n, n), onClose: _pc.clearNotice),
                    _Controls(pc: _pc),
                    const Divider(height: 1),
                    _pages(l10n),
                    Expanded(child: _web(l10n)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pages(AppLocalizations l10n) {
    final labels = {
      _Page.routerLan: l10n.pcPageRouterLan,
      _Page.routerWan: l10n.pcPageRouterWan,
      _Page.screen: l10n.pcPageScreen,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final page in _Page.values)
            if (_uriOf(page) != null)
              ChoiceChip(
                selected: page == _page,
                showCheckmark: false,
                label: Text(labels[page]!),
                onSelected: (_) => setState(() {
                  _picked = true;
                  _page = page;
                }),
              ),
        ],
      ),
    );
  }

  Widget _web(AppLocalizations l10n) {
    final page = _page;
    final uri = page == null ? null : _uriOf(page);
    if (uri == null) return EmptyState(icon: Icons.web_rounded, title: l10n.pcNoPage);
    return WebPane(
      key: ValueKey(uri),
      uri: uri,
      store: _pc.store,
      embed: widget.embedWeb ?? Platform.isMacOS,
      exposed: page == _Page.routerWan && uri.isScheme('http'),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({required this.pc});

  final RemotePcController pc;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = pc.settings;
    final waking = pc.status == PcStatus.waking;
    final (tone, icon, label) = switch (pc.status) {
      PcStatus.on => (Tone.success, Icons.check_circle_outline_rounded, l10n.pcOn),
      PcStatus.waking => (Tone.primary, Icons.hourglass_top_rounded, l10n.pcWaking),
      PcStatus.checking => (Tone.neutral, Icons.sync_rounded, l10n.pcChecking),
      PcStatus.noAnswer => (Tone.neutral, Icons.power_off_rounded, l10n.pcNoAnswer),
      PcStatus.unknown => (Tone.neutral, Icons.help_outline_rounded, l10n.pcUnknown),
    };
    final other = RemoteApp.values.firstWhere((a) => a != s.app);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          StatusPill(
            label: label,
            tone: tone,
            icon: icon,
            tooltip: pc.status == PcStatus.noAnswer ? l10n.pcNoAnswerHelp : null,
          ),
          IconButton(
            tooltip: l10n.pcCheck,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            onPressed: s.host.isEmpty || waking || pc.status == PcStatus.checking ? null : pc.check,
          ),
          if (waking)
            OutlinedButton.icon(
              onPressed: pc.stopWaiting,
              icon: const Icon(Icons.stop_rounded, size: 18),
              label: Text(l10n.pcStopWaiting),
            )
          else
            Tooltip(
              message: s.mac.isEmpty ? l10n.pcWakeNeedsMac : l10n.pcWakeHelp,
              child: FilledButton.icon(
                onPressed: pc.canWake ? pc.wake : null,
                icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                label: Text(l10n.pcWake),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => pc.connect(s.app),
            icon: const Icon(Icons.desktop_windows_outlined, size: 18),
            label: Text(l10n.pcConnectWith(s.app.label)),
          ),
          TextButton(onPressed: () => pc.connect(other), child: Text(other.label)),
          FilterChip(
            selected: s.connectWhenOn,
            label: Text(l10n.pcConnectWhenOn),
            onSelected: s.host.isEmpty ? null : (v) => pc.save(s.copyWith(connectWhenOn: v)),
          ),
        ],
      ),
    );
  }
}
