import 'package:flutter/widgets.dart';

import '../core/notice_center.dart';
import 'workspace.dart';

/// 설정 창처럼 Workspace 를 직접 받지 않는 곳이 읽는다 (칸의 설정 구역: 편집기 명령·자동 fetch 등).
class WorkspaceScope extends InheritedNotifier<Workspace> {
  const WorkspaceScope({super.key, required Workspace workspace, required super.child}) : super(notifier: workspace);

  static Workspace? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<WorkspaceScope>()?.notifier;
}

/// 메시지를 띄우는 곳이 알림에도 남긴다. [WorkspaceScope]가 없으면(따로 띄운 화면·테스트) 아무 일도 하지 않는다.
void recordNotice(BuildContext context, NoticeKind kind, String text, {String detail = ''}) =>
    context.getInheritedWidgetOfExactType<WorkspaceScope>()?.notifier?.addNotice(kind, text, detail: detail);
