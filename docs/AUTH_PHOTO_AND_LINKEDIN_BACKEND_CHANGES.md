# Auth Profile Photo Override & LinkedIn User Creation — Backend Changes

This doc covers the two backend fixes to ship together:
1. **Google / Social profile photo not being overridden by uploaded photo** (fixes live production immediately, no frontend release required).
2. **LinkedIn sign-up not creating the user record in `users`** (matches Google & Apple auth behavior).

---

## 1. Profile Photo Override (Google / Social / Manual Registration)

### Why it fails in production today
- Live app registration Step 6 calls `PUT /api/v1/profile` with `{"profile_photo_file_id": "<uuid>"}`.
- `UpdateProfileRequest` (legacy & V1) only allows `profile_photo_id`, so Laravel silently drops `profile_photo_file_id`.
- `ProfileController::update()` does not clear/update raw `users.profile_photo_url` when a custom photo ID is saved.
- `SocialAuthController::handleSocialProfile()` returns `$profile['avatar'] ?? $user->profile_photo_url`, letting Google's URL override the uploaded photo in auth responses.

### Required Backend Changes
1. **`UpdateProfileRequest` (legacy & V1)**:
   - Accept `profile_photo_file_id` alongside `profile_photo_id` with the same UUID/file validation rules.
2. **`ProfileController::update()` (legacy & V1)**:
   - If `profile_photo_id` or `profile_photo_file_id` is present:
     - Save it to `users.profile_photo_file_id`.
     - Clear or update raw `users.profile_photo_url` (e.g. set to `null` or `/api/v1/files/{id}`) so Google's URL does not linger.
   - Keep `profile_photo_id` working identically so Edit Profile is unaffected.
3. **`SocialAuthController::handleSocialProfile()`**:
   - Change response priority to:
     ```php
     'photo_url' => $user->profile_photo_url ?? $profile['avatar'],
     'avatar_url' => $user->profile_photo_url ?? $profile['avatar'],
     'social_profile' => [
         ...
         'photo_url' => $user->profile_photo_url ?? $profile['avatar'],
     ],
     ```
4. **Guardrail (do not break other flows)**:
   - Never let `photo_url` / social avatar overwrite an existing `users.profile_photo_file_id`.
   - Only clear/update `users.profile_photo_url` when an explicit `profile_photo_id` / `profile_photo_file_id` is saved.

---

## 2. LinkedIn Auth: Create User Record Immediately (Matching Google & Apple)

### Why LinkedIn does NOT create a user in `users` today
In the Flutter app (`lib/features/auth/presentation/utils/linkedin_auth_helper.dart`):
1. The app calls `POST /api/v1/auth/linkedin/profile` with `{ code, redirect_uri }`.
   - That endpoint exchanges LinkedIn's **single-use** OAuth `code`.
2. For a new user, `profile.token` is empty/null, so the app then tries to call `POST /api/v1/auth/linkedin/login` with the **same already-consumed `code`**.
3. Because OAuth authorization codes are single-use, the second call fails and is caught silently — so **no user is created in `users` and no session token is returned**.
4. `SocialRegistrationScreen` then runs unauthenticated (`sessionToken == null`), so partial updates (`POST /user/profile`), OTP verification, and photo uploads have no user record.

Compare with Google & Apple:
- `POST /api/v1/auth/google/login` and `POST /api/v1/auth/apple/login` exchange the token **once**, immediately create or fetch the user in `users`, and return `{ user, token }`.
- If `user.phone` is empty, the app routes to `SocialRegistrationScreen` with that real `user.id` and `token`.

### Recommended Backend Fix (works with the live app immediately — zero frontend change needed!)
Update **`POST /api/v1/auth/linkedin/profile`** so that when the LinkedIn `code` is exchanged:
1. If no user exists with that LinkedIn ID / email, **create the user row in `users`** (setting `first_name`, `last_name`, `name`, `email`, `linkedin_id`, `social_avatar_url`, etc., just like Google & Apple).
2. Create and return a session **`token`** (Sanctum/API token) **and** the user fields (`id`, `token`, `access_token`, `is_registered`, `email`, `first_name`, `last_name`, `avatar`, `linkedin_id`, `phone`, `dob`, `city`, `company_name`, `designation`, `headline`).
   - Note: `LinkedInProfileModel.fromJson()` on the live app already reads `data.token` (or `data.access_token`)! When `token` is present, the app **skips** the broken second call to `POST /api/v1/auth/linkedin/login` and immediately saves the session and opens `SocialRegistrationScreen` with the real user.
3. For already-registered users (`is_registered: true`), returning `token` directly here also avoids the double code exchange completely.
4. Also ensure `POST /api/v1/auth/linkedin/login` still creates the user if called directly (for parity with Google & Apple), so a future frontend release can call `/auth/linkedin/login` directly in one step.

### Verification Checklist
- [ ] New LinkedIn signup creates a row in `users` immediately after `POST /api/v1/auth/linkedin/profile`.
- [ ] Response includes `data.token` (or `data.access_token`) and `data.linkedin_id` / user profile fields.
- [ ] Existing LinkedIn user login still returns `is_registered: true`, `token`, and existing user data.
- [ ] Google signup where Genie rejects Google photo -> user uploads new face photo -> `PUT /api/v1/profile` with `profile_photo_file_id` (legacy app) or `profile_photo_id` (new app) -> user sees uploaded photo inside the app and on re-login.
- [ ] Edit Profile photo update with `profile_photo_id` still works as before.
