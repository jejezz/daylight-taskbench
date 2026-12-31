// "원격 연결": 이 컴퓨터의 역할(원격 PC · 접속하는 PC)을 고르면, 그 역할의 점검 → 연결만 보인다.
// GitHub 관리처럼 셸 위에 덮는 화면이라 아래의 칸·터미널·실행 중인 빌드는 그대로 살아 있다.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

import '../../core/ui/command_text.dart';
import '../../core/ui/cover_back_button.dart';
import '../../core/ui/notice_banner.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../ui/style/status_pill.dart';
import '../pc_checkup.dart';
import '../pin_pairing.dart';
import '../remote_pc_controller.dart';
import '../remote_pc_settings.dart';
import 'pc_checkup_view.dart';
import 'remote_pc_dialog.dart';
import 'web_pane.dart';

enum _Step { check, connect }

/// 연결 단계 아래쪽에 보이는 웹 화면.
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
  _Step _step = _Step.check;
  _Page? _page;

  /// 사용자가 직접 단계나 화면을 골랐으면 자동으로 바꾸지 않는다.
  bool _stepPicked = false, _pagePicked = false;

  /// 역할을 다시 고르는 중.
  bool _choosing = false;

  RemotePcController get _pc => widget.controller;
  bool get _embed => widget.embedWeb ?? Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    // 역할을 고른 적이 있으면 바로 그 역할의 점검부터 한다.
    if (_pc.role case final role?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _start(role));
    }
  }

  void _choose(PcRole role) {
    final same = role == _pc.role;
    setState(() {
      _choosing = false;
      if (same) return;
      _step = _Step.check;
      _page = null;
      _stepPicked = _pagePicked = false;
    });
    if (!same) _start(role);
  }

  /// 점검부터 하고, 빠진 것이 없으면 연결 단계로 넘어간다.
  Future<void> _start(PcRole role) async {
    await _pc.chooseRole(role);
    if (!mounted || _stepPicked || _pc.role != role) return;
    if (_pc.checks.isNotEmpty && _pc.missing == 0) _go(_Step.connect);
  }

  void _pickStep(_Step step) {
    _stepPicked = true;
    _go(step);
  }

  void _go(_Step step) {
    setState(() => _step = step);
    if (step == _Step.connect && _pc.role == PcRole.client && !_pagePicked) _pickRouter();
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
    if (mounted && !_pagePicked) setState(() => _page = page);
  }

  Uri? _uriOf(_Page page) => switch (page) {
    _Page.routerLan => parseWebAddress(_pc.settings.routerLan),
    _Page.routerWan => parseWebAddress(_pc.settings.routerWan),
    _Page.screen => _pc.settings.host.isEmpty ? null : browserStreamUri(_pc.settings.host),
  };

  Future<void> _edit() async {
    final next = await showRemotePcDialog(context, _pc.settings, findPcs: _pc.findPcs);
    if (next == null) return;
    await _pc.save(next);
  }

  String _noticeText(AppLocalizations l10n, PcNotice notice) => switch (notice) {
    PcNotice.wakeSent => l10n.pcWakeSent,
    PcNotice.wakeFailed => l10n.pcWakeFailed(_pc.noticeDetail),
    PcNotice.wakeTimeout => l10n.pcWakeTimeout,
    PcNotice.appMissing => l10n.pcAppMissing(_pc.noticeDetail),
    PcNotice.notPaired => l10n.pcNotPaired,
    PcNotice.paired => l10n.pcPaired,
    PcNotice.pairFailed => l10n.pcPairFailed,
    PcNotice.moonlightOpen => l10n.pcMoonlightOpen,
    PcNotice.moonlightSettings => l10n.pcMoonlightSettingsOpen,
    PcNotice.alreadyOpen => l10n.pcAlreadyOpen,
    PcNotice.saveFailed => l10n.pcSaveFailed(_pc.noticeDetail),
  };

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: ListenableBuilder(listenable: _pc, builder: (context, _) => _content(context)),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final role = _choosing ? null : _pc.role;
    final title = switch (role) {
      null => l10n.pcTitle,
      PcRole.host => '${l10n.pcTitle} · ${l10n.pcRoleHost}',
      PcRole.client => '${l10n.pcTitle} · ${l10n.pcRoleClient}',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 제목 표시줄과 이어지는 윗줄이라 앱 바와 같은 색이다 (title-bar.md §1).
        Container(
          color: theme.appBarTheme.backgroundColor,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
          child: Row(
            children: [
              const CoverBackButton(),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(title, style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
              if (role != null)
                IconButton(tooltip: l10n.pcSettingsTitle, icon: const Icon(Icons.tune_rounded), onPressed: _edit),
            ],
          ),
        ),
        const Divider(height: 1),
        if (role == null)
          Expanded(child: _RolePicker(current: _pc.role, onPick: _choose))
        else ...[
          if (_pc.notice case final n?) NoticeBanner(text: _noticeText(l10n, n), onClose: _pc.clearNotice),
          _steps(l10n),
          const Divider(height: 1),
          Expanded(
            child: switch ((_step, role)) {
              (_Step.check, _) => _check(role),
              (_Step.connect, PcRole.host) => _HostConnect(pc: _pc, onEdit: _edit),
              (_Step.connect, PcRole.client) => _connect(l10n),
            },
          ),
        ],
      ],
    );
  }

  Widget _steps(AppLocalizations l10n) {
    final missing = _pc.missing;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (step, label) in [
            (_Step.check, missing > 0 ? l10n.pcPageCheckupMissing(missing) : l10n.pcPageCheckup),
            (_Step.connect, l10n.pcStepConnect),
          ])
            ChoiceChip(
              selected: step == _step,
              showCheckmark: false,
              label: Text(label),
              onSelected: (_) => _pickStep(step),
            ),
          TextButton.icon(
            onPressed: () => setState(() => _choosing = true),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(l10n.pcRoleChange),
          ),
        ],
      ),
    );
  }

  /// 점검 단계. 페어링하는 동안에는 그 자리에 PIN 입력 화면을 보인다.
  Widget _check(PcRole role) {
    final pin = _pc.pairingPin;
    if (role == PcRole.host || pin == null) {
      return PcCheckupView(
        pc: _pc,
        onEdit: _edit,
        onPair: () {
          _stepPicked = true;
          _pc.startPairing();
        },
        onConnect: () => _pickStep(_Step.connect),
        isMac: Platform.isMacOS,
      );
    }
    final uri = pinPage(_pc.settings.host);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PairingBar(pin: pin, onCancel: _pc.cancelPairing, page: _embed ? null : uri),
        Expanded(child: _web(uri, script: fillPinScript(pin, thisComputerName()))),
      ],
    );
  }

  Widget _web(Uri uri, {bool exposed = false, String? script}) =>
      WebPane(key: ValueKey(uri), uri: uri, store: _pc.store, embed: _embed, exposed: exposed, script: script);

  /// 접속하는 PC 의 연결 단계: 켜기·접속과 공유기·PC 화면.
  Widget _connect(AppLocalizations l10n) {
    if (_pc.settings.isEmpty) return _NotRegistered(onEdit: _edit);
    final page = _page;
    final uri = page == null ? null : _uriOf(page);
    final pages = [
      for (final (p, label) in [
        (_Page.routerLan, l10n.pcPageRouterLan),
        (_Page.routerWan, l10n.pcPageRouterWan),
        (_Page.screen, l10n.pcPageScreen),
      ])
        if (_uriOf(p) != null)
          ChoiceChip(
            selected: p == page,
            showCheckmark: false,
            label: Text(label),
            onSelected: (_) => setState(() {
              _pagePicked = true;
              _page = p;
            }),
          ),
    ];
    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 좁고 낮은 창에서는 단추 줄이 스크롤되고, 아래 화면의 자리를 남긴다.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: box.maxHeight * 0.6),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Controls(pc: _pc),
                  if (pages.isNotEmpty) ...[
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                      child: Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.xs, children: pages),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: uri == null
                ? SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(l10n.pcConnectHelp, style: Theme.of(context).textTheme.bodySmall),
                  )
                : _web(uri, exposed: page == _Page.routerWan && uri.isScheme('http') && !isPrivateIPv4(uri.host)),
          ),
        ],
      ),
    );
  }
}

/// 처음에 보이는 화면: 이 컴퓨터의 역할 하나를 고른다.
class _RolePicker extends StatelessWidget {
  const _RolePicker({required this.current, required this.onPick});

  final PcRole? current;
  final ValueChanged<PcRole> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(l10n.pcRolePick, style: theme.textTheme.titleMedium),
            for (final (role, icon, title, help) in [
              (PcRole.host, Icons.desktop_windows_outlined, l10n.pcRoleHost, l10n.pcRoleHostHelp),
              (PcRole.client, Icons.laptop_rounded, l10n.pcRoleClient, l10n.pcRoleClientHelp),
            ]) ...[
              const SizedBox(height: AppSpacing.md),
              Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(AppSpacing.lg),
                  selected: role == current,
                  leading: Icon(icon),
                  title: Text(title),
                  subtitle: Text(help),
                  trailing: Icon(role == current ? Icons.check_rounded : Icons.chevron_right_rounded),
                  onTap: () => onPick(role),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotRegistered extends StatelessWidget {
  const _NotRegistered({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.pcEmpty, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.pcEmptyHelp, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          FilledButton(onPressed: onEdit, child: Text(l10n.pcSetUp)),
        ],
      ),
    );
  }
}

/// 원격 PC 의 연결 단계: 접속하는 쪽에 알려 줄 주소와 PIN 입력 화면.
class _HostConnect extends StatelessWidget {
  const _HostConnect({required this.pc, required this.onEdit});

  final RemotePcController pc;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final here = pc.thisPc != null;
    if (!here && pc.hostIp.isEmpty) return _NotRegistered(onEdit: onEdit);
    Widget address(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(width: 48, child: Text(label, style: theme.textTheme.bodySmall)),
          Expanded(child: CommandText(value)),
        ],
      ),
    );
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(l10n.pcHostWait, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.pcHostAddress, style: theme.textTheme.bodyMedium),
            if (pc.hostIp.isNotEmpty) address('IP', pc.hostIp) else Text(l10n.pcCkHostNoIp, style: theme.textTheme.bodySmall),
            if (pc.hostMac.isNotEmpty) address('MAC', pc.hostMac),
            const SizedBox(height: AppSpacing.lg),
            if (pc.settings.app == RemoteApp.moonlight) ...[
              Text(l10n.pcHostPin, style: theme.textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: () => launchUrl(pinPage(here ? 'localhost' : pc.hostIp)),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(l10n.pcCkPairOpenPin),
                ),
              ),
            ] else
              Text(l10n.pcHostParsec, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.pcHostReady, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// 페어링하는 동안 위에 남는 줄: PIN 과 지금 할 일.
class _PairingBar extends StatelessWidget {
  const _PairingBar({required this.pin, required this.onCancel, required this.page});

  final String pin;
  final VoidCallback onCancel;

  /// 창 안에 띄울 수 없어 브라우저로 열 PIN 화면. 창 안에 떠 있으면 null.
  final Uri? page;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Column(
            children: [
              Text('PIN', style: theme.textTheme.bodySmall),
              SelectableText(pin, style: theme.textTheme.headlineSmall),
            ],
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Text(page == null ? l10n.pcPairingNow : l10n.pcPairingManual, style: theme.textTheme.bodyMedium),
          ),
          if (page case final page?) ...[
            const SizedBox(width: AppSpacing.sm),
            FilledButton(onPressed: () => launchUrl(page), child: Text(l10n.pcCkPairOpenPin)),
          ],
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton(onPressed: onCancel, child: Text(l10n.commonCancel)),
        ],
      ),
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
          if (s.app == RemoteApp.moonlight)
            Tooltip(
              message: l10n.pcMoonlightSettingsHelp,
              child: OutlinedButton.icon(
                onPressed: pc.openMoonlightSettings,
                icon: const Icon(Icons.display_settings_rounded, size: 18),
                label: Text(l10n.pcMoonlightSettings),
              ),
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
