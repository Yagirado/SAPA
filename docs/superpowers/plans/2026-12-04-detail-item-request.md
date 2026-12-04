# Detail Item Request Implementation Plan

> **For agentic workers:** Execute inline in this session. Steps use checkbox syntax for tracking.

**Goal:** Make the request button on Beranda item details create a server request that appears in Permintaan Saya.

**Architecture:** Keep the existing detail dialog and POST to the existing `permintaan/create.php` endpoint, matching Explore's fields and validation. Carry each seeded barang ID into `DetailPage` so the backend can associate the request with the item.

**Tech Stack:** Flutter/Dart, `http`, existing PHP/MySQL request endpoint.

---

### Task 1: Pass item identity from Beranda to details

**Files:**
- Modify: `lib/item/item.dart`
- Modify: `lib/home/home.dart`

- [ ] Add a required `barangId` integer to `DetailPage` and pass `1` for Rice Cooker Mini and `3` for Kasur Busa Single.
- [ ] Run `dart format lib/item/item.dart lib/home/home.dart`.

### Task 2: Persist requests from the detail dialog

**Files:**
- Modify: `lib/item/item.dart`

- [ ] Add reason and WhatsApp text fields, default WhatsApp to `Api.waUser`, and reject empty values.
- [ ] POST `user_id`, `barang_id`, `nama_barang`, `alasan`, and `no_wa` to `Api.baseUrl/permintaan/create.php`.
- [ ] On server success close the dialog and show its message; on validation or network/server failure show an error and keep the dialog available for correction.
- [ ] Run `dart format lib/item/item.dart` and `dart analyze lib/item/item.dart lib/home/home.dart`.
