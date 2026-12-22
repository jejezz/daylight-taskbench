// 설정 창 "도구" 구역의 설치 명령. 설치는 앱이 몰래 하지 않는다 — 명령을 보이고 사용자가 터미널에서 돌린다
// (언어 서버는 lsp/server_setup.dart).

import 'dart:io';

/// 도구 이름 → (winget 패키지, brew 인자). null 이면 그 OS 에는 안내할 명령이 없다.
const _packages = <String, (String?, String?)>{
  'git': ('Git.Git', 'git'),
  'gh': ('GitHub.cli', 'gh'),
  'adb': ('Google.PlatformTools', '--cask android-platform-tools'),
  'node': ('OpenJS.NodeJS.LTS', 'node'),
  'dotnet': ('Microsoft.DotNet.SDK.10', '--cask dotnet-sdk'),
  'java': ('Microsoft.OpenJDK.21', '--cask temurin'),
  'iscc': ('JRSoftware.InnoSetup', null),
};

/// [name]을 이 컴퓨터에 설치하는 터미널 한 줄. 없으면 null.
String? installCommandFor(String name, {bool? windows}) {
  final package = _packages[name];
  if (package == null) return null;
  if (windows ?? Platform.isWindows) {
    final id = package.$1;
    return id == null ? null : 'winget install -e --id $id';
  }
  final brew = package.$2;
  return brew == null ? null : 'brew install $brew';
}
