# foldable_adaptive local SDK

[中文](README.zh.md)

This branch contains only the runtime source required to use the
`foldable_adaptive` federated Flutter plugin through a local path dependency.
Development documentation, examples, tests, and verification tooling remain on
the `develop` branch.

## Use from a cloned checkout

Clone this branch next to the consuming Flutter application:

```bash
git clone --branch release/local-sdk \
  https://github.com/jiangqinge27-commits/foldable_adaptive.git
```

Add the app-facing package to the consuming app's `pubspec.yaml`:

```yaml
dependencies:
  foldable_adaptive:
    path: ../foldable_adaptive/packages/foldable_adaptive
```

Then run `flutter pub get` in the consuming application. HarmonyOS (OHOS)
support is included automatically through the endorsed
`foldable_adaptive_ohos` package; no extra dependency is needed. The app-facing
package retains relative dependencies on the sibling platform-interface and
OHOS packages, so keep the `packages/` directory layout unchanged.

## Included packages

- `foldable_adaptive_platform_interface`
- `foldable_adaptive`
- `foldable_adaptive_ohos`

## License

BSD-3-Clause. See [LICENSE](LICENSE).
