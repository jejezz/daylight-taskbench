/// 저장소의 릴리스 방식을 알아본다 (PLAN.md 3.8.1, 3.8.4).
library;

import 'dart:io';

import '../git/commits.dart';

/// `.github/workflows/*.yml`에서 찾은 릴리스 워크플로.
class ReleaseWorkflow {
  const ReleaseWorkflow({required this.file, required this.onTags, required this.dispatch, this.publishInput = false});

  /// 파일 이름 (`release.yml`). `gh workflow run <file>`에 쓴다.
  final String file;

  /// `on: push: tags:` — 태그를 push하면 CI가 릴리스를 만든다.
  final bool onTags;

  /// `workflow_dispatch` — 수동 빌드 확인에 쓸 수 있다.
  final bool dispatch;

  /// `workflow_dispatch`의 `publish` 입력 — 태그에서 `publish=true`로 실행해야 CI가 릴리스를 만든다.
  final bool publishInput;
}

/// 릴리스 패키지를 만드는 곳.
enum ReleaseMethod { local, ci }

/// 실제로 쓸 방식. CI 워크플로나 패키지 스크립트 중 하나만 있으면 그쪽이다. 둘 다 있으면 사용자가
/// 고른 것, 고른 적이 없으면 공개 저장소는 CI(Actions가 무료), 비공개·알 수 없으면 이 컴퓨터다.
ReleaseMethod releaseMethodFor({
  required bool ciAvailable,
  required bool packageScriptFound,
  ReleaseMethod? chosen,
  bool? isPublic,
}) {
  if (!ciAvailable) return ReleaseMethod.local;
  if (!packageScriptFound) return ReleaseMethod.ci;
  return chosen ?? (isPublic == true ? ReleaseMethod.ci : ReleaseMethod.local);
}

/// 저장소별로 고른 방식을 저장하는 설정 키.
String releaseMethodKey(String root) => 'release_method:$root';

/// 로컬에서 이 OS의 패키지를 만들어 릴리스에 올리는 스크립트 (`--upload vX.Y.Z`).
const packageScript = 'scripts/package.sh';

bool hasPackageScript(String root) => File('$root/$packageScript').existsSync();

/// `--check`를 아는 스크립트인가. 모르는 스크립트에 넘기면 빌드를 시작할 수 있으므로 본문을 보고 정한다.
bool canCheckTools(String root) {
  final file = File('$root/$packageScript');
  return file.existsSync() && file.readAsStringSync().contains('--check');
}

/// 로컬 패키징에 필요한 것 하나 — `package.sh --check`의 `[상태] id | 고치는 명령` 줄.
class Prerequisite {
  const Prerequisite(this.id, {required this.missing, this.ok = false, this.command});

  final String id;
  final bool ok;

  /// 없으면 패키지를 만들 수 없다. [ok]도 [missing]도 아니면 경고다.
  final bool missing;

  /// 설치하거나 설정하는 명령. 명령으로 못 고치는 것은 null.
  final String? command;
}

List<Prerequisite> parsePrerequisites(String output) {
  final line = RegExp(r'^\[(ok|missing|warn)\] ([a-z0-9-]+)(?: \| (.+))?$');
  return [
    for (final raw in output.split('\n'))
      if (line.firstMatch(raw.trim()) case final m?)
        Prerequisite(m[2]!, ok: m[1] == 'ok', missing: m[1] == 'missing', command: m[3]),
  ];
}

/// `on: workflow_dispatch: inputs:` 아래에 `publish`가 있는가.
bool hasPublishInput(String yaml) {
  int? dispatchIndent;
  for (final raw in yaml.split('\n')) {
    final t = raw.trim();
    if (t.isEmpty || t.startsWith('#')) continue;
    final i = raw.length - raw.trimLeft().length;
    if (dispatchIndent == null) {
      if (t.startsWith('workflow_dispatch:')) dispatchIndent = i;
    } else if (i <= dispatchIndent) {
      return false;
    } else if (t.startsWith('publish:')) {
      return true;
    }
  }
  return false;
}

/// 릴리스를 만드는 워크플로(태그 push, 또는 `publish` 입력)를 찾는다. YAML 전체를 해석하지 않고 `on:`
/// 블록 안의 `push:` 아래 `tags:`와 `workflow_dispatch`만 본다.
List<ReleaseWorkflow> detectReleaseWorkflows(String root) {
  final dir = Directory('$root/.github/workflows');
  if (!dir.existsSync()) return const [];
  final result = <ReleaseWorkflow>[];
  for (final f in dir.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.endsWith('.yml') && !name.endsWith('.yaml')) continue;
    final yaml = f.readAsStringSync();
    final (tags, dispatch) = parseWorkflowTriggers(yaml);
    final publish = hasPublishInput(yaml);
    if (tags || publish) result.add(ReleaseWorkflow(file: name, onTags: tags, dispatch: dispatch, publishInput: publish));
  }
  result.sort((a, b) => a.file.compareTo(b.file));
  return result;
}

/// 수동 실행(`workflow_dispatch`)을 받는 워크플로 파일 이름 (PLAN.md 3.10).
List<String> detectDispatchWorkflows(String root) {
  final dir = Directory('$root/.github/workflows');
  if (!dir.existsSync()) return const [];
  return [
    for (final f in dir.listSync().whereType<File>())
      if ((f.path.endsWith('.yml') || f.path.endsWith('.yaml')) && parseWorkflowTriggers(f.readAsStringSync()).$2)
        f.uri.pathSegments.last,
  ]..sort();
}

(bool tags, bool dispatch) parseWorkflowTriggers(String yaml) {
  final lines = yaml.split('\n');
  var inOn = false;
  var onIndent = 0;
  var inPush = false;
  var pushIndent = 0;
  var tags = false;
  var dispatch = false;
  int indent(String l) => l.length - l.trimLeft().length;
  for (final raw in lines) {
    final line = raw.replaceFirst(RegExp(r'\s+#.*$'), '');
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    final i = indent(line);
    final t = line.trim();
    if (!inOn) {
      if (RegExp(r'^"?on"?:').hasMatch(t) && i == 0) {
        inOn = true;
        onIndent = i;
        // on: [push, workflow_dispatch] 같은 한 줄 형식
        if (t.contains('workflow_dispatch')) dispatch = true;
      }
      continue;
    }
    if (i <= onIndent) break; // on 블록 끝
    if (t.startsWith('workflow_dispatch')) dispatch = true;
    if (t.startsWith('push:')) {
      inPush = true;
      pushIndent = i;
      continue;
    }
    if (inPush) {
      if (i <= pushIndent) {
        inPush = false;
      } else if (t.startsWith('tags:')) {
        tags = true;
      }
    }
  }
  return (tags, dispatch);
}

/// 태그 push로 도는 릴리스 워크플로가 읽는 저장소 파일 (conventions `release.yml`).
/// 워크플로 본문에 이 경로가 나올 때만 필요한 파일로 본다.
const _workflowInputs = [
  'macos/Runner/Configs/AppInfo.xcconfig',
  'macos/Runner/Release.entitlements',
  'windows/CMakeLists.txt',
  'linux/CMakeLists.txt',
  'linux/install.sh',
  'linux/runner/resources/app_icon.png',
  'installer/windows/app.iss',
];

/// 태그를 push해도 CI가 릴리스를 만들지 못하게 하는 빠진 파일 (PLAN.md 3.8.1).
/// 태그 push 워크플로가 없으면 앱이 직접 릴리스를 만들므로 비어 있다.
/// 앱이 하위 폴더에 있으면(`gui/macos/...`) 한 단계 아래도 찾는다.
List<String> missingReleaseFiles(String root) {
  final dir = Directory('$root/.github/workflows');
  if (!dir.existsSync()) return const [];
  final missing = <String>{};
  for (final f in dir.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.endsWith('.yml') && !name.endsWith('.yaml')) continue;
    final yaml = f.readAsStringSync();
    if (!parseWorkflowTriggers(yaml).$1 && !hasPublishInput(yaml)) continue;
    final bases = [
      root,
      for (final d in Directory(root).listSync().whereType<Directory>())
        if (!d.uri.pathSegments.where((s) => s.isNotEmpty).last.startsWith('.')) d.path,
    ];
    bool has(String rel) => bases.any((b) => File('$b/$rel').existsSync());
    for (final rel in _workflowInputs) {
      if (yaml.contains(rel) && !has(rel)) missing.add(rel);
    }
    // Linux 패키지는 APPLICATION_ID가 기본값(com.example.*)이면 CI가 실패한다.
    if (yaml.contains('linux/CMakeLists.txt')) {
      for (final b in bases) {
        final cmake = File('$b/linux/CMakeLists.txt');
        if (cmake.existsSync() && RegExp(r'APPLICATION_ID\s+"com\.example\.').hasMatch(cmake.readAsStringSync())) {
          missing.add('linux/CMakeLists.txt (APPLICATION_ID)');
        }
      }
    }
  }
  return missing.toList()..sort();
}

/// 태그 전 수동 빌드를 권할 변경 (PLAN.md 3.8.1): 워크플로, 의존성 잠금,
/// 플랫폼 폴더. [changedFiles]는 `git diff --name-only <마지막 태그>..HEAD`.
List<String> buildRiskFiles(List<String> changedFiles) => changedFiles
    .where((f) =>
        f.startsWith('.github/workflows/') ||
        f == 'pubspec.lock' ||
        f.endsWith('/pubspec.lock') ||
        f == 'Cargo.lock' ||
        RegExp(r'^(macos|windows|linux|ios|android)/').hasMatch(f) ||
        f.startsWith('installer/') ||
        // 다른 언어의 의존성·빌드 설정 (PLAN.md 3.8.2a)
        RegExp(r'(^|/)(package-lock\.json|yarn\.lock|pnpm-lock\.yaml|go\.sum|Podfile\.lock|Dockerfile)$').hasMatch(f) ||
        RegExp(r'\.(gradle|gradle\.kts|csproj)$').hasMatch(f))
    .toList();

/// 릴리스 노트 초안 (PLAN.md 3.8.4): 종류별로 묶은 목록.
/// 병합 커밋과 버전 올림 커밋은 뺀다.
String draftReleaseNotes(
  List<Commit> commits, {
  required String featuresTitle,
  required String fixesTitle,
  required String otherTitle,
}) {
  final features = <String>[];
  final fixes = <String>[];
  final other = <String>[];
  for (final c in commits) {
    if (c.isMerge || c.isRelease) continue;
    final line = '- ${c.description} (${c.shortHash})';
    switch (c.kind) {
      case CommitKind.feat:
        features.add(line);
      case CommitKind.fix || CommitKind.perf:
        fixes.add(line);
      default:
        other.add(line);
    }
  }
  final out = StringBuffer();
  for (final (title, items) in [(featuresTitle, features), (fixesTitle, fixes), (otherTitle, other)]) {
    if (items.isEmpty) continue;
    if (out.isNotEmpty) out.writeln();
    out
      ..writeln('## $title')
      ..writeln()
      ..writeAll(items, '\n')
      ..writeln();
  }
  return out.toString().trimRight();
}

/// 태그 메시지에 쓸 표시 이름 (`tagging.md` §2: `<표시 이름> <버전>`).
/// conventions 앱은 lib/app_identity.dart → AppInfo.xcconfig, 아니면 저장소 이름.
String displayNameFor(String root, String fallback) {
  final identity = File('$root/lib/app_identity.dart');
  if (identity.existsSync()) {
    final m = RegExp(r"displayName = '([^']+)'").firstMatch(identity.readAsStringSync());
    if (m != null && !m.group(1)!.startsWith('__')) return m.group(1)!;
  }
  final xc = File('$root/macos/Runner/Configs/AppInfo.xcconfig');
  if (xc.existsSync()) {
    final m = RegExp(r'^PRODUCT_NAME\s*=\s*(.+)$', multiLine: true).firstMatch(xc.readAsStringSync());
    if (m != null) return m.group(1)!.trim();
  }
  return fallback;
}
