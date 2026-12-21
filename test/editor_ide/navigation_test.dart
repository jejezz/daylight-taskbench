// 정의로 이동·짝 파일·심볼 색인 (PLAN.md 단계 20).

import 'dart:io';

import 'package:daylight_taskbench/editor/navigation.dart';
import 'package:daylight_taskbench/editor/symbol_index.dart';
import 'package:daylight_taskbench/editor/symbols.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late String root;
  final sep = Platform.pathSeparator;
  String p(String rel) => '$root$sep${rel.replaceAll('/', sep)}';
  File write(String rel, String text) => File(p(rel))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('nav_');
    root = dir.resolveSymbolicLinksSync();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// [text]에서 `|` 자리에 커서를 두고 정의를 찾는다.
  Future<List<NavTarget>> at(String rel, String textWithCursor, {bool index = true}) {
    final i = textWithCursor.indexOf('|');
    final text = textWithCursor.replaceFirst('|', '');
    write(rel, text);
    final before = text.substring(0, i);
    final line = '\n'.allMatches(before).length;
    final offset = i - (before.lastIndexOf('\n') + 1);
    return findDefinitions(
      path: p(rel),
      text: text,
      lineIndex: line,
      offset: offset,
      root: root,
      projectSymbols: index ? () async => indexProjectSync(root) : null,
    );
  }

  test('wordAt: 커서 앞뒤의 식별자', () {
    expect(wordAt('final foo = bar.baz();', 7), 'foo');
    expect(wordAt('final foo = bar.baz();', 9), 'foo'); // 낱말 바로 뒤
    expect(wordAt('a + b', 2), isNull);
  });

  test('지금 파일의 선언이 먼저, 선언 줄 자신은 뒤로', () async {
    final r = await at('lib/a.dart', 'class Foo {}\nvoid main() {\n  Fo|o();\n}\n');
    expect(r.single.path, p('lib/a.dart'));
    expect((r.single.line, r.single.column), (1, 7));
  });

  test('다른 파일의 타입 — 같은 언어가 먼저, 타입 선언이 먼저', () async {
    write('lib/model.dart', 'class User {\n  User(this.name);\n  final String name;\n}\n');
    write('Other.cs', 'class User {}\n');
    final r = await at('lib/main.dart', 'void main() {\n  final u = Us|er("a");\n}\n');
    expect(r.single.path, p('lib/model.dart'));
    expect(r.single.line, 1);
  });

  test('XAML 의 이름은 C# 에서 찾는다 (같은 언어가 없으면 전부)', () async {
    write('Views/MainWindow.axaml.cs', 'public partial class MainWindow : Window\n{\n    public string Greeting { get; set; }\n}\n');
    final r = await at('Views/MainWindow.axaml', '<Window x:Class="App.Views.MainWindow">\n  <TextBlock Text="{Binding Gree|ting}"/>\n</Window>\n');
    expect(r.single.path, p('Views/MainWindow.axaml.cs'));
    expect(r.single.line, 3);
  });

  test('Avalonia {StaticResource Key} → x:Key', () async {
    write('App.axaml', '<Application>\n  <Application.Resources>\n    <SolidColorBrush x:Key="Accent" Color="Red"/>\n  </Application.Resources>\n</Application>\n');
    final r = await at('Views/Page.axaml', '<Border Background="{StaticResource Acc|ent}"/>\n');
    expect(r.single.path, p('App.axaml'));
    expect(r.single.line, 3);
  });

  test('Dart import: 상대 경로·이 패키지·package_config', () async {
    write('pubspec.yaml', 'name: app\n');
    write('lib/src/util.dart', '');
    final rel = await at('lib/main.dart', "import 'src/ut|il.dart';\n");
    expect(rel.single.path, p('lib/src/util.dart'));
    final own = await at('lib/main.dart', "import 'package:app/src/u|til.dart';\n");
    expect(own.single.path, p('lib/src/util.dart'));
    write('deps/http/lib/http.dart', '');
    write('.dart_tool/package_config.json',
        '{"configVersion":2,"packages":[{"name":"http","rootUri":"../deps/http","packageUri":"lib/"}]}');
    final dep = await at('lib/main.dart', "import 'package:http/ht|tp.dart';\n");
    expect(dep.single.path, p('deps/http/lib/http.dart'));
    expect(await at('lib/main.dart', "import 'dart:i|o';\n", index: false), isEmpty);
  });

  test('Gradle 버전 카탈로그: libs.… → libs.versions.toml 의 그 줄', () async {
    write('gradle/libs.versions.toml', '''
[versions]
agp = "8.5.0"

[libraries]
androidx-core-ktx = { group = "androidx.core", name = "core-ktx", version = "1.13.1" }

[plugins]
android-application = { id = "com.android.application", version.ref = "agp" }
''');
    final lib = await at('app/build.gradle.kts', 'dependencies {\n  implementation(libs.androidx.co|re.ktx)\n}\n');
    expect(lib.single.path, p('gradle/libs.versions.toml'));
    expect(lib.single.line, 5);
    final plugin = await at('app/build.gradle.kts', 'plugins {\n  alias(libs.plugins.android.appl|ication)\n}\n');
    expect(plugin.single.line, 8);
    final version = await at('build.gradle', 'def v = libs.versions.a|gp.get()\n');
    expect(version.single.line, 2);
  });

  test('Android 리소스: R.string.x·@layout/x·R.id.x', () async {
    write('app/src/main/res/values/strings.xml', '<resources>\n  <string name="app_name">A</string>\n</resources>\n');
    write('app/src/main/res/layout/activity_main.xml', '<LinearLayout>\n  <Button android:id="@+id/ok_button"/>\n</LinearLayout>\n');
    write('app/src/main/res/drawable-hdpi/ic_logo.png', 'png');
    final s = await at('app/src/main/java/a/Main.kt', 'val t = getString(R.string.app_n|ame)\n');
    expect((s.single.path, s.single.line), (p('app/src/main/res/values/strings.xml'), 2));
    final l = await at('app/src/main/AndroidManifest.xml', '<activity android:layout="@layout/activity_m|ain"/>\n');
    expect(l.single.path, p('app/src/main/res/layout/activity_main.xml'));
    final id = await at('app/src/main/java/a/Main.kt', 'findViewById(R.id.ok_bu|tton)\n');
    expect(id.single.line, 2);
    final png = await at('app/src/main/java/a/Main.kt', 'setImage(R.drawable.ic_l|ogo)\n');
    expect(png.single.path, p('app/src/main/res/drawable-hdpi/ic_logo.png'));
  });

  test('짝 파일 후보', () {
    expect(companionCandidates('/p/Views/Main.axaml'), ['/p/Views/Main.axaml.cs']);
    expect(companionCandidates('/p/Views/Main.axaml.cs'), ['/p/Views/Main.axaml']);
    expect(companionCandidates('/p/app/lib/src/a.dart'), ['/p/app/test/src/a_test.dart']);
    expect(companionCandidates('/p/app/test/src/a_test.dart'), ['/p/app/lib/src/a.dart']);
    expect(companionCandidates('/p/app/src/main/kotlin/x/Foo.kt'), ['/p/app/src/test/kotlin/x/FooTest.kt']);
    expect(companionCandidates('/p/app/src/test/kotlin/x/FooTest.kt'), ['/p/app/src/main/kotlin/x/Foo.kt']);
    expect(companionCandidates(r'C:\p\Views\Main.xaml'), [r'C:\p\Views\Main.xaml.cs']);
    expect(companionCandidates('/p/README.md'), isEmpty);
    expect(companionOf('/p/Views/Main.axaml', exists: (f) => f.endsWith('.cs')), '/p/Views/Main.axaml.cs');
    expect(companionOf('/p/Views/Main.axaml', exists: (_) => false), isNull);
  });

  test('색인: 코드·XAML·카탈로그만, 설정 파일·큰 파일은 빼고', () {
    write('lib/a.dart', 'class A {}\n');
    write('pubspec.yaml', 'name: x\n');
    write('README.md', '# Title\n');
    write('gradle/libs.versions.toml', '[versions]\nagp = "1"\n');
    write('config.toml', '[x]\ny = 1\n');
    write('build/gen.dart', 'class Generated {}\n'); // 건너뛰는 폴더
    write('lib/big.dart', 'class Big {}\n${'// x\n' * (maxIndexedFileBytes ~/ 5)}');
    final names = {for (final s in indexProjectSync(root)) '${s.path}#${s.symbol.name}'};
    expect(names, {'lib/a.dart#A', 'gradle/libs.versions.toml#versions', 'gradle/libs.versions.toml#agp'});
  });

  test('SymbolIndex: 한 번 만들고, invalidate·시간이 지나면 다시', () async {
    var builds = 0;
    var now = DateTime(2026);
    final index = SymbolIndex(
      build: (r) async {
        builds++;
        return [IndexedSymbol('a', CodeSymbol(name: 'x', kind: SymbolKind.type, line: 1, column: 1))];
      },
      now: () => now,
    );
    await index.symbols('/r');
    await index.symbols('/r');
    expect(builds, 1);
    index.invalidate();
    await index.symbols('/r');
    expect(builds, 2);
    now = now.add(const Duration(minutes: 1));
    await index.symbols('/r');
    expect(builds, 3);
    await index.symbols('/other');
    expect(builds, 4);
  });
}
