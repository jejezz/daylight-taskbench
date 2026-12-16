// 탐색기 파일 작업(복사·이동·이름 바꾸기·삭제·새 폴더)과 제목 없는 탭.

import 'dart:io';

import 'package:daylight_taskbench/editor/editor_controller.dart';
import 'package:daylight_taskbench/editor/editor_tab.dart';
import 'package:daylight_taskbench/explorer/file_ops.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  String at(String rel) => p.join(root.path, rel);
  File write(String rel, [String text = 'x']) {
    final f = File(at(rel));
    f.parent.createSync(recursive: true);
    return f..writeAsStringSync(text);
  }

  setUp(() => root = Directory.systemTemp.createTempSync('fileops_'));
  tearDown(() => root.deleteSync(recursive: true));

  group('이름 검사', () {
    test('경로 구분자·쓸 수 없는 글자·빈 이름·점은 거부한다', () {
      for (final bad in ['', ' ', '.', '..', 'a/b', r'a\b', 'a:b', 'a?', 'x.', 'a\tb']) {
        expect(isValidEntryName(bad), isFalse, reason: '"$bad"');
      }
      for (final good in ['a.dart', '.gitignore', 'My File (1).txt', '한글.md']) {
        expect(isValidEntryName(good), isTrue, reason: good);
      }
    });

    test('겹치지 않는 이름: 복사본, 복사본 2 (확장자는 뒤에)', () {
      write('a.txt');
      expect(uniqueName(root.path, 'b.txt'), 'b.txt');
      expect(uniqueName(root.path, 'a.txt'), 'a copy.txt');
      write('a copy.txt');
      expect(uniqueName(root.path, 'a.txt'), 'a copy 2.txt');
    });
  });

  group('복사', () {
    test('파일을 다른 폴더로 복사하면 원본이 남는다', () async {
      write('a.txt', 'hello');
      Directory(at('d')).createSync();
      final r = await transfer(source: at('a.txt'), destDir: at('d'), move: false);
      expect(r.ok, isTrue);
      expect(File(at('d/a.txt')).readAsStringSync(), 'hello');
      expect(File(at('a.txt')).existsSync(), isTrue);
    });

    test('폴더는 안의 것까지 복사한다', () async {
      write('src/one.txt', '1');
      write('src/sub/two.txt', '2');
      Directory(at('dest')).createSync();
      final r = await transfer(source: at('src'), destDir: at('dest'), move: false);
      expect(r.ok, isTrue);
      expect(File(at('dest/src/sub/two.txt')).readAsStringSync(), '2');
      expect(File(at('src/one.txt')).existsSync(), isTrue);
    });

    test('같은 폴더에 붙여넣으면 묻지 않고 복사본을 만든다', () async {
      write('a.txt', 'a');
      final r = await transfer(source: at('a.txt'), destDir: root.path, move: false);
      expect(r.ok, isTrue);
      expect(p.basename(r.path!), 'a copy.txt');
      expect(File(at('a.txt')).readAsStringSync(), 'a');
    });

    test('이름이 겹치면 exists, 바꾸기·둘 다 두기를 고를 수 있다', () async {
      write('a.txt', 'new');
      write('d/a.txt', 'old');
      final fail = await transfer(source: at('a.txt'), destDir: at('d'), move: false);
      expect(fail.status, FileOpStatus.exists);
      expect(File(at('d/a.txt')).readAsStringSync(), 'old');

      final both = await transfer(source: at('a.txt'), destDir: at('d'), move: false, onExists: ConflictAction.keepBoth);
      expect(p.basename(both.path!), 'a copy.txt');
      expect(File(at('d/a.txt')).readAsStringSync(), 'old');

      final replaced = await transfer(source: at('a.txt'), destDir: at('d'), move: false, onExists: ConflictAction.replace);
      expect(replaced.ok, isTrue);
      expect(File(at('d/a.txt')).readAsStringSync(), 'new');
    });

    test('폴더를 자기 자신이나 그 안으로는 보낼 수 없다', () async {
      write('src/sub/x.txt');
      for (final move in [true, false]) {
        final r = await transfer(source: at('src'), destDir: at('src/sub'), move: move);
        expect(r.status, FileOpStatus.intoSelf);
      }
      final self = await transfer(source: at('src'), destDir: at('src'), move: false);
      expect(self.status, FileOpStatus.intoSelf);
      expect(Directory(at('src/sub/src')).existsSync(), isFalse);
    });

    test('없는 원본은 missing', () async {
      final r = await transfer(source: at('nope'), destDir: root.path, move: false);
      expect(r.status, FileOpStatus.missing);
    });
  });

  group('이동', () {
    test('파일을 옮기면 원본이 사라진다', () async {
      write('a.txt', 'm');
      Directory(at('d')).createSync();
      final r = await transfer(source: at('a.txt'), destDir: at('d'), move: true);
      expect(r.ok, isTrue);
      expect(File(at('a.txt')).existsSync(), isFalse);
      expect(File(at('d/a.txt')).readAsStringSync(), 'm');
    });

    test('같은 폴더로의 이동은 아무것도 하지 않는다', () async {
      write('a.txt');
      final r = await transfer(source: at('a.txt'), destDir: root.path, move: true);
      expect(r.status, FileOpStatus.nothing);
      expect(File(at('a.txt')).existsSync(), isTrue);
    });

    test('폴더 이동', () async {
      write('src/one.txt', '1');
      Directory(at('dest')).createSync();
      final r = await transfer(source: at('src'), destDir: at('dest'), move: true);
      expect(r.ok, isTrue);
      expect(Directory(at('src')).existsSync(), isFalse);
      expect(File(at('dest/src/one.txt')).readAsStringSync(), '1');
    });

    test('겹치면 둘 다 두기: 이동한 것이 새 이름으로 간다', () async {
      write('a.txt', 'moved');
      write('d/a.txt', 'old');
      final r = await transfer(source: at('a.txt'), destDir: at('d'), move: true, onExists: ConflictAction.keepBoth);
      expect(p.basename(r.path!), 'a copy.txt');
      expect(File(at('d/a copy.txt')).readAsStringSync(), 'moved');
      expect(File(at('d/a.txt')).readAsStringSync(), 'old');
    });
  });

  group('이름 바꾸기', () {
    test('바꾼다', () async {
      write('a.txt', 'k');
      final r = await renameEntry(at('a.txt'), ' b.txt ');
      expect(r.ok, isTrue);
      expect(File(at('b.txt')).readAsStringSync(), 'k');
      expect(File(at('a.txt')).existsSync(), isFalse);
    });

    test('같은 이름이면 할 일 없음, 이미 있는 이름이면 exists, 잘못된 이름은 invalid', () async {
      write('a.txt');
      write('b.txt', 'other');
      expect((await renameEntry(at('a.txt'), 'a.txt')).status, FileOpStatus.nothing);
      expect((await renameEntry(at('a.txt'), 'b.txt')).status, FileOpStatus.exists);
      expect(File(at('b.txt')).readAsStringSync(), 'other');
      for (final bad in ['', 'x/y', '..']) {
        expect((await renameEntry(at('a.txt'), bad)).status, FileOpStatus.invalid, reason: bad);
      }
    });

    test('폴더 이름 바꾸기, 대소문자만 바꾸기', () async {
      write('dir/x.txt');
      expect((await renameEntry(at('dir'), 'Dir')).ok, isTrue);
      expect(File(at('Dir/x.txt')).existsSync(), isTrue);
    });
  });

  group('삭제·새 폴더', () {
    test('폴더는 안의 것까지 지운다', () async {
      write('d/sub/x.txt');
      final r = await deleteEntry(at('d'));
      expect(r.ok, isTrue);
      expect(Directory(at('d')).existsSync(), isFalse);
      expect((await deleteEntry(at('d'))).status, FileOpStatus.missing);
    });

    test('새 폴더: 하위 경로도 만들고 밖으로 나가는 경로·겹치는 이름은 거부한다', () async {
      final ok = await createFolder(rootDir: root.path, dir: root.path, name: 'a/b');
      expect(ok.ok, isTrue);
      expect(Directory(at('a/b')).existsSync(), isTrue);
      expect((await createFolder(rootDir: root.path, dir: root.path, name: 'a')).status, FileOpStatus.exists);
      for (final bad in ['', '../x', '/abs', 'a:b', 'a//b']) {
        expect((await createFolder(rootDir: root.path, dir: root.path, name: bad)).status, FileOpStatus.invalid, reason: bad);
      }
    });
  });

  group('제목 없는 탭', () {
    late EditorController editor;
    setUp(() => editor = EditorController());
    tearDown(() => editor.dispose());

    test('번호가 겹치지 않게 열고, 빈 탭은 수정으로 치지 않는다', () {
      final a = editor.openUntitled();
      final b = editor.openUntitled();
      expect([a.untitledNumber, b.untitledNumber], [1, 2]);
      expect(editor.hasUnsaved, isFalse);
      a.controller.text = 'hello';
      expect(a.dirty, isTrue);
      expect(editor.hasUnsaved, isTrue);
      editor.closeTab(0);
      expect(editor.openUntitled().untitledNumber, 1); // 비는 번호를 다시 쓴다
    });

    test('처음 저장할 때 경로를 묻고, 그 파일로 저장한다', () async {
      final tab = editor.openUntitled()..controller.text = 'void main() {}';
      final target = at('main.dart');
      editor.pickSavePath = (t) async {
        File(target).createSync();
        return target;
      };
      expect(await editor.save(tab), isTrue);
      expect(tab.isUntitled, isFalse);
      expect(tab.path, target);
      expect(tab.language.isDart, isTrue);
      expect(File(target).readAsStringSync(), 'void main() {}');
      expect(tab.dirty, isFalse);
      expect(editor.fileSystemRevision, 1);
      expect(editor.lastChangedPath, target);
    });

    test('이름 묻기를 취소하면 저장하지 않고 탭은 그대로다', () async {
      final tab = editor.openUntitled()..controller.text = 'keep';
      editor.pickSavePath = (_) async => null;
      expect(await editor.save(tab), isFalse);
      expect(tab.isUntitled, isTrue);
      expect(editor.saveAll(), completion(isFalse));
    });

    test('이름을 묻는 방법이 없으면 저장하지 못한다', () async {
      final tab = editor.openUntitled()..controller.text = 'x';
      expect(await editor.save(tab), isFalse);
    });

    test('탐색기에서 이름을 바꾸거나 옮기면 열린 탭의 경로가 따라간다 (폴더면 안의 파일도)', () async {
      write('dir/a.dart', 'a');
      write('dir/sub/b.dart', 'b');
      await editor.openFile(at('dir/a.dart'));
      await editor.openFile(at('dir/sub/b.dart'));
      Directory(at('dir')).renameSync(at('moved'));
      await editor.pathMoved(at('dir'), at('moved'));
      expect(editor.tabs.map((t) => t.path), [at('moved/a.dart'), at('moved/sub/b.dart')]);
      expect(editor.tabs.every((t) => t.external == ExternalChange.none), isTrue);
    });

    test('지워지면 고치지 않은 탭은 닫고, 고치던 탭은 남겨 "사라짐"으로 표시한다', () async {
      write('dir/a.dart', 'a');
      write('dir/b.dart', 'b');
      write('keep.dart', 'k');
      await editor.openFile(at('dir/a.dart'));
      await editor.openFile(at('dir/b.dart'));
      await editor.openFile(at('keep.dart'));
      editor.tabFor(at('dir/b.dart'))!.controller.text = 'edited';
      expect(editor.hasUnsavedUnder(at('dir')), isTrue);
      editor.pathRemoved(at('dir'));
      expect(editor.tabs.map((t) => p.basename(t.path)), ['b.dart', 'keep.dart']);
      expect(editor.tabs.first.external, ExternalChange.deleted);
      expect(editor.activeTab?.path, at('keep.dart'));
    });
  });
}
