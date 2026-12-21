// 언어 매핑 (PLAN.md 단계 18): Avalonia·Gradle 파일이 색과 주석 기호를 갖는다.

import 'package:daylight_taskbench/editor/file_language.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Avalonia·.NET 파일', () {
    expect(FileLanguage.of('/a/App.axaml').label, 'AXAML');
    expect(FileLanguage.of('/a/App.axaml.cs').label, 'C#');
    expect(FileLanguage.of('/a/MainWindow.xaml').label, 'XAML');
    for (final f in ['A.csproj', 'Directory.Build.props', 'B.targets', 'C.slnx']) {
      expect(FileLanguage.of('/a/$f').label, 'MSBuild', reason: f);
    }
    expect(FileLanguage.of(r'C:\p\Program.CS').id, 'csharp');
  });

  test('Gradle·Android 파일', () {
    expect(FileLanguage.of('/a/Main.java').id, 'java');
    expect(FileLanguage.of('/a/gradle/libs.versions.toml').label, 'TOML');
    expect(FileLanguage.of('/a/build.gradle.kts').id, 'kotlin');
    expect(FileLanguage.of('/a/proguard-rules.pro').lineComment, '#');
    expect(FileLanguage.of('/a/gradlew').id, 'bash');
  });

  test('이름 전체로 정하는 파일이 확장자보다 먼저다', () {
    expect(FileLanguage.of('/a/CMakeLists.txt').id, 'cmake');
    expect(FileLanguage.of('/a/Podfile').id, 'ruby');
    expect(FileLanguage.of('/a/.gitignore').lineComment, '#');
    expect(FileLanguage.of('/a/notes.txt'), same(FileLanguage.plain));
  });

  test('주석 기호', () {
    final dart = FileLanguage.of('a.dart');
    expect(dart.lineComment, '//');
    expect(dart.blockComment, ('/*', '*/'));
    final xml = FileLanguage.of('a.axaml');
    expect(xml.lineComment, isNull);
    expect(xml.blockComment, ('<!--', '-->'));
    expect(FileLanguage.of('a.yaml').lineComment, '#');
    expect(FileLanguage.of('a.sql').lineComment, '--');
    expect(FileLanguage.of('a.json').canComment, isFalse);
    expect(FileLanguage.plain.canComment, isFalse);
  });
}
