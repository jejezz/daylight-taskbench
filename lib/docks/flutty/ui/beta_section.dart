// Run 탭 아래의 "베타 설치 파일" 구역 — 이 컴퓨터용 설치 파일을 태그 없이 만든다 (beta/beta_plan.dart).

import 'package:flutter/material.dart';

import '../../../core/ui/command_text.dart';
import '../../../core/ui/step_status_icon.dart';
import '../../../explorer/native_files.dart';
import '../../../l10n/app_localizations.dart';
import '../../../settings/settings_dialog.dart';
import '../../../theme/app_theme.dart';
import '../../../ui/style/status_pill.dart';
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
      notes.add(Text(c.loading ? l10n.fdBetaReading : l10n.fdBetaNoVersion, style: c.loading ? small : error));
    } else {
      notes.add(SelectableText(l10n.fdBetaVersion(facts.version.full), style: theme.textTheme.labelLarge));
      final desktop = c.target == BetaTarget.desktop;
      if (!desktop && facts.androidDebugSigned) notes.add(Text(l10n.fdBetaApkDebugSigned, style: small));
      if (desktop && c.hostIsMac && plan != null && plan.blockers.isEmpty) {
        notes.add(
          Text(
            facts.signIdentity == null ? l10n.fdBetaUnsigned : l10n.fdBetaSignedWith(facts.signIdentity!),
            style: small,
          ),
        );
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
            TextButton.icon(
              onPressed: () async {
                await showSettingsDialog(context, initial: SettingsSection.tools);
                await c.refresh();
              },
              icon: const Icon(Icons.build_outlined, size: 16),
              label: Text(l10n.fdBetaOpenTools),
            ),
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
                if (c.target == BetaTarget.desktop && c.hostIsMac && facts?.signIdentity != null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: c.notarize,
                    onChanged: c.running ? null : (v) => c.setNotarize(v ?? false),
                    title: Text(l10n.fdBetaNotarize, style: small),
                  ),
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
        c.running
            ? OutlinedButton(onPressed: c.cancel, child: Text(l10n.fdHomeActionCancel))
            : FilledButton.tonalIcon(
                onPressed: plan != null && plan.runnable && !c.loading ? c.start : null,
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
