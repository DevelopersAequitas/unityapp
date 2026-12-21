# Peers Scan Card: backend and web specification

Scan Card replaces the paper business card. A member makes a digital card in
the app. The card has a QR code. Anyone who scans the QR with the phone camera
lands on a web page that shows the card, lets them save the contact, and opens
the Peers app when it is installed. A member who scans with the Peers app
saves the card straight into the app.

The app is built against the contract below. None of these endpoints exist yet.
Until they do, the Scan Card screens load empty or show an error.

## 1. The flow

1. The member opens Menu, then Scan Card, then My cards, and creates a card.
2. The server gives the card a short public code (the `slug`) and a share link.
3. The member shows the QR code, or shares the link by message or email.
4. Someone scans the QR:
   - **With the phone camera:** the browser opens the card web page (section 4).
   - **With the Peers app (Scan card button, or the Peers QR scanner):** the app
     opens a preview and the member taps Save.
5. A saved card appears under Scan Card, then Saved, with call, email,
   website, save-to-phone-contacts, a private note and delete.

The same scanner also reads ordinary vCard and MECARD QR codes printed on
other people's cards. Those are read on the phone and saved with
`POST /cards/saved` (manual form below). The server is not involved in reading them.

## 2. The share link and the QR code

The QR code holds the card's share link. It reuses the existing share landing
page, with a new type:

```
https://peersglobal.com/app/share?type=card&id={slug}
```

`peersglobal.com` and the `/app` prefix are the existing `deepLinkHost` and
`deepLinkPathPrefix`. Every other share link (`type=peer_profile`, `post`,
`circle`) already uses this page. If those links open the app today, card links
will too, with no change to the apps' link configuration. If they do not, the
`apple-app-site-association` and `assetlinks.json` files must list `/app/*`
and `/c/*`.

Also accept these aliases and redirect them to the same page:

- `https://peersglobal.com/c/{slug}`
- `https://peersglobal.com/c/{slug}.vcf`, which returns the vCard file (section 4)

The server returns the link in every card as `share_url`. If it is missing the
app builds the first form itself.

The `slug` must be public and hard to guess: 8 to 12 random characters
(base62), unique, never reused after a card is deleted.

## 3. API

Base URL `/api`. All calls need the member's token, except where noted.
Responses use the existing envelope, with or without a `data` wrapper.
Fields are `snake_case`. Empty text fields are returned as `""`, not `null`.

### 3.1 Card object

```json
{
  "id": "c_123",
  "slug": "k3Jx9aQ2",
  "share_url": "https://peersglobal.com/app/share?type=card&id=k3Jx9aQ2",
  "source": "mine",
  "name": "Ravi Shah",
  "job_title": "Director",
  "company": "Shah Traders",
  "phone": "+91 98765 43210",
  "email": "ravi@shah.in",
  "website": "https://shah.in",
  "address": "12 Ring Road, Surat",
  "note": "",
  "saved_at": "2026-03-01T10:15:00Z"
}
```

- `source` is `mine`, `scanned` (saved from a QR or link) or `manual` (typed in).
- `note` and `saved_at` are only used for saved cards.
- `name` is required. Maximum lengths: name 120, other fields 200, address 300.
  Reject anything longer with 422.

### 3.2 The member's own cards

| Method | Path | Body | Result |
| --- | --- | --- | --- |
| GET | `/cards` | | list of own cards, newest first |
| POST | `/cards` | `name`, `job_title`, `company`, `phone`, `email`, `website`, `address` | the new card, with `slug` and `share_url` |
| PATCH | `/cards/{id}` | the same fields | the changed card. The `slug` never changes |
| DELETE | `/cards/{id}` | | 204. The public page then answers 404 |

Limit each member to 5 cards. A sixth returns 422 with a clear message.

### 3.3 Cards saved from other people

| Method | Path | Body | Result |
| --- | --- | --- | --- |
| GET | `/cards/saved?q=` | | list, newest first. `q` matches name, company, phone and email, case-insensitive |
| POST | `/cards/saved` | `{ "slug": "k3Jx9aQ2" }` | the saved card (scanned) |
| POST | `/cards/saved` | card fields, plus `note` and `source` (`scanned` or `manual`) | the saved card (typed in, or read from a vCard QR) |
| PATCH | `/cards/saved/{id}` | `{ "note": "..." }` | the saved card |
| DELETE | `/cards/saved/{id}` | | 204 |

- Saving by `slug` keeps a copy of the card as it was at that moment, so the
  contact stays even if its owner later changes or deletes the card.
- Saving the same `slug` twice returns the existing saved card with 200, not an error.
- A member saving their own card by `slug` gets 422 "This is your own card".
- Return at most 200 cards per list. Pagination is not used yet.

### 3.4 Looking up a card

```
GET /cards/public/{slug}
```

Needs the member's token (the app only calls it signed in). Returns the card
object without `note` and `saved_at`. When the caller owns the card it
returns `"source": "mine"`, so the app can say "This is your own card".
Unknown or deleted slug returns 404.

The web page (section 4) must not use this authenticated endpoint. Give it its
own public route that returns the same fields.

## 4. The web page (the redirect)

Route: the existing `/app/share` page, handling `type=card`, plus `/c/{slug}`.
It needs no sign-in.

**Page content**

- The card: initials avatar, name, job title and company, then phone, email,
  website and address as tappable links (`tel:`, `mailto:`, `https://`, map link).
- **Save contact** button. It downloads `/c/{slug}.vcf`, a vCard 3.0 file with
  `FN`, `N`, `ORG`, `TITLE`, `TEL`, `EMAIL`, `URL`, `ADR`. Phones open it as
  "Add to contacts".
- **Open in Peers** button.
- App store buttons. Take the store links from the existing app configuration.
- Unknown or deleted card: a friendly "This card is no longer available" page
  with a 404 status.

**Redirect behaviour on a phone**

1. Try to open the app: the universal link or app link already covers `/app/*`,
   and the custom scheme `peersunity://card?id={slug}` works as a fallback.
2. If the app did not open within about 1.5 seconds, stay on the page and show
   the card with the store buttons.
3. On a desktop, show the page only.

The app handles `type=card&id={slug}` and `peersunity://card?id={slug}` by
opening the same preview as a scan, where the member taps Save.

**Other**

- Add `<meta name="robots" content="noindex">`.
- Add Open Graph tags (title: the person's name and company, description: job
  title) so the link previews well in chats.
- Rate limit the public route (for example 60 requests a minute per IP).
- Count page views and app saves per card. The owner could see these later.
  They are not part of this release.

## 5. Privacy

- A card shows only what its owner typed. Nothing is pulled from the member's
  Peers profile or contacts.
- The public page shows a card to anyone who has its link or QR code. Say this
  to the member when they create a card (the app does).
- Deleting a card makes its link return 404 straight away. Saved copies that
  other members already hold are kept.
- A saved card and its note belong to the member who saved it. The card's
  owner cannot see who saved it.

## 6. What the app already does

- Own cards: create, edit, delete, QR code, share link, copy link.
- Saved cards: scan, preview, save, search, call, email, website, save to the
  phone's contacts (opens the phone's own "new contact" screen, no permission
  needed), private note, delete.
- Add a card by hand for someone who has no QR.
- Read `peersglobal.com/.../share?type=card` links, `/c/{slug}` links and
  vCard or MECARD QR codes, from the Scan card camera and from the existing
  Peers QR scanner.

## 7. Smart Connect: scanning a paper business card

The app photographs a paper card and PG Genie (the Gemini-based assistant)
reads it. The prompt is configured in the admin panel, like the other PG Genie
flows. Its title, slug, prompt text and output are in
`docs/PG_GENIE_SCAN_BUSINESS_CARD_FLOW.md`.

- **Request:** `POST /api/v1/ai/execute/scan_business_card` with
  `{ "image_url": "data:image/jpeg;base64,..." }`. This is the same input the
  existing `profile_image_verifier` flow takes. The app sends a copy of the
  photo no wider than about 1600 pixels.
- **Answer:** one JSON object (see the flow document). The app also accepts it
  wrapped in `data`, `result`, `response` or `output`, or as text with a code
  fence, because the other flows are not consistent about this.
- **Privacy:** the card photo now leaves the phone. The server should not store
  it, and should log only that a scan happened. The app tells the member that
  PG Genie is reading the card.
- **Saving** a scanned card is unchanged: `POST /cards/saved` in its typed-in
  form with `"source": "scanned"` and a `note`. No new endpoint is needed.
- **Follow-up reminder:** a task made with the existing Peers Activity task
  API (`POST /planner/tasks`), with the contact linked as an external person.
- **Duplicate check:** reads `GET /cards/saved` and compares on the phone: the
  same email, the same phone number (last ten digits), or the same name at the
  same company. "Replace" is `DELETE /cards/saved/{id}` then a new
  `POST /cards/saved`; the old note is carried into the new one.

### Open backend issue (found on dev.peersunity.com)

Every API call on dev returned `500 Undefined variable $registerScanCardRoutes`
from `routes/api.php`, line 2469. Laravel loads that file on every request, so
this breaks the whole dev API, not just Scan Card. The backend source is not in
this repository, so it could not be fixed from here. The variable is used
before it is defined, or is defined in a scope that line cannot see. Define the
closure before it is called, or register the Scan Card routes directly, then
run `php artisan route:clear`. Until then no card can be saved on dev.

