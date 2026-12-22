// 설정 창의 "언어 서버" 칸: 서버마다 필요한 실행 파일·판·이 컴퓨터에 맞는 설치 명령을 보이고,
// 복사하거나 앱의 터미널에서 돌리게 한다. 앱이 몰래 설치하지는 않는다 (lsp/server_setup.dart).

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/tool_paths.dart';
import '../editor/editor_settings.dart';
import '../l10n/app_localizations.dart';
import '../lsp/language_server_spec.dart';
import '../lsp/lsp_manager.dart';
import '../lsp/server_setup.dart';
import '../theme/app_theme.dart';
import '../theme/taskbench_style.dart';

class LanguageServersSection extends StatefulWidget {
  const LanguageServersSection({super.key, required this.setup});

  final LanguageServerSetup setup;

  @override
  State<LanguageServersSection> createState() => _LanguageServersSectionState();
}

class _LanguageServersSectionState extends State<LanguageServersSection> {
  @override
  void initState() {
    super.initState();
    widget.setup.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final setup = widget.setup;
    final enabled = EditorSettingsScope.maybeOf(context)?.languageServers ?? true;
    return ListenableBuilder(
      listenable: Listenable.merge([setup, setup.lsp]),
      builder: (context, _) {
        final specs = setup.specs;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.lspSetupIntro, style: theme.textTheme.bodySmall),
            if (!enabled) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.lspSetupDisabled, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Tooltip(
                  message: l10n.lspSetupRecheckTooltip,
                  child: OutlinedButton.icon(
                    key: const ValueKey('lspRecheck'),
                    onPressed: setup.checking ? null : setup.recheck,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l10n.lspSetupRecheck),
                  ),
                ),
                if (setup.checking) ...[
                  const SizedBox(width: AppSpacing.sm),
                  const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 6),
                  Text(l10n.lspSetupChecking, style: theme.textTheme.bodySmall),
                ],
              ],
            ),
            if (specs.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(l10n.lspSetupNone, style: theme.textTheme.bodySmall),
              ),
            for (final spec in specs) _ServerCard(setup: setup, spec: spec, result: setup.results[spec.id]),
          ],
        );
      },
    );
  }
}

class _ServerCard extends StatelessWidget {
  const _ServerCard({required this.setup, required this.spec, required this.result});

  final LanguageServerSetup setup;
  final LanguageServerSpec spec;
  final ServerSetup? result;

  String _hint(AppLocalizations l10n, SetupHint h, String arg) => switch (h) {
    SetupHint.dartWithFlutter => l10n.lspHintDartWithFlutter,
    SetupHint.needDotnet => l10n.lspHintNeedDotnet,
    SetupHint.csharpPinned => l10n.lspHintCsharpPinned(arg),
    SetupHint.dotnetTooOld => l10n.lspHintDotnetTooOld(arg),
    SetupHint.dotnetPathWarning => l10n.lspHintDotnetPathWarning,
    SetupHint.needNode => l10n.lspHintNeedNode,
    SetupHint.tsNative => l10n.lspHintTsNative,
    SetupHint.tsNeedsServer => l10n.lspHintTsNeedsServer,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final r = result;
    final servers = [for (final s in setup.lsp.servers) if (s.spec.id == spec.id) s];
    final running = servers.where((s) => s.state == LspState.ready).isNotEmpty;
    final starting = servers.where((s) => s.state == LspState.starting).isNotEmpty;
    final failed = servers.where((s) => s.state == LspState.failed).firstOrNull;
    final (chipColor, chip) = r == null
        ? (scheme.onSurfaceVariant, '…')
        : r.ready
        ? (context.style.success, l10n.lspSetupReadyChip)
        : (scheme.error, l10n.lspSetupMissingChip);
    return Padding(
      key: ValueKey('lspSetup-${spec.id}'),
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(spec.label, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: AppSpacing.sm),
              Icon(Icons.circle, size: 8, color: chipColor),
              const SizedBox(width: 4),
              Text(chip, style: theme.textTheme.labelSmall),
              const Spacer(),
              if (running)
                Text(l10n.lspSetupRunning, style: theme.textTheme.labelSmall?.copyWith(color: context.style.success))
              else if (starting)
                Text(l10n.lspSetupStarting, style: theme.textTheme.labelSmall),
            ],
          ),
          if (failed != null && !running)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                l10n.lspSetupFailed(failed.error ?? ''),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
              ),
            ),
          if (r != null) ...[
            for (final t in r.tools) _ToolLine(tool: t, onChanged: setup.refresh),
            for (final h in r.hints)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_hint(l10n, h, r.arg ?? ''), style: theme.textTheme.bodySmall),
              ),
            if (r.command != null)
              InstallCommandBox(command: r.command!, runInTerminal: setup.runInTerminal, note: l10n.lspSetupAfterInstall),
          ],
        ],
      ),
    );
  }
}

/// 실행 파일 한 줄: 찾았나 · 판 · 경로, 직접 지정.
class _ToolLine extends StatelessWidget {
  const _ToolLine({required this.tool, required this.onChanged});

  final SetupTool tool;
  final Future<void> Function() onChanged;

  Future<void> _browse(ToolPaths tools) async {
    final file = await openFile();
    if (file == null) return;
    tools.register(ToolSpec(tool.name, tool.label));
    await tools.set(tool.name, file.path);
    await onChanged();
  }

  Future<void> _clear(ToolPaths tools) async {
    await tools.set(tool.name, null);
    await onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tools = ToolPathsScope.maybeOf(context);
    final custom = tools?.customPath(tool.name) != null;
    final (icon, color) = tool.found
        ? (Icons.check_circle_rounded, context.style.success)
        : tool.optional
        ? (Icons.remove_circle_outline_rounded, scheme.onSurfaceVariant)
        : (Icons.cancel_rounded, scheme.error);
    final detail = tool.found
        ? '${tool.version ?? ''}${tool.version == null ? '' : '  '}${tool.path}'
        : tool.optional
        ? l10n.lspSetupToolOptional
        : l10n.lspSetupToolMissing;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(tool.label, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall),
          ),
          if (tools != null) ...[
            IconButton(
              tooltip: l10n.lspSetupBrowse,
              visualDensity: VisualDensity.compact,
              iconSize: 16,
              icon: const Icon(Icons.folder_open_rounded),
              onPressed: () => _browse(tools),
            ),
            if (custom)
              IconButton(
                tooltip: l10n.lspSetupClearPath,
                visualDensity: VisualDensity.compact,
                iconSize: 16,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => _clear(tools),
              ),
          ],
        ],
      ),
    );
  }
}

/// 설치 명령: 고정폭 글 + 복사 + 터미널에서 실행.
class InstallCommandBox extends StatelessWidget {
  const InstallCommandBox({super.key, required this.command, required this.runInTerminal, required this.note});

  final String command;

  /// 없으면 복사만 된다.
  final Future<bool> Function(String command)? runInTerminal;

  /// 설치한 뒤 할 일.
  final String note;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final run = runInTerminal;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(4),
            ),
            child: SelectableText(command, style: AppFonts.mono.copyWith(fontSize: 12)),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: command));
                  messenger?.showSnackBar(SnackBar(content: Text(l10n.lspSetupCopied)));
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(l10n.lspSetupCopy),
              ),
              if (run != null)
                FilledButton.tonalIcon(
                  key: ValueKey('lspRun-$command'),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final ok = await run(command);
                    if (!ok) {
                      messenger?.showSnackBar(SnackBar(content: Text(l10n.lspSetupTerminalUnavailable)));
                      return;
                    }
                    // 터미널이 보이게 설정 창을 닫는다.
                    if (navigator.canPop()) navigator.pop();
                  },
                  icon: const Icon(Icons.terminal_rounded, size: 16),
                  label: Text(l10n.lspSetupRunInTerminal),
                ),
              Text(note, style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}
