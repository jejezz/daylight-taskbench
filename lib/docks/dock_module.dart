// 아코디언 한 칸 = DockModule (PLAN.md §4.1). 셸은 이 목록만 안다 — 칸을 추가해도 셸 코드는 바뀌지 않는다.
//
// 새 칸은 이 약속(appliesTo · summary · mood · onHeadChange)만 지키면 공유 영역·브랜치 전환·끌어놓기 규칙을
// 자동으로 따른다. `test/dock_contract_test.dart` 가 같은 약속을 모든 칸에 대해 검사한다.
// 이 인터페이스는 0.x — Rust·Electron runner 를 붙이며 모양을 다시 검증한다 (§4.3).

import 'package:flutter/material.dart';

import '../core/build_record.dart';
import '../core/run_session.dart' show LocalRun, RunEnd;
import '../l10n/app_localizations.dart';
import '../lsp/language_server_spec.dart';
import '../theme/taskbench_style.dart';
import '../workspace/git_state.dart';
import '../workspace/workspace.dart';

/// 만들기 위저드의 종류 (docs/RELEASE_WIZARD.md §2).
enum MakeKind {
  /// 이 컴퓨터나 기기에서 실행한다.
  local,

  /// 테스터에게 건넬 파일을 만든다.
  beta,

  /// 태그를 달아 공개한다. 저장소의 일이라 Git 칸의 릴리스 진행을 그대로 쓴다.
  release,
}

abstract class DockModule extends ChangeNotifier {
  /// 'branch', 'flutty', 나중에 'rust', 'electron'. 설정 키 접두어와 저장된 펼침 상태에도 쓴다.
  String get id;

  IconData get icon;

  String title(AppLocalizations l10n);

  /// 실행기(runner) 칸인가. 실행기가 하나도 안 보이면 셸이 "Run" 안내 칸을 대신 둔다 (§4.1).
  bool get isRunner => false;

  /// 이 디렉터리에서 칸을 보일지. Branch는 항상, 실행기 칸은 프로젝트가 감지될 때만 (§4.1).
  bool appliesTo(Workspace w) => true;

  /// 접힌 제목 오른쪽의 한 줄 요약.
  Widget summary(BuildContext context, Workspace w);

  /// 펼쳤을 때 남는 높이 전체를 쓰는 내용. 접혀도 위젯은 살아 있다.
  Widget body(BuildContext context, Workspace w);

  /// 배경 색과 제목 점에 쓰는 지금 상태.
  TaskbenchMood mood(Workspace w) => TaskbenchMood.idle;

  /// 일이 진행 중인가 (점이 깜빡이고, 다른 저장소를 열 때 확인을 받는다).
  bool busy(Workspace w) => false;

  /// 진행 중인 일을 중지한다. 저장소를 닫거나 바꿔도 된다고 사용자가 확인했을 때 셸이 부른다.
  void stop(Workspace w) {}

  /// 셸이 등록한다. 실행기 칸은 빌드·실행이 끝나면(멈춘 것은 빼고) 부른다 — 알림에 남는다.
  void Function(RunEnd end)? onRunEnded;

  /// 저장소가 열렸거나 바뀐 뒤 한 번 불린다. 구독이 필요하면 여기서 한다.
  void attach(Workspace w) {}

  void detach(Workspace w) {}

  /// 브랜치 전환·커밋 이동·병합 시작/끝. **접혀 있어도** 불린다 (§1.10).
  void onHeadChange(Workspace w, HeadChange change) {}

  /// 사용자가 새로 고침을 눌렀다. **접혀 있어도** 불린다. 프로젝트를 다시 찾고, 이미 읽은 기기·점검도 다시 읽는다.
  /// git 상태·원격은 Workspace 가 읽으므로 여기서 하지 않는다.
  void onRefresh(Workspace w) {}

  /// 위저드에서 이 칸으로 [kind]를 만들 수 없는 이유. 만들 수 있으면 null.
  String? makeBlocked(AppLocalizations l10n, Workspace w, MakeKind kind) =>
      kind == MakeKind.beta ? l10n.makeBetaFlutterOnly : null;

  /// 도는 중인 로컬 빌드·실행 (베타·정리·점검은 아니다). 시작할 때마다 새 것이고 없으면 null.
  LocalRun? localRun(Workspace w) => null;

  /// 지금 고른 프로젝트의 폴더.
  String? projectPath(Workspace w) => null;

  /// 이 컴퓨터에서 마지막으로 만든 베타.
  Future<BuildRecord?> lastBeta(Workspace w) async => null;

  /// 이 칸이 [series](`2.0.1-beta`)로 마지막에 만든 베타의 번호. 공개하는 베타의 번호를 정할 때 쓴다.
  Future<int> lastBetaNumber(String series) async => 0;

  /// 위저드의 두 번째 화면: 대상을 고르고 만드는 내용. 이 칸의 화면과 **같은 상태**를 쓴다 — 어느 쪽에서 시작해도 이어진다.
  /// 일이 끝나면 [onRunEnded]로 알린다.
  Widget makeView(BuildContext context, Workspace w, MakeKind kind) => const SizedBox.shrink();

  /// 이 칸이 맡는 언어의 서버 (PLAN.md 단계 21, 결정 28). [appliesTo]가 참일 때만 셸이 모아 에디터에 쓴다.
  /// 에디터를 몰라도 된다 — 명령과 확장자만 알려 준다.
  List<LanguageServerSpec> languageServers(Workspace w) => const [];
}
