# 📖 Referrals Feature Complete Flow & Migration Documentation

> **Peers Global Unity App** • *World's First Community of Collaboration*  
> Feature: **Referrals (Given, Received, Passing, Status Transitions, & Deal/Testimonial Integrations)**  
> Architecture: **Flutter Clean Architecture + BLoC** compliant with `flutter_project_rulebook.md`

---

## 1. 🏗️ Architecture & File Structure

```text
lib/features/referrals/
├── presentation/
│   ├── bloc/
│   │   ├── referral_bloc.dart          # Main feature state machine & event dispatcher
│   │   ├── referral_event.dart         # Events for load, submit, update status, & reset
│   │   └── referral_state.dart         # Loading states, counts, lists, error handling
│   ├── screens/
│   │   ├── referrals_screen.dart               # Main tabs view (<300 lines)
│   │   ├── referral_passed_form_screen.dart    # Add/Pass referral form (<300 lines)
│   │   └── referral_received_form_screen.dart  # Acknowledgment & referral info (<100 lines)
│   └── widgets/
│       ├── referral_card.dart                  # Card item for given/received referrals (<150 lines)
│       ├── referral_custom_tabs.dart           # Animated custom Given/Received tab bar (<100 lines)
│       ├── referral_search_bar.dart            # Search & real-time filter bar (<60 lines)
│       ├── referral_status_bottom_sheet.dart   # Interactive status options modal (<120 lines)
│       └── referral_contact_picker_sheet.dart  # Device contacts search & selector (<120 lines)
├── domain/
│   ├── entities/
│   │   ├── referral.dart                       # Core Referral business entity
│   │   ├── referral_stats.dart                 # Given & Received counters
│   │   └── referral_status_option.dart         # Status definitions
│   ├── repositories/
│   │   └── referral_repository.dart            # Abstract interface contract
│   └── usecases/
│       ├── get_referrals_usecase.dart          # Fetch Given / Received referrals
│       ├── get_referral_stats_usecase.dart     # Fetch referral stats
│       ├── get_referral_statuses_usecase.dart  # Fetch status options list
│       ├── submit_referral_usecase.dart        # Submit new referral
│       └── update_referral_status_usecase.dart # Patch referral status
└── data/
    ├── models/
    │   ├── referral_model.dart                 # JSON serializable DTO
    │   ├── referral_stats_model.dart           # Stats parser
    │   └── referral_status_option_model.dart   # Status option parser
    ├── repositories_impl/
    │   └── referral_repository_impl.dart       # Repository implementation bridge
    └── datasources/
        └── referral_remote_data_source.dart    # Network calls via ApiService & ApiEndpoints
```

---

## 2. 🔄 Complete End-to-End User Flow & Possibilities

```mermaid
flowchart TD
    A[User opens Referrals Screen] --> B{Choose Tab}
    
    B -->|Tab 1: Given| C[Given Referrals List]
    B -->|Tab 2: Received| D[Received Referrals List]
    
    C --> C1[Search / Filter by Peer, Client, Phone, Email]
    C --> C2[Tap Avatar: Full-screen Image Viewer]
    
    D --> D1[Search / Filter by Peer, Client, Phone, Email]
    D --> D2[Tap 'Update Referral Status']
    
    D2 --> E[Status Bottom Sheet]
    E -->|Option 4: 'Got The Business'| F[Opens DealFormScreen with prefilled referralId & toUserId]
    F -->|On Deal Submission Success| F1[Automatically PATCH status_id: 4]
    F1 --> F2[Reloads Given & Received Lists & Stats]
    
    E -->|Option 5: 'Got things done'| G[Opens TestimonialFormScreen with prefilled referralId & toUserId]
    G -->|On Testimonial Submission Success| G1[Automatically PATCH status_id: 5]
    G1 --> G2[Reloads Given & Received Lists & Stats]
    
    E -->|Option 1, 2, 3, 6, 7, 8: Direct Statuses| H[Direct PATCH /activities/referrals/:id/status]
    H --> H1[Shows AppSnackBar Success]
    H1 --> H2[Reloads Given & Received Lists & Stats]
    
    A -->|Tap Floating Action Button: Add Referral| I[ReferralPassedFormScreen]
    I --> I1[Choose Recipient Peer via MemberSelectionBottomSheet]
    I --> I2[Pick from Device Contacts or Enter Client Name & Phone]
    I --> I3[Select Referral Type, Hot Value 1-5, & Optional Email/Address/Remarks]
    I --> I4[Tap 'Submit Referral']
    I4 --> J[POST /activities/referrals]
    J --> J1[Awards 3000 Coins + 1 Life Impact]
    J1 --> J2[Shows CoinNotificationDialog]
    J2 --> J3[Silently refreshes CoinBloc & ProfileBloc]
    J3 --> J4[Closes form & Refreshes Given Referrals list]
```

---

## 3. 🧪 Comprehensive Possibility Test Matrix

| # | Feature Flow / User Action | Expected Result & Verification | Status |
| :--- | :--- | :--- | :--- |
| **1** | **Open Referrals Screen** | Screen loads with custom Given/Received tabs displaying exact server counts from `GET /referrals/stats/:userId`. | ✅ Verified |
| **2** | **Switch Tabs** | Smooth tab transitions without UI lag or frame drops. Given list displays given referrals; Received tab shows received referrals. | ✅ Verified |
| **3** | **Search & Real-time Filter** | Typing in `ReferralSearchBar` filters items instantly by recipient name, client name, phone number, email address, or remarks. | ✅ Verified |
| **4** | **View Profile Avatar in Fullscreen** | Tapping on a peer's avatar opens an interactive zoomable full-screen image preview. | ✅ Verified |
| **5** | **Open Add Referral Form** | Tapping "Add Referral" FAB opens `ReferralPassedFormScreen` with clean design and responsive inputs. | ✅ Verified |
| **6** | **Select Recipient Peer** | Tapping "Thank You To" launches `MemberSelectionBottomSheet` populated from `MembersCacheService`. | ✅ Verified |
| **7** | **Auto-fill from Device Contacts** | Tapping "From Contacts" requests permission, opens searchable `ReferralContactPickerSheet`, and auto-fills client name, phone, email, and address. | ✅ Verified |
| **8** | **Validation & Error Handling** | Ensures required fields (Peer, Date, Type, Client Name, Phone, and Hot Value 1–5) are validated with clear UI error hints before sending network request. | ✅ Verified |
| **9** | **Submit Referral & Coin Reward** | Dispatches `SubmitReferralFormEvent`, executes `POST /activities/referrals`, shows `CoinNotificationDialog` (3,000 Coins + 1 Life Impact), silently refreshes coins and profile BLoC, and pops form with success message. | ✅ Verified |
| **10** | **Update Status: Direct Update** | Selecting statuses (e.g. *Contacted*, *No Response*, *Not a Good Fit*, *Confidential*) executes `PATCH /activities/referrals/:id/status`, displays `AppSnackBar.showSuccess`, and updates status tags with correct colors. | ✅ Verified |
| **11** | **Update Status: Got The Business (ID 4)** | Selecting *Got The Business* seamlessly navigates into `DealFormScreen` with prefilled `referralId` and `toUserId`. Upon deal creation, referral status is updated to `4` automatically. | ✅ Verified |
| **12** | **Update Status: Got things done (ID 5)** | Selecting *Got things done* navigates into `TestimonialFormScreen` with prefilled `referralId` and `toUserId`. Upon testimonial submission, referral status is updated to `5` automatically. | ✅ Verified |
| **13** | **Empty & Error States** | Displays branded empty view if no referrals exist, and full error retry widget if network fails. | ✅ Verified |

---

## 4. 🌐 API Endpoints Centralization Reference

All endpoints are strictly managed in `ApiEndpoints` ([api_endpoints.dart](file:///e:/ofc%20project/unityapp/lib/core/constants/api_endpoints.dart)):
- `ApiEndpoints.referrals` ➔ `'/activities/referrals'`
- `ApiEndpoints.referralsWithFilter(filter)` ➔ `'/activities/referrals?filter=$filter'`
- `ApiEndpoints.referralStatuses` ➔ `'/activities/referrals/statuses'`
- `ApiEndpoints.referralStatus(id)` ➔ `'/activities/referrals/$id/status'`
- `ApiEndpoints.referralStats(userId)` ➔ `'/referrals/stats/$userId'`
