// 프로젝트 검색·바꾸기 (PLAN.md 단계 18): 엔진, 바꾸기 규칙, 열린 탭과 디스크를 나눠 바꾸는 컨트롤러.

import 'dart:io';

import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/explorer/project_search.dart';
import 'package:daylight_taskbench/explorer/project_search_controller.dart';
import 'package:flutter_test/flutter_test.dart';

import '../path_support.dart';

Future<Directory> _project() async {
  final dir = await Directory.systemTemp.createTemp('search_');
  addTearDown(() => dir.delete(recursive: true));
  Future<void> put(String rel, Object content) async {
    final f = File('${dir.path}/$rel');
    await f.parent.create(recursive: true);
    content is List<int> ? await f.writeAsBytes(content) : await f.writeAsString(content as String);
  }

  await put('lib/main.dart', 'void main() {\n  runApp(App());\n}\n');
  await put('lib/app.dart', 'class App {}\nclass AppBar {}\n');
  await put('win/App.axaml.cs', 'partial class App\r\n{\r\n}\r\n');
  await put('build/out.dart', 'class App {}\n'); // 건너뛰는 폴더
  await put('assets/logo.png', [0x89, 0x50, 0, 0x41, 0x70, 0x70]); // 바이너리
  return dir;
}

List<String> _files(Directory d) => [
  for (final e in d.listSync(recursive: true))
    if (e is File) e.path.substring(d.path.length + 1).replaceAll(r'\', '/'),
]..sort();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('찾기', () {
    test('파일별로 줄·칸을 돌려주고 빌드 폴더·바이너리는 건너뛴다', () async {
      final d = await _project();
      final r = await searchProject(
        SearchRequest(root: d.path, query: 'App', options: const SearchOptions(wholeWord: true)),
      );
      expect(r.error, isNull);
      final rel = r.files.map((f) => f.relative).toList();
      expect(rel, unorderedEquals(['lib/app.dart', 'lib/main.dart', 'win/App.axaml.cs']));
      final main = r.files.firstWhere((f) => f.relative == 'lib/main.dart');
      expect(main.matches.single.line, 2);
      expect(main.matches.single.column, 10);
      expect(main.matches.single.preview, 'runApp(App());');
      expect(main.matches.single.previewStart, 7);
    });

    test('대소문자·단어 단위·정규식', () {
      final d = Directory.systemTemp.createTempSync('search_');
      addTearDown(() => d.deleteSync(recursive: true));
      File('${d.path}/a.txt').writeAsStringSync('App app AppBar\n');
      List<int> cols(SearchOptions o, String q) => [
        for (final f in searchFiles(SearchRequest(root: d.path, query: q, options: o), ['a.txt']).files)
          for (final m in f.matches) m.column,
      ];
      expect(cols(const SearchOptions(), 'app'), [1, 5, 9]);
      expect(cols(const SearchOptions(matchCase: true), 'app'), [5]);
      expect(cols(const SearchOptions(wholeWord: true), 'app'), [1, 5]);
      expect(cols(const SearchOptions(regex: true, matchCase: true), r'App\w+'), [9]);
    });

    test('틀린 정규식은 오류로 돌려준다', () async {
      final r = await searchProject(
        const SearchRequest(root: '/nowhere', query: '(', options: SearchOptions(regex: true)),
      );
      expect(r.error, isNotNull);
      expect(r.files, isEmpty);
    });

    test('열린 탭의 글(overrides)에서 찾는다', () async {
      final d = await _project();
      final path = '${d.path}/lib/app.dart';
      final r = searchFiles(
        SearchRequest(root: d.path, query: 'Widget', overrides: {path: 'class Widget {}'}),
        _files(d),
      );
      expect(slashed(r.files.single.path), slashed(path));
    });

    test('한도에서 멈추고 truncated 를 알린다', () {
      final d = Directory.systemTemp.createTempSync('search_');
      addTearDown(() => d.deleteSync(recursive: true));
      File('${d.path}/a.txt').writeAsStringSync('x x x x x\n');
      final r = searchFiles(SearchRequest(root: d.path, query: 'x', limit: 3), ['a.txt']);
      expect(r.total, 3);
      expect(r.truncated, isTrue);
    });

    test('긴 줄의 오른쪽 일치는 앞을 줄여 보인다', () {
      final d = Directory.systemTemp.createTempSync('search_');
      addTearDown(() => d.deleteSync(recursive: true));
      File('${d.path}/a.txt').writeAsStringSync('${'y' * 300}needle\n');
      final m = searchFiles(SearchRequest(root: d.path, query: 'needle'), ['a.txt']).files.single.matches.single;
      expect(m.preview.startsWith('…'), isTrue);
      expect(m.preview.substring(m.previewStart, m.previewStart + 6), 'needle');
      expect(m.column, 301);
    });
  });

  group('바꾸기 규칙', () {
    test('글자 그대로 바꾸고 개수를 센다', () {
      final (t, n) = replaceInText('a.b a.b', 'a.b', r'$1', const SearchOptions());
      expect(t, r'$1 $1');
      expect(n, 2);
    });

    test('정규식이면 \$1·\$&·\$\$를 푼다', () {
      final (t, n) = replaceInText(
        'foo(1) foo(22)',
        r'foo\((\d+)\)',
        r'bar[$1]{$&}$$',
        const SearchOptions(regex: true),
      );
      expect(t, r'bar[1]{foo(1)}$ bar[22]{foo(22)}$');
      expect(n, 2);
    });

    test('CRLF 줄 끝을 지킨다', () {
      final (t, _) = replaceInText('App\r\nApp\r\n', 'App', 'Main', const SearchOptions());
      expect(t, 'Main\r\nMain\r\n');
    });
  });

  group('컨트롤러', () {
    test('열린 파일은 편집기 글을, 나머지는 디스크를 바꾼다', () async {
      final d = await _project();
      final editor = EditorController();
      addTearDown(editor.dispose);
      final appPath = '${d.path}/lib/app.dart';
      await editor.openFile(appPath);

      final c = ProjectSearchController(rootOf: () => d.path, editor: editor);
      addTearDown(c.dispose);
      c.setOptions(const SearchOptions(wholeWord: true));
      c.query.text = 'App';
      await c.rerun();
      expect(c.result.files, hasLength(3));

      c.replacement.text = 'Main';
      final out = await c.replaceAll();
      expect(out.files, 3);
      expect(out.count, 3); // 단어 단위: runApp·AppBar 는 빼고 App 만
      expect(out.skipped, isEmpty);

      // 열린 탭: 편집기 글만 바뀌고(수정됨) 디스크는 그대로.
      final tab = editor.tabFor(appPath)!;
      expect(tab.controller.text, 'class Main {}\nclass AppBar {}\n');
      expect(tab.dirty, isTrue);
      expect(File(appPath).readAsStringSync(), 'class App {}\nclass AppBar {}\n');
      // 열리지 않은 파일: 디스크에 바로, CRLF 유지.
      expect(File('${d.path}/lib/main.dart').readAsStringSync(), contains('runApp(Main());'));
      expect(File('${d.path}/win/App.axaml.cs').readAsStringSync(), 'partial class Main\r\n{\r\n}\r\n');
      // 바꾼 뒤 다시 찾았다 — 남은 것은 빌드 폴더뿐이라 결과가 없다.
      expect(c.result.files, isEmpty);
    });

    test('저장소가 바뀌면 앞 저장소의 결과는 보이지 않는다', () async {
      var root = '/repo-a';
      final c = ProjectSearchController(
        rootOf: () => root,
        search: (r) async => const SearchResult(
          files: [FileMatches(path: '/repo-a/x', relative: 'x', matches: [])],
        ),
      );
      addTearDown(c.dispose);
      c.query.text = 'q';
      await c.rerun();
      expect(c.result.files, hasLength(1));
      root = '/repo-b';
      expect(c.result.files, isEmpty);
    });

    test('늦게 끝난 앞 찾기의 결과는 버린다', () async {
      final calls = <String>[];
      final c = ProjectSearchController(
        rootOf: () => '/r',
        search: (r) async {
          calls.add(r.query);
          if (r.query == 'slow') await Future<void>.delayed(const Duration(milliseconds: 50));
          return SearchResult(
            files: [FileMatches(path: '/r/${r.query}', relative: r.query, matches: const [])],
          );
        },
      );
      addTearDown(c.dispose);
      c.query.text = 'slow';
      final first = c.rerun();
      c.query.text = 'fast';
      await c.rerun();
      await first;
      expect(c.result.files.single.relative, 'fast');
    });
  });
}
