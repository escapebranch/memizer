import 'package:flutter/material.dart';
import 'package:memizer/components/bottom_navigation.dart';
import 'package:memizer/components/custom_tab.dart';
import 'package:memizer/components/fab_add.dart';
import 'package:memizer/components/text_search.dart';
import 'package:memizer/components/top_bar.dart';
import 'package:memizer/theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: AppTheme.light(),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBar(),
      body: Center(
        child: Column(
          mainAxisAlignment: .center,
          children: [
            TextSearch(),
            CustomTab(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigation(),
      floatingActionButton: CustomFABAdd(),
    );
  }
}
