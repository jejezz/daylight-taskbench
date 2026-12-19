// 올라간 릴리스에서 이 OS의 설치 파일을 고르고, 방금 만든 것이 있으면 다시 받지 않는다.

import 'dart:io';

import 'package:daylight_taskbench/core/command_log.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/docks/branch/github/models.dart';
import 'package:daylight_taskbench/docks/branch/release/os_package.dart';
import 'package:daylight_taskbench/docks/branch/repo/repo_controller.dart';
import 'package:flutter_test/flutter_test.dart';

const _assets = [
  ReleaseAsset('SHA256SUMS.txt', 10),
  ReleaseAsset('App-1.0.0-android.apk', 10),
  ReleaseAsset('App-1.0.0-linux-x64.tar.gz', 10),
  ReleaseAsset('App-1.0.0-macos-universal.dmg', 10),
  ReleaseAsset('App-1.0.0-windows-x64-setup.exe', 4),
];

void main() {
  test('이 OS에서 실행할 설치 파일을 고른다', () {
    expect(installerFor(PackageOs.windows, _assets)?.name, 'App-1.0.0-windows-x64-setup.exe');
    expect(installerFor(PackageOs.macos, _assets)?.name, 'App-1.0.0-macos-universal.dmg');
    expect(installerFor(PackageOs.linux, _assets), isNull);
  });

  test('dist의 파일이 올라간 것과 같은 크기면 받지 않고 그것을 쓴다', () async {
    final root = await Directory.systemTemp.createTemp('links-');
    addTearDown(() => root.delete(recursive: true));
    final built = File('${root.path}${Platform.pathSeparator}dist${Platform.pathSeparator}${_assets.last.name}');
    await built.create(recursive: true);
    await built.writeAsString('abcd');
    final runner = CommandRunner(log: CommandLog(), path: Platform.environment['PATH'] ?? '');
    await runner.run(['git', 'init', '-q'], workingDirectory: root.path);
    final repo = (await RepoController.open(runner, root.path)).$1!;
    addTearDown(repo.dispose);

    final got = await fetchInstaller(repo, 'v1.0.0', _assets.last);

    expect(File(got.path!).resolveSymbolicLinksSync(), built.resolveSymbolicLinksSync());
    expect(runner.log.entries.any((e) => e.args.first == 'gh'), isFalse);
  });
}
