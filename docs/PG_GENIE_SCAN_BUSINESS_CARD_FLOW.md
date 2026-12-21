# PG Genie flow: Scan Business Card

Add this in the admin panel at **AI Prompt Flows, Create New Flow**. The app
calls it when a member photographs a paper business card in Smart Connect. It
is written to use as few tokens as possible.

## Fill in the form

| Field | Value |
| --- | --- |
| **Flow Name** | Scan Business Card |
| **Unique Flow Slug** | `scan_business_card` |
| **Description** | Reads a photo of a business card and returns the contact details as JSON. Used by Smart Connect in the app. |
| **Google Gemini Model** | The cheapest model in the list that accepts images: a **Flash-Lite** model if there is one, otherwise a **Flash** model. Do not choose Pro, or a model marked "thinking". |
| **Temperature** | `0.1` |
| **Flow is Active & Live** | Turn on after the checks below. |

### System Instruction

```
You read business-card photos for the Peers Global app. Reply with one compact JSON object and nothing else: no markdown, no explanation. Use only text printed on the card. Never guess or invent. Leave out any field that is not printed.
```

### Prompt Template with Variables

```
Read the business card in this image and return JSON with these keys: is_business_card (true or false), name, job_title, company, phone, phones (list), email, emails (list), website, address.
Rules:
- If the image is not a business card, return {"is_business_card":false}.
- name: the person's full name. From a greeting such as "Hi, I am Vishal" take only "Vishal". Never a slogan, tagline or company.
- job_title: the role as printed, for example "Farmer to Founder".
- company: the business name only. Not a slogan, and not a badge such as "Made in India".
- phone: the main number with its country code and a leading + as printed. Prefer a mobile number. Never a fax number. phones: every number, main one first.
- email: the main email in lower case. emails: every email, main one first.
- website: as printed. Never build one from an email address.
- address: the full address on one line, parts separated by commas.
Image: {{image_url}}
```

The variable must be named `image_url`, because that is the key the app sends:
`POST /api/v1/ai/execute/scan_business_card` with
`{ "image_url": "data:image/jpeg;base64,..." }`. Set the image up the same way
the existing `profile_image_verifier` flow does, since it takes the same input.
If that flow's template puts `{{image_url}}` in a particular place, copy that.

## Why this keeps the cost low

- **Most of the cost is the picture, not the words.** The app sends a copy no
  wider than 1280 pixels at JPEG quality 80. Smaller pictures cost fewer
  tokens, so do not raise this.
- **A small model.** Reading printed text is easy. Pro and "thinking" models
  add reasoning tokens that this job does not need.
- **Short instructions**, about 200 tokens in total, and **short output**:
  fields that are not printed are left out, and there is no explanation,
  markdown or confidence score.
- **Temperature 0.1**, so the answer is the same each time and nothing is
  retried because of a odd reply.
- **One call per card, and only when the member presses Capture or picks a
  photo.** The app never reads in the background. On a failed read it retries
  the same photo only when the member taps Try again.
- On the server, limit each member (for example 20 scans a minute) and do not
  store the image.

## Answer the app expects

```json
{"is_business_card":true,"name":"Vishal","job_title":"Farmer to Founder","phone":"+91 7041151714","phones":["+91 7041151714"],"email":"vishal.parmar@peersglobal.com","emails":["vishal.parmar@peersglobal.com"]}
```

Missing fields are fine. The app treats a missing field as empty. It also
accepts the object wrapped in `data`, `result`, `response` or `output`, or
sent as text with a code fence.

## Check before turning it on

Use the flow's test box with these:

1. The "Hi, I am Vishal" card gives the name `Vishal` (not the slogan), the
   title "Farmer to Founder", and no company.
2. A card with a logo and "Pvt. Ltd." gives that company.
3. A card with a mobile and a landline gives the mobile as `phone`, and both
   in `phones`.
4. A card with "Fax:" never returns the fax number.
5. A photo of a table, a face or a document returns `{"is_business_card":false}`.
6. A blurred photo returns empty fields, not guesses.

## What the app does with the answer

Every field is a draft. The member sees a Check details screen with the card
photo and fields marked "Please check", and presses Save Contact. Nothing is
saved without that press.
