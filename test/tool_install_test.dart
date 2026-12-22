import 'package:daylight_taskbench/core/tool_install.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OS에 맞는 설치 명령을 고른다', () {
    expect(installCommandFor('iscc', windows: true), 'winget install -e --id JRSoftware.InnoSetup');
    expect(installCommandFor('iscc', windows: false), isNull);
    expect(installCommandFor('gh', windows: false), 'brew install gh');
    expect(installCommandFor('flutter', windows: true), isNull);
  });
}
