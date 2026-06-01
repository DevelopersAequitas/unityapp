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

## 🔥 Final Golden Rules

*   **UI** = The "Dumb" Body.
*   **BLoC** = The "Thinking" Brain.
*   **UseCase** = The "Specific" Action.
*   **Repository** = The "Connected" Bridge.
*   **DataSource** = The "Raw" Source.
*   **ApiEndpoints** = The "Central" Map.

### 🧠 One-line Mindset
> ** "The UI should never know where the data comes from, and the Data Layer should never hardcode where it's going."**