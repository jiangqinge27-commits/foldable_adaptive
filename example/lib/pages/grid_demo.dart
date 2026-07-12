import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

/// Example that shows a width-based adaptive grid using [AdaptiveGrid].
class GridDemo extends StatelessWidget {
  /// Creates the grid demo.
  const GridDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grid Demo')),
      body: AdaptiveContent(
        compactInsets: const EdgeInsets.all(8),
        mediumInsets: const EdgeInsets.all(16),
        expandedInsets: const EdgeInsets.all(24),
        child: AdaptiveGrid(
          minItemWidth: 160,
          horizontalSpacing: 12,
          verticalSpacing: 12,
          childAspectRatio: 1.2,
          children: [for (var i = 1; i <= 30; i++) _GridCard(index: i)],
        ),
      ),
    );
  }
}

class _GridCard extends StatelessWidget {
  const _GridCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo, size: 40),
            const SizedBox(height: 8),
            Text('Item $index'),
          ],
        ),
      ),
    );
  }
}
