import 'package:flutter/widgets.dart';

void main() => runApp(const Protocol106App());

class Protocol106App extends StatelessWidget {
  const Protocol106App({super.key});

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: Color(0xff10141c),
        child: Center(
          child: Text(
            'Protocol 106',
            style: TextStyle(color: Color(0xffffffff), fontSize: 32),
          ),
        ),
      ),
    );
  }
}
