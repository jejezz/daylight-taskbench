// From jejezz/application-release-templates common/ (conventions/title-bar.md)
// 제목 표시줄 색 계산. 앱 바가 투명하지 않은 점만 원본과 다르다.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/window/title_bar_style.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final palette in ColorPalette.values) {
    for (final theme in [AppTheme.light(palette: palette), AppTheme.dark(palette: palette)]) {
      test('${palette.name}/${theme.brightness.name}: 앱 바와 같은 색이고 글자가 잘 보인다', () {
        final colors = titleBarColorsFor(theme);
        expect(colors.caption, theme.appBarTheme.backgroundColor);
        expect(colors.caption, theme.colorScheme.surface); // 이 앱의 앱 바는 surface 단색이다
        expect(_contrast(colors.caption, colors.activeText), greaterThanOrEqualTo(4.5));
        expect(_contrast(colors.caption, colors.inactiveText), greaterThanOrEqualTo(4.5));
      });
    }
  }

  test('앱 바에 배경색을 따로 주면 그 색을 쓴다', () {
    expect(titleBarColorsFor(ThemeData(), background: Colors.teal).caption, isSameColorAs(Colors.teal));
  });
}
