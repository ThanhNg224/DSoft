# DSoft

**A Flutter workspace for spa and wellness operations.** Move from a customer booking to room assignment, service delivery, stock tracking, and reporting without changing apps.

<p align="center">
  <img src="https://github.com/user-attachments/assets/7a1e5913-7a52-4cef-bc0e-03ff805e0e3e" alt="DSoft app screenshot" width="238" />
  <img src="https://github.com/user-attachments/assets/41cdfbe3-9825-4f53-b647-f889686d1eaf" alt="Another screen from the DSoft app" width="238" />
</p>

<details>
<summary>More DSoft screenshots</summary>

<p align="center">
  <img src="https://github.com/user-attachments/assets/ff959379-73ab-4646-b779-5d41c8acb2ff" alt="DSoft app screenshot 3" width="238" />
  <img src="https://github.com/user-attachments/assets/1db97ccb-dada-4b46-9f64-9adb4505acbf" alt="DSoft app screenshot 4" width="238" />
</p>

<p align="center">
  <img src="https://github.com/user-attachments/assets/e12e6584-5f60-4e54-9897-e5643451bbb1" alt="DSoft app screenshot 5" width="210" />
  <img src="https://github.com/user-attachments/assets/23abcdcc-96b6-4676-a8df-96f03dfc12e4" alt="DSoft app screenshot 6" width="210" />
  <img src="https://github.com/user-attachments/assets/b9861adb-422b-4940-92c0-823fb6fcf32b" alt="DSoft app screenshot 7" width="210" />
</p>

</details>

## Workflows in the app

| Area | What the client covers |
| --- | --- |
| Daily operations | Spa selection, staff and customer records, appointment scheduling, room and bed assignment |
| Service catalog | Treatments, categories, products, and treatment combinations |
| Financial operations | Orders, warehouse movements, debts, prepaid cards, and report screens |
| Account and setup | Sign-in, account flows, Vietnamese and English interfaces, and subscription integration |

## Run locally

Use Flutter 3.47.9 (Dart 3.13), pinned in [.fvmrc](.fvmrc). For Android, use JDK 17, SDK 36 and NDK 29.0.14206865. Minimum deployment targets are Android 7.0 (API 24) and iOS 15. From the repository root:

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
flutter build apk --debug --no-pub
```

Flutter 3.47.9 preserves compatibility with the existing booking calendar. On Flutter 3.50, the standalone Material migration fails the booking widget test because the calendar still expects the older Material ancestor. Revisit Flutter 3.50 when that dependency is ready.

The client needs a compatible spa API and a test account for authenticated flows. Subscription behavior needs the corresponding service and platform configuration. Use test services and data; those systems are not shipped with the client.

## Code map

- [Startup](lib/main.dart) selects login, spa selection, or the main workspace from locally stored state.
- [Routes](lib/router/app_part.dart) and [shared providers](lib/common/multi_bloc.dart) connect screens to their BLoCs and Cubits.
- [Booking](lib/features/booking) uses a pure snapshot/repository and a legacy API adapter. The [booking screen](lib/view/book) injects that repository through its state controller; offline tests cover retry, calendar and list views, and shop changes.
- [Session](lib/features/session) separates sign-in outcomes from HTTP models and adapts the existing local session keys. Startup selects a route from typed session state; authenticated transport reads workspace/token from its injected session.
- Billing configuration is limited to the iOS subscription screen. Opening the app or running offline tests does not configure the vendor SDK.
- [Shared framework](lib/base_project/package.dart) collects reusable view, API, theme, and localization pieces used by the feature layers.

The [verification workflow](.github/workflows/flutter.yml) checks the lockfile, enforces whole-app analysis with warnings and lints treated as failures, runs offline tests, and builds an Android debug APK and an iOS simulator app without signing credentials. The [sign-in smoke test](test/widget_test.dart) opens the real app router without calling the API or billing SDK. Use `flutter run` on a configured emulator or device for interactive testing. No live spa API, billing, device, or release acceptance is implied.
