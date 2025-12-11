# Flutter Authentication Module - Complete Guide

This document explains the complete authentication module implementation with token handling, API integration, and navigation flow.

## 📁 Folder Structure

```
lib/
├── services/
│   ├── auth_storage.dart          # Token storage using SharedPreferences
│   ├── api_service.dart            # HTTP service with automatic token injection
│   └── auth_api_service.dart      # Authentication API calls (login/register)
├── widgets/
│   ├── custom_textfield.dart       # Reusable text input widget
│   └── custom_button.dart          # Reusable button widget
└── screen/
    ├── splash_screen.dart          # Initial screen - checks token
    ├── login_screen.dart           # User login with API integration
    ├── register_screen_new.dart    # User registration with validation
    ├── home_screen.dart            # Protected screen (requires token)
    └── home_screen_guard.dart      # Guard wrapper for HomeScreen
```

## 🔐 Token Handling Flow

### How Token is Saved

1. **After Login/Registration:**
   - User submits credentials via `LoginScreen` or `RegisterScreen`
   - `AuthApiService` calls the API endpoint
   - On success, token is extracted from API response
   - Token is automatically saved via `AuthStorage.saveToken()`
   - Token is stored in SharedPreferences (persists across app restarts)

2. **Token Storage:**
   ```dart
   // Token is saved in SharedPreferences with key 'auth_token'
   await AuthStorage().saveToken(token);
   ```

### How Token is Used

1. **Automatic Token Injection:**
   - All API calls through `ApiService` automatically include the token
   - Token is retrieved from `AuthStorage` before each request
   - Added to headers as: `Authorization: Bearer <token>`

2. **Protected API Calls:**
   ```dart
   // Token is automatically added to headers
   final response = await apiService.get('/users/profile', requiresAuth: true);
   ```

3. **Token Check on App Start:**
   - `SplashScreen` checks if token exists via `AuthStorage.isLoggedIn()`
   - If token exists → Navigate to `HomeScreen`
   - If no token → Navigate to `WelcomeScreen` (login/register)

## 🚀 Navigation Flow

### App Startup Flow

```
App Start
  ↓
SplashScreen
  ↓
Check Token (AuthStorage.isLoggedIn())
  ↓
┌─────────────────┬─────────────────┐
│ Token Exists    │ No Token        │
│ (Logged In)     │ (Not Logged In) │
  ↓                 ↓
HomeScreen        WelcomeScreen
                   (Login/Register)
```

### Registration Flow

```
RegisterScreen
  ↓
User fills form → Validate fields
  ↓
Call API (AuthApiService.register())
  ↓
┌─────────────────┬─────────────────┐
│ Success         │ Failure         │
│ Save Token      │ Show Error      │
│ Navigate to     │ Stay on Screen  │
│ HomeScreen      │                 │
```

### Login Flow

```
LoginScreen
  ↓
User enters email/password → Validate
  ↓
Call API (AuthApiService.login())
  ↓
┌─────────────────┬─────────────────┐
│ Success         │ Failure         │
│ Save Token      │ Show Error      │
│ Navigate to     │ Stay on Screen  │
│ HomeScreen      │                 │
```

### Logout Flow

```
HomeScreen → Logout Button
  ↓
Clear Token (AuthStorage.clearToken())
  ↓
Navigate to LoginScreen
  ↓
User must login again to access HomeScreen
```

## 📝 Key Components

### 1. AuthStorage (`lib/services/auth_storage.dart`)

**Purpose:** Manages token storage and retrieval

**Methods:**
- `saveToken(String token)` - Saves token to SharedPreferences
- `getToken()` - Retrieves stored token
- `clearToken()` - Removes token (logout)
- `isLoggedIn()` - Checks if user is logged in

**Usage:**
```dart
final authStorage = AuthStorage();

// Save token after login
await authStorage.saveToken('your_token_here');

// Check if logged in
bool isLoggedIn = await authStorage.isLoggedIn();

// Clear token on logout
await authStorage.clearToken();
```

### 2. ApiService (`lib/services/api_service.dart`)

**Purpose:** Centralized HTTP service with automatic token injection

**Features:**
- Automatically adds `Authorization: Bearer <token>` header
- Supports GET, POST, PUT, DELETE methods
- Handles error messages extraction

**Usage:**
```dart
final apiService = ApiService();

// Protected API call (token automatically added)
final response = await apiService.get('/users/profile', requiresAuth: true);

// Public API call (no token)
final response = await apiService.post('/auth/login', requiresAuth: false);
```

### 3. AuthApiService (`lib/services/auth_api_service.dart`)

**Purpose:** Handles authentication-specific API calls

**Methods:**
- `register(...)` - Register new user, saves token on success
- `login(...)` - Login user, saves token on success
- `logout()` - Clear token

**Usage:**
```dart
final authService = AuthApiService();

// Register
final result = await authService.register(
  firstName: 'John',
  lastName: 'Doe',
  email: 'john@example.com',
  // ... other fields
);

// Login
final result = await authService.login(
  email: 'john@example.com',
  password: 'password123',
);
```

### 4. Custom Widgets

#### CustomTextField
- Reusable text input with validation
- Supports password visibility toggle
- Consistent styling across app

#### CustomButton
- Reusable button with loading state
- Customizable colors and sizes
- Disabled state handling

## ✅ Validations

### Email Validation
- Required field
- Valid email format (regex pattern)

### Password Validation
- Required field
- Minimum 6 characters

### Name Validation
- Required field
- Minimum 2 characters

### Phone Validation
- Required field
- Minimum 10 digits

## 🔒 Security Features

1. **Token Persistence:** Token stored securely in SharedPreferences
2. **Automatic Token Injection:** All protected API calls include token
3. **Route Protection:** HomeScreen requires valid token
4. **Token Check on Startup:** App verifies token before navigation

## 📱 Usage Example

### Complete Login Flow

```dart
// 1. User enters credentials in LoginScreen
// 2. Form validation
if (_formKey.currentState!.validate()) {
  // 3. Call login API
  final result = await _authService.login(
    email: _emailController.text.trim(),
    password: _passwordController.text,
  );
  
  // 4. On success, token is automatically saved
  if (result['success'] == true) {
    // 5. Navigate to HomeScreen
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
      (route) => false,
    );
  }
}
```

### Making Protected API Calls

```dart
// Token is automatically included in headers
final apiService = ApiService();
final response = await apiService.get(
  '/users/profile',
  requiresAuth: true, // Token will be added automatically
);
```

## 🎯 Key Points

1. **Token is saved automatically** after successful login/registration
2. **Token persists** across app restarts (stored in SharedPreferences)
3. **All protected API calls** automatically include the token
4. **SplashScreen checks token** on app startup and navigates accordingly
5. **HomeScreen is protected** - requires valid token to access
6. **Logout clears token** and redirects to login

## 🐛 Error Handling

- Network errors are caught and displayed via SnackBar
- API errors are extracted and shown to user
- Validation errors are shown inline in form fields
- Token errors redirect user to login screen

## 📚 Dependencies

- `http: ^1.1.0` - HTTP client
- `shared_preferences: ^2.2.2` - Local storage

---

**Note:** This module follows clean architecture principles with separation of concerns, null safety, and proper error handling.

