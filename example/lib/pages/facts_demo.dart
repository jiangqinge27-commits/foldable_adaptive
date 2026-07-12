import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

/// Example that displays foldable device facts using [FoldableBuilder].
class FactsDemo extends StatelessWidget {
  /// Creates the facts demo.
  const FactsDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Foldable Facts')),
      body: FoldableBuilder(
        builder: (context, snapshot) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Window: ${snapshot.windowSize.width.toStringAsFixed(1)} x '
                    '${snapshot.windowSize.height.toStringAsFixed(1)}',
                  ),
                  Text('Foldable: ${snapshot.isFoldable}'),
                  Text('Posture: ${snapshot.posture.name}'),
                  Text('Features: ${snapshot.features.length}'),
                  Text('Live updates: ${snapshot.capabilities.liveUpdates}'),
                  Text(
                    'Feature bounds: ${snapshot.capabilities.featureBounds}',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
