// 준비 점검: 원격 PC 와 이 컴퓨터에 필요한 것 → 검사 결과 → 설치·설정 방법.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/check_status.dart';
import '../../core/ui/check_status_icon.dart';
import '../../core/ui/command_text.dart';
import '../../core/ui/section_widgets.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../ui/style/status_pill.dart';
import '../pc_checkup.dart';
import '../remote_pc_controller.dart';
import '../remote_pc_settings.dart';
import '../this_pc.dart';

class PcCheckupView extends StatelessWidget {
  const PcCheckupView({super.key, required this.pc, required this.onEdit, required this.onPair, required this.isMac});

  final RemotePcController pc;
  final VoidCallback onEdit;
  final VoidCallback onPair;
  final bool isMac;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final checks = pc.checks;
    final missing = pc.missing;
    final busy = pc.checkingUp || pc.status == PcStatus.checking;

    Widget group(String title, String help, bool remote) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.lg),
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(help, style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpacing.sm),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: Column(
              children: [
                for (final c in checks)
                  if (c.id.onRemote == remote)
                    // 결과가 바뀌면 펼침 상태도 새로 정한다.
                    _CheckTile(c, pc: pc, onEdit: onEdit, onPair: onPair, isMac: isMac, key: ValueKey((c.id, c.status))),
              ],
            ),
          ),
        ),
      ],
    );

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (pc.settings.isEmpty) ...[
              Text(l10n.pcEmpty, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.pcEmptyHelp, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    busy || checks.isEmpty
                        ? l10n.pcChecking
                        : missing > 0
                        ? l10n.pcCheckupMissing(missing)
                        : l10n.pcCheckupReady,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: busy || checks.isEmpty ? null : toneColor(context, missing > 0 ? Tone.danger : Tone.success),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilledButton.tonal(onPressed: busy ? null : pc.check, child: Text(l10n.pcCheckupRun)),
              ],
            ),
            if (checks.isNotEmpty) ...[
              group(l10n.pcNeedsRemote, l10n.pcNeedsRemoteHelp, true),
              if (checks.any((c) => !c.id.onRemote))
                group(l10n.pcNeedsLocal, l10n.pcNeedsLocalHelp, false)
              else
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: Text(l10n.pcIsThisPc, style: theme.textTheme.bodySmall),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CheckTile extends StatelessWidget {
  const _CheckTile(this.check, {super.key, required this.pc, required this.onEdit, required this.onPair, required this.isMac});

  final PcCheck check;
  final RemotePcController pc;
  final VoidCallback onEdit;
  final VoidCallback onPair;
  final bool isMac;

  ({String title, String steps}) _text(AppLocalizations l10n) {
    final status = check.status;
    final ok = status == CheckStatus.ok;
    final s = pc.settings;
    ({String title, String steps}) app(RemoteApp a) => (
      title: ok
          ? l10n.pcCkAppOk(a.label)
          : status == CheckStatus.fail
          ? l10n.pcCkAppFail(a.label)
          : l10n.pcCkAppOptional(a.label),
      steps: l10n.pcCkAppSteps,
    );
    return switch (check.id) {
      PcCheckId.host => (title: ok ? l10n.pcCkHostOk(s.host.isEmpty ? s.wanHost : s.host) : l10n.pcCkHostFail, steps: l10n.pcCkHostSteps),
      PcCheckId.mac => (title: ok ? l10n.pcCkMacOk(s.mac) : l10n.pcCkMacFail, steps: l10n.pcCkMacSteps),
      PcCheckId.answering => (title: ok ? l10n.pcCkOnOk : l10n.pcCkOnInfo, steps: l10n.pcCkOnSteps),
      PcCheckId.streamHost => (
        title: ok
            ? l10n.pcCkStreamOk
            : status == CheckStatus.fail
            ? l10n.pcCkStreamFail
            : s.app == RemoteApp.moonlight
            ? l10n.pcCkStreamUnknown
            : l10n.pcCkStreamOptional,
        steps: l10n.pcCkStreamSteps,
      ),
      PcCheckId.parsecHost => (title: l10n.pcCkParsecHost, steps: l10n.pcCkParsecHostSteps),
      PcCheckId.outside => (
        title: ok
            ? l10n.pcCkOutOk(s.wanHost)
            : s.wanHost.isEmpty
            ? l10n.pcCkOutNone
            : l10n.pcCkOutInfo(s.wanHost),
        steps: l10n.pcCkOutSteps(s.host.isEmpty ? '192.168.0.10' : s.host),
      ),
      PcCheckId.wake => (
        title: switch (status) {
          CheckStatus.ok => l10n.pcCkWakeOk,
          CheckStatus.info => l10n.pcCkWake,
          _ => l10n.pcCkWakeProblems(
            [
              for (final p in pc.thisPc?.wakeProblems ?? const <WakeProblem>[])
                switch (p) {
                  WakeProblem.magicPacket => 'Wake on Magic Packet',
                  WakeProblem.deviceWake => l10n.pcCkWakeDevice,
                  WakeProblem.wireless => l10n.pcCkWakeWireless,
                  WakeProblem.fastStartup => l10n.pcCkWakeFast,
                },
            ].join(', '),
          ),
        },
        steps: status == CheckStatus.info ? l10n.pcCkWakeSteps : l10n.pcCkWakeSelfSteps,
      ),
      PcCheckId.moonlight => app(RemoteApp.moonlight),
      PcCheckId.pairing => (
        title: ok
            ? l10n.pcCkPairOk
            : status == CheckStatus.fail
            ? l10n.pcCkPairFail
            : l10n.pcCkPairInfo,
        steps: status != CheckStatus.fail
            ? l10n.pcCkPairSteps
            : isMac
            ? l10n.pcCkPairStart
            : l10n.pcCkPairStartManual,
      ),
      PcCheckId.parsec => app(RemoteApp.parsec),
      PcCheckId.network => (
        title: ok
            ? l10n.pcCkNetOk
            : status == CheckStatus.warn
            ? l10n.pcCkNetWarn
            : l10n.pcCkNetInfo,
        steps: l10n.pcCkNetSteps,
      ),
      PcCheckId.permission => (
        title: ok
            ? l10n.pcCkPermOk
            : status == CheckStatus.fail
            ? l10n.pcCkPermFail
            : l10n.pcCkPermInfo,
        steps: l10n.pcCkPermSteps,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final text = _text(l10n);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: CheckStatusIcon(check.status)),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text.title, style: theme.textTheme.bodyMedium)),
      ],
    );
    if (check.status == CheckStatus.ok) return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: row);

    Widget link(Uri uri) => OutlinedButton.icon(
      onPressed: () => launchUrl(uri),
      icon: const Icon(Icons.open_in_new_rounded, size: 16),
      label: Text(l10n.pcCkDownload),
    );
    final me = pc.canRegisterThisPc ? pc.thisPc : null;
    final registerThis = [
      if (me != null) FilledButton(onPressed: pc.registerThisPc, child: Text(l10n.pcRegisterThis(me.ip))),
    ];
    final edit = OutlinedButton(onPressed: onEdit, child: Text(l10n.pcSettingsTitle));
    Widget changeApp() => TextButton(onPressed: onEdit, child: Text(l10n.pcCkOpenApp));
    final (String? command, List<Widget> actions) = switch (check.id) {
      PcCheckId.host => (
        null,
        [
          ...registerThis,
          if (me == null) FilledButton(onPressed: onEdit, child: Text(l10n.pcSetUp)) else edit,
          const _CopyScript(),
        ],
      ),
      PcCheckId.mac => (null, [...registerThis, edit]),
      PcCheckId.outside => (null, [edit]),
      PcCheckId.answering || PcCheckId.network => (null, const <Widget>[]),
      PcCheckId.permission => (
        null,
        [OutlinedButton(onPressed: () => launchUrl(localNetworkSettings), child: Text(l10n.pcCkOpenPermission))],
      ),
      PcCheckId.streamHost => (null, [link(vibepolloDownload)]),
      PcCheckId.parsecHost => (parsecHostCommand, [link(downloadPage(RemoteApp.parsec))]),
      PcCheckId.wake => (null, const [_CopyScript()]),
      // Moonlight 의 페어링 상태를 읽을 수 있는 곳에서만 끝난 것을 알 수 있다.
      PcCheckId.pairing when check.status == CheckStatus.fail => (
        null,
        [
          FilledButton(
            onPressed: pc.status == PcStatus.on && !pc.away ? onPair : null,
            child: Text(l10n.pcCkPairStartButton),
          ),
        ],
      ),
      PcCheckId.pairing => (
        null,
        [
          FilledButton(onPressed: () => pc.openApp(RemoteApp.moonlight), child: Text(l10n.pcCkPairOpenApp)),
          if (pc.settings.host.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => launchUrl(pinPage(pc.settings.host)),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: Text(l10n.pcCkPairOpenPin),
            ),
        ],
      ),
      PcCheckId.moonlight || PcCheckId.parsec => () {
        final app = check.id == PcCheckId.moonlight ? RemoteApp.moonlight : RemoteApp.parsec;
        return (
          installCommand(app, isMac: isMac),
          [link(downloadPage(app)), if (check.status == CheckStatus.fail) changeApp()],
        );
      }(),
    };
    return Theme(
      data: theme.copyWith(dividerColor: theme.dividerColor.withValues(alpha: 0)),
      child: ExpansionTile(
        // 꼭 해야 하는 것은 방법까지 바로 보인다.
        initiallyExpanded: check.status == CheckStatus.fail,
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(left: 24, bottom: AppSpacing.sm),
        expandedAlignment: Alignment.centerLeft,
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        dense: true,
        title: row,
        children: [
          StepsBox(text.steps),
          if (command != null) ...[const SizedBox(height: AppSpacing.sm), CommandText(command)],
          if (actions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: actions),
          ],
        ],
      ),
    );
  }
}

/// PC 의 PowerShell 에 붙여 넣을 점검 명령을 복사한다.
class _CopyScript extends StatefulWidget {
  const _CopyScript();

  @override
  State<_CopyScript> createState() => _CopyScriptState();
}

class _CopyScriptState extends State<_CopyScript> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton.icon(
      onPressed: () {
        unawaited(Clipboard.setData(const ClipboardData(text: windowsCheckScript)));
        setState(() => _copied = true);
      },
      icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 16),
      label: Text(_copied ? l10n.pcCkCopied : l10n.pcCkCopyScript),
    );
  }
}
