import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

/// Example that shows a feed/detail layout using [AdaptiveRegionLayout].
class RegionDemo extends StatefulWidget {
  /// Creates the region demo.
  const RegionDemo({super.key});

  @override
  State<RegionDemo> createState() => _RegionDemoState();
}

class _RegionDemoState extends State<RegionDemo> {
  var _selectedFeedIndex = 0;
  var _activeRegion = 0;

  final _feedItems = [for (var i = 1; i <= 20; i++) 'Feed item $i'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Region Demo')),
      body: AdaptiveRegionLayout(
        primary: _FeedList(
          key: const ValueKey('region.feed'),
          items: _feedItems,
          selectedIndex: _selectedFeedIndex,
          onSelected: (index) {
            setState(() {
              _selectedFeedIndex = index;
              _activeRegion = 1;
            });
          },
        ),
        secondary: _DetailPane(
          key: const ValueKey('region.detail'),
          item: _feedItems[_selectedFeedIndex],
        ),
        navigation: _BottomNavigation(
          activeIndex: _activeRegion,
          onTap: (index) => setState(() => _activeRegion = index),
        ),
        activeRegion: _activeRegion,
      ),
    );
  }
}

class _FeedList extends StatelessWidget {
  const _FeedList({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        return ListTile(
          selected: index == selectedIndex,
          title: Text(items[index]),
          onTap: () => onSelected(index),
        );
      },
    );
  }
}

class _DetailPane extends StatelessWidget {
  const _DetailPane({super.key, required this.item});

  final String item;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Detail', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            Text(item),
          ],
        ),
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({required this.activeIndex, required this.onTap});

  final int activeIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: activeIndex,
      onDestinationSelected: onTap,
      destinations: const [
        NavigationDestination(icon: Icon(Icons.view_list), label: 'Feed'),
        NavigationDestination(icon: Icon(Icons.article), label: 'Detail'),
      ],
    );
  }
}
