# foldable_adaptive_platform_interface

[中文](https://github.com/jiangqinge27-commits/foldable_adaptive/blob/develop/packages/foldable_adaptive_platform_interface/README.zh.md)

The common contract for implementations of the `foldable_adaptive` federated
Flutter plugin. Application code normally depends on `foldable_adaptive`
instead of this package directly.

Platform implementations use this package for immutable capability, posture,
feature, and snapshot models, plus the versioned method/event channel codec.
Version 1 coordinates are logical pixels relative to the current application
window; malformed native payloads are rejected defensively.

The repository-level guide covers the public API and platform integration
details.
