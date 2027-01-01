// Run 탭 아래의 "베타 설치 파일" 구역 — 이 컴퓨터용 설치 파일을 태그 없이 만든다 (beta/beta_plan.dart).

import 'dart:io';

import 'package:flutter/material.dart';

import '../../../core/ui/blocked_note.dart';
import '../../../core/ui/command_text.dart';
import '../../../core/ui/step_status_icon.dart';
import '../../../explorer/native_files.dart';
import '../../../l10n/app_localizations.dart';
import '../../../settings/settings_dialog.dart';
import '../../../theme/app_theme.dart';
import '../../../ui/style/status_pill.dart';
import '../../../workspace/workspace_scope.dart';
import '../beta/beta_controller.dart';
import '../beta/beta_plan.dart';
import 'check_text.dart';
import 'widgets.dart';

class BetaSection extends StatefulWidget {
  const BetaSection({super.key, required this.controller});

  final BetaController controller;

  @override
  State<BetaSection> createState() => _BetaSectionState();
}

class _BetaSectionState extends State<BetaSection> {
  @override
  void initState() {
    super.initState();
    widget.controller.show();
  }

  String _stepLabel(AppLocalizations l10n, BetaStepKind k) => switch (k) {
    BetaStepKind.build => l10n.fdBetaStepBuild,
    BetaStepKind.sign => l10n.fdBetaStepSign,
    BetaStepKind.copy => l10n.fdBetaStepCopy,
    BetaStepKind.image => l10n.fdBetaStepImage,
    BetaStepKind.notarize => l10n.fdBetaStepNotarize,
    BetaStepKind.staple => l10n.fdBetaStepStaple,
    BetaStepKind.installer => l10n.fdBetaStepInstaller,
    BetaStepKind.zip => l10n.fdBetaStepZip,
  };

  Widget _check(String label, bool value, ValueChanged<bool>? onChanged) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    dense: true,
    controlAffinity: ListTileControlAffinity.leading,
    value: value,
    onChanged: onChanged == null ? null : (v) => onChanged(v ?? false),
    title: Text(label, style: Theme.of(context).textTheme.bodySmall),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    final facts = c.facts;
    final plan = c.plan;
    final error = TextStyle(fontSize: 12, color: theme.colorScheme.error);

    final notes = <Widget>[];
    if (facts == null) {
      if (c.loading) {
        notes.add(Text(l10n.fdBetaReading, style: small));
      } else {
        final ws = WorkspaceScope.maybeOf(context);
        final dir = c.project?.path;
        notes.add(
          BlockedNote(
            l10n.fdBetaNoVersion,
            actions: [
              if (ws != null && ws.canOpenFiles && dir != null)
                BlockedAction(l10n.fdBetaOpenPubspec, () => ws.requestOpenFile('$dir${Platform.pathSeparator}pubspec.yaml')),
              BlockedAction(l10n.fdBetaUseFallbackVersion, c.acceptFallbackVersion),
            ],
          ),
        );
      }
    } else {
      notes.add(SelectableText(l10n.fdBetaVersion(facts.version.full), style: theme.textTheme.labelLarge));
      final desktop = c.target == BetaTarget.desktop;
      if (!desktop && facts.androidDebugSigned) notes.add(Text(l10n.fdBetaApkDebugSigned, style: small));
      if (desktop && c.hostIsMac && plan != null && plan.blockers.isEmpty) {
        notes.add(
          Text(
            facts.signIdentity == null
                ? l10n.fdBetaUnsigned
                : c.sign
                ? l10n.fdBetaSignedWith(facts.signIdentity!)
                : l10n.fdBetaSignSkipped,
            style: small,
          ),
        );
        // 서명했어도 공증하지 않으면 받는 사람이 겪을 일을 미리 알린다.
        if (facts.signIdentity != null && c.sign && !c.notarize) notes.add(Text(l10n.fdBetaNotNotarized, style: small));
      }
      if (desktop && c.hostIsWindows && facts.innoScript == null) notes.add(Text(l10n.fdBetaZipNote, style: small));
      for (final b in plan?.blockers ?? const <BetaBlocker>[]) {
        notes.add(
          Text(switch (b) {
            BetaBlocker.noAppName => l10n.fdBetaNoAppName,
            BetaBlocker.noInnoSetup => l10n.fdBetaNoInno,
          }, style: error),
        );
        if (b == BetaBlocker.noInnoSetup) {
          notes.add(
            BlockedActions([
              BlockedAction(l10n.fdBetaUseZip, () => c.setZip(true)),
              BlockedAction(l10n.fdBetaOpenTools, () async {
                await showSettingsDialog(context, initial: SettingsSection.tools);
                await c.refresh();
              }),
            ]),
          );
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          l10n.fdBetaTitle,
          trailing: IconButton(
            tooltip: l10n.fdBetaRefresh,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            onPressed: c.running || c.loading ? null : c.refresh,
          ),
        ),
        Text(l10n.fdBetaHelp, style: small),
        const SizedBox(height: AppSpacing.sm),
        // 이 컴퓨터의 데스크톱 앱과 Android를 둘 다 지원하는 프로젝트만 고른다.
        if (c.canChooseTarget) ...[
          SegmentedButton<BetaTarget>(
            segments: [
              ButtonSegment(
                value: BetaTarget.desktop,
                label: Text(c.hostIsMac ? l10n.fdBetaTargetMac : l10n.fdBetaTargetWindows),
              ),
              ButtonSegment(value: BetaTarget.android, label: Text(l10n.fdBetaTargetAndroid)),
            ],
            selected: {c.target},
            onSelectionChanged: c.running ? null : (s) => c.setTarget(s.first),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final n in notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: n,
                  ),
                if (c.target == BetaTarget.desktop && c.hostIsMac && facts?.signIdentity != null) ...[
                  _check(l10n.fdBetaSign, c.sign, c.running ? null : c.setSign),
                  // 서명하지 않은 앱은 공증할 수 없다.
                  _check(l10n.fdBetaNotarize, c.sign && c.notarize, c.running || !c.sign ? null : c.setNotarize),
                ],
                if (c.target == BetaTarget.desktop && c.hostIsWindows && facts?.innoScript != null)
                  _check(l10n.fdBetaZipInstead, c.zip, c.running ? null : c.setZip),
                if (plan != null && plan.steps.isNotEmpty) ...[
                  const Divider(height: AppSpacing.lg),
                  for (var i = 0; i < plan.steps.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: i == plan.steps.length - 1 ? 0 : AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: StepStatusIcon(i < c.statuses.length ? c.statuses[i] : null),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${i + 1}. ${_stepLabel(l10n, plan.steps[i].kind)}',
                                  style: theme.textTheme.labelLarge,
                                ),
                                CommandText(plan.steps[i].commandLine),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (c.blockedByOther) ...[
          BlockedNote(
            l10n.fdBusyBuild,
            actions: [if (c.stopElsewhere != null) BlockedAction(l10n.fdHomeActionStop, c.stopElsewhere)],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        c.running
            // 공증 중이면 설치 파일은 이미 있다 — 멈추는 것이 아니라 건너뛰는 것이다.
            ? OutlinedButton(
                onPressed: c.cancel,
                child: Text(c.notarizing ? l10n.fdBetaSkipNotarize : l10n.fdHomeActionCancel),
              )
            : FilledButton.tonalIcon(
                onPressed: plan != null && plan.runnable && !c.loading && !c.blockedByOther ? c.start : null,
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: Text(l10n.fdBetaAction),
              ),
        if (c.output != null && !c.running) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 16, color: toneColor(context, Tone.success)),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SelectableText('${l10n.fdBetaDone}: ${c.output!.split(RegExp(r'[\\/]')).last}', style: small),
              ),
              TextButton(onPressed: () => NativeFiles.reveal(c.output!), child: Text(l10n.fdBetaReveal)),
            ],
          ),
        ],
        if (c.canNotarizeOnly) ...[
          const SizedBox(height: AppSpacing.xs),
          BlockedNote(
            l10n.fdBetaNotNotarized,
            actions: [BlockedAction(l10n.fdBetaNotarizeOnly, c.blockedByOther ? null : c.notarizeOnly)],
          ),
        ],
        if (c.failure != null && !c.running)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: SelectableText(
              c.missingCommand != null
                  ? l10n.fdHintMissingCommand(c.missingCommand!)
                  : c.failure == BetaFailure.notary
                  ? l10n.fdBetaNotaryFailed
                  : c.hint != null
                  ? failureHintText(l10n, c.hint!)
                  : l10n.fdBetaFailed,
              style: error,
            ),
          ),
      ],
    );
  }
}
