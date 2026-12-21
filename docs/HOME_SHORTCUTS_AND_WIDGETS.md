# Home Shortcuts and Home Screen Widget

Scan Card, Record Meeting and To-do list can be opened in two ways from outside the app, on Android and iOS:

1. **App shortcuts**: press and hold the app icon.
2. **Home screen widget**: three tiles on the phone's home screen.

Both open the app through the same `peersunity://` links, so signed-out members, a closed app and a running app are all handled by the app's existing deep link service.

| Tile            | Link                          | Opens                         |
|-----------------|-------------------------------|-------------------------------|
| Scan Card       | `peersunity://scan_card`      | Connect with People (scan tab)|
| Record Meeting  | `peersunity://record_meeting` | Record Meeting                |
| To-do list      | `peersunity://todo`           | Peers Activity                |
| Near Me         | `peersunity://near_me`        | Peers tab in Home, Near Me sub tab |

`todo_list`, `to_do`, `peers_activity` and `activity_planner` also work for the last one, and `meeting_recorder` for Record Meeting.

## 1. What was added

### Dart (both platforms)

- `lib/core/services/app_shortcuts_service.dart`: sets the three app shortcuts with the `quick_actions` package (`quick_actions: ^1.1.0` in `pubspec.yaml`) and sends a tapped shortcut to the deep link service. Started from `AppDependencies` next to `DeepLinkService`.
- `lib/core/services/deep_link_service.dart`: new public `openUri(Uri)`, and new routes `record_meeting` and `todo`. `scan_card` already existed.

### Android

- `android/app/src/main/kotlin/com/peers/peersunity/PeersShortcutsWidgetProvider.kt`: the widget. Each tile fires a `VIEW` intent for its link, addressed to this app's own package, so the dev app (`com.peers.peersunity.dev`) and the live app never open each other.
- `res/layout/widget_peers_shortcuts.xml`, `res/xml/peers_shortcuts_widget_info.xml`: layout and widget settings (4 x 2 cells, resizable, no timed refresh because it shows no live data).
- `res/drawable/ic_shortcut_*.xml`, `bg_peers_widget*.xml`: icons and backgrounds. The same three icons are used for the app shortcuts.
- `AndroidManifest.xml`: the widget receiver.
- `res/values/strings.xml`, `colors.xml`: widget text and colours.

### iOS

- `ios/SpeedCollaborationWidget/SpeedCollaborationLiveActivityWidget.swift`: a second widget, `PeersShortcutsWidget` (medium size), added to the existing widget bundle. It is in the file that is already in the widget extension target, so no Xcode target changes are needed.
- `ios/Runner/Assets.xcassets/ic_shortcut_*.imageset`: SVG icons for the app shortcuts.
- The `peersunity` URL scheme was already registered in `Info.plist`.

## 2. How to use it

**App shortcuts**: press and hold the Peers icon. Three items appear.

**Android widget**: press and hold an empty spot on the home screen, choose Widgets, find "Peers shortcuts" (the dev build shows under its own name) and drag it out.

**iOS widget**: press and hold the home screen, tap `+`, find "Peers shortcuts", choose the medium size, tap Add Widget.

## 3. How to test

Not verified on a device or simulator when this was written. Check each of these:

1. Run `flutter pub get`, then do a full build (a hot restart is not enough: native files and plugins changed).
2. Android, app closed: tap a widget tile. The app should open on that screen (after login if signed out, then that screen).
3. Android, app running in the background: tap a tile. It should come to the front on that screen.
4. Android: press and hold the icon, tap each shortcut.
5. iOS: add the widget, tap each tile, from a closed app and from a running one.
6. iOS: press and hold the icon, tap each shortcut. If a shortcut shows no icon, check that the three `ic_shortcut_*` image sets are in the app target's asset catalog.
7. Signed out: tap a tile. After sign in the app should continue to the chosen screen.
8. Dev and live builds installed together on Android: each tile opens its own app.

## 4. Limits to know

- **Shorebird patches cannot change native code.** The Dart side (shortcut list, links, routes) can be patched. The widget layout, the iOS widget and the icons need a new store build.
- **The widget is static.** It shows no data and never refreshes. If tiles should show counts (for example tasks due today), the app would have to write the numbers to shared storage and refresh the widget, using the `home_widget` package. That needs an iOS App Group and extra native work.
- **iOS widget size**: only the medium size is offered. The small and large widget families do not allow several separate tap targets.
- **iOS 16.1 or later** is needed for the widget extension, as for the existing Speed Networking Live Activity.
- **Android shortcut icons** are vector drawables. If a launcher shows an empty icon, switch them to PNG in `drawable`.
- Android shows at most four app shortcuts and iOS at most four. Three are used.

## 5. Adding another tile later

1. Add a `case` for its link in `DeepLinkService` (`deep_link_service.dart`).
2. Add it to `AppShortcutsService` (type, title, icon).
3. Add an icon (`res/drawable` for Android, an image set for iOS).
4. Android: add a tile to `widget_peers_shortcuts.xml` and a click line in `PeersShortcutsWidgetProvider.kt`.
5. iOS: add a `PeersShortcutTile` in `PeersShortcutsView`.

## 6. Add a widget from the Home tab

There are three separate widgets, one per action. There is no combined widget.

| Widget          | Size (Android) | Size (iOS) | Opens           |
|-----------------|----------------|------------|-----------------|
| Scan Card       | 2 x 2          | small      | `peersunity://scan_card` |
| Record Meeting  | 2 x 2          | small      | `peersunity://record_meeting` |
| To-do list      | 2 x 2          | small      | `peersunity://todo` |
| Near Me         | 1 x 1          | small      | `peersunity://near_me` |

Home has an **Add a widget** card. It opens the **Home widgets** screen (`/home-widgets`), which shows the three widgets, each with a picture and its own **Add** button.

- **Android (8 and up):** Add asks the phone to put that widget on the home screen (`AppWidgetManager.requestPinAppWidget`). The phone shows its own box and the member picks the spot.
- **iPhone, or a launcher without pin support:** Apple does not let an app add a widget, so Add shows a message and a **How to add** card with four steps appears under the list.

Needs a full build and install. A hot restart does not install the Android widgets or the channel that adds them. Check on the phone: `adb shell dumpsys package com.peers.peersunity.dev | grep PeersScanCardWidget` must show a match.

Debug messages are tagged `[HomeWidgetPin]` in the console.
