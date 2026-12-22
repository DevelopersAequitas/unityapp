# Review: Group Discussion (Peers Talk) vs project rules

Scope: `lib/features/peers_talk/` (about 6.7k lines, 12 files, latest commit `0c633d5e`)
and a short look at the backend routes/channels in `unity-app-new`.
Rules used: `.rules/flutter_project_rulebook.md` (v2 strict) and `.rules/design_standards.md`.

How this was checked: reading the code and counting rule violations with search commands.
Not done: no run on a device, no `flutter test` (standing rule), `dart analyze` on the whole
folder crashed the analysis server (see 9), so UI files were not analyzed.

## 1. Verdict

The feature is functional and security-conscious, but **it does not follow the project's
architecture or design rules**. By the rulebook's own words ("any code that violates a MUST/NEVER
rule is rejected on review") it would be rejected as it is. A pragmatic plan is in section 8.

## 2. What is good

- Transport is careful: HTTPS only, no redirects, `Authorization` is never sent to a second host,
  ids are validated before they go in a URL (`segment()`), only GET is replayed on 429.
- No bundled Agora credentials and no local token generation (README says so; matches the code).
- Reconnect logic is thought through: socket events + 10 s poll + 30 s heartbeat + snapshot recovery.
- Good README with a real device checklist; 3 test files exist (`test/features/peers_talk`).
- `.withOpacity()` is not used (0 hits).
- The 4 non-UI files (`talk_api`, `talk_session`, `talk_events`, `talk_audio`) pass `dart analyze` clean.
- Backend: private channels check that the user is a present, not-removed participant, and the
  per-user channel only allows that user.

## 3. Architecture (rulebook sections 0, 1, 2, 4, 5, 6, 8) - biggest problem

| Rule | What the code does |
|---|---|
| Folder split `presentation/domain/data` with bloc, entities, usecases, repositories | Not present. Flat files: `talk_api.dart`, `talk_session.dart`, `talk_events.dart`, `talk_audio.dart` + `presentation/*.dart` |
| UI -> BLoC -> UseCase -> Repository -> DataSource | UI creates and calls `TalkApi()` / `TalkSession(...)` directly (`presentation/peers_talk.dart:52-53`) |
| BLoC only for state; no ChangeNotifier/ValueNotifier for business state | `TalkSession extends ChangeNotifier` holds all session state; 9 uses of ValueNotifier/ChangeNotifier. The only `flutter_bloc` use is reading `ProfileBloc` |
| UI sees only typed Entities, never raw Map/json | Raw `Json` / `Map<String, dynamic>` appears 54 times in `presentation/` |
| No Model/Entity split | There are no entities or models at all; screens read maps |
| 4 states (Initial/Loading/Success/Error) via BLoC | States are hand-made inside widgets and the session object |

## 4. API standards (section 9)

- The path is built inside the transport: `'$base/peers-talk/$path'` (`talk_api.dart`) and callers
  pass string paths. Endpoints must live in `lib/core/constants/api_endpoints.dart`.
- It uses its own `Dio` and reads the token from Hive instead of the app `DioClient`. The comment
  says this is on purpose (keep credentials out of Unity logs/cache). That is a valid reason, but
  it must be written down as an explicit exception, and the behaviour the shared client gives
  (401 handling, token refresh, base URL changes) must be checked so it is not duplicated or lost.

## 5. File size and state (sections 2, 3, 4)

| File | Lines | Limit |
|---|---|---|
| `presentation/live_rooms.dart` | 2599 | screen 200 / widget 120 |
| `presentation/live_tools.dart` | 873 | same |
| `presentation/peers_talk.dart` | 832 | same |
| `talk_session.dart` | 684 | BLoC 150 (it plays the BLoC role) |
| `presentation/stage.dart` | 557 | same |

- `_LiveRoomsState` is about 890 lines (lines 225-1114) and `_CreatePublicState` about 760 lines
  (1133-1895). One file holds 11 top-level classes.
- 55 `setState(` calls and 15 `StatefulWidget`s. Timers, focus and animation controllers are
  allowed; list/filter/create-room/session state is business state and is not.

## 6. Design standards (design_standards.md)

| Check | Result |
|---|---|
| No raw hex / `Colors.*` | **100** `Color(0x...)` + **30** `Colors.*` (29 `Colors.white`). Dark mode is done by hand with `dark ? Color(0xff414958) : Color(0xffd9dde4)` (`live_rooms.dart:97`) instead of theme tokens |
| FontWeight max w500 | **37** violations: w700 x12, w800 x17, w600 x5, w900 x1, bold x2 |
| No hard-coded font sizes | 23 literal `fontSize:` |
| Spacing only 4/8/12/16/24/32/48 | Many off-scale values: 14 (x18), 10 (x17), 6, 5, 9, 18, 20, 28... |
| Motion <= 300 ms, easeInOut/fastOutSlowIn | `peers_talk.dart:458` 1400 ms, `preview_model.dart:186` 780 ms; `Curves.easeOut` is not an allowed curve |
| Loading = shimmer, Empty/Error designed | Not verified on a device |
| Tablet / 130% text scale | Not verified |

## 7. Smaller points

- 4 `debugPrint` traces (debug mode only) with request paths; fine, but remove before release.
- Backend (no rulebook exists for it, so these are suggestions to verify, not violations):
  - The `v1/peers-talk` route group has only `auth:sanctum`. No `throttle` on `heartbeat`,
    `messages`, `react`, `token`, `hands`. Add rate limits.
  - `POST /sessions/{sessionId}/participants/{peerId}/{action}`: confirm `{action}` is validated
    against a whitelist in `moderate()`.
  - `{roomId}` / `{sessionId}` have no `whereUuid`; add it if they are UUIDs.

## 8. Suggested plan (do not block the release, fix in order)

1. **Quick, low risk (1-2 days):** move all endpoints into `ApiEndpoints`; document the isolated
   Dio as an exception; replace hex / `Colors.*` / font weights / font sizes / spacing with
   `AppColor`, `AppTypography`, spacing tokens; cap animations at 300 ms (150-250 ms for micro).
2. **Medium:** split `live_rooms.dart` and the others into `screens/` + `widgets/` files within
   the size limits, with no behaviour change.
3. **Larger:** introduce `domain` (entities, abstract repository, use cases) and `data`
   (models, datasource = today's `TalkApi`, repository impl), then replace `TalkSession`
   (ChangeNotifier) with one or two BLoCs per sub-feature (discovery, live session, chat).
   The UI then receives entities, not maps. Keep the existing socket/heartbeat logic inside the
   datasource/repository.
4. Backend: add throttling and route constraints (section 7).
5. Run the existing tests after each step and the device checklist in the README.

The owner can decide to accept the architecture debt for this release; the rulebook says
rejection "unless explicitly overridden by the project owner in writing".

## 9. Not verified

- `dart analyze` on the full `peers_talk` folder crashed the analysis server (likely because of
  the 2.6k-line file), so the UI files have no analyzer result.
- No device run, no widget/unit tests run, no backend tests run.
- Counts come from text search and may include a few false hits (for example a hex inside a comment).
