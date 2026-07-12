import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

import 'pages/content_demo.dart';
import 'pages/custom_policy_demo.dart';
import 'pages/facts_demo.dart';
import 'pages/grid_demo.dart';
import 'pages/panel_demo.dart';
import 'pages/region_demo.dart';

void main() {
  runApp(const MyApp());
}

/// Root application widget for the foldable_adaptive example.
class MyApp extends StatelessWidget {
  /// Creates the root application widget.
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Foldable Adaptive',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      builder: (context, child) => FoldableScope(child: child!),
      home: const DemoListPage(),
    );
  }
}

/// Demo list page that navigates to each example screen.
class DemoListPage extends StatelessWidget {
  /// Creates the demo list page.
  const DemoListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Foldable Adaptive')),
      body: ListView(
        children: [
          _DemoTile(
            title: 'Region Demo',
            subtitle: 'Feed / detail with fold-aware regions',
            builder: (context) => const RegionDemo(),
          ),
          _DemoTile(
            title: 'Grid Demo',
            subtitle: 'Width-based adaptive grid',
            builder: (context) => const GridDemo(),
          ),
          _DemoTile(
            title: 'Panel Demo',
            subtitle: 'Bottom / side auxiliary panel',
            builder: (context) => const PanelDemo(),
          ),
          _DemoTile(
            title: 'Content Demo',
            subtitle: 'Max-width form / content',
            builder: (context) => const ContentDemo(),
          ),
          _DemoTile(
            title: 'Facts Demo',
            subtitle: 'FoldableBuilder facts',
            builder: (context) => const FactsDemo(),
          ),
          _DemoTile(
            title: 'Custom Policy Demo',
            subtitle: 'Replace the default layout policy',
            builder: (context) => const CustomPolicyDemo(),
          ),
        ],
      ),
    );
  }
}

class _DemoTile extends StatelessWidget {
  const _DemoTile({
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: () {
        Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
      },
    );
  }
}
