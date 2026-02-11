# Peers Global Unity - Installation Troubleshooting

## "App not installed as package conflicts with an existing package"

### How it works now (like Play Store apps)

The project is configured so **debug and release builds use the same keystore** (from `key.properties`). This means:
- **Updates work without uninstall** – Install new APK over existing one, just like Play Store apps
- **Requirement:** `android/key.properties` must exist with your release keystore details

### One-time fix (if you see this error now)

If you already have the app installed with a different signature:
1. **Uninstall** the existing app once
2. **Install** the new APK
3. From now on, updates will install over each other without uninstall

### Setup for seamless updates

1. Ensure `android/key.properties` exists (copy from `key.properties.example`)
2. Use the **same keystore** for all builds – never change or recreate it
3. Build and distribute: `flutter build apk --release`

Debug (`flutter run`) and release builds now share the same signing key, so they can update over each other.
