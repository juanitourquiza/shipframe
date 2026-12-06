# Flutter Project Pack

Optional ShipFrame guidance for Flutter apps and Dart packages. Repository scripts, docs, and `AGENTS.md` take precedence.

## Detect

- `pubspec.yaml` with a `flutter` SDK dependency, `pubspec.lock` for exact versions, `analysis_options.yaml`.
- SDK pins from `environment.sdk`/`environment.flutter`, `.fvmrc`/`.fvm/` (FVM), `.tool-versions`, or CI.
- Platforms present (`android/`, `ios/`, `web/`, `macos/`, `windows/`, `linux/`), flavors, and state/codegen packages (Riverpod, Bloc, `build_runner`, `freezed`).
- Monorepo tooling such as Melos (`melos.yaml` or workspace config in `pubspec.yaml`).

## Commands

- Check `Makefile`, Melos scripts, and CI first; use the pinned SDK (e.g. `fvm flutter`) when the repo uses FVM.
- Typical baselines: `flutter pub get`, `dart format --set-exit-if-changed .`, `flutter analyze`, `flutter test`; integration tests (`integration_test/`) need a device or emulator.
- Run code generation only with the repo's command (e.g. `dart run build_runner build`).

## Review focus

- Widget lifecycle: `dispose` controllers/streams, `mounted` checks after `await` before using `BuildContext`.
- Rebuild costs: `const` constructors, avoiding heavy work in `build`.
- Secrets: API keys embedded in the app binary are extractable; use backend proxies; `--dart-define` values are not secret.
- Secure storage for tokens (not plain shared preferences); TLS and deep-link/URL validation.
- Platform config changes (AndroidManifest permissions, iOS `Info.plist` usage strings, entitlements) reviewed explicitly.
- Null safety and package compatibility with the pinned SDK.

## Release/verify

- Local proof: format, analyze, unit/widget tests, and a release build for the affected platform(s) (`flutter build apk|appbundle|ipa|web`).
- Store/deployed proof: build number/version bumped, artifact uploaded to the store track or host, and smoke on a real device or deployed web URL.
- Report local build proof separately from store/deployed evidence.

## Docs

- https://docs.flutter.dev and API reference https://api.flutter.dev
- https://dart.dev/guides and package docs on https://pub.dev at the locked version
- Use `live-docs` with versions from `pubspec.lock`.
