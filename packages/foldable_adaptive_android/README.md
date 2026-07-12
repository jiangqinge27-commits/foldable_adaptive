# foldable_adaptive_android

[中文](README.zh.md)

The endorsed Android implementation of `foldable_adaptive`. Applications
normally depend on the app-facing package instead of this package directly.

The plugin uses AndroidX WindowManager 1.5.1 to observe folding features and
reports posture, occlusion, separation, and logical application-window bounds
through the federated platform contract. Listener registration follows the
Flutter engine and activity lifecycle and supports multiple Dart listeners.

The repository-level guide covers installation, capability semantics, and
examples.
