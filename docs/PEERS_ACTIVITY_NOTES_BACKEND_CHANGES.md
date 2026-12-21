# Peers Activity: Notes module, backend changes

Delta on `PEERS_ACTIVITY_BACKEND_SPECIFICATION.md` section 4.2 (Notes). All new fields are optional, so the old API keeps working. Client: `lib/features/planner_notes/`, shared recorder: `lib/core/voice/`.

## 1. What changed for the member
* Two ways to make a note: **Write** (ruled notebook page) and **Record** (voice clips). Both can be mixed in one note.
* Tags, files, a reminder, and linked people from My connections, phone contacts or typed by hand.
* The Save button floats above the form.

## 2. Note object additions (responses)
```json
{
  "tags": ["Sales"],
  "attachments": [ { "url": "https://.../quote.pdf", "name": "quote.pdf" } ],
  "voice_clips": [ { "url": "https://.../voice.m4a", "duration_seconds": 42 } ],
  "remind_at": "2027-01-20T04:00:00Z",
  "people": [ { "id": "u_1", "name": "Member" }, { "id": null, "name": "Rajesh", "phone": "+91...", "company": "ABC" } ]
}
```
Missing keys are treated as empty. `people[].id` is null or empty for someone who is not a Peers member.

## 3. Request additions (`POST /planner/notes`, `PATCH /planner/notes/{id}`)
| Field | Rule |
|---|---|
| `tags[]` | Trimmed, case-insensitive unique, max 10, 30 chars each (`422` above). |
| `attachments[]` | `{url,name}` from `POST /files/upload`. Max 10. Full list replaces the old one. |
| `voice_clips[]` | `{url,duration_seconds}`. The client uploads the `.m4a` (AAC) through `POST /files/upload` first. Max 10 clips, each up to 600 seconds. Full list replaces the old one. |
| `remind_at` | UTC ISO instant in the future, or `null` to clear. Past values return `422 errors.remind_at`. |
| `external_people[]` | `{name,phone,company}`, name required. Stored privately, never invited or matched. Max 10. Full list replaces the old one. |

`person_ids[]` keeps its meaning (Peers members only).

## 4. Behaviour
* **Reminder:** at `remind_at` send a push "Note: <title>" that opens the note. Re-plan when `remind_at` changes, cancel when it is cleared or the note is deleted. A note edited after its reminder fired may set a new one.
* **Voice files:** accept `audio/mp4`, `audio/aac`, `audio/mpeg`. Reject over 25 MB. Do not transcribe unless product asks (open decision 2). Files are private to the owner and served only with the owner's token.
* **Delete:** deleting a note deletes its voice clips and files from storage. Tasks created from its action items are kept.
* **Search** (`GET /planner/notes?q=`): match title, body and tags. Voice clips are not searchable.
* **Privacy:** notes, clips, files and linked people are visible only to the owner. A linked person is never notified.

## 5. Test checklist
1. Create a note with only a title: `201`, new keys empty.
2. Upload a 42 s recording, save, reload: the clip plays and shows 00:42.
3. Remove one clip in a `PATCH`: the other stays, the file is removed from storage.
4. `remind_at` in the past returns `422`. A future one fires one push at the right local time.
5. 11 tags returns `422`. Tags `Sales` and `sales` collapse into one.
6. `external_people` returns with `id: null`; another member cannot read them.
7. Another member cannot read, update or fetch the files of your note (`404`).
8. Search by a tag finds the note.

## 6. Open decisions
1. Filter the list by tag or by linked person (the client has search only for now): add `tag` and `person_id` query parameters?
2. Transcribe voice clips into the body? If yes, add `transcript` on each clip and a processing state.
3. Maximum storage per member for files and clips.

---

## 7. Addendum: voice storage, voice to text, PG Genie summary

### 7.1 How much space recordings take
The app now records speech only: AAC (`.m4a`), mono, 16 kHz, 32 kbps. That is about **240 KB per minute** (the earlier 44.1 kHz stereo 128 kbps setting was about 1 MB per minute).

| Clip | Size |
|---|---|
| 1 minute | about 0.24 MB |
| 5 minutes | about 1.2 MB |
| 10 minutes (the cap) | about 2.4 MB |

Rough scale, assuming every active member records 3 clips of 2 minutes a month (about 1.5 MB a month):

| Active members | New data per month | Per year |
|---|---|---|
| 1,000 | about 1.5 GB | about 18 GB |
| 10,000 | about 15 GB | about 180 GB |
| 100,000 | about 150 GB | about 1.8 TB |

Object storage costs roughly 2 to 3 cents per GB a month, so a year of 10,000 active members is a few dollars a month. Storage is not the real risk. Heavy individual use is, so add limits.

### 7.2 Keeping it small (what to build on the server)
1. **Store files in object storage** (S3 or the same bucket as `/files/upload`), never in the database. The database holds only the URL, size and duration.
2. **Hard limits:** 10 minutes and 5 MB per clip, 10 clips per note, a per-member total (suggest 500 MB for voice and files, admin-editable). Return `413` or `422 errors.voice_clips` above any limit. Show the member how much is used in Settings later.
3. **Lifecycle:** delete files when the note or clip is deleted. Run a daily job that deletes uploaded files not referenced by any note, task or message after 24 hours (abandoned uploads from members who leave the editor).
4. **Optional later:** move clips older than 90 days to a cold storage class (about half the price), and serve them through a CDN with signed, expiring URLs so they stay private.
5. **Do not transcode on upload.** The app already sends small files. Re-encoding adds cost and little gain.

### 7.3 Voice to text (optional, the member decides)
The app never converts on its own. Each saved clip shows **Convert to text**. On tap the app calls the PG Genie flow below, appends the text to the note body and keeps it on the clip as `transcript`.

* Flow slug: `transcribe_voice_note`, call `POST /ai/execute/transcribe_voice_note` (same route family as `profile_image_verifier` and `suggest_business_category`).
* Request: `{ "audio_url": "https://.../voice.m4a" }`.
* Reply: any of `{ "data": { "text": "..." } }`, `{ "text": "..." }`, `{ "transcript": "..." }` or a plain string. The app accepts all of these.
* The flow downloads the file by URL on the server side (only URLs of the caller's own uploads), sends the audio to the speech-capable model, returns plain text in the language spoken, and no commentary. Suggested instruction: "Write out exactly what is said in this recording. Keep the speaker's language. Add punctuation. Do not summarize or add anything."
* Limits: clips up to 10 minutes. Timeout 90 seconds. Return `422` with a readable message when the audio is silent or unreadable.
* `voice_clips[].transcript` is stored and returned on the note, and indexed by note search.

### 7.4 Summarize with PG Genie (optional)
Shown only when the note has at least 40 characters. The app shows the summary in a card first. The member chooses **Add to note** or **Dismiss**, so nothing is changed silently.

* Flow slug: `summarize_note`, call `POST /ai/execute/summarize_note`.
* Request: `{ "title": "Meeting with ABC", "text": "<note body>" }`.
* Reply: `{ "data": { "summary": "..." } }`, `{ "summary": "..." }` or a plain string.
* Suggested instruction: "Summarize this note in at most 5 short lines. Keep names, dates, numbers and decisions. List follow-ups as short bullets. Same language as the note."

### 7.5 Admin panel (same as the other PG Genie flows)
Add both flows next to `profile_image_verifier` and `suggest_business_category` in the existing prompt-flow screen, so no app release is needed to change wording or the model.

| Setting | Notes |
|---|---|
| Slug | `transcribe_voice_note`, `summarize_note` |
| Prompt / instruction | Editable, versioned, with a test box |
| Model | Choose per flow (a cheaper model is fine for summaries) |
| On / off switch | Off returns `503` with "PG Genie is not available right now." The app shows that message and the note is unaffected. |
| Limits | Max audio minutes, max text characters (suggest 20,000), requests per member per day (suggest 30 transcriptions, 60 summaries) |
| Plan | Free or members only, if product wants it |
| Logs | Request time, flow, duration, model, success or error. Do not store the audio or note text in the AI log unless the member agreed. |

### 7.6 Privacy
Audio and note text go to the AI model only when the member taps the button. Say so in the privacy policy. Keep results private to the owner. Never train on this data. The response must not be cached across members.

### 7.7 Added tests
1. Clip over 10 minutes or 5 MB returns an error and is not stored.
2. Deleting a note removes its clips from storage; an unreferenced upload is removed after 24 hours.
3. `transcribe_voice_note` returns text for a clear clip, `422` for silence, `503` when switched off.
4. A clip with a transcript returns `transcript` on `GET`, and note search finds a word from it.
5. `summarize_note` rejects empty or over-long text and respects the daily limit (`429`).
6. Another member's audio URL is refused by the transcription flow.
