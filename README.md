# PaddyGuard Mobile

**English · සිංහල · தமிழ்**

A Flutter Android research prototype for smallholder farmers in Anuradhapura District, Sri Lanka. The app brings together a crop calendar, a leaf-check interface, Bluetooth soil readings and a local history. It started as an Information Systems final-year project at Rajarata University of Sri Lanka.

[Setup](#setup) · [What is included](#community-edition) · [Data use](paddyguard_mobile/docs/privacy-policy.md) · [Contributing](CONTRIBUTING.md)

## Community edition

| Area | What you can try |
| --- | --- |
| Languages and accessibility | Switch among three languages, change the theme and explore the read-aloud controls. Voice availability depends on the device. |
| Calendar and history | Explore the planting-date workflow, reminders and local records on a test device. |
| Leaf checks | Use the camera and image-selection UI. Classification requires a compatible external model. |
| Soil readings | Run the parser tests without hardware. Live readings require a compatible ESP32 Bluetooth LE device. |
| Help and weather | The directory contains one fictional example with no phone or coordinates. Map tiles and forecasts use online services. |

The public build uses a distinct Android application ID. It contains no research photo upload service, private directory, signing keys or training notebook. The hosted privacy notice for other builds does not govern this edition. Read the [community data notes](paddyguard_mobile/docs/privacy-policy.md).

## Setup

The source project specifies Flutter 3.50.1 stable and Dart 3.8 or compatible within Dart 3. Use JDK 17 and the Android SDK platform required by [the Gradle configuration](paddyguard_mobile/android/app/build.gradle.kts), at least API 37. Use an Android emulator or device on API 26 or newer.

```bash
git clone https://github.com/moviii/paddyguard-mobile-public.git
cd paddyguard-mobile-public/paddyguard_mobile
flutter doctor
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter devices
flutter run
```

Resolve Android toolchain warnings in `flutter doctor` before running the app. The localization generator produces the imports in `lib/l10n/generated/`. Edit the three source ARB files instead of the generated Dart files. For a hardware-free first check, run `flutter test test/security_test.dart` from the app directory.

### Optional leaf model

The [label file](paddyguard_mobile/assets/models/labels.txt) has 16 entries covering bean, maize, rice and tomato. The model weights are separate. If you have permission to use a compatible model, save it locally as `paddyguard_mobile/assets/models/model.tflite` and rebuild. The path is ignored by Git.

The classifier expects float32 RGB input of shape `[1, 224, 224, 3]` with values from 0 to 255 and float32 output of shape `[1, 16]` in label-file order. Without the model, the leaf check can display a missing-model message. No accuracy estimate is claimed for this edition.

## Project guide

| Directory | Start here |
| --- | --- |
| [lib/screens](paddyguard_mobile/lib/screens/) | Home, settings, language selection and history |
| [lib/l10n](paddyguard_mobile/lib/l10n/) | English, Sinhala and Tamil strings |
| [lib/services](paddyguard_mobile/lib/services/) | Device integrations, local inference and weather |
| [test](paddyguard_mobile/test/) | Unit tests for data handling, time and device inputs |

## Research limits

Use synthetic records for development. The sample directory cannot be used for referrals. A prediction or reminder is not a diagnosis or an instruction to apply a treatment. Consult qualified local agricultural services for field decisions. The [source notes](paddyguard_mobile/docs/ADVICE_SOURCES.md) document where additional review is needed.

## Contributing

Browse [starter issues](https://github.com/moviii/paddyguard-mobile-public/issues?q=is%3Aissue%20is%3Aopen%20label%3A%22good%20first%20issue%22) and read the [contribution guide](CONTRIBUTING.md). Please include a small, reproducible example and your verification results.

## License

Original project code and documentation are available under the [MIT license](LICENSE). Bundled fonts retain their [Yaldevi](paddyguard_mobile/assets/fonts/OFL-Yaldevi.txt) and [Catamaran](paddyguard_mobile/assets/fonts/OFL-Catamaran.txt) licenses. Third-party packages, maps, source material and any separately obtained models retain their own terms.
