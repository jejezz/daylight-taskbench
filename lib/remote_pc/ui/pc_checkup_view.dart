// 점검 단계: 고른 역할에 필요한 것 → 검사 결과 → 설치·설정 방법.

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
  const PcCheckupView({
    super.key,
    required this.pc,
    required this.onEdit,
    required this.onPair,
    required this.onConnect,
    required this.isMac,
  });

  final RemotePcController pc;
  final VoidCallback onEdit;
  final VoidCallback onPair;

  /// 연결 단계로. 점검으로 알 수 없는 것이 있어, 할 일이 남아 있어도 넘어갈 수 있다.
  final VoidCallback onConnect;
  final bool isMac;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final host = pc.role == PcRole.host;
    final checks = pc.checks;
    final missing = pc.missing;
    final busy = pc.checkingUp || pc.status == PcStatus.checking;
    final waiting = busy || checks.isEmpty;

    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (!host && pc.settings.isEmpty) ...[
              Text(l10n.pcEmpty, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.pcEmptyHelp, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
            ],
            Text(
              waiting
                  ? l10n.pcChecking
                  : missing > 0
                  ? l10n.pcCheckupMissing(missing)
                  : l10n.pcCheckupReady,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: waiting ? null : toneColor(context, missing > 0 ? Tone.danger : Tone.success),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                FilledButton(onPressed: onConnect, child: Text(l10n.pcToConnect)),
                FilledButton.tonal(onPressed: busy ? null : pc.check, child: Text(l10n.pcCheckupRun)),
              ],
            ),
            if (checks.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              if (host && pc.thisPc == null) ...[
                Text(l10n.pcHostNotHere, style: theme.textTheme.bodySmall),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(host ? l10n.pcNeedsRemoteHelp : l10n.pcNeedsLocalHelp, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.sm),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                  child: Column(
                    children: [
                      for (final c in checks)
                        // 결과가 바뀌면 펼침 상태도 새로 정한다.
                        _CheckTile(c, pc: pc, onEdit: onEdit, onPair: onPair, isMac: isMac, key: ValueKey((c.id, c.status))),
                    ],
                  ),
                ),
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
    final host = pc.role == PcRole.host;
    ({String title, String steps}) app(RemoteApp a) => (
      title: ok
          ? l10n.pcCkAppOk(a.label)
          : status == CheckStatus.fail
          ? l10n.pcCkAppFail(a.label)
          : l10n.pcCkAppOptional(a.label),
      steps: l10n.pcCkAppSteps,
    );
    return switch (check.id) {
      PcCheckId.host when !ok && host && pc.thisPc != null => (title: l10n.pcCkHostNoIp, steps: l10n.pcCkHostNoIpSteps),
      PcCheckId.host when status == CheckStatus.warn => (title: l10n.pcCkHostOther(s.host), steps: l10n.pcCkHostOtherSteps),
      PcCheckId.host when !ok && s.host.isNotEmpty => (title: l10n.pcCkHostSelf, steps: l10n.pcCkHostSelfSteps),
      PcCheckId.host => (title: ok ? l10n.pcCkHostOk(pc.hostIp) : l10n.pcCkHostFail, steps: l10n.pcCkHostSteps),
      PcCheckId.mac => (title: ok ? l10n.pcCkMacOk(pc.hostMac) : l10n.pcCkMacFail, steps: l10n.pcCkMacSteps),
      PcCheckId.answering => (title: ok ? l10n.pcCkOnOk : host ? l10n.pcCkOnInfo : l10n.pcCkOnClient, steps: l10n.pcCkOnSteps),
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
      PcCheckId.streamReach => (title: ok ? l10n.pcCkReachOk : l10n.pcCkReachFail, steps: l10n.pcCkReachSteps),
      PcCheckId.parsecHost => (title: l10n.pcCkParsecHost, steps: l10n.pcCkParsecHostSteps),
      PcCheckId.outside => (
        title: switch ((ok, pc.viaVpn)) {
          (true, true) => l10n.pcCkVpnOk,
          (true, _) => l10n.pcCkOutOk,
          (false, true) => l10n.pcCkVpnNoAnswer,
          (false, false) => l10n.pcCkVpnOff,
          (false, null) => l10n.pcCkOutInfo,
        },
        steps: l10n.pcCkOutSteps(isPrivateIPv4(s.host) ? s.host : '192.168.0.10'),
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
    if (check.status == CheckStatus.ok) {
      // 잘못 등록했을 수 있으므로 통과한 뒤에도 바꿀 수 있어야 한다. 원격 PC 자신의 주소는 읽은 값이라 바꾸지 않는다.
      final editable =
          (check.id == PcCheckId.host || check.id == PcCheckId.mac) && !(pc.role == PcRole.host && pc.thisPc != null);
      return Padding(
        padding: EdgeInsets.symmetric(vertical: editable ? 0 : 6),
        child: editable
            ? Row(children: [Expanded(child: row), TextButton(onPressed: onEdit, child: Text(l10n.pcCkChange))])
            : row,
      );
    }

    Widget link(Uri uri) => OutlinedButton.icon(
      onPressed: () => launchUrl(uri),
      icon: const Icon(Icons.open_in_new_rounded, size: 16),
      label: Text(l10n.pcCkDownload),
    );
    final edit = OutlinedButton(onPressed: onEdit, child: Text(l10n.pcSettingsTitle));
    Widget changeApp() => TextButton(onPressed: onEdit, child: Text(l10n.pcCkOpenApp));
    final (String? command, List<Widget> actions) = switch (check.id) {
      // 원격 PC 자신의 주소는 등록하는 것이 아니라 읽는 것이다.
      PcCheckId.host || PcCheckId.mac when pc.role == PcRole.host && pc.thisPc != null => (null, const <Widget>[]),
      PcCheckId.host => (
        null,
        [
          if (pc.role == PcRole.client)
            for (final known in pc.suggested)
              FilledButton(
                onPressed: () => pc.usePc(known),
                child: Text(l10n.pcCkUseKnown(known.name.isEmpty ? known.address : '${known.name} · ${known.address}')),
              ),
          OutlinedButton(onPressed: onEdit, child: Text(pc.settings.host.isEmpty ? l10n.pcSetUp : l10n.pcCkChange)),
          if (pc.role == PcRole.host) const _CopyScript(),
        ],
      ),
      PcCheckId.mac => (null, [edit]),
      PcCheckId.outside => (null, [link(wireGuardDownload), edit]),
      PcCheckId.answering || PcCheckId.streamReach || PcCheckId.network => (null, const <Widget>[]),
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
            onPressed: pc.status == PcStatus.on ? onPair : null,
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
        initiallyExpanded: check.status == CheckStatus.fail || check.id == PcCheckId.host,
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
