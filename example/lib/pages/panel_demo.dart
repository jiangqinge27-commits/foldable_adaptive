import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

/// Example that shows an auxiliary panel using [AdaptivePanel].
class PanelDemo extends StatefulWidget {
  /// Creates the panel demo.
  const PanelDemo({super.key});

  @override
  State<PanelDemo> createState() => _PanelDemoState();
}

class _PanelDemoState extends State<PanelDemo> {
  var _panelVisible = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel Demo')),
      body: AdaptivePanel(
        content: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Main Content'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => setState(() => _panelVisible = !_panelVisible),
                child: Text(_panelVisible ? 'Hide Panel' : 'Show Panel'),
              ),
            ],
          ),
        ),
        panel: _panelVisible ? const _PanelContent() : null,
      ),
    );
  }
}

class _PanelContent extends StatelessWidget {
  const _PanelContent();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.all(16),
      child: const Center(child: Text('Panel Content')),
    );
  }
}
