# UAS Mobile Programming – Stride App

<div align="center">
  <img src="asset/images/stride_logo.jpg" alt="Strava Logo" width="400">
  <h1>Stride</h1>
</div>

**Stride** is a collaborative fitness and activity-tracking mobile application built with **Flutter, Riverpod, and Firebase**. It provides an integrated platform for tracking physical activities, connecting with other athletes, managing fitness communities, and monitoring personal progress.

The application features an **Obsidian Dark + Luminous Violet** visual identity, delivering a modern and immersive fitness experience.

## Team Members

| Name | NIM |
|---|---|
| Louise William | 535250003 |
| Michael Respati Sanjaya Ho | 535250008 |
| Willson Putra Hadinata | 535250013 |
| Angga Johanes Thesman | 535250016 |
| Chandra | 535250019 |
| Christoper Julian Wijaya | 535250030 |

## Key Features

| Feature | Description |
|---|---|
| **Authentication & Onboarding** | Video welcome screen, email/password authentication, password reset, and Google Sign-In using Firebase Authentication. |
| **Home Dashboard** | Weekly streak charts, daily activity statistics, motivational quotes, achievement badges, and personal progress tracking. |
| **Community Feed** | Full CRUD functionality for posts, including editing and deleting personal posts, category filters, per-user likes, comments, and photo attachments. |
| **Activity Tracking** | Record physical activities and manually log or edit activities with distance and duration tracking. Supports automatic synchronization with weekly statistics. |
| **Distance Management** | Supports kilometer (km) and mile (mi) conversions, total distance summaries, and sport-based activity filters. |
| **Explore Map** | Interactive map for discovering running spots using location-based services. |
| **Direct Messaging** | Real-time one-on-one messaging between athletes. |
| **Groups & Clubs** | Create and manage clubs, join communities, share club posters, and send or accept club invitations. |
| **Events & Challenges** | Participate in fitness events and challenges to encourage community engagement. |
| **Search & Notifications** | Search for athletes and clubs, receive club invitation notifications, and manage notification preferences. |
| **Settings & Synchronization** | Customize distance units, configure privacy controls, manage notification preferences, and perform manual cloud synchronization. |
| **Athlete Profile & Gear** | Edit athlete profiles, crop profile pictures, track shoe and gear mileage, and monitor personal statistics. |

## Technology Stack

### Core Development

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform mobile application framework |
| Dart (`^3.13.5`) | Primary programming language |
| Riverpod (`flutter_riverpod`) | State management and dependency injection |

### Backend & Data Storage

| Technology | Purpose |
|---|---|
| Firebase Core | Firebase initialization and integration |
| Firebase Authentication | User authentication and Google Sign-In |
| Cloud Firestore | Cloud database for user profiles, activities, posts, clubs, and messaging |
| SharedPreferences | Per-user local storage and offline fallback |

### Maps & Data Visualization

| Technology | Purpose |
|---|---|
| `flutter_map` | Interactive map rendering |
| `latlong2` | Geographic coordinates and location handling |
| `geolocator` | Device location and geolocation services |
| `fl_chart` | Activity statistics and streak visualizations |

### Media & Utilities

| Technology | Purpose |
|---|---|
| `image_picker` | Selecting images from the device |
| `media_kit` | Video and media playback |
| `share_plus` | Sharing content with external applications |

## Getting Started

### Prerequisites

- Flutter SDK compatible with Dart `^3.13.5`
- Android Studio or Visual Studio Code
- Android Emulator or a physical Android device
- Firebase project configuration

### Installation

**1. Clone the repository**

```bash
git clone <repository-url>
cd kelompok_strava_uas_moprog
```

**2. Install dependencies**

```bash
flutter pub get
```

**3. Configure Firebase**

Ensure your Firebase configuration files are properly configured for the project.

**4. Run the application**

```bash
flutter run
```

## Testing & Code Analysis

Run static analysis and automated tests before building the application.

```bash
flutter analyze
flutter test
```

## Building APK

**Universal APK**

```bash
flutter build apk --release
```

**Split APK by ABI**

```bash
flutter build apk --release --split-per-abi
```

Split APKs generate separate APK files for supported CPU architectures, potentially reducing the download size for individual devices.

## Project Information

| Information | Details |
|---|---|
| Project Name | Stride |
| Matkul | Mobile Programming |
| Project Type | Collaborative Fitness & Activity Tracking Application |
| Framework | Flutter |
| Backend | Firebase |
| State Management | Riverpod |
| Platform | Android |

---

**Stride – Track Your Progress. Connect With Athletes. Keep Moving.**</
