# PG Genie flows: Transcribe Voice Note and Summarize Note

> **Update:** the app no longer converts recordings to text. The "Convert to text"
> button was removed everywhere, so `transcribe_voice_note` is not called any
> more and its flow can be switched off. Only **Summarize Note** is still used.

Admin panel: **AI Prompt Flows**. These two flows are called by the Notes screens
and by Record Meeting.

## What went wrong

The app called `POST /api/v1/ai/execute/transcribe_voice_note` and the server
answered `200`, but the answer had no text the app could read, so the app showed
"PG Genie did not return any text".

The app sends:

```json
{ "audio_url": "https://dev.peersunity.com/api/v1/files/<id>" }
```

A flow can only answer with text if Gemini actually gets the sound. A link
written into the prompt as plain text is not enough: Gemini cannot open a link
that needs the member's login. Check these, in order:

1. The prompt template contains `{{audio_url}}` (name must match exactly).
2. The server turns `audio_url` into audio for Gemini. It must download the file
   itself (with its own access to the file store) and send it to Gemini as an
   audio part, the way `image_url` is turned into an image for the card scanner.
   If the server only pastes the link into the prompt, Gemini replies that it
   cannot listen, or replies with nothing.
3. The chosen model accepts audio.
4. The reply is plain text. It is read from `text`, `transcript`, or a string
   under `data`, `result`, `response` or `output`.

To see exactly what the flow sent back, run the app in debug and transcribe a
recording. The console now prints `[PG Genie] no text found in the reply: ...`
with the first 600 characters of the answer.

## Flow 1: Transcribe Voice Note

| Field | Value |
| --- | --- |
| **Flow Name** | Transcribe Voice Note |
| **Unique Flow Slug** | `transcribe_voice_note` (the endpoint becomes `/api/v1/ai/execute/transcribe_voice_note`) |
| **Description** | Turns a voice recording of a meeting or a note into text. Used by Notes and Record Meeting in the app. |
| **Google Gemini Model** | A **Flash** model that accepts audio (for example Gemini 2.0 Flash or 2.5 Flash). Do not pick Pro. Use Flash-Lite only if it lists audio input. |
| **Temperature** | `0.1` |
| **Flow is Active & Live in App** | On, after the checks below. |

### System Instruction

```
You write down what people say in voice recordings for the Peers Global app. Reply with the spoken words as plain text only: no title, no explanation, no markdown. Keep the speaker's language. Do not translate. Do not add anything that was not said. If a part is not clear, leave it out.
```

### Prompt Template with Variables

```
Write down everything said in this recording, as clean paragraphs with correct punctuation. Remove filler sounds such as "um" and "uh". If several people speak, start a new line when the speaker changes. If there is no speech, reply with an empty text.
Recording: {{audio_url}}
```

The variable is named `audio_url`. It is the only one the app sends.

### Answer the app expects

Plain text, or JSON with the text in `text` or `transcript`:

```json
{ "text": "We agreed to send the proposal on Friday..." }
```

## Flow 2: Summarize Note

The app also calls `POST /api/v1/ai/execute/summarize_note` with
`{ "title": "...", "text": "..." }` for the Summarize button. If it is not made
yet, make it like this.

| Field | Value |
| --- | --- |
| **Flow Name** | Summarize Note |
| **Unique Flow Slug** | `summarize_note` |
| **Description** | Shortens a note or a meeting into a few lines and action points. Used by Notes in the app. |
| **Google Gemini Model** | The cheapest **Flash-Lite** or **Flash** model. Text only. |
| **Temperature** | `0.2` |
| **Flow is Active & Live in App** | On. |

### System Instruction

```
You summarize notes and meetings for the Peers Global app. Use only what is in the note. Never invent facts, names, dates or numbers. Keep the note's language. Reply with plain text only: no markdown headings.
```

### Prompt Template with Variables

```
Title: {{title}}
Note:
{{text}}

Write a short summary of 2 to 4 lines. Then, if the note contains tasks, add a line "Action points:" followed by one short line for each task, starting with "- ". If there are no tasks, do not add that line.
```

Variables: `title` and `text`. Answer: plain text, or JSON with the text in
`summary` or `text`.

## Checks before turning them on

Use the flow's test box.

1. **Transcribe:** a 20 second recording of clear speech returns the words.
2. **Transcribe:** a silent recording returns empty text, not an invented story.
3. **Transcribe:** a recording in Hindi or Gujarati stays in that language.
4. **Transcribe:** a link the server cannot open gives an error, not text.
5. **Summarize:** a note with two tasks returns a summary and two action lines.
6. **Both:** the answer has no markdown and no "Sure, here is...".

## Cost notes

- Audio is billed by length. The app records speech at a low quality (mono,
  16 kHz), which is enough for Gemini and keeps files small.
- Use Flash, not Pro, and keep temperature low so no answer is repeated.
- The app calls a flow only when the member taps Transcribe or Summarize.
- A meeting recorded in 30 minute parts is sent one part at a time.
