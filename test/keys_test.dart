// 저장 키·ARB 키 충돌을 막는 검사 (PLAN.md §3.2, §6 위험표). 칸을 더해도 이 규칙이 지켜진다.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 접두어 없이 쓰는 공통 저장 키 (설정 규약 + 앱 공통).
const _commonKeys = {
  'theme_mode', 'theme_palette', 'text_scale', 'app_locale', // 규약 (settings.md · localization.md)
  'style_state_tint', // 앱 공통 설정 (localization.md §5 `<기능>_<이름>`)
  'github_rearchive', // GitHub 관리: 정리하려고 archive 를 해제해 둔 저장소
  'remote_pc', 'remote_pc_certificates', // 원격 PC: 주소·접속 방법 · 믿기로 한 인증서
  'recent_dirs', 'dock_expanded', 'editor_command', // Workspace · 셸 · 편집기 명령(공통)
  'window_placement', // 창 크기·위치 (window-placement.md 템플릿)
  'window_size_dock', 'window_pos_dock', 'window_width_dock', 'window_width_pair', 'window_width_pair_wide', 'window_width_expanded', 'window_width_expanded_wide', 'window_sidebar', // 모드별 창 크기 · 사이드바만큼 넓혔음
  'editor_embedded', 'sidebar_side', 'panel_left', // 왼쪽에 둔 패널 · 내장 에디터 설정 · 사이드바 위치
  'terminal_font_size', 'terminal_scrollback', 'terminal_color_scheme', // 터미널 설정 (§1.13)
  'make_kind', // 만들기 위저드: 저장소마다 마지막에 고른 종류
  'make_tried', // 만들기 위저드: 마지막으로 실행해 확인한 커밋
  'panel_width_dock', // 패널 너비
  'panel_width_explorer', 'panel_width_left', // 탐색기 너비
  'ui_font_family', 'editor_font_family', 'editor_color_scheme', // 화면 글꼴 · 편집기 글꼴 · 편집기 색상 구성표
  'editor_zoom', 'indent_guides', 'format_on_save', // 에디터: 글자 크기 배율 · 들여쓰기 선 · 저장 시 정렬 (§1.13)
  'hot_reload_on_save', 'analyze_on_save', 'language_servers', // 에디터: 저장하면 hot reload · 저장하면 분석 (단계 19)
};

/// 칸 id 접두어. 칸이 늘면 여기에 더한다.
const _dockPrefixes = ['branch.', 'flutty.', 'gradle.', 'avalonia.', 'node.', 'rust.'];

List<File> _dartFiles(String dir) => [
      for (final e in Directory(dir).listSync(recursive: true))
        if (e is File && e.path.endsWith('.dart') && !e.path.contains('/l10n/')) e,
    ];

void main() {
  test('ARB: ko/en 키가 같고, 중복 키가 없다', () {
    Set<String> keysOf(String f) {
      final text = File(f).readAsStringSync();
      final keys = <String>[];
      // 최상위 키만: 두 칸 들여쓴 `"key":` 줄
      for (final m in RegExp(r'^  "([^"@][^"]*)":', multiLine: true).allMatches(text)) {
        keys.add(m.group(1)!);
      }
      expect(keys.toSet().length, keys.length, reason: '$f 에 중복 키');
      expect(() => jsonDecode(text), returnsNormally);
      return keys.toSet();
    }

    expect(keysOf('lib/l10n/app_ko.arb'), keysOf('lib/l10n/app_en.arb'));
  });

  // SharedPreferences 호출(`prefs.getString('…')` 등)과 `…Key = '…'` 상수만 본다 — Map·환경 변수 조회는 제외.
  final prefsCall = RegExp(r"""\b_?prefs\.(?:get|set|remove|containsKey)(?:String|StringList|Bool|Double|Int)?\(\s*['"]([^'"]+)['"]""");
  final keyConst = RegExp(r"""static const \w*[kK]ey\s*=\s*['"]([a-z][^'"]*)['"]""");

  Iterable<String> storedKeys() sync* {
    for (final f in _dartFiles('lib')) {
      final text = f.readAsStringSync();
      for (final m in [...prefsCall.allMatches(text), ...keyConst.allMatches(text)]) {
        yield '${f.path}\u0000${m.group(1)}';
      }
    }
  }

  test('저장 키는 공통 목록에 있거나, 칸 접두어(branch. flutty. …)로 시작한다', () {
    final found = storedKeys().toList();
    expect(found, isNotEmpty); // 검사가 아무것도 못 잡고 통과하는 일을 막는다
    final bad = <String>[];
    for (final entry in found) {
      final parts = entry.split('\u0000');
      final k = parts[1];
      final ok = _commonKeys.contains(k) || _dockPrefixes.any(k.startsWith) || k.startsWith('tool_path_');
      if (!ok) bad.add('${parts[0]}: $k');
    }
    expect(bad, isEmpty, reason: '접두어 규칙을 벗어난 저장 키');
  });

  test('이 검사가 실제 키를 잡는다 (공통 키가 목록에 모두 나타난다)', () {
    final keys = storedKeys().map((e) => e.split('\u0000')[1]).toSet();
    for (final k in ['theme_mode', 'theme_palette', 'text_scale', 'app_locale', 'style_state_tint', 'recent_dirs']) {
      expect(keys, contains(k), reason: k);
    }
  });
}
