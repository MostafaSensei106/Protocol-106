import 'package:flutter/material.dart';

void main() => runApp(const Protocol106App());

class Protocol106App extends StatelessWidget {
  const Protocol106App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Protocol 106',
      theme: ThemeData.dark(),
      home: const Scaffold(
        body: Center(
          child: Text('Protocol 106', style: TextStyle(fontSize: 32)),
        ),
      ),
    );
  }
}
