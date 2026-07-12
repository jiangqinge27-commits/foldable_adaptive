import 'package:flutter/widgets.dart';

import '../model/foldable_snapshot.dart';
import 'foldable_scope.dart';

/// Signature for [FoldableBuilder.builder].
///
/// Receives the current [FoldableSnapshot] for the nearest [FoldableScope].
typedef FoldableWidgetBuilder =
    Widget Function(BuildContext context, FoldableSnapshot snapshot);

/// Rebuilds whenever the nearest [FoldableScope]'s snapshot changes.
///
/// This is a convenience widget around [FoldableScope.of]. Use it for widgets
/// that need to react to posture, window size, or feature changes.
class FoldableBuilder extends StatelessWidget {
  /// Creates a foldable builder.
  ///
  /// [builder] is called with the current foldable snapshot each time it
  /// changes.
  const FoldableBuilder({super.key, required this.builder});

  /// Builds the child widget using the current foldable snapshot.
  ///
  /// The snapshot's coordinates are in logical pixels relative to the current
  /// application window.
  final FoldableWidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return builder(context, FoldableScope.of(context));
  }
}
