// 숨는 위젯의 애니메이션 멈추기: 떠 있던 말풍선은 다 사라진 뒤에 멈춘다. 바로 멈추면 말풍선이 다음 화면 위에 남는다.

import 'package:daylight_taskbench/ui/shell/panel_host.dart';
import 'package:daylight_taskbench/ui/shell/panels/quiet_when_hidden.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late StateSetter update;
  late bool first;

  Future<TestGesture> hoverTip(WidgetTester tester, {bool kept = true}) async {
    first = true;
    Widget hide(bool visible, Widget child) => kept
        ? Kept(visible: visible, child: child)
        : Offstage(
            offstage: !visible,
            child: QuietWhenHidden(visible: visible, child: child),
          );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Stack(
                children: [
                  hide(first, const Center(child: Tooltip(message: '말풍선', child: Text('단추')))),
                  hide(!first, const Align(alignment: Alignment.topLeft, child: Text('다음'))),
                ],
              );
            },
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('단추')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('말풍선'), findsOneWidget);
    return mouse;
  }

  for (final kept in [true, false]) {
    testWidgets('마우스를 둔 채 숨겨도 말풍선이 사라진다 (Kept: $kept)', (tester) async {
      await hoverTip(tester, kept: kept);
      update(() => first = false);
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('말풍선', skipOffstage: false), findsNothing);
    });
  }

  testWidgets('다른 곳을 눌러 숨겨도 말풍선이 사라진다', (tester) async {
    final mouse = await hoverTip(tester);
    await mouse.moveTo(const Offset(5, 5));
    await mouse.down(const Offset(5, 5));
    update(() => first = false);
    await tester.pump();
    await mouse.up();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('말풍선', skipOffstage: false), findsNothing);
  });

  testWidgets('숨은 뒤에는 애니메이션이 멈추고, 다시 보이면 바로 돈다', (tester) async {
    var visible = true;
    late StateSetter set;
    late BuildContext inside;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          set = setState;
          return QuietWhenHidden(
            visible: visible,
            child: Builder(
              builder: (context) {
                inside = context;
                return const SizedBox();
              },
            ),
          );
        },
      ),
    );
    bool running() => TickerMode.valuesOf(inside).enabled;
    expect(running(), isTrue);

    set(() => visible = false);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(running(), isFalse);

    set(() => visible = true);
    await tester.pump();
    expect(running(), isTrue);

    // 곧바로 숨겼다가 다시 보여도 늦게 멈추지 않는다.
    set(() => visible = false);
    await tester.pump();
    set(() => visible = true);
    await tester.pump(const Duration(seconds: 1));
    expect(running(), isTrue);
  });
}
