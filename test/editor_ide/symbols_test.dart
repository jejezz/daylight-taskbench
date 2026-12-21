// 파일 개요·심볼 (PLAN.md 단계 20): 정규식 선언 찾기.

import 'package:daylight_taskbench/editor/symbols.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _names(String text, String lang) => [
  for (final s in extractSymbols(text, lang)) '${s.container == null ? '' : '${s.container}.'}${s.name}:${s.line}',
];

void main() {
  test('Dart: 타입·생성자·필드·getter·메서드, 함수 본문 안(지역 변수·호출)은 빼고', () {
    const text = '''
import 'x.dart';

/// doc
class Foo extends Bar {
  Foo(this.a);
  final int a;
  static const k = 1;
  @override
  Widget build(BuildContext context) {
    final x = compute(a);
    print('x');
    return Container();
  }
  int get size => 3;
  Future<void> _load() async {}
}

enum Color { red }
mixin Fly on Bar {}
extension type Id(int v) {}

void main() => runApp(App());
final router = GoRouter();
''';
    expect(_names(text, 'dart'), [
      'Foo:4', 'Foo.Foo:5', 'Foo.a:6', 'Foo.k:7', 'Foo.build:9', 'Foo.size:14', 'Foo._load:15',
      'Color:18', 'Fly:19', 'Id:20', 'main:22', 'router:23',
    ]);
    final build = extractSymbols(text, 'dart').firstWhere((s) => s.name == 'build');
    expect((build.kind, build.column), (SymbolKind.method, 10));
  });

  test('C#: 여는 괄호가 다음 줄이어도 클래스 안으로 본다', () {
    const text = '''
namespace App;
public partial class MainWindow : Window
{
    private readonly int _count = 0;
    public string Title { get; set; }
    public MainWindow()
    {
        InitializeComponent();
        var x = Foo(1);
    }
    private async Task LoadAsync(int n) => await Task.Delay(n);
}
public record Person(string Name);
''';
    expect(_names(text, 'csharp'), [
      'MainWindow:2', 'MainWindow._count:4', 'MainWindow.Title:5', 'MainWindow.MainWindow:6',
      'MainWindow.LoadAsync:11', 'Person:13',
    ]);
  });

  test('Kotlin·Java', () {
    expect(_names('''
data class User(val name: String)
object Repo {
  fun load(id: Int): User = TODO()
  private val cache = mutableMapOf<Int, User>()
}
fun <T> List<T>.second(): T = this[1]
''', 'kotlin'), ['User:1', 'Repo:2', 'Repo.load:3', 'Repo.cache:4', 'second:6']);
    expect(_names('''
public class Main {
    private static final int MAX = 3;
    public static void main(String[] args) {
        System.out.println(MAX);
    }
}
''', 'java'), ['Main:1', 'Main.MAX:2', 'Main.main:3']);
  });

  test('Gradle (Groovy·Kotlin DSL): 작업과 함수', () {
    expect(_names('''
plugins { id("com.android.application") }
tasks.register<Copy>("copyThings") { }
val generate by tasks.registering { }
task clean(type: Delete) { }
fun helper(x: Int) = x
''', 'gradle'), ['copyThings:2', 'generate:3', 'clean:4', 'helper:5']);
  });

  test('XAML·Android 리소스', () {
    const axaml = '''<Window x:Class="App.MainWindow">
  <Window.Resources><SolidColorBrush x:Key="Accent" Color="Red"/></Window.Resources>
  <Button x:Name="OkButton" Content="{StaticResource Accent}"/>
</Window>''';
    expect(_names(axaml, 'xml'), ['Accent:2', 'OkButton:3']);
    expect(_names('<resources>\n  <string name="app_name">A</string>\n  <color name="brand">#fff</color>\n</resources>', 'xml'),
        ['app_name:2', 'brand:3']);
    expect(_names('<Button android:id="@+id/ok_button" />', 'xml'), ['ok_button:1']);
  });

  test('TOML (버전 카탈로그)·YAML·Markdown', () {
    expect(_names('[versions]\nagp = "8.1"\n[libraries]\nandroidx-core-ktx = { group = "x" }\n', 'ini'),
        ['versions:1', 'versions.agp:2', 'libraries:3', 'libraries.androidx-core-ktx:4']);
    expect(_names('name: app\ndescription: |\n  key: not\ndependencies:\n  flutter:\n    sdk: flutter\n  http: ^1.0.0\n', 'yaml'),
        ['name:1', 'description:2', 'dependencies:4', 'dependencies.flutter:5', 'dependencies.http:7']);
    expect(_names('# Title\n```\n# not\n```\n## Part\ntext\n', 'markdown'), ['Title:1', 'Title.Part:5']);
  });

  test('TypeScript·Swift', () {
    expect(_names('''
export interface Props { a: string }
export function render(p: Props) {}
export const handler = async (req) => {}
class Store {
  load(id: number): void {
  }
}
''', 'typescript'), ['Props:1', 'render:2', 'handler:3', 'Store:4', 'Store.load:5']);
    expect(_names('struct ContentView: View {\n  var body: some View { Text("x") }\n  func tap() {}\n}\n', 'swift'),
        ['ContentView:1', 'ContentView.body:2', 'ContentView.tap:3']);
  });

  test('모르는 언어는 빈 목록', () {
    expect(extractSymbols('anything', 'plain'), isEmpty);
    expect(hasSymbols('plain'), isFalse);
    expect(hasSymbols('dart'), isTrue);
  });
}
