# 🚀 Build & Deployment Instructions

This document provides complete instructions for building, running, and releasing the application using **Flutter** and **Shorebird Code Push** for both the multi-flavor project [unityapp](file:///d:/office%20project/unityapp/shorebird.yaml) and the standalone [Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app/shorebird.yaml).

---

## 📂 Project Overview
1. **[unityapp](file:///d:/office%20project/unityapp)**: Multi-flavor repository containing:
   - `peers` flavor (`com.peers.peersunity` / Shorebird App ID: `a6e189e6-c239-4e19-9053-7dfdaa99644a`)
   - `greenpreneur` flavor (`com.unity.greenpreneur` / Shorebird App ID: `a6e189e6-c239-4e19-9053-7dfdaa99644a`)
   - `fampreneur` flavor (`com.unity.fampreneur` - Fempreneur Unity)
2. **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)**: Standalone repository specifically for Greenpreneur (No flavors / Shorebird App ID: `a6e189e6-c239-4e19-9053-7dfdaa99644a`).

---

## 🛠️ Section 1: Standard Flutter Build Commands

### 📱 1. Running the App (Debug Mode)
Use these commands to run and test the app on a connected emulator or device.

| Repository | Flavor | Command |
| :--- | :--- | :--- |
| **[unityapp](file:///d:/office%20project/unityapp)** | `peers` | `flutter run --flavor peers` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `greenpreneur` | `flutter run --flavor greenpreneur` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `fampreneur` | `flutter run --flavor fampreneur` |
| **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)** | *N/A* | `flutter run` |

---

### 📦 2. Building APK (Android Package)
Generate the `.apk` file for testing or manual distribution.

| Repository | Flavor | Command |
| :--- | :--- | :--- |
| **[unityapp](file:///d:/office%20project/unityapp)** | `peers` | `flutter build apk --flavor peers --release` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `greenpreneur` | `flutter build apk --flavor greenpreneur --release` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `fampreneur` | `flutter build apk --flavor fampreneur --release` |
| **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)** | *N/A* | `flutter build apk --release` |

> [!NOTE]
> The generated APK files will be located at:
> - **unityapp**: `build/app/outputs/flutter-apk/app-peers-release.apk`, `app-greenpreneur-release.apk`, and `app-fampreneur-release.apk`
> - **Greenpreneur-app**: `build/app/outputs/flutter-apk/app-release.apk`

---

### 📦 3. Building AAB (Android App Bundle)
Generate the `.aab` file for publishing to Google Play Store.

| Repository | Flavor | Command |
| :--- | :--- | :--- |
| **[unityapp](file:///d:/office%20project/unityapp)** | `peers` | `flutter build appbundle --flavor peers --release` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `greenpreneur` | `flutter build appbundle --flavor greenpreneur --release` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `fampreneur` | `flutter build appbundle --flavor fampreneur --release` |
| **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)** | *N/A* | `flutter build appbundle --release` |

> [!NOTE]
> The generated AAB files will be located at:
> - **unityapp**: `build/app/outputs/bundle/peersRelease/app-peers-release.aab`, `greenpreneurRelease/app-greenpreneur-release.aab`, and `fampreneurRelease/app-fampreneur-release.aab`
> - **Greenpreneur-app**: `build/app/outputs/bundle/release/app-release.aab`

---

### 🍏 4. Building IPA (iOS App Store Package)
Generate build artifacts for iOS distribution.

| Repository | Flavor | Command |
| :--- | :--- | :--- |
| **[unityapp](file:///d:/office%20project/unityapp)** | `peers` | `flutter build ipa --flavor peers --release` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `greenpreneur` | `flutter build ipa --flavor greenpreneur --release` |
| **[unityapp](file:///d:/office%20project/unityapp)** | `fampreneur` | `flutter build ipa --flavor fampreneur --release` |
| **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)** | *N/A* | `flutter build ipa --release` |

---

## ⚡ Section 2: Shorebird Code Push Commands

Before running Shorebird commands, ensure you are logged in and your environment is validated:
```bash
shorebird doctor
```

If you need to log in:
```bash
shorebird login
```

---

### 🚀 1. Creating a Shorebird Release
A release distributes the binary to Shorebird. You must do this before you can send patches. 
> [!IMPORTANT]
> Always bump the `version` (e.g., `1.0.0+2` to `1.0.0+3`) in `pubspec.yaml` before executing a new release.

#### Android Releases
* **[unityapp](file:///d:/office%20project/unityapp)**:
  ```bash
  # Peers release
  shorebird release android --flavor peers

  # Greenpreneur release
  shorebird release android --flavor greenpreneur

  # Fempreneur release
  shorebird release android --flavor fampreneur
  ```
* **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)**:
  ```bash
  shorebird release android
  ```

#### iOS Releases
* **[unityapp](file:///d:/office%20project/unityapp)**:
  ```bash
  shorebird release ios --flavor peers
  shorebird release ios --flavor greenpreneur
  shorebird release ios --flavor fampreneur
  ```
* **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)**:
  ```bash
  shorebird release ios
  ```

---

### 🩹 2. Creating a Shorebird Patch
Patches push dynamic code updates (Dart logic/UI changes) directly to users without requiring a Play Store/App Store update.
> [!WARNING]
> Native code changes (e.g. changes in `android/` or `ios/` directories, or adding native dependencies to `pubspec.yaml`) **cannot** be patched. Doing so requires a new release.

#### Android Patches
* **[unityapp](file:///d:/office%20project/unityapp)**:
  ```bash
  # Peers patch
  shorebird patch android --flavor peers

  # Greenpreneur patch
  shorebird patch android --flavor greenpreneur

  # Fempreneur patch
  shorebird patch android --flavor fampreneur
  
  # Allow native diffs if you get warnings about minor native changes (use with caution)
  shorebird patch android --flavor fampreneur --allow-native-diffs
  ```
* **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)**:
  ```bash
  shorebird patch android
  shorebird patch android --allow-native-diffs
  ```

#### iOS Patches
* **[unityapp](file:///d:/office%20project/unityapp)**:
  ```bash
  shorebird patch ios --flavor peers
  shorebird patch ios --flavor greenpreneur
  shorebird patch ios --flavor fampreneur
  ```
* **[Greenpreneur-app](file:///d:/office%20project/Greenpreneur-app)**:
  ```bash
  shorebird patch ios
  ```

---

## 🧹 Section 3: Cleaning & Maintenance

If you face caching issues, dependency conflicts, or build failures, clean the project using:

```bash
# Clean Flutter build cache and fetch packages
flutter clean
flutter pub get

# Clear Shorebird cache if needed
shorebird cache clean
```
