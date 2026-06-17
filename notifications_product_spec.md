# Unity App - Notification & Engagement Product Specification
**A Non-Technical Guide to Push Notifications & User Alerts**

This document describes all notifications in the Unity application. It outlines what triggers them, the exact message text users see, and the business value (why we use them) to drive networking and platform engagement. This specification aligns with the core backend notification infrastructure designed to manage payloads and count alerts.

---

## Part 1: Core Social & Feed Actions (User-Triggered)

These alerts are triggered directly when a user interacts with the feed, circles, or other members.

### 1. New Post Notification
* **When does it trigger (Purpose):** A member posts a new text update, image, video, or link in a public circle or on their main feed.
* **Who gets notified:** All users mutually connected to the author (their Peers), and all members of circles the author belongs to.
* **Notification Title:** `New post by ` <span type="placeholder" placeholder-type="person"></span>
* **Notification Body:** `"[Post preview content]..."` or `"[Member Name] shared a new photo/video."`
* **Why we use it (Value):** It keeps the user's close network updated on their posts, driving instant comments, likes, and feed activity.
* **Where it takes the user on tap:** Opens the **Post Details Screen** to view the full post.

---

### 2. User Mention Notification
* **When does it trigger (Purpose):** A user writes a post or comment and tags another member (e.g. typing `@JohnDoe`).
* **Who gets notified:** The tagged member.
* **Notification Title:** <span type="placeholder" placeholder-type="person"></span> mentioned you!
* **Notification Body:** `"[Member Name] mentioned you in a post: ...[preview of content]..."`
* **Why we use it (Value):** Mentions are highly personal. They immediately grab the recipient's attention, bringing them back into active discussion.
* **Where it takes the user on tap:** Opens the **Post Details Screen** (scrolling to the comment if they were mentioned in a comment).

---

### 3. Share Post Alert
* **When does it trigger (Purpose):** A user taps "Share Post" and successfully shares a member's post outside the app or copies the link.
* **Who gets notified:** The original owner of the post.
* **Notification Title:** `Your post was shared! 🌟`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> shared your post: `"[Post preview text]"`
* **Why we use it (Value):** Knowing that your content was useful enough for someone to share is a huge positive reinforcement, encouraging the author to create more high-quality posts.
* **Where it takes the user on tap:** Opens the **Post Details Screen** for that post.

---

### 4. Peer Profile Completion Alert
* **When does it trigger (Purpose):** A member whom you are connected with completes their profile details to 100%.
* **Who gets notified:** All accepted connections (Peers) of that member.
* **Notification Title:** `Profile Updated! 👤`
* **Notification Body:** Your peer <span type="placeholder" placeholder-type="person"></span> completed their profile. Check out their new skills and experience.
* **Why we use it (Value):** Encourages collaborative networking. When someone completes their profile, it reveals new business opportunities or skills that their connections can leverage.
* **Where it takes the user on tap:** Opens the updated **Member's Profile Screen**.

---

### 5. Birthday & Work Anniversary Alerts
* **When does it trigger (Purpose):** On the date of a user's birthday or their registration anniversary on the app.
* **Who gets notified:** All mutually connected peers of the user.
* **Notification Title:** `Congratulate ` <span type="placeholder" placeholder-type="person"></span>! 🎉
* **Notification Body:** `Today is their work/app anniversary with Unity. Tap to send a message!`
* **Why we use it (Value):** A great social trigger. Anniversaries and birthdays build goodwill, increase private messaging volume, and strengthen network relationships.
* **Where it takes the user on tap:** Opens a **Private Chat Screen** with that user.

---

### 6. Inactive Connection Nudge
* **When does it trigger (Purpose):** When a close, highly-connected peer of a user hasn't opened the app for 14 days.
* **Who gets notified:** The active connections of the inactive user.
* **Notification Title:** `Check in on ` <span type="placeholder" placeholder-type="person"></span> 👤
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> has been offline for a while. Reach out to see what they are working on!
* **Why we use it (Value):** Crowdsourced retention. Rather than only sending automated system emails, using real peers to pull inactive users back to the app is highly effective.
* **Where it takes the user on tap:** Opens a **Private Chat Screen** with that user.

---

## Part 2: Circle & Community Management (User & Admin Actions)

These alerts assist circles, chapter operations, and leadership groups.

### 7. New Member Registration Broadcast
* **When does it trigger (Purpose):** A new user registers on the platform and completes their initial setup.
* **Who gets notified:** All active members in the same region, city, or matching industry circles.
* **Notification Title:** `Welcome our newest member! 🎉`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> just joined Unity. Tap to connect and say hello!
* **Why we use it (Value):** Welcoming new members makes them feel valued immediately, and helps existing members expand their network with fresh contacts.
* **Where it takes the user on tap:** Opens the **New Member's Profile Screen** so they can send a connection request.

---

### 8. New Event Announcement
* **When does it trigger (Purpose):** A circle leader or admin schedules a new meeting, webinar, or networking event.
* **Who gets notified:** All members of that circle.
* **Notification Title:** `New Event: [Event Title] 📅`
* **Notification Body:** Scheduled for <span type="placeholder" placeholder-type="date"></span> at `[Time]`. Save your spot now!
* **Why we use it (Value):** Maximizes event attendance by ensuring members are informed as soon as planning is finalized.
* **Where it takes the user on tap:** Opens the **Event Registration & Details Screen**.

---

### 9. Event Goes Live Reminder
* **When does it trigger (Purpose):** Exactly at the start time of a scheduled event.
* **Who gets notified:** All members who registered or RSVP'd "Yes" or "Maybe".
* **Notification Title:** `[Event Title] is LIVE now! 🔴`
* **Notification Body:** `The session has started. Join now to interact and network with participants.`
* **Why we use it (Value):** Prevents registered attendees from forgetting to join live online video meetings or webinars.
* **Where it takes the user on tap:** Opens the **Live Meeting Screen** (or provides the join URL link).

---

### 10. Post-Event Feedback Request
* **When does it trigger (Purpose):** 1 hour after a scheduled event ends.
* **Who gets notified:** All users who checked in or RSVP'd "Yes".
* **Notification Title:** `How was the event? 📝`
* **Notification Body:** `Tap to rate your experience and share feedback for [Event Title].`
* **Why we use it (Value):** Helps event planners measure quality, gather testimonials, and optimize future networking activities.
* **Where it takes the user on tap:** Opens the **Feedback Form Screen**.

---

### 11. Chat Message Alert (New Message)
* **When does it trigger (Purpose):** A user receives a direct private chat message or a message inside an active Circle Chat group.
* **Who gets notified:** The recipient user (or members of the circle chat group who aren't currently reading the chat).
* **Notification Title:** `New Message from ` <span type="placeholder" placeholder-type="person"></span>
* **Notification Body:** `"[Message content preview...]"`
* **Why we use it (Value):** Vital for real-time communication. Ensures users respond to direct business inquiries and circle chats without delay.
* **Where it takes the user on tap:** Opens the active **Chat Screen** or **Circle Chat Screen**.

---

### 12. Circle Join Request (For Circle Leaders)
* **When does it trigger (Purpose):** A user submits a request to join a private circle.
* **Who gets notified:** The Circle Creator/Leader.
* **Notification Title:** `New Circle Join Request 🔵`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> requested to join `[Circle Name]`. Tap to approve or decline.
* **Why we use it (Value):** Helps circle administrators manage their groups promptly so pending members don't wait long.
* **Where it takes the user on tap:** Opens the **Circle Join Requests Screen**.

---

### 13. Circle Join Request Approved (For Members)
* **When does it trigger (Purpose):** A circle leader approves a pending user's request to join.
* **Who gets notified:** The approved user.
* **Notification Title:** `Welcome to [Circle Name]! 🎉`
* **Notification Body:** Your request to join `[Circle Name]` has been approved. Start connecting with members!
* **Why we use it (Value):** Gives positive confirmation to the user and invites them to engage in group discussions.
* **Where it takes the user on tap:** Opens the **Circle Details Screen**.

---

### 14. Official Circle Circular (Announcements)
* **When does it trigger (Purpose):** Circle leadership drafts and publishes an official notice/circular.
* **Who gets notified:** All registered members in that specific circle.
* **Notification Title:** `New Circular in [Circle Name] 📋`
* **Notification Body:** `[Circular Title] - A new official announcement has been posted. Read details.`
* **Why we use it (Value):** Ensures members do not miss formal guidelines, leadership announcements, or group guidelines.
* **Where it takes the user on tap:** Opens the **Circulars List / Detail Screen**.

---

### 15. Circle Leader Urgent Broadcast
* **When does it trigger (Purpose):** A circle admin publishes a post marked as "Urgent Announcement."
* **Who gets notified:** All circle members.
* **Notification Title:** `URGENT Announcement in [Circle Name] 🚨`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> posted: `"[First 50 chars of urgent announcement text]"`
* **Why we use it (Value):** Bypasses standard notification summary intervals. Essential for important alerts, schedule shifts, or immediate notices.
* **Where it takes the user on tap:** Opens the **Circular/Announcement View**.

---

### 16. Circle Leadership Applications & Roles
* **When does it trigger (Purpose):** A member applies for a circle officer/leadership position, or leadership status changes.
* **Who gets notified:** The applicant member.
* **Notification Title:** `Officer Application Status Update 🏅`
* **Notification Body:** `Your application for the role of [Role Name] in [Circle Name] has been [Approved/Declined].`
* **Why we use it (Value):** Ensures members are updated on organizational roles and responsibilities within local business circles.
* **Where it takes the user on tap:** Opens the **Circle Leadership Board Screen**.

---

## Part 3: Business Deal, Testimonial & Referral Operations

These alerts track professional business transactions, recommendations, and visitor invitations.

### 17. P2P Meeting Requests & Updates
* **When does it trigger (Purpose):** A user schedules a Peer-to-Peer business meeting request, or responds to one.
* **Who gets notified:** The host and invitee.
* **Notification Title & Body Templates:**
  * **New request:** Title: `New P2P Meeting Request` | Body: <span type="placeholder" placeholder-type="person"></span> wants to schedule a meeting with you on <span type="placeholder" placeholder-type="date"></span>.
  * **Request accepted:** Title: `Meeting Confirmed!` | Body: <span type="placeholder" placeholder-type="person"></span> accepted your meeting request.
  * **Request rejected:** Title: `Meeting Declined` | Body: <span type="placeholder" placeholder-type="person"></span> declined the request. Tap to choose another time.
* **Why we use it (Value):** Promotes rapid scheduling of peer-to-peer business discussions, preventing missed appointments or delays.
* **Where it takes the user on tap:** Opens the **P2P Meetings Calendar Screen**.

---

### 18. P2P Post-Meeting Outcome Nudge
* **When does it trigger (Purpose):** 2 hours after a scheduled P2P meeting was set to end.
* **Who gets notified:** Both host and invitee.
* **Notification Title:** `How did your P2P meeting go? 🤝`
* **Notification Body:** `Log the outcome of your meeting with ` <span type="placeholder" placeholder-type="person"></span> ` to record referrals or business deals.`
* **Why we use it (Value):** Crucial for tracking metrics. Prompting users to record meeting logs ensures business activity statistics (and coin awards) are correctly maintained.
* **Where it takes the user on tap:** Opens the **P2P Log Outcome Form Screen**.

---

### 19. Business Deal Logged & Completed
* **When does it trigger (Purpose):** A user submits a business transaction form, or completes a logged deal.
* **Who gets notified:** The other participating party.
* **Notification Title:** `Business Deal finalized 🤝`
* **Notification Body:** Your deal with <span type="placeholder" placeholder-type="person"></span> has been logged. Review transaction history.
* **Why we use it (Value):** Keeps both business partners aligned on recorded referrals and monetary transaction volumes logged in the app.
* **Where it takes the user on tap:** Opens the **Business Deals List / History Screen**.

---

### 20. Referral Passed & Referral Status Updates
* **When does it trigger (Purpose):** A user passes a referral (sales lead) to a peer, or the recipient updates the status of a referral.
* **Who gets notified:** The sender or recipient.
* **Notification Title & Body Templates:**
  * **Referral Received:** Title: `New Referral Passed to You! 📈` | Body: <span type="placeholder" placeholder-type="person"></span> sent you a referral: `[Referral Title]`
  * **Referral Updated:** Title: `Referral Status Updated` | Body: The referral you passed to <span type="placeholder" placeholder-type="person"></span> has been marked as `[Status: Connected/Converted/Closed]`.
* **Why we use it (Value):** Increases transparency in business operations. Members are immediately notified when their referrals turn into active leads or closed deals.
* **Where it takes the user on tap:** Opens the **Referrals History Screen**.

---

### 21. Testimonial Received
* **When does it trigger (Purpose):** A member writes a public testimonial (recommendation) on another peer's profile.
* **Who gets notified:** The member who received the testimonial.
* **Notification Title:** `New Testimonial Received! 🌟`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> wrote a testimonial: `"[Testimonial short text preview]"`
* **Why we use it (Value):** Builds professional validation and reputation within the community, boosting moral support and coin counts.
* **Where it takes the user on tap:** Opens the **Testimonials Screen**.

---

### 22. Testimonial Requests after Deals
* **When does it trigger (Purpose):** 24 hours after a business deal is marked as completed.
* **Who gets notified:** Both parties involved in the deal.
* **Notification Title:** How was your deal with <span type="placeholder" placeholder-type="person"></span>? 💬
* **Notification Body:** `Leave them a testimonial to help them earn coins and boost their leaderboard rank!`
* **Why we use it (Value):** Social proof. Prompting users to write testimonials after successful transactions builds credibility for members and keeps the community active.
* **Where it takes the user on tap:** Opens the **Write Testimonial Form Screen**.

---

### 23. Visitor Registration Announcements
* **When does it trigger (Purpose):** A user registers a guest/visitor for an upcoming chapter or circle meeting.
* **Who gets notified:** Circle leaders or meeting hosts.
* **Notification Title:** `Visitor Registered for Meeting! 👥`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> registered a visitor for the meeting on <span type="placeholder" placeholder-type="date"></span>.
* **Why we use it (Value):** Keeps circle leadership informed on attendance growth and visitor pipeline metrics.
* **Where it takes the user on tap:** Opens the **Register Visitor History Screen**.

---

### 24. Visitor Post-Meeting Thank-You & Conversion Nudge
* **When does it trigger (Purpose):** 2 hours after a visitor completes their attendance at a circle meeting.
* **Who gets notified:** The visitor (registered in the guest database).
* **Notification Title:** `Thank you for visiting Unity! 🌟`
* **Notification Body:** `We loved having you. Tap here to upgrade to a full member and unlock exclusive business tools.`
* **Why we use it (Value):** Recruitment. Prompts business guests to convert into full paying platform members while the experience is fresh.
* **Where it takes the user on tap:** Opens the **Membership Application Form**.

---

### 25. Automated Requirement Match Alert (AI Recommendations)
* **When does it trigger (Purpose):** When a user posts a "business requirement" or "Ask" that matches the industry category or "Give" tags of another member.
* **Who gets notified:** The matching peer.
* **Notification Title:** `Potential Business Match Found! 🤝`
* **Notification Body:** <span type="placeholder" placeholder-type="person"></span> is looking for: `"[Requirement Title]"`. Tap to view details and connect.
* **Why we use it (Value):** Automated matchmaking. Keeps members engaged by automatically surfacing active business leads that match their specific professional offerings.
* **Where it takes the user on tap:** Opens the matching **Requirement Details Screen**.

---

## Part 4: Gamification, Wallet & Retention (Automated Schedules)

These notifications are generated automatically by the server to re-engage users who are drifting away or remind them of premium features.

### 26. Inactivity / App Not Opened Reminders
* **When does it trigger (Purpose):** Triggered automatically if a user hasn't opened the app for a set number of days.
* **Who gets notified:** Inactive users at critical check points:
  * **Day 3 Inactive:**
    * *Title:* `Catch up on what you missed! 👀`
    * *Body:* `New requirements and discussions are active in your circles. Open Unity to view.`
  * **Day 7 Inactive:**
    * *Title:* `Your network is growing! 📈`
    * *Body:* `Members have updated their profiles and logged new business deals. Reconnect now!`
  * **Day 10 Inactive:**
    * *Title:* `We miss you! Let's build together 🤝`
    * *Body:* `Schedule a new P2P meeting today to expand your professional relations.`
* **Why we use it (Value):** Retains inactive users. Different messaging at Day 3, 7, and 10 helps rebuild curiosity and urgency depending on how long they've been gone.
* **Where it takes the user on tap:** Opens the **Home Feed / Circles Screen**.

---

### 27. Profile Completion Reminders
* **When does it trigger (Purpose):** Every 3 days, if a member's profile completeness is less than 100%.
* **Who gets notified:** Users with incomplete profiles.
* **Notification Title:** `Get 5x more connection requests! 👤`
* **Notification Body:** `Your profile is only [X]% complete. Complete it now to build trust and get more deals.`
* **Why we use it (Value):** Higher profile completeness leads to better networking trust, more referral deals, and higher overall platform quality.
* **Where it takes the user on tap:** Opens the **Complete Profile Screen** (focusing on empty fields).

---

### 28. Profile Photo & Bio Nudge
* **When does it trigger (Purpose):** Every 7 days, if a user has completed basic details but has not uploaded a profile picture.
* **Who gets notified:** Users missing profile pictures.
* **Notification Title:** `Put a face to your name! 📸`
* **Notification Body:** `Members with profile photos receive up to 7x more connection requests. Upload yours today!`
* **Why we use it (Value):** Boosts community trust. Users are far more likely to engage with and schedule deals with members who have verified, visible profile pictures.
* **Where it takes the user on tap:** Opens the **Edit Profile Screen** (photo upload section).

---

### 29. Non-PRO Membership Upsell Reminders
* **When does it trigger (Purpose):** Every 7 days, for users on the Free/Basic tier.
* **Who gets notified:** Basic tier users.
* **Notification Title:** `Unlock Unlimited Networking! 🚀`
* **Notification Body:** `Upgrade to PRO today to join premium circles, create public requirements, and invite unlimited visitors.`
* **Why we use it (Value):** Subscription conversion. Reminds free users of value-added benefits in the PRO tier without being overly intrusive.
* **Where it takes the user on tap:** Opens the **Membership Upgrade / Subscription Plans Screen**.

---

### 30. PRO Membership Expiry Alerts
* **When does it trigger (Purpose):** Exactly 7 days and 3 days before a user's subscription expires.
* **Who gets notified:** Premium users whose subscription is ending.
* **Notification Title:** `Your PRO membership is expiring soon! ⚠️`
* **Notification Body:** `Only [Days] left! Renew now to retain circle benefits, coin ledgers, and events.`
* **Why we use it (Value):** Subscription retention. Prevents users from accidentally dropping out of active circles and losing networking privileges.
* **Where it takes the user on tap:** Opens the **Renew Subscription Page**.

---

### 31. Leaderboard Rank Change Alert
* **When does it trigger (Purpose):** When weekly ranks recalculate and a user drops in position.
* **Who gets notified:** Competitive users whose leaderboard rank falls.
* **Notification Title:** `You've been overtaken! 🏆`
* **Notification Body:** `Another member just surpassed you on the leaderboard. Log a new deal or meeting to reclaim your spot.`
* **Why we use it (Value):** Gamification. Introducing competition drives users to log more real business meetings and deals to rise in rank.
* **Where it takes the user on tap:** Opens the **Leaderboard Screen**.

---

### 32. Weekly Stats & Impact Digest Report
* **When does it trigger (Purpose):** Every Sunday evening.
* **Who gets notified:** All active platform members.
* **Notification Title:** `Your weekly networking digest 📊`
* **Notification Body:** `You impacted [X] lives, logged [X] deals, and earned [X] coins this week. See your full stats!`
* **Why we use it (Value):** Positive loop. Standardized summaries show users the literal business value they extracted from the app during the week, boosting retention.
* **Where it takes the user on tap:** Opens the **Activity / My Performance Screen**.

---

### 33. Unclaimed Coins Reminder
* **When does it trigger (Purpose):** Every 5 days, if a user has outstanding coin rewards that haven't been claimed in their wallet.
* **Who gets notified:** Users with unclaimed coin balances.
* **Notification Title:** `Claim your coins! 🪙`
* **Notification Body:** `You have [Amount] unclaimed coins waiting for you. Open your wallet to claim them now.`
* **Why we use it (Value):** Rewarding actions. Using the wallet feature increases session duration and incentivizes actions that earn coins (referrals, meetings, testimonials).
* **Where it takes the user on tap:** Opens the **Coins / Wallet Screen**.

---

### 34. Coin Master Milestones
* **When does it trigger (Purpose):** When a user's cumulative earned coin balance crosses a major milestone (e.g. 500, 1000, 5000 coins).
* **Who gets notified:** The user.
* **Notification Title:** `Coin Master Milestone Reached! 🪙`
* **Notification Body:** `Congratulations! You have crossed [Milestone Amount] total coins earned. Check your ledger.`
* **Why we use it (Value):** User delight. Commemorating milestones builds brand loyalty and creates an in-app reward highlight moment.
* **Where it takes the user on tap:** Opens the **Coins Wallet / History Screen**.

---

### 35. Badge & Achievement Unlocked
* **When does it trigger (Purpose):** A user achieves a platform milestone (e.g. logs 10 business deals, completes 10 P2P meetings, or receives 5 testimonials).
* **Who gets notified:** The user who unlocked the badge.
* **Notification Title:** `New Badge Unlocked! 🏅`
* **Notification Body:** `Congratulations! You unlocked the "[Badge Name]" badge. Keep up the high engagement!`
* **Why we use it (Value):** Positive reinforcement. Boosts user pride and gives them a clear sense of progress and rank upgrade inside the app.
* **Where it takes the user on tap:** Opens the **Badges Screen**.
