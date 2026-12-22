// 설정 창 "도구" 구역의 설치 명령. 설치는 앱이 몰래 하지 않는다 — 명령을 보이고 사용자가 터미널에서 돌린다
// (언어 서버는 lsp/server_setup.dart).

import 'dart:io';

import '../lsp/server_setup.dart';
import 'command_runner.dart';

/// 도구 이름 → (winget 패키지, brew 인자). null 이면 그 OS 에는 안내할 명령이 없다.
const _packages = <String, (String?, String?)>{
  'git': ('Git.Git', 'git'),
  'gh': ('GitHub.cli', 'gh'),
  'adb': ('Google.PlatformTools', '--cask android-platform-tools'),
  'node': ('OpenJS.NodeJS.LTS', 'node'),
  'dotnet': ('Microsoft.DotNet.SDK.10', '--cask dotnet-sdk'),
  'java': ('Microsoft.OpenJDK.21', '--cask temurin'),
  'iscc': ('JRSoftware.InnoSetup', null),
  'flutter': (null, '--cask flutter'),
  'vswhere': ('Microsoft.VisualStudio.2022.BuildTools', null),
};

/// npm 전역 패키지 — 두 OS 의 명령이 같다 (Node.js 가 먼저 있어야 한다).
const _npmPackages = {'tsc': 'typescript', 'typescript-language-server': 'typescript-language-server'};

/// 도구 이름 → 설치 방법을 적은 공식 문서. 명령이 없는 OS 에서도 길이 있게 모든 도구에 둔다.
const installGuides = {
  'git': 'https://git-scm.com/downloads',
  'gh': 'https://cli.github.com/',
  'flutter': 'https://docs.flutter.dev/get-started/install',
  'dart': 'https://docs.flutter.dev/get-started/install',
  'adb': 'https://developer.android.com/tools/releases/platform-tools',
  'node': 'https://nodejs.org/en/download',
  'tsc': 'https://www.typescriptlang.org/download/',
  'typescript-language-server': 'https://github.com/typescript-language-server/typescript-language-server',
  'dotnet': 'https://dotnet.microsoft.com/download',
  'csharp-ls': 'https://github.com/razzmatazz/csharp-language-server',
  'vswhere': 'https://visualstudio.microsoft.com/downloads/',
  'java': 'https://learn.microsoft.com/java/openjdk/download',
  'iscc': 'https://jrsoftware.org/isdl.php',
};

/// [name]을 이 컴퓨터에 설치하는 터미널 한 줄. 없으면 null.
String? installCommandFor(String name, {bool? windows}) {
  if (_npmPackages[name] case final npm?) return 'npm install --global $npm';
  final package = _packages[name];
  if (package == null) return null;
  if (windows ?? Platform.isWindows) {
    final id = package.$1;
    return id == null ? null : 'winget install -e --id $id';
  }
  final brew = package.$2;
  return brew == null ? null : 'brew install $brew';
}

/// [installCommandFor]에 이 컴퓨터를 봐야 아는 것을 더한다: csharp-ls 는 설치된 .NET SDK 판에 맞춰 고른다.
/// .NET SDK 가 없거나 너무 오래되면 null.
Future<String?> findInstallCommand(String name, CommandRunner runner) async {
  if (name != 'csharp-ls') return installCommandFor(name);
  if (runner.locate('dotnet') == null) return null;
  final r = await runner.run(['dotnet', '--version'], quiet: true);
  final major = r.ok ? majorOf(versionIn(r.stdout)) : null;
  if (major == null) return null;
  final pin = csharpLsVersionFor(major);
  if (pin == '') return null;
  return 'dotnet tool install --global csharp-ls${pin == null ? '' : ' --version $pin'}';
}
