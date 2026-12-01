# UAS Mobile Programming - Stride App

Stride is a collaborative fitness and activity tracking mobile application built with **Flutter**, **Riverpod**, and **Firebase (Auth & Cloud Firestore)**, designed with an **Obsidian Dark + Luminous Violet** visual identity.

## Team Members

| Nama | NIM |
| --- | --- |
| Louise William | 535250003 |
| Michael Respati Sanjaya Ho | 535250008 |
| Willson Putra Hadinata | 535250013 |
| Angga Johanes Thesman | 535250016 |
| Chandra | 535250019 |
| Christoper Julian Wijaya | 535250030 |

## Key Features

- **Authentication & Onboarding:** Video welcome screen, email/password authentication, password reset, and Google Sign-In via Firebase Auth.
- **Home Dashboard & Community Feed:** Weekly streak charts (`fl_chart`), daily stats, motivational quotes, badges, and a full CRUD **Community Feed** (create, edit, delete own posts, category filters, per-user likes, comments, and photo attachments).
- **Activity Tracking & Manual Log:** Record activities, log/edit manual activities with `km`/`mi` unit conversion, total distance/duration summary, sport filters, and automatic sync with weekly stats.
- **Explore Map & Direct Messages:** Interactive map (`flutter_map` + `geolocator`) for running spots and real-time 1-on-1 athlete messaging.
- **Groups, Clubs, Events & Challenges:** Create/manage clubs, join events and challenges, share club posters, and send/accept club invitations.
- **Search, Notifications & Settings:** Search athletes and clubs backed by Firestore, manage club invite notifications, customize distance units (`km`/`mi`), privacy controls, notification preferences, and manual cloud sync.
- **Athlete Profile & Gear:** Editable athlete profile with photo cropping, shoe/gear mileage tracking, and personal stats.

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.13.5`)
- **State Management:** `flutter_riverpod`
- **Backend & Storage:** Firebase Core, Firebase Auth, Cloud Firestore, and per-UID `SharedPreferences` offline fallback
- **Maps & Visualization:** `flutter_map`, `latlong2`, `geolocator`, `fl_chart`
- **Media:** `image_picker`, `media_kit`, `share_plus`

## Running, Testing & Building APK

```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis & automated tests
flutter analyze
flutter test

# 3. Run in debug mode
flutter run

# 4. Build release APK (universal or split per ABI for smaller size)
flutter build apk --release
flutter build apk --release --split-per-abi