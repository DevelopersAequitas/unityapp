# 📘 Flutter BLoC + Clean Architecture Rulebook

> [!IMPORTANT]
> This document outlines the mandatory architectural standards and coding practices for this project. Adherence to these rules is non-negotiable to ensure scalability, maintainability, and testability.

---

## 🧱 1. Architecture Fundamentals

Follow **Clean Architecture** patterns strictly. Every feature must be divided into three layers:

### 📂 Directory Structure
```text
lib/features/<feature_name>/
├── presentation/
│   ├── screens/
│   ├── widgets/
│   └── bloc/
├── domain/
│   ├── entities/
│   ├── repositories/ (Abstract classes)
│   └── usecases/
└── data/
    ├── models/ (DTOs/Parsers)
    ├── repositories_impl/
    └── datasources/ (Remote/Local)
```

---

## 🚫 2. UI Rules (Strict)

> [!CAUTION]
> The UI layer must remain "dumb." It only handles rendering and user interaction.

### ❌ DO NOT
- Use `StatefulWidget` unless absolutely necessary (e.g., animations, specific controllers like `TabController`).
- Write business logic inside the UI.
- Call APIs or services directly from widgets.
- Write massive screens (> 300 lines).
- **Use `.withOpacity()` for color transparency (deprecated).**

### ✅ MUST
- Use `StatelessWidget` combined with **BLoC** for state management.
- Split UI into small, reusable components.
- Follow the rule: **One Screen = Multiple Widget Files**.
- **Use `.withValues(alpha: ...)` for color transparency.**

---

## 🧠 3. BLoC Rules

The BLoC is the **Brain** of the feature.

### ✅ Responsibilities
- Handle all business logic.
- Transform **Events** into **States**.
- Communicate **exclusively** with UseCases.

### ❌ DO NOT
- Access the `Data` layer directly.
- Store UI-specific logic (like navigation context) inside the BLoC.

### 🔄 Data Flow
`UI` ➔ `Event` ➔ `BLoC` ➔ `UseCase` ➔ `Repository (Abstract)` ➔ `Repository (Impl)` ➔ `DataSource`
`UI` ⬅️ `State` ⬅️ `BLoC` ⬅️ `Result`

---

## ⚙️ 4. UseCase Rules

Each feature should have granular, single-responsibility UseCases.

- **MUST**: Contain a single action (e.g., `SendMessage`, `GetUserDetails`).
- **MUST**: Be reusable across different BLoCs if needed.
- **MUST**: Be the only way a BLoC communicates with a Repository.

---

## 🗃️ 5. Repository & DataSource Rules

### 🏛️ Repository (Domain vs Data)
- **Domain Layer**: Contains only the **abstract class** (interface).
- **Data Layer**: Contains the **implementation** (`RepositoryImpl`).

```dart
// domain/repositories/chat_repository.dart
abstract class ChatRepository {
  Future<List<Message>> getMessages();
}

// data/repositories_impl/chat_repository_impl.dart
class ChatRepositoryImpl implements ChatRepository {
  final ChatRemoteDataSource remote;
  ChatRepositoryImpl(this.remote);

  @override
  Future<List<Message>> getMessages() => remote.getMessages();
}
```

### 🌐 DataSource
- Handles raw data fetching (API, WebSockets, Local DB).
- **MUST** return **Models** (Data Transfer Objects), never Entities.

---

## 🔄 6. Model vs Entity

| Feature | Entity (Domain) | Model (Data) |
| :--- | :--- | :--- |
| **Purpose** | Pure Business Logic | JSON Parsing / Persistence |
| **Location** | `domain/entities` | `data/models` |
| **Knowledge** | Knows nothing of JSON | Knows `fromJson`/`toJson` |

> [!WARNING]
> **NEVER** use Models in the UI layer. **NEVER** use Entities in DataSources.

---

## 🔌 7. Dependency Rules

Strict directional dependencies must be maintained to avoid coupling:

1. `UI` ➔ `BLoC` ✅
2. `BLoC` ➔ `UseCase` ✅
3. `UseCase` ➔ `Repository (Abstract)` ✅
4. `Repository (Impl)` ➔ `DataSource` ✅

**STRICTLY FORBIDDEN:**
- `UI` ➔ `Service/API` ❌
- `UI` ➔ `Repository` ❌
- `UI` ➔ `DataSource` ❌

---

## 📏 8. File Size & Organization

- **Screen files**: < 300 lines.
- **Widget files**: < 150 lines.
- **BLoC files**: Must be modular (split events and states if they become large).

### Widget Splitting Example
Instead of one massive `home_screen.dart`:
```text
home_screen/
├── home_screen.dart (Main scaffold)
└── widgets/
    ├── home_header.dart
    ├── home_chat_list.dart
    └── home_input_bar.dart
```

---

## 🚦 9. State Management (BLoC)

Always use `flutter_bloc`. Standardize your state patterns:
- **Initial**: Ready to start.
- **Loading**: Fetching/Processing data.
- **Success**: Data received and ready to display.
- **Error**: Something went wrong (with human-readable message).

---

## 🔐 10. Error Handling & Testing

- **Error Handling**: Catch exceptions in the **DataSource** or **Repository** and return a `Failure` object or a specific `Result` type to the UseCase/BLoC.
- **Testability**: Every UseCase and Repository must be mockable for unit testing.

---

## ⚡ 11. Naming Conventions

Always use feature-based clear naming:
- `chat_bloc.dart`
- `chat_event.dart`
- `chat_state.dart`
- `send_message_usecase.dart`
- `chat_repository.dart`

---

## 🏗️ 12. Shared Widgets & Common Utilities

To maintain design consistency and reduce duplication, always use shared components for cross-feature UI patterns.

- **MUST**: Place all globally used widgets in `lib/shared_widgets/`.
- **MUST**: Use **AppSnackBar** for all user notifications (Success, Error, Info, Warning). Never use `ScaffoldMessenger.of(context).showSnackBar()` directly with ad-hoc styling.
- **MUST**: Use **PrimaryPillButton** or equivalent shared buttons instead of creating local custom buttons.

> **"If a UI element is used in more than one feature, it belongs in lib/shared_widgets/."**

---

## 🌐 13. API Standards (Centralized Endpoints)

To ensure consistency and ease of maintenance, all API-related strings must be centralized.

- **MUST**: Manage all API base URLs and paths in `lib/core/constants/api_endpoints.dart`.
- **MUST**: Use the `ApiEndpoints` class for all network requests.
- **❌ DO NOT**: Hardcode API endpoint strings inside DataSources or Repositories.
- **❌ DO NOT**: Hardcode the Base URL anywhere except in the `ApiEndpoints` class.

### Example Usage:
```dart
// data/datasources/remote_data_source.dart
final response = await apiService.get(ApiEndpoints.notifications);
```

---

## 🎨 14. Design System, Typography & Premium UI Rules

To ensure a sharp, modern, premium, and lightweight look and feel across the application, follow these guidelines strictly:

### 🌈 1. Theme & Colors
- **Use Constants**: Always import and use `AppColor` (from `package:unity/theme/color/app_color.dart`) or use semantic context colors via `Theme.of(context).colorScheme`.
- **❌ DO NOT Hardcode**: Never use raw hex values (e.g., `Color(0xFF4A90E2)`) or arbitrary material colors (e.g., `Colors.red`, `Colors.blue`) directly in UI widgets.
- **Alpha/Transparency**: Always use `.withValues(alpha: ...)` instead of the deprecated `.withOpacity()` to create subtle transparent overlays.
- **Premium Backgrounds**: Use deep slate, charcoal, or dark grey instead of pure black (`#000000`) for dark mode elements, giving a softer, high-end feel.

### ✍️ 2. Typography & Fonts
- **Use Presets**: Always use `AppTypography` (from `package:unity/theme/typography/app_typography.dart`) or the pre-configured `Theme.of(context).textTheme`.
- **Inherit & Copy**: Use `.copyWith()` to adjust color, weight, or alignment of a text style:
  ```dart
  Text(
    'Peers',
    style: AppTypography.title.copyWith(color: AppColor.primary),
  )
  ```
- **❌ DO NOT Override Fonts**: Never hardcode custom `fontFamily`, arbitrary `fontSize`, or `fontWeight` values in individual widgets. This maintains consistent brand font scaling.
- **❌ NO raw dark/black text colors**: Never use raw dark colors (like `Colors.black`, `Colors.black87`, `Colors.black54`, or `#000000`) for text/fonts. Always use standard app text colors like `AppColor.textPrimary` (for primary content text), `AppColor.textSecondary`, or semantic theme colors so that text remains legible and theme-compatible.
- **Sharp Weighting**: Avoid overly bold text. Use medium (500) or semi-bold (600) for headers to keep the text crisp and legible.

### 📐 3. Sharp Margins & Border Radii
- **Grid Spacing**: Layout margins, paddings, and gaps must follow a 4px/8px grid system. Use standard sizes: `4.0`, `8.0`, `12.0`, `16.0`, `24.0`, `32.0`. Avoid odd margins (e.g., `13.0` or `17.5`).
- **Consistent Radii**: Use standard border radii:
  - **Small (`8.0` - `10.0`)**: For input fields, chips, small tags, and buttons.
  - **Medium (`12.0` - `16.0`)**: For standard cards, dialogs, and sheets.
  - **Large/Pill (`24.0` - `30.0` / `CircleBorder`)**: For avatars, custom action buttons, and circular badges.
- **Ultra-thin Outlines**: Keep borders/dividers lightweight. Use a width of `1.0` or `0.5` with low-opacity colors (e.g., grey with 10% opacity) so the screen stays clean and un-cluttered.

### 🌟 4. Icons & Vectors
- **Vector First**: Prefer custom SVG assets (`flutter_svg`) or modern outline icon packs (like `FeatherIcons` or custom line icons) over heavy, filled standard Material icons.
- **Standardized Size**: Icons should have uniform sizes (usually `20.0` or `24.0`) to keep the interface balanced and aligned.

### ⚡ 5. Lightweight Performance
- **Const-ify Everything**: Always add `const` to widgets, paddings, and borders to minimize rebuild overhead.
- **Subtle Animations**: Micro-interactions must be fast and lightweight. Keep durations short (`150ms` - `250ms`) using smooth curves (like `Curves.easeInOut` or `Curves.fastOutSlowIn`).
- **Optimized Images**: Always use `cached_network_image` for web assets and use compressed WebP format for local assets to ensure instant load times.

---

## 🌐 15. Multi-Tenant Dynamic Configurations & Feature Gates

To support multiple application brands (Peers Global Unity, Greenpreneur, etc.) from a single codebase:

### 🌈 1. Dynamic Colors
- **MUST**: Always use colors from `AppColor`. They are implemented using `DynamicColor` and will automatically resolve to the active tenant's brand colors (e.g., green for Greenpreneur, blue for Peers).
- **❌ DO NOT**: Hardcode raw color values or standard Material color constants in custom UI components.

### ✍️ 2. Dynamic UI Text & Translations
- **MUST**: Use the `.tr` extension on raw string keys or call the global `tr()` helper for any text displayed in the UI that represents branding terminology (e.g., Peer vs Green Member, Circle vs Eco-Circle).
- **Usage**:
  ```dart
  Text('peer'.tr) // Resolves to "Green Member" or "Peer"
  Text(tr('circle')) // Resolves to "Eco-Circle" or "Circle"
  ```

### 🛡️ 3. Feature Flags & Gates
- **MUST**: Wrap conditional UI features or screens in the `FeatureGuard` widget, or check if the feature is enabled using `AppConfigService.instance.isFeatureEnabled('feature_key')`.
- **Usage**:
  ```dart
  FeatureGuard(
    featureKey: 'p2p_meetings',
    child: P2PMeetingWidget(),
  )
  ```

---

## 🔥 Final Golden Rules

*   **UI** = The "Dumb" Body.
*   **BLoC** = The "Thinking" Brain.
*   **UseCase** = The "Specific" Action.
*   **Repository** = The "Connected" Bridge.
*   **DataSource** = The "Raw" Source.
*   **ApiEndpoints** = The "Central" Map.
*   **Design System** = The "Cohesive" Style.

### 🧠 One-line Mindset
> **"The UI should never know where the data comes from, the Data Layer should never hardcode where it's going, and the visuals must strictly respect the unified design system."**


## Before giving any prompt paste this below line there

"Before generating any code, UI, or architecture, read and strictly comply with every rule in flutter_project_rulebook.md. Never violate or ignore any rule unless explicitly instructed by me."

---

# 🌐 Peers Global Context & Brand Philosophy

Always treat this work as part of the **Peers Global Unity App** — the **World's First Community of Collaboration**.

Peers Global is a structured entrepreneurial ecosystem focused on **trusted collaboration, business growth, learning, referrals, opportunities, recognition, and real-life impact**.

### 🌟 Core Identity
> **“Peers are Partners in Business and Friends in Life.”**

### 📐 Core Model
- **LSR**: **Learning • Sales • Resources**
- **Life Impact**: Actions and contributions are valued by the **lives impacted**.

### 🎯 Tone & Voice
- **Tone**: Professional, warm, human, entrepreneurial, trustworthy, collaborative, and premium.
- **Terminology**: Always use authentic Peers Global terminology such as **peer, member, circle, collaboration, contribution, impact, business growth, recognition, and community**.

### 🎨 Design, UI & Feature Guidelines
For every UI, design, image, post, message, or feature:
* Make it feel **native to Peers Global**, not like a generic social-media app.
* Keep it **clean, modern, premium, and simple**.
* Prefer **meaningful, concise communication** over excessive text or decoration.
* **Never invent member details, achievements, or data**; use only the information provided.
* Avoid generic social-media language, excessive emojis, flashy designs, and unnecessary complexity.
* Always consider the **Peers Global community, culture, and business-collaboration context** before making any architectural or visual decision.