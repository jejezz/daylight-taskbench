// Run 탭 아래의 "베타 설치 파일" 구역 — 이 컴퓨터용 설치 파일을 태그 없이 만든다 (beta/beta_plan.dart).

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  const BetaSection({super.key, required this.controller, this.compact = false});

  /// 만들기 위저드에서: 단계 이름만 보여 [만들기]가 바로 보이게 한다. 명령은 Runner와 출력에 있다.
  final bool compact;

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

  /// 지난번 번호와 그 뒤로 생긴 커밋 — 이번 번호가 왜 그 번호인지.
  String? _lastNumber(AppLocalizations l10n, BetaFacts f) {
    final last = f.last;
    if (last == null || f.number == null) return null;
    final since = f.commitsSinceLast;
    if (since == 0 && last.number == f.number) return l10n.fdBetaNumberSame(last.number);
    return since == null || since == 0 ? l10n.fdBetaNumberLastOnly(last.number) : l10n.fdBetaNumberLast(last.number, since);
  }

  Future<void> _editNumber(int current) async {
    final n = await showDialog<int>(context: context, builder: (_) => _NumberDialog(current: current));
    if (n != null) await widget.controller.setNumber(n);
  }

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
      final number = facts.number;
      notes.add(
        Row(
          children: [
            Expanded(child: SelectableText(l10n.fdBetaVersion(facts.version.full), style: theme.textTheme.labelLarge)),
            if (number != null)
              IconButton(
                tooltip: l10n.fdBetaNumberEdit,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.edit_outlined, size: 16),
                onPressed: c.running || c.loading ? null : () => _editNumber(number),
              ),
          ],
        ),
      );
      final last = _lastNumber(l10n, facts);
      if (last != null) notes.add(Text(last, style: small));
      if (facts.dirty) notes.add(Text(l10n.fdBetaDirty, style: small));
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

    final steps = c.shownSteps;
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
                if (c.canChoosePreset) ...[
                  const SizedBox(height: AppSpacing.xs),
                  SegmentedButton<BetaPreset>(
                    emptySelectionAllowed: true,
                    segments: [
                      ButtonSegment(value: BetaPreset.quick, label: Text(l10n.fdBetaPresetQuick)),
                      ButtonSegment(value: BetaPreset.share, label: Text(l10n.fdBetaPresetShare)),
                    ],
                    selected: {?c.preset},
                    onSelectionChanged: c.running ? null : (s) => s.isEmpty ? null : c.setPreset(s.first),
                  ),
                ],
                if (c.target == BetaTarget.desktop && c.hostIsMac && facts?.signIdentity != null) ...[
                  _check(l10n.fdBetaSign, c.sign, c.running ? null : c.setSign),
                  // 서명하지 않은 앱은 공증할 수 없다.
                  _check(l10n.fdBetaNotarize, c.sign && c.notarize, c.running || !c.sign ? null : c.setNotarize),
                ],
                if (c.target == BetaTarget.desktop && c.hostIsWindows && facts?.innoScript != null)
                  _check(l10n.fdBetaZipInstead, c.zip, c.running ? null : c.setZip),
                if (c.canReuseBuild) _check(l10n.fdBetaReuse, c.reuseBuild, c.running ? null : c.setReuseBuild),
                if (steps.isNotEmpty) ...[
                  const Divider(height: AppSpacing.lg),
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : (widget.compact ? AppSpacing.xs : AppSpacing.md)),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: StepStatusIcon(c.statuses.length == steps.length ? c.statuses[i] : null),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${i + 1}. ${_stepLabel(l10n, steps[i].kind)}',
                                  style: theme.textTheme.labelLarge,
                                ),
                                if (!widget.compact) CommandText(steps[i].commandLine),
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

class _NumberDialog extends StatefulWidget {
  const _NumberDialog({required this.current});

  final int current;

  @override
  State<_NumberDialog> createState() => _NumberDialogState();
}

class _NumberDialogState extends State<_NumberDialog> {
  late final _text = TextEditingController(text: '${widget.current}');
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final n = int.tryParse(_text.text);
    if (n == null || n < 1) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.fdBetaNumberEdit),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)],
        decoration: InputDecoration(
          prefixText: 'beta.',
          helperText: l10n.fdBetaNumberHelp,
          helperMaxLines: 4,
          errorText: _invalid ? l10n.fdBetaNumberInvalid : null,
        ),
        onChanged: (_) => _invalid ? setState(() => _invalid = false) : null,
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _done, child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}
