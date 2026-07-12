import 'package:flutter/material.dart';
import 'package:foldable_adaptive/foldable_adaptive.dart';

/// Example that shows centered, inset-responsive content using [AdaptiveContent].
class ContentDemo extends StatefulWidget {
  /// Creates the content demo.
  const ContentDemo({super.key});

  @override
  State<ContentDemo> createState() => _ContentDemoState();
}

class _ContentDemoState extends State<ContentDemo> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Content Demo')),
      body: AdaptiveContent(
        maxWidth: 560,
        compactInsets: const EdgeInsets.all(16),
        mediumInsets: const EdgeInsets.all(24),
        expandedInsets: const EdgeInsets.symmetric(
          horizontal: 48,
          vertical: 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Contact Form',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Form submitted')),
                      );
                    },
                    child: const Text('Submit'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () {
                      _nameController.clear();
                      _emailController.clear();
                    },
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
