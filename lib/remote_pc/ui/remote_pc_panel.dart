// "원격 연결": 이 컴퓨터의 역할(원격 PC · 접속하는 PC)을 고르면, 그 역할의 점검 → 연결만 보인다.
// 사이드바의 패널이다. 공유기와 PC 화면 같은 웹 화면은 패널에 좁으므로 창 전체를 덮어 연다 (remote_web_screen.dart).

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/ui/command_text.dart';
import '../../core/ui/notice_banner.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../ui/shell/panels/panel_header.dart';
import '../../ui/style/status_pill.dart';
import '../pc_checkup.dart';
import '../pin_pairing.dart';
import '../remote_pc_controller.dart';
import '../remote_pc_settings.dart';
import 'pairing_bar.dart';
import 'pc_checkup_view.dart';
import 'remote_pc_dialog.dart';
import 'remote_web_screen.dart';
import 'web_pane.dart';

enum _Step { check, connect }

/// 연결 단계에서 여는 웹 화면.
enum _Page { routerLan, routerWan, screen }

class RemotePcPanel extends StatefulWidget {
  const RemotePcPanel({
    super.key,
    required this.controller,
    required this.active,
    required this.onOpenCover,
    this.onClose,
    this.embedWeb,
    this.openUrl = launchUrl,
  });

  final RemotePcController controller;

  /// 지금 보이는 패널인가. 숨어 있다가 다시 보이면 켜졌는지 새로 확인한다.
  final bool active;

  /// 창 전체를 덮는 화면을 연다.
  final void Function(WidgetBuilder builder) onOpenCover;

  /// 머리줄의 닫기. 돌아갈 패널이 없는 시작 화면에서만 넘긴다.
  final VoidCallback? onClose;

  /// 웹 화면을 창 안에 띄울지. 기본은 지원하는 OS(macOS)에서만이고, 아니면 [openUrl]로 브라우저에서 연다.
  final bool? embedWeb;
  final Future<bool> Function(Uri uri) openUrl;

  @override
  State<RemotePcPanel> createState() => _RemotePcPanelState();
}

class _RemotePcPanelState extends State<RemotePcPanel> {
  _Step _step = _Step.check;

  /// 지금 있는 곳에서 열리는 공유기 주소. 그 단추를 도드라지게 보인다.
  _Page? _router;

  /// 사용자가 직접 단계를 골랐으면 자동으로 바꾸지 않는다.
  bool _stepPicked = false;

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

  @override
  void didUpdateWidget(RemotePcPanel old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && _pc.role != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_pc.check());
      });
    }
  }

  void _choose(PcRole role) {
    final same = role == _pc.role;
    setState(() {
      _choosing = false;
      if (same) return;
      _step = _Step.check;
      _router = null;
      _stepPicked = false;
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
    if (step == _Step.connect && _pc.role == PcRole.client) _pickRouter();
  }

  /// 집 안 주소의 공유기가 답하면 그쪽, 아니면 밖에서 쓰는 주소를 권한다.
  Future<void> _pickRouter() async {
    final s = _pc.settings;
    final hasLan = s.routerLan.isNotEmpty, hasWan = s.routerWan.isNotEmpty;
    final page = switch ((hasLan, hasWan)) {
      (true, true) => await _pc.routerIsLocal() ? _Page.routerLan : _Page.routerWan,
      (true, false) => _Page.routerLan,
      (false, true) => _Page.routerWan,
      _ => null,
    };
    if (mounted) setState(() => _router = page);
  }

  Uri? _uriOf(_Page page) => switch (page) {
    _Page.routerLan => parseWebAddress(_pc.settings.routerLan),
    _Page.routerWan => parseWebAddress(_pc.settings.routerWan),
    _Page.screen => _pc.settings.host.isEmpty ? null : browserStreamUri(_pc.settings.host),
  };

  String _label(AppLocalizations l10n, _Page page) => switch (page) {
    _Page.routerLan => l10n.pcPageRouterLan,
    _Page.routerWan => l10n.pcPageRouterWan,
    _Page.screen => l10n.pcPageScreen,
  };

  /// 인터넷을 암호화 없이 지나는 주소인가.
  bool _exposed(_Page page, Uri uri) => page == _Page.routerWan && uri.isScheme('http') && !isPrivateIPv4(uri.host);

  void _openPage(_Page page, Uri uri) {
    if (!_embed) {
      unawaited(widget.openUrl(uri));
      return;
    }
    final title = _label(AppLocalizations.of(context), page);
    widget.onOpenCover(
      (_) => RemoteWebScreen(title: title, page: WebPane(uri: uri, store: _pc.store, exposed: _exposed(page, uri))),
    );
  }

  /// PIN 입력 화면을 연다. 창 안에 띄우면 번호가 저절로 채워진다.
  void _openPairing() {
    final pin = _pc.pairingPin;
    if (!mounted || pin == null) return;
    final uri = pinPage(_pc.settings.host);
    if (!_embed) {
      unawaited(widget.openUrl(uri));
      return;
    }
    final title = AppLocalizations.of(context).pcCkPairOpenPin;
    widget.onOpenCover(
      (_) => RemotePairingScreen(
        pc: _pc,
        title: title,
        page: WebPane(uri: uri, store: _pc.store, script: fillPinScript(pin, thisComputerName())),
      ),
    );
  }

  Future<void> _edit() async {
    final next = await showRemotePcDialog(context, _pc.settings, findPcs: _pc.findPcs);
    if (next == null) return;
    await _pc.save(next);
    if (mounted && _step == _Step.connect) await _pickRouter();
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
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _pc, builder: (context, _) => _content(context));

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
        PanelHeader(
          children: [
            Icon(Icons.desktop_windows_outlined, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall)),
            if (role != null)
              IconButton(
                tooltip: l10n.pcSettingsTitle,
                style: panelHeaderButtonStyle,
                iconSize: 18,
                icon: const Icon(Icons.tune_rounded),
                onPressed: _edit,
              ),
            if (widget.onClose case final close?) PanelCloseButton(onPressed: close),
          ],
        ),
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

  /// 점검 단계. 페어링하는 동안에는 그 자리에 PIN 과 할 일을 보인다.
  Widget _check(PcRole role) {
    final pin = _pc.pairingPin;
    if (role == PcRole.host || pin == null) {
      return PcCheckupView(
        pc: _pc,
        onEdit: _edit,
        onPair: () {
          _stepPicked = true;
          // 창 안에 띄울 수 없으면 안내를 먼저 읽고 단추로 연다.
          unawaited(_pc.startPairing(onStarted: _embed ? _openPairing : null));
        },
        onConnect: () => _pickStep(_Step.connect),
        isMac: Platform.isMacOS,
      );
    }
    return SingleChildScrollView(child: PairingBar(pin: pin, onCancel: _pc.cancelPairing, onOpenPage: _openPairing));
  }

  /// 접속하는 PC 의 연결 단계: 켜기·접속과, 공유기·PC 화면을 여는 단추.
  Widget _connect(AppLocalizations l10n) {
    if (_pc.settings.isEmpty) return _NotRegistered(onEdit: _edit);
    final pages = [
      for (final page in _Page.values)
        if (_uriOf(page) case final uri?) (page: page, uri: uri),
    ];
    Widget button(_Page page, Uri uri) {
      const icon = Icon(Icons.open_in_new_rounded, size: 16);
      final label = Text(_label(l10n, page));
      void open() => _openPage(page, uri);
      return page == _router
          ? FilledButton.tonalIcon(onPressed: open, icon: icon, label: label)
          : OutlinedButton.icon(onPressed: open, icon: icon, label: label);
    }

    return ListView(
      children: [
        _Controls(pc: _pc),
        if (pages.isNotEmpty) ...[
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final p in pages)
                  if (_exposed(p.page, p.uri))
                    // 브라우저로 바로 열기도 하므로 열기 전에 알린다. 줄이 바뀌어도 어느 단추의 경고인지 보이게 묶는다.
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        button(p.page, p.uri),
                        StatusPill(
                          label: l10n.pcPlainHttp,
                          tone: Tone.warning,
                          icon: Icons.lock_open_rounded,
                          tooltip: l10n.pcPlainHttpWarning,
                        ),
                      ],
                    )
                  else
                    button(p.page, p.uri),
              ],
            ),
          ),
        ],
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(l10n.pcConnectHelp, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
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
