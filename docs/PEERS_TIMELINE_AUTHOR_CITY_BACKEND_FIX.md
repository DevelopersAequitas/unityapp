# Peers Timeline: Author `city` Is Null in the Feed (Backend Fix)

Status: open. Reported from the Flutter app on the dev server (`https://dev.peersunity.com/api/v1`).
Audience: backend developer.

## 1. Summary

`GET /api/v1/posts/feed` returns `author.city` and `author.city_name` as `null`
for authors who do have a city. The app already reads both keys and shows the
city on the post card, so nothing can be shown until the server fills them in.

This is the follow-up to the earlier change that added `city` and `city_name`
to the post author. The keys are now present in the response, but the values
are empty.

## 2. What was observed

Captured from the app's console on a debug build against dev, on the first
load of the Home timeline (`GET /api/v1/posts/feed?page=1&per_page=20`).

For each post the app parses `author` and, when no city is found, logs the
keys it received. Every real member in the feed had the keys but no value:

```
[TimelineAuthor] no city for "Rahul Parmar".
  Keys: [is_verified, id, display_name, first_name, last_name, company_name,
         designation, city, city_name, level4_category, business_sub_category,
         profile_photo_url, profile_photo_image]
```

The same line appeared for: Rahul Parmar, Trushali J, Dipak Chavda,
Chirag Mali, Hardik Parmar, Harsh Chauhan.

So `city` and `city_name` exist in the JSON and are `null` (or an empty string).
The app treats `null`, an empty string, and the text `"null"` as "no city".

The same member does have a city elsewhere. Another endpoint, called when the
app opened that member's profile, returned it:

```
GET /api/v1/members/e896900c-9695-497f-928f-781280d957ed/introduced-peers
data.member = {
  "id": "e896900c-9695-497f-928f-781280d957ed",
  "name": "Rahul Parmar",
  "first_name": "Rahul",
  "last_name": "Parmar",
  "city": "Ahmedabad",
  "business": "peers global",
  "designation": "developer",
  "profile_photo_image": "https://dev.peersunity.com/api/v1/files/..."
}
```

For the same user id, the feed author has `city: null` while this endpoint has
`city: "Ahmedabad"`. The feed is reading the city from a different place, or the
relation is not loaded when the feed author is built.

Other facts from the same log:

- The logged-in user's own city is known to the app (`User city detected:
  "Abhaneri"` from the profile), so cities exist in the data.
- The system author "Peers Global Genie" has no `city` or `city_name` keys at
  all (only `is_online` extra). That is fine: it is a system account with no
  city. The app hides the city line when there is none.

## 3. Expected behaviour

Same endpoints as before, backward compatible:

- `GET /api/v1/posts/feed` (and `GET /api/v1/timeline` if it is a separate route)
- `GET /api/v1/posts?user_id={userId}`
- `GET /api/v1/users/{userId}/posts` (used by the member profile "Posts" tab)
- `GET /api/v1/profile/posts` (own posts)
- `GET /api/v1/posts/{id}`

In every one of them, `author` (and `user` where that name is used) must carry:

| Field       | Type          | Rule                                                      |
|-------------|---------------|-----------------------------------------------------------|
| `city`      | string \| null | The member's city name, for example `"Ahmedabad"`.        |
| `city_name` | string \| null | Same value as `city`.                                     |

Use the same source of truth as the members endpoints, so a member never has a
city on their profile card and no city on their posts.

Return a plain string. Do not return an object such as `{ "id": 3, "name": "Ahmedabad" }`.
(The app can read an object with a `name`, but a string is the contract.)

Sample, as it should look:

```json
{
  "success": true,
  "message": "Feed fetched successfully.",
  "data": [
    {
      "id": "post-uuid",
      "author": {
        "id": "e896900c-9695-497f-928f-781280d957ed",
        "display_name": "Rahul Parmar",
        "first_name": "Rahul",
        "last_name": "Parmar",
        "company_name": "peers global",
        "designation": "developer",
        "city": "Ahmedabad",
        "city_name": "Ahmedabad",
        "level4_category": "Software",
        "business_sub_category": "Software",
        "profile_photo_url": "https://...",
        "profile_photo_image": "https://...",
        "is_verified": true
      }
    }
  ]
}
```

## 4. Where to look

The key is added to the response but the value is empty, so the usual causes are:

1. **Wrong source column.** The feed author mapper reads a text column (for
   example `users.city` or `user_profiles.city`) that is empty, while the
   members endpoint reads the city from a relation or a different column
   (for example `city_id` joined to the cities table, `city.name`). Make the
   feed use the same accessor as the members endpoints.
2. **Relation not loaded.** The city is a relation (`user->city`). If the feed
   query does not eager load it (`with('author.city')`), the mapper sees null.
   Add the relation to the feed query, and to the other post queries listed in
   section 3, and avoid N+1 queries.
3. **A different resource class.** `posts/feed` may build the author with a
   resource or transformer that was updated, while `posts/{id}`, `users/{id}/posts`
   or `profile/posts` use another one. Update every place that builds a post
   author so they cannot drift apart. A single shared `PostAuthorResource`
   used by all post endpoints is the safest fix.
4. **Cached response.** If the feed or the author is cached, clear the cache
   after the change. Otherwise old authors keep returning `null`.

Suggested shape for the shared mapper (adapt to your framework):

```php
// One place that turns a user into a post author. Every post endpoint uses it.
'city'      => $user->city?->name ?? $user->city_name ?? null,
'city_name' => $user->city?->name ?? $user->city_name ?? null,
```

Return `null` when the member has no city. Do not return `""`, `"null"` or
`"N/A"`.

## 5. How to test

For the member in section 2 (`e896900c-9695-497f-928f-781280d957ed`, who has a
city on their profile) and at least one member with no city:

1. `GET /api/v1/posts/feed?page=1&per_page=20`
   - A post by Rahul Parmar has `author.city == "Ahmedabad"` and
     `author.city_name == "Ahmedabad"`.
   - A post by a member with no city has `city: null` and `city_name: null`.
2. `GET /api/v1/users/e896900c-9695-497f-928f-781280d957ed/posts?page=1&per_page=10`
   gives the same `author.city`.
3. `GET /api/v1/profile/posts` (logged in as the author) gives the same.
4. `GET /api/v1/posts/{id}` for one of those posts gives the same.
5. The value matches `data.member.city` from
   `GET /api/v1/members/{id}/introduced-peers` for the same user.
6. Query count for the feed does not grow with the number of posts (no N+1).

## 6. What the app does with it

Nothing needs to change in the app once the values arrive.

- Parsing: `TimelineAuthorModel` reads `author.city`, then `city_name`, then a few
  older shapes (`current_city`, `business_city`, `location`, and the same keys
  inside nested `profile`, `address`, `business` objects).
- Display: the post card shows the city under the designation, company and
  category, with a small location icon. It is hidden when there is no city.
- The app caches the last feed. After the server is fixed, pull to refresh once
  on Home to replace the cached posts.
- In a debug build the app prints `[TimelineAuthor] no city for "NAME". Keys: [...]`
  for any author that arrives without a city. After the fix that line should only
  appear for members who really have no city, and for system accounts.

## 7. Correction to an earlier note

An earlier message from the app side said the `/members/{id}` response had
`city: Ahmedabad`. The log line that proves it is from
`/members/{id}/introduced-peers` (`data.member.city`). The `/members/{id}` body
was not printed in the log. Use the introduced-peers response above as the
reference.
