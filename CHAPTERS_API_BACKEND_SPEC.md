# Chapters Backend API Specification (Fempreneur)

This document provides the exact contract for the backend engineering team to implement the **Chapters** feature (used in **Fempreneur** in place of Circles).

---

## 1. Overview & Dynamic Terminology

In the **Fempreneur** ecosystem, the concept of **Circles** is branded as **Chapters**.

The mobile application dynamically translates all UI labels based on `AppConfigService`:
- `circles` -> **"Chapters"**
- `my_circles` -> **"My Chapters"**
- `join_circle` -> **"Join a Chapter"**
- `my_circle` -> **"My Chapter"**
- `industry_specific_circles` -> **"Industry-Specific Chapters"**
- `interest_specific_circles` -> **"Interest-Specific Chapters"**

The mobile app supports either `/chapters` or `/circles` endpoints transparently.

---

## 2. API Endpoints Specification

### 2.1 Get All Chapters (Explore / Directory)

* **URL**: `GET /api/v1/chapters` (or `/api/v1/circles`)
* **Headers**: `Authorization: Bearer <token>`
* **Query Parameters**:
  * `page` (optional, integer): Page number (e.g. `1`)
  * `limit` (optional, integer): Items per page (e.g. `20`)
  * `search` (optional, string): Search by chapter name, city, or category
  * `category_id` (optional, integer/string): Filter by industry/interest category
  * `city` (optional, string): Filter by chapter location

#### Success Response (`200 OK`)
```json
{
  "success": true,
  "message": "Chapters fetched successfully.",
  "data": {
    "items": [
      {
        "id": 101,
        "name": "Fempreneur Ahmedabad Central Chapter",
        "slug": "fempreneur-ahmedabad-central",
        "category_id": 12,
        "category_name": "Retail & E-commerce",
        "category_type": "industry",
        "description": "A dynamic chapter for retail & direct-to-consumer women entrepreneurs.",
        "image_url": "https://dev.fempreneur.club/storage/chapters/covers/ch-101.png",
        "logo_url": "https://dev.fempreneur.club/storage/chapters/logos/ch-101.png",
        "city": "Ahmedabad",
        "state": "Gujarat",
        "country": "India",
        "total_members": 42,
        "meeting_day": "Every Thursday",
        "meeting_time": "08:00 AM - 10:00 AM",
        "is_member": false,
        "member_status": null,
        "leadership_team": [
          {
            "user_id": "usr_99",
            "name": "Pooja Patel",
            "role": "President",
            "avatar": "https://dev.fempreneur.club/storage/avatars/usr_99.png"
          },
          {
            "user_id": "usr_104",
            "name": "Ritu Sharma",
            "role": "Vice President",
            "avatar": "https://dev.fempreneur.club/storage/avatars/usr_104.png"
          }
        ],
        "created_at": "2025-01-15T10:00:00Z"
      }
    ],
    "pagination": {
      "current_page": 1,
      "total_pages": 5,
      "total_items": 48,
      "per_page": 10
    }
  }
}
```

---

### 2.2 Get User's Joined Chapters (My Chapters)

* **URL**: `GET /api/v1/my-chapters` (or `/api/v1/my-circles`)
* **Headers**: `Authorization: Bearer <token>`

#### Success Response (`200 OK`)
```json
{
  "success": true,
  "message": "User chapters loaded successfully.",
  "data": [
    {
      "id": 101,
      "name": "Fempreneur Ahmedabad Central Chapter",
      "slug": "fempreneur-ahmedabad-central",
      "role": "Member",
      "member_status": "approved",
      "is_member": true,
      "joined_at": "2025-02-01T08:30:00Z",
      "total_members": 42,
      "image_url": "https://dev.fempreneur.club/storage/chapters/covers/ch-101.png",
      "logo_url": "https://dev.fempreneur.club/storage/chapters/logos/ch-101.png",
      "city": "Ahmedabad"
    }
  ]
}
```

---

### 2.3 Get Chapter Categories (Industry & Interest Specific)

* **URL**: `GET /api/v1/chapter-categories` (or `/api/v1/circle-categories`)
* **Headers**: `Authorization: Bearer <token>`

#### Success Response (`200 OK`)
```json
{
  "success": true,
  "message": "Chapter categories loaded successfully.",
  "data": [
    {
      "id": 1,
      "category_id": "1",
      "name": "Retail & E-commerce",
      "slug": "retail-ecommerce",
      "type": "industry",
      "icon": "shopping-bag",
      "color_hex": "#EC4899",
      "chapters_count": 8
    },
    {
      "id": 2,
      "category_id": "2",
      "name": "Health & Wellness",
      "slug": "health-wellness",
      "type": "interest",
      "icon": "heart",
      "color_hex": "#10B981",
      "chapters_count": 5
    }
  ]
}
```

---

### 2.4 Submit Request to Join a Chapter

* **URL**: `POST /api/v1/chapter-join-requests` (or `/api/v1/circle-join-requests`)
* **Headers**: `Authorization: Bearer <token>`, `Content-Type: application/json`
* **Request Body**:
```json
{
  "chapter_id": 101,
  "reason_for_joining": "I want to collaborate with other retail founders in Ahmedabad.",
  "category_id": 12,
  "sub_category_id": 44,
  "is_other_category": false,
  "other_category_name": null
}
```

#### Success Response (`201 Created`)
```json
{
  "success": true,
  "message": "Join request submitted successfully.",
  "data": {
    "request_id": "req_55102",
    "chapter_id": 101,
    "status": "pending_approval",
    "payment_status": "not_required",
    "submitted_at": "2026-08-14T14:30:00Z"
  }
}
```

---

### 2.5 Get Chapter Members Directory

* **URL**: `GET /api/v1/chapters/{id}/members` (or `/api/v1/circles/{id}/members`)
* **Headers**: `Authorization: Bearer <token>`

#### Success Response (`200 OK`)
```json
{
  "success": true,
  "message": "Chapter members loaded.",
  "data": [
    {
      "id": "usr_99",
      "full_name": "Pooja Patel",
      "avatar": "https://dev.fempreneur.club/storage/avatars/usr_99.png",
      "designation": "Founder & CEO",
      "company_name": "GlowSkin Organics",
      "role": "President",
      "city": "Ahmedabad",
      "is_verified": true
    }
  ]
}
```

---

## 3. Dynamic App Config Integration

In the backend `app-config` payload (`/api/v1/app-config`), include the following label overrides and feature toggles:

```json
{
  "features": {
    "circles": true,
    "chapters": true
  },
  "labels": {
    "circles": "Chapters",
    "my_circles": "My Chapters",
    "join_circle": "Join a Chapter",
    "my_circle": "My Chapter",
    "industry_specific_circles": "Industry-Specific Chapters",
    "interest_specific_circles": "Interest-Specific Chapters",
    "circle_members": "Chapter Members",
    "explore_circles": "Explore Chapters"
  }
}
```
