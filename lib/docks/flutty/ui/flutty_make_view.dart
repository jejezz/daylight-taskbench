// 만들기 위저드의 Flutter 화면 (docs/RELEASE_WIZARD.md §2). Runner 의 실행 탭과 같은 구역을 쓰고 상태도 같다.
// 로컬: 기기 고르기 → 빌드·실행. 베타: 묶음과 번호를 확인하고 바로 만든다.

import 'package:flutter/material.dart';

import '../../../core/ui/device_list.dart';
import '../../../core/ui/notice_banner.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../workspace/workspace.dart';
import '../../started_view.dart';
import '../flutty_dock.dart';
import 'banner.dart';
import 'beta_section.dart';
import 'flutty_dock_body.dart' show BranchChangedBanner, FluttyProjectHeader;
import 'run_tab.dart';

class FluttyMakeView extends StatelessWidget {
  const FluttyMakeView({super.key, required this.dock, required this.workspace, required this.beta});

  final FluttyDock dock;
  final Workspace workspace;
  final bool beta;

  @override
  Widget build(BuildContext context) {
    final c = dock.controller;
    if (c == null) return const SizedBox.shrink();
    return StartedView(
      start: dock.ensureStarted,
      listenable: Listenable.merge([dock, c, workspace]),
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 프로젝트가 여럿이면 여기서 고른다.
          if (dock.projects.length > 1) FluttyProjectHeader(dock: dock, workspace: workspace),
          if (dock.operationInProgress(workspace))
            NoticeBanner(text: AppLocalizations.of(context).fdOperationInProgress),
          if (dock.branchChangedWhileRunning != null) BranchChangedBanner(dock: dock),
          if (!beta) NextStepBanner(controller: c),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (beta)
                  BetaSection(key: ValueKey(c.project?.path), controller: c.beta, compact: true)
                else ...[
                  DeviceListSection(
                    devices: c.visibleDevices,
                    selectedId: c.selectedId,
                    loading: c.loadingDevices,
                    onRefresh: c.refreshDevices,
                    onSelect: c.select,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BuildSection(controller: c, compact: true),
                ],
                const SizedBox(height: AppSpacing.lg),
                OutputSection(log: workspace.runner.log),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
