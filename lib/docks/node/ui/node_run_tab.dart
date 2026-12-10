// 실행 탭: 동작 칩 → 스크립트 목록·옵션 → 실행할 명령 → 시작/중지 → 출력 (docs/NODE_RUNNER.md §5.1).
// Gradle·Avalonia Run 탭과 같은 틀이다: 화면에 보이는 명령이 곧 실제로 실행되는 명령이다.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/command_log.dart';
import '../../../core/run_session.dart';
import '../../../core/ui/command_text.dart';
import '../../../core/ui/output_section.dart';
import '../../../core/ui/section_widgets.dart';
import '../../../core/ui/step_status_icon.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../detect/node_project.dart';
import '../run/node_controller.dart';
import '../run/node_plan.dart';
import 'node_labels.dart';

String _blockerText(AppLocalizations l10n, NodeBlocker b) => switch (b) {
      NodeBlocker.noProject || NodeBlocker.noScript => l10n.ndBlockNoScript,
      NodeBlocker.readFailed => l10n.ndBlockReadFailed,
    };

String _failureText(AppLocalizations l10n, NodeFailure f) => switch (f) {
      NodeFailure.toolMissing => l10n.ndHintToolMissing,
      NodeFailure.electronInstall => l10n.ndHintElectronInstall,
      NodeFailure.missingModules => l10n.ndHintMissingModules,
      NodeFailure.portInUse => l10n.ndHintPortInUse,
      NodeFailure.opensslLegacy => l10n.ndHintOpenssl,
      NodeFailure.engine => l10n.ndHintEngine,
      NodeFailure.symlink => l10n.ndHintSymlink,
      NodeFailure.permission => l10n.ndHintPermission,
    };

/// 패키징을 끝낸 뒤 열 산출물 폴더: 후보 중 실제로 있는 첫 폴더 (§5.3). 없으면 null.
String? existingOutputDir(NodeProject p, NodeScript? script) {
  for (final rel in outputDirCandidates(p, script)) {
    final dir = Directory('${p.path}${Platform.pathSeparator}${rel.replaceAll('/', Platform.pathSeparator)}');
    if (dir.existsSync()) return dir.path;
  }
  return null;
}

class NodeRunTab extends StatefulWidget {
  const NodeRunTab({super.key, required this.controller, required this.log});

  final NodeController controller;
  final CommandLog log;

  @override
  State<NodeRunTab> createState() => _NodeRunTabState();
}

class _NodeRunTabState extends State<NodeRunTab> {
  late final _extra = TextEditingController(text: widget.controller.options.extraArgs);
  final _search = TextEditingController();

  @override
  void dispose() {
    _extra.dispose();
    _search.dispose();
    super.dispose();
  }

  NodeController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final plan = c.plan;
    final interactive = plan.steps.any((s) => s.interactive);
    final project = c.project;
    final removed = plan.removedEnv;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (project?.installNeeded ?? false) ...[
          Text(l10n.ndInstallNeededBanner, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary)),
          const SizedBox(height: AppSpacing.sm),
        ],
        Text(l10n.ndActionLabel, style: theme.textTheme.labelMedium),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final r in c.roles)
              ChoiceChip(
                label: Text(nodeRoleLabel(l10n, r)),
                selected: c.targetRole == r,
                visualDensity: VisualDensity.compact,
                onSelected: c.running ? null : (_) => c.selectRole(r),
              ),
            ChoiceChip(
              label: Text(l10n.ndActionInstall),
              selected: c.target == nodeInstallTarget,
              avatar: project?.installNeeded ?? false ? const Icon(Icons.priority_high_rounded, size: 14) : null,
              visualDensity: VisualDensity.compact,
              onSelected: c.running ? null : (_) => c.selectTarget(nodeInstallTarget),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _scripts(l10n, theme),
        _options(l10n),
        const SizedBox(height: AppSpacing.lg),
        SectionTitle(l10n.ndCommandsTitle),
        if (plan.blocker != null)
          Text(_blockerText(l10n, plan.blocker!), style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant))
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < plan.steps.length; i++)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(padding: const EdgeInsets.only(top: 2), child: StepStatusIcon(i < c.statuses.length ? c.statuses[i] : null)),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: CommandText(plan.steps[i].commandLine)),
                      ],
                    ),
                ],
              ),
            ),
          ),
        if (removed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(l10n.ndEnvRemoved(removed.join(', ')), style: theme.textTheme.bodySmall),
          ),
        const SizedBox(height: AppSpacing.md),
        Row(children: [
          Expanded(
            child: c.running
                ? OutlinedButton(onPressed: c.cancel, child: Text(interactive ? l10n.ndStop : l10n.ndCancel))
                : FilledButton(onPressed: plan.runnable ? c.start : null, child: Text(_runLabel(l10n))),
          ),
        ]),
        if (c.missingCommand != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(l10n.ndHintMissingCommand(c.missingCommand!), style: TextStyle(color: theme.colorScheme.error)),
          )
        else if (c.hint != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(_failureText(l10n, c.hint!), style: TextStyle(color: theme.colorScheme.error)),
          ),
        _extras(l10n),
        const SizedBox(height: AppSpacing.lg),
        OutputSection(log: widget.log),
      ],
    );
  }

  String _runLabel(AppLocalizations l10n) {
    final t = c.target;
    if (t == nodeInstallTarget) return l10n.ndActionInstall;
    final role = c.targetRole;
    return role == null || role == ScriptRole.other ? (t ?? l10n.ndActionRun) : nodeRoleLabel(l10n, role);
  }

  /// dev 서버 주소 열기와 산출물 폴더 열기.
  Widget _extras(AppLocalizations l10n) {
    final p = c.project;
    final script = c.lastScript;
    final children = <Widget>[];
    if (c.running && script?.role == ScriptRole.run) {
      children.add(ListenableBuilder(
        listenable: widget.log,
        builder: (context, _) {
          final url = findLocalUrl(widget.log.last?.output ?? '');
          if (url == null) return const SizedBox.shrink();
          return TextButton.icon(
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: Text(l10n.ndOpenUrl(url), overflow: TextOverflow.ellipsis),
            onPressed: () => launchUrl(Uri.parse(url)),
          );
        },
      ));
    }
    if (!c.running && p != null && script?.role == ScriptRole.package && c.statuses.isNotEmpty && c.statuses.every((s) => s == StepStatus.done)) {
      final dir = existingOutputDir(p, script);
      if (dir != null) {
        children.add(TextButton.icon(
          icon: const Icon(Icons.folder_open_rounded, size: 16),
          label: Text(l10n.ndOpenOutputFolder),
          onPressed: () => launchUrl(Uri.file(dir)),
        ));
      }
    }
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(top: AppSpacing.xs), child: Wrap(children: children));
  }

  /// 스크립트 목록(접힘): 이름 · 역할 · 실제 명령 한 줄. 누르면 고르고, ▶ 를 누르면 그 스크립트를 바로 실행한다.
  Widget _scripts(AppLocalizations l10n, ThemeData theme) {
    final p = c.project;
    final all = p?.scripts ?? const <NodeScript>[];
    if (all.isEmpty) return const SizedBox.shrink();
    final q = _search.text.trim().toLowerCase();
    final shown = [for (final s in all) if (q.isEmpty || s.name.toLowerCase().contains(q) || s.command.toLowerCase().contains(q)) s];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      title: Text(l10n.ndScriptsTitle(all.length.toString()), style: theme.textTheme.titleSmall),
      children: [
        if (all.length > 8)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: TextField(
              controller: _search,
              decoration: InputDecoration(hintText: l10n.ndScriptSearch, isDense: true, prefixIcon: const Icon(Icons.search_rounded, size: 18)),
              onChanged: (_) => setState(() {}),
            ),
          ),
        for (final s in shown)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            selected: c.target == s.name,
            enabled: !c.running,
            title: Row(children: [
              Flexible(child: Text(s.name, overflow: TextOverflow.ellipsis, style: AppFonts.mono.copyWith(fontSize: 12))),
              if (s.role != ScriptRole.other) ...[
                const SizedBox(width: AppSpacing.xs),
                Tooltip(
                  message: s.guessed ? l10n.ndRoleGuessed : '',
                  child: Text(
                    '${nodeRoleLabel(l10n, s.role)}${s.guessed ? '?' : ''}',
                    style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
              if (s.hasHooks) ...[
                const SizedBox(width: AppSpacing.xs),
                Text(l10n.ndHooks, style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ]),
            subtitle: Text(s.command, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppFonts.mono.copyWith(fontSize: 11)),
            trailing: IconButton(
              tooltip: l10n.ndRunScript,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.play_arrow_rounded, size: 20),
              onPressed: c.running
                  ? null
                  : () {
                      c.selectTarget(s.name);
                      c.start();
                    },
            ),
            onTap: c.running ? null : () => c.selectTarget(s.name),
          ),
      ],
    );
  }

  Widget _options(AppLocalizations l10n) {
    final o = c.options;
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
      initiallyExpanded: !o.isDefault,
      title: Text(l10n.ndOptionsTitle, style: Theme.of(context).textTheme.titleSmall),
      children: [
        InputDecorator(
          decoration: InputDecoration(labelText: l10n.ndPmFieldLabel, isDense: true),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              isDense: true,
              value: o.pm,
              items: [
                DropdownMenuItem(value: '', child: Text(l10n.ndPmAuto)),
                for (final m in PackageManager.values) DropdownMenuItem(value: m.name, child: Text(m.name)),
              ],
              onChanged: c.running ? null : (v) => c.setOptions(o.copyWith(pm: v ?? '')),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _extra,
          decoration: InputDecoration(labelText: l10n.ndExtraArgs, isDense: true),
          style: AppFonts.mono,
          onChanged: (v) => c.setOptions(c.options.copyWith(extraArgs: v)),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
