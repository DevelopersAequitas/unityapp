# Group Discussion integration notes

Unity opens the live directory from Highlights. The sample screens remain available to widget tests. The live directory never falls back to sample rooms, bundled Agora credentials or local token generation.

## Environment

The API base is Unity's current HTTPS environment plus /peers-talk. DEV is configured as dev.peersunity.com. The backend handoff also lists devunity.peersglobal.com. Both Highlights paths returned 401 without authentication. Do not forward a Sanctum token to a second host on errors. Confirm the deployed host using an authorized DEV login.

Configure the public Reverb settings as Flutter build defines for each environment.

| Define | Value |
| --- | --- |
| PEERS_TALK_WS_HOST | Public socket hostname, without scheme |
| PEERS_TALK_WS_PORT | TLS port, defaults to 443 |
| PEERS_TALK_WS_KEY | Public Reverb application key |
| PEERS_TALK_WS_AUTH_PATH | Exact absolute auth path on Unity API origin, defaults to /api/broadcasting/auth |

The client connects to wss on /app/{key} using protocol 7. It subscribes to the session and participant private channels. It re-fetches state on events and every 10 seconds, with a 30-second heartbeat. Reconnect recovery uses the session snapshot, including pending hand requests and speaker invitations. Confirm the auth path, event names and heartbeat expiry against the deployed Reverb configuration before release.

The frontend now includes room discovery, Global Room entry, scheduled and private rooms, circle and chapter room scopes, invitations, room permissions, speaker preselection, reminders, analytics, paged history, chat, reactions, host pinning, and role/session recovery. Chapter discovery requests `/rooms` with `scope=chapter` and an optional `scope_id`. These calls use the documented REST contract and still need authenticated DEV verification. Industry labels currently come from the Circle categories repository, so the backend must confirm that these IDs are the Group Discussion industry IDs.

Room links support `/app/peers-talk/room/{roomId}`, `peersunity://peers-talk/room/{roomId}`, and query fields `type=peers_talk` with `room_id`. Chapter links support `/app/peers-talk/chapters/{chapterId}` or `type=peers_talk_chapters` with `chapter_id`. FCM/local notification taps route invitation payloads using `room_id` or `deep_link`. The app opens room details and requires the member to tap Join. Backend push payload field names and actual link domains still need DEV confirmation.

## Room history attendance

`GET /api/v1/peers-talk/history` returns ended sessions the signed-in peer created, hosted or joined. Only the original creator of a non-global room sees attendance. Each other peer who joined the session counts once across reconnects.

```json
{"is_creator":true,"attendees_count":1,"attendees":[{"id":"<user UUID>","display_name":"Alex","profile_photo_url":null}]}
```

Flutter uses `attendees_count` with the list length as a fallback. For non-creators, the API returns zero and an empty list. Flutter hides both when `is_creator` is false.

## Device verification before release

1. Sign in to DEV on two phones. Confirm room discovery, the Global Room idle state, role permissions, circle memberships and participant profile identifiers. Verify a private test invitation only with consenting test accounts.
2. Start a controlled test session. Confirm the second phone joins muted without a microphone prompt. Raise a hand, approve it, accept the invitation and unmute explicitly. Verify both directions of audio. Check the moderator mute, demotion, removal and ban with the provider.
3. Drag and restore the player, lock the phone, switch apps, change network and let credentials renew. Verify Android notification Leave, muted microphone behavior, receiver audio and recovery after a missed heartbeat. Verify iOS on a signed device. The iOS background audio mode declaration alone does not prove continuous playback.
4. Confirm leave, logout and end release the engine. Test Speed Networking before and after the session. Never allow concurrent engine ownership.
5. Verify search, upcoming rooms, reminder, schedule and cancel. Exercise chat, reactions, history, analytics, permissions, saved rooms, chapter scope and industry filter against DEV. Open an invitation from both a warm and terminated app state, then confirm the room details appear and joining remains a deliberate action.

Run flutter test --no-pub test/features/peers_talk for isolated mocks and UI tests. These do not prove deployed API or SDK behavior.
