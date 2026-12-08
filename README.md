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

Install Flutter with a Dart version accepted by [the project manifest](pubspec.yaml), then configure an Android emulator or a supported device. From the repository root:

```sh
flutter pub get
flutter devices
flutter run
```

The client needs a compatible spa API and a test account for authenticated flows. Subscription behavior needs the corresponding service and platform configuration. Use test services and data; those systems are not shipped with the client.

## Code map

- [Startup](lib/main.dart) selects login, spa selection, or the main workspace from locally stored state.
- [Routes](lib/router/app_part.dart) and [shared providers](lib/common/multi_bloc.dart) connect screens to their BLoCs and Cubits.
- [Shared framework](lib/base_project/package.dart) collects reusable view, API, theme, and localization pieces used by the feature layers.

Use `flutter analyze` for a source check. The checked-in [counter test](test/widget_test.dart) is scaffold code, not a test of spa flows. No device, live API, or subscription acceptance result is implied by this README.
