// 점검 탭: Node·패키지 매니저·node_modules·engines·Electron 점검과 다시 점검 버튼 (docs/NODE_RUNNER.md §6).
// 점검은 칸이 처음 펼쳐질 때 한 번 읽고, 브랜치가 바뀌면 오래된 값으로 표시한다.

import 'package:flutter/material.dart';

import '../../../core/check_status.dart';
import '../../../core/ui/check_status_icon.dart';
import '../../../core/ui/section_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../detect/node_project.dart';
import '../run/node_controller.dart';

String _checkText(AppLocalizations l10n, NodeCheck c) {
  final ok = c.status == CheckStatus.ok;
  final v = c.value ?? '';
  return switch (c.id) {
    NodeCheckId.node => ok ? l10n.ndCheckNodeOk(v.replaceFirst(RegExp(r'^v'), '')) : l10n.ndCheckNodeFail,
    NodeCheckId.nodeRequirement => ok ? l10n.ndCheckReqOk(v, c.extra ?? '') : l10n.ndCheckReqWarn(v, c.extra ?? ''),
    NodeCheckId.manager => ok ? l10n.ndCheckManagerOk(c.extra ?? '', v) : l10n.ndCheckManagerFail(c.extra ?? ''),
    NodeCheckId.managerField => ok ? l10n.ndCheckFieldOk(v) : l10n.ndCheckFieldWarn(v),
    NodeCheckId.lockfiles => l10n.ndCheckLockfilesWarn(v),
    NodeCheckId.nodeModules => switch (v) {
        'missing' => l10n.ndCheckModulesMissing,
        'stale' => l10n.ndCheckModulesStale,
        _ => l10n.ndCheckModulesOk,
      },
    NodeCheckId.electronEnv => l10n.ndCheckElectronEnv,
    NodeCheckId.electronBinary => ok ? l10n.ndCheckElectronBinOk : l10n.ndCheckElectronBinWarn,
    NodeCheckId.project => l10n.ndCheckProjectFail(v),
  };
}

class NodeDoctorTab extends StatelessWidget {
  const NodeDoctorTab({super.key, required this.controller, required this.onInstall});

  final NodeController controller;

  /// 설치 단추 — 설치를 고르고 실행 탭으로 간다.
  final VoidCallback onInstall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final project = controller.project;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SectionTitle(
          l10n.ndChecksTitle,
          trailing: controller.diagnosing
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : TextButton(onPressed: controller.busy ? null : controller.runDiagnostics, child: Text(l10n.ndRecheck)),
        ),
        if (controller.diagnosticsStale) Text(l10n.ndChecksStale, style: theme.textTheme.bodySmall),
        for (final k in controller.checks)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.only(top: 2), child: CheckStatusIcon(k.status)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(_checkText(l10n, k), style: theme.textTheme.bodySmall)),
            ]),
          ),
        // node_modules 점검이 설치 단추로 이어진다 (§6). 자동으로 설치하지 않는다.
        if (project != null && project.nodeModules != NodeModulesState.ok && project.readError == null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: controller.running ? null : onInstall,
                child: Text(l10n.ndActionInstall),
              ),
            ),
          ),
      ],
    );
  }
}
