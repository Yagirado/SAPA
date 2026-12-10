# Approved Request WhatsApp Contact Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Let a requester open a WhatsApp chat with the item owner after the request is approved.

**Architecture:** The outgoing-request API joins the owner's account and returns the owner's WhatsApp number only when the request is approved. The request card normalizes that number, builds a `wa.me` URL with an item-specific message, and opens it through `url_launcher`.

**Tech Stack:** PHP, Flutter/Dart, `url_launcher`.

---

### Task 1: Return approved owner's WhatsApp number

**Files:**
- Modify: `backend/sapa_api/permintaan/list.php`

- [ ] Add a `LEFT JOIN users pemilik ON b.user_id = pemilik.id` to the outgoing request query.
- [ ] Select `CASE WHEN p.status = 'Disetujui' THEN pemilik.no_wa ELSE NULL END AS no_wa_pemilik` so pending and rejected requests do not expose the owner's number.
- [ ] Keep incoming request results and existing output fields unchanged.

### Task 2: Add WhatsApp link handling

**Files:**
- Modify: `pubspec.yaml`
- Modify: `pubspec.lock`
- Modify: `lib/request/request.dart`

- [ ] Add `url_launcher` to app dependencies and resolve packages.
- [ ] Add a helper that strips non-digits, converts a leading `0` to `62`, and accepts only 10–15 digits.
- [ ] On the approved request card, show a full-width `Chat via WhatsApp` button only when a valid `no_wa_pemilik` is present.
- [ ] Launch `https://wa.me/<number>?text=<encoded item-specific message>` externally; show a snackbar if launch fails.
- [ ] Do not show the contact button for `Menunggu` or `Ditolak` requests.

### Task 3: Review the implementation

**Files:**
- Review: `backend/sapa_api/permintaan/list.php`
- Review: `lib/request/request.dart`

- [ ] Run PHP syntax validation on the changed endpoint.
- [ ] Check the outgoing API response for an approved request and confirm only approved rows include `no_wa_pemilik`.
- [ ] Run Dart analysis for the changed Flutter code.
