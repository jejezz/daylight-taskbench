// 역할·종류·패키지 매니저 판별 근거의 이름 (Run 탭과 머리 칩이 같은 문구를 쓴다).

import '../../../l10n/app_localizations.dart';
import '../detect/node_project.dart';

String nodeRoleLabel(AppLocalizations l10n, ScriptRole r) => switch (r) {
      ScriptRole.run => l10n.ndActionRun,
      ScriptRole.build => l10n.ndActionBuild,
      ScriptRole.package => l10n.ndActionPackage,
      ScriptRole.test => l10n.ndActionTest,
      ScriptRole.lint => l10n.ndActionLint,
      ScriptRole.other => '',
    };

/// 종류 칩은 기술 이름이라 번역하지 않는다 (§3.2).
String nodeKindLabel(NodeKind k) => switch (k) {
      NodeKind.electron => 'Electron',
      NodeKind.web => 'Web',
      NodeKind.server => 'Server',
      NodeKind.reactNative => 'React Native',
      NodeKind.node => 'Node',
    };

String nodePmLabel(AppLocalizations l10n, PmChoice c) {
  final pm = c.manager.name;
  return switch (c.source) {
    PmSource.user => l10n.ndPmChosen(pm),
    PmSource.lockfile => l10n.ndPmLockfile(pm, c.detail ?? ''),
    PmSource.field => l10n.ndPmField(pm),
    PmSource.fallback => l10n.ndPmDefault(pm),
  };
}
