// 만들기 위저드에 놓는 실행기 화면의 틀: 처음 보일 때 칸을 깨우고(기기·환경 읽기), 칸의 상태를 따라 다시 그린다.

import 'package:flutter/widgets.dart';

class StartedView extends StatefulWidget {
  const StartedView({super.key, required this.start, required this.listenable, required this.builder});

  final VoidCallback start;
  final Listenable listenable;
  final WidgetBuilder builder;

  @override
  State<StartedView> createState() => _StartedViewState();
}

class _StartedViewState extends State<StartedView> {
  @override
  void initState() {
    super.initState();
    widget.start();
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: widget.listenable, builder: (context, _) => widget.builder(context));
}
