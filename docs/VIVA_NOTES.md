# TripNest - Viva Notes

Simple-English notes to understand and explain **every part** of your own project. Read the code once while reading these notes. In the viva they will ask you to open a file and explain it - do not memorise, understand.

---

## 1. One-minute summary

TripNest is a Flutter travel planner for Sri Lanka (project area 1 - Travel/Tourism, student ID E219761: 2+1+9+7+6+1 = 26, 26 % 5 = 1).
You create **trips**, and inside each trip you add **stops** (itinerary), **expenses** and a **packing list**. Everything is saved in a **SQLite database on the phone first**, so the app works with no Internet. When the phone is online, a **sync engine** sends changes to **Firebase Realtime Database** and downloads changes from it. Login uses **Firebase Authentication**. State management is **Riverpod**.

*Tanglish tip:* "Phone-la first save pannrom, net vandhaa Firebase-ku anuppurom" - this one sentence is the heart of the project.

---

## 2. Folder / file explanation

### lib/main.dart
Starts the app. Opens `SharedPreferences`, wraps the app in `ProviderScope` (Riverpod) and injects the prefs object.

### lib/app.dart
`MaterialApp` with Material 3 light/dark theme. `_AuthGate` shows `LoginScreen` if there is no saved session, otherwise `HomeShell`. Because the session is stored on the phone, a returning user opens the app **even offline**.

### lib/core/
| File | Job |
|---|---|
| `app_config.dart` | Firebase API key and database URL (can be set with `--dart-define`). |
| `theme.dart` | Teal colour scheme, expense categories and their icons. |
| `validators.dart` | Pure functions for form validation (email, password, amount, date range, day number). Unit tested. |
| `formatters.dart` | Money (LKR) and date formatting with `intl`. |

### lib/data/models/
Plain Dart classes: `Trip`, `Stop`, `Expense`, `PackingItem`. Each has `toMap()` / `fromMap()` (JSON conversion) and `copyWith()`. They implement `Entity` (has `id`, `parentId`, `toMap`). `DashboardStats` does the dashboard maths (totals, next trip, category totals).

### lib/data/local/local_store.dart
The **SQLite** layer (`sqflite`). One generic table `records` with columns: `id, collection, parent_id, data (JSON text), updated_at, deleted, dirty`.
- `dirty = 1` means "changed on the phone, not yet on the server".
- `deleted = 1` is a **tombstone** (soft delete) so the delete can be sent to the server later.
Methods: `upsert`, `list`, `allRows`, `find`, `dirtyRows`, `pendingCount`, `markDeleted`, `purge`, `markClean`, `clearAll`.

### lib/data/remote/
| File | Job |
|---|---|
| `firebase_auth_api.dart` | REST calls: sign up, sign in, refresh token. Maps Firebase error codes to friendly messages. |
| `rtdb_api.dart` | REST calls to Realtime Database: `GET` collection, `PUT` record, `DELETE` record. Adds `?auth=<token>`. On 401 it refreshes the token and retries once. |
| `http_helper.dart` | Wraps every request: timeout + converts `SocketException` etc. into `ApiException(isNetwork: true)`. |
| `api_exception.dart` | One error class for the whole remote layer. |
| `session.dart` | uid, email, idToken, refreshToken, expiry time. |

### lib/data/repositories/
- `RecordRepository<T>` - generic CRUD over `LocalStore`. `save()` stamps `updatedAt` and marks dirty. `delete()` makes a tombstone. **UI never calls HTTP**.
- `TripRepository` - extends it; deleting a trip also deletes its stops, expenses, packing items (cascade).
- `AuthRepository` - login/register/logout, stores the session in `SharedPreferences`, gives a valid token (refreshes if expired).

### lib/data/sync/sync_service.dart
The sync engine. Phase 1 **push**, phase 2 **pull + merge**. `shouldApplyRemote()` is a pure function (unit tested) that decides who wins in a conflict.

### lib/providers/providers.dart
All Riverpod wiring (see section 5).

### lib/widgets/
Custom/reusable components: `BudgetRing` (CustomPainter), `SyncBadge`, `TripCard`, `DateField`, `EmptyState`, `dialogs.dart` (delete confirmation, swipe background).

### lib/features/
One folder per feature: `auth`, `home` (bottom navigation), `dashboard`, `trips` (list, form, detail), `stops`, `expenses`, `packing`, `settings`.

### test/
`validators_test.dart`, `models_test.dart` (models + dashboard maths), `sync_rules_test.dart` (conflict rules).

---

## 3. Data flow step by step

### Create / edit (online or offline - same code)
1. User taps Save in a form -> form validates -> builds a `Trip` object (new id from `uuid`).
2. `TripsNotifier.save()` -> `TripRepository.save()` -> `LocalStore.upsert(dirty = 1, updated_at = now)`.
3. `revisionProvider` is bumped -> every provider that watches it reloads from SQLite -> UI updates immediately.
4. `syncIfOnline()`: if online, sync starts now; if offline, the row just waits (badge shows "Offline - N pending").

### Delete
1. Swipe -> confirm dialog -> `remove(id)`.
2. The list is updated at once (optimistic update, needed by `Dismissible`).
3. Row becomes a tombstone (`deleted = 1, dirty = 1`). Trip delete also tombstones children.
4. During sync: `DELETE` request, then `purge` (hard delete locally).

### Sync (`SyncService.sync()`)
**Push:** for every dirty row -> tombstone? `DELETE` + purge : `PUT` + `markClean` (only if `updated_at` is unchanged, so an edit made during the request is not lost).
**Pull:** for every collection (trips, stops, expenses, packing) -> `GET` the whole collection -> for each remote record:
- not on phone -> insert
- phone copy dirty -> keep phone copy (it was/will be pushed)
- phone copy clean and remote `updatedAt` newer -> overwrite
- clean phone record missing remotely -> deleted on another device -> purge

Then `revisionProvider` is bumped and the badge shows "Synced".

### Login
`AuthController.login()` -> `AuthRepository.login()` -> `FirebaseAuthApi.signIn()` (POST) -> session saved in SharedPreferences -> state updated -> `_AuthGate` shows `HomeShell` -> first sync starts. Login itself **needs Internet** (server must verify password); after that the saved session works offline.

---

## 4. Why these decisions (design justifications)

| Decision | Reason |
|---|---|
| SQLite as the source of truth | Screens always read local data -> instant and offline. |
| Firebase through **REST** instead of FlutterFire | Assignment asks for GET/POST/PUT/DELETE API usage; no native config files (`google-services.json`); fewer setup errors; easy to explain. |
| One generic `records` table + `RecordRepository<T>` | Adding a new entity needs no new SQL or sync code - less duplication. |
| Last-write-wins with `updatedAt` | Simple, predictable, good enough for a single-user personal planner. |
| Tombstones for delete | Otherwise a delete made offline could never be sent. |
| `uuid` ids | Can be created offline without clashing with another device. |
| Riverpod | Compile-safe, no BuildContext needed for providers, easy to test. |
| `revisionProvider` | One simple signal to refresh all SQLite-backed providers after writes/sync. |
| Database rules `auth.uid === $uid` | Each user can read/write only their own data. |
| `ApiException.isNetwork` | UI can say "Offline" instead of "Error" when there is just no Internet. |

---

## 5. Riverpod explained (very simple)

- **Provider** = a box that holds an object/value. Any widget can `ref.watch()` it and rebuilds when it changes.
- `Provider` - never changes (repositories, API clients).
- `NotifierProvider` - state + methods (`AuthController`, `SyncController`, `RevisionNotifier`).
- `AsyncNotifierProvider` - state that loads asynchronously (`TripsNotifier`).
- `AsyncNotifierProvider.family` - same but with a parameter (tripId) -> `stopsProvider(tripId)`.
- `StreamProvider` - live stream (`isOnlineProvider` from connectivity).
- `FutureProvider` - one-time async value (`dashboardProvider`, `pendingCountProvider`).
- `ref.watch` in `build` = rebuild when changed. `ref.read` in methods/callbacks = just read once.

---

## 6. CRUD map (marks: 25)

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| Trip | Trip form | List + detail + dashboard | Trip form (edit icon) | Swipe or delete icon (cascade) |
| Stop | Stop form | Itinerary tab (grouped by day) | Tap stop | Swipe |
| Expense | Expense form | Expenses tab, dashboard | Tap expense | Swipe |
| Packing item | Add dialog | Packing tab | Checkbox toggle | Swipe |

---

## 7. Likely viva questions and model answers

1. **What is your app idea?** An offline-first travel planner for Sri Lanka: trips, itinerary, expenses and packing list, synced to Firebase when online.
2. **How did you get your project area?** Student ID E219761, digit sum 26, 26 % 5 = 1 -> Travel/Tourism.
3. **Which architecture did you use?** Layered (MVVM-like): presentation (screens), state (Riverpod notifiers), data (repositories + sync), data sources (SQLite + REST).
4. **Where is the separation of concerns?** Screens only watch providers; providers call repositories; repositories call `LocalStore`; only `SyncService` talks to both local and remote.
5. **Which state management and why?** Riverpod - compile-time safe, testable, no context dependency, supports families and async state.
6. **How does offline work?** Every write goes to SQLite first and is marked `dirty`. Reads come from SQLite only. Sync happens when online.
7. **How do you detect online/offline?** `connectivity_plus` stream, plus `ApiException.isNetwork` when a request actually fails (Wi-Fi without Internet).
8. **What happens if the user edits while offline and the server changed too?** Local dirty record wins (it is pushed); clean records are overwritten only if remote `updatedAt` is newer.
9. **What is a tombstone?** A row marked `deleted=1, dirty=1` so the deletion can be sent to the server later.
10. **Why UUID for ids?** Created on the device with no server; practically no collisions.
11. **Why not Firestore / FlutterFire?** I used REST so that the assignment's GET/PUT/DELETE API requirement is shown directly and there is no native plugin configuration.
12. **Which HTTP methods and endpoints?** `GET /users/{uid}/{collection}.json`, `PUT .../{id}.json`, `DELETE .../{id}.json`, plus Auth POSTs (signUp, signInWithPassword, token refresh).
13. **How is the API secured?** Every request has `?auth=<ID token>`; database rules allow only `auth.uid == $uid`.
14. **What if the token expires?** `validSession()` refreshes before it expires; on 401, `RtdbApi` forces a refresh and retries once.
15. **How do you handle API errors?** `guardedRequest` converts exceptions into `ApiException`; `FirebaseAuthApi._mapError` converts Firebase error codes into readable text; `SyncController` stores the error for Settings/badge; UI shows snackbars.
16. **Where is form validation?** `core/validators.dart`, used in `TextFormField.validator`; also date range and day-number checks.
17. **Which are your custom components?** `BudgetRing` (CustomPainter), `SyncBadge`, `TripCard`, `DateField`, `EmptyState`.
18. **How does BudgetRing work?** `CustomPainter` draws a background circle and an arc whose sweep = `2*pi*progress`; `TweenAnimationBuilder` animates; colour depends on ratio (>0.8 amber, >1 red).
19. **How does the dashboard calculate numbers?** `DashboardStats.compute()` (pure function, unit-tested) from all trips and expenses.
20. **What is `revisionProvider`?** An int counter bumped after every write and sync; providers watching it reload from SQLite.
21. **Why an optimistic update on delete?** `Dismissible` must be removed from the tree immediately; otherwise Flutter throws "dismissed Dismissible still part of tree".
22. **How is cascade delete done?** `TripRepository.deleteTrip` calls `deleteByParent` on stop, expense, packing repositories, then deletes the trip.
23. **How do you prevent losing an edit made during a sync?** `markClean` only clears `dirty` if `updated_at` equals the pushed value.
24. **Why one table for all collections?** Generic sync code, less duplication; `collection` column separates data.
25. **What happens on logout?** Session removed, SQLite cleared (after trying to sync first; user is warned if changes are unsynced).
26. **Does login work offline?** First login needs Internet. After that the saved session lets the app open offline.
27. **What tests did you write?** Unit tests for validators, models, dashboard maths and sync conflict rule; manual test cases in the report.
28. **How did you use Git?** Feature branches merged into main with small, meaningful commits.
29. **What would you improve?** Field-level merge or CRDTs, Google Maps, photos, shared trips, push notifications, tombstone sync for multi-device delete when the other device was offline.
30. **What are the limitations?** Last-write-wins can overwrite concurrent edits on two devices; full collection download on each sync (fine for small data); RTDB open to the user's own data only.
31. **How do Android release builds reach the Internet?** The `INTERNET` permission must be in the main `AndroidManifest.xml` (the script `patch_android_manifest.py` adds it).
32. **What is `Entity`?** An interface (`id`, `parentId`, `toMap`) so generic repository and sync code can handle any model.
33. **What does `AsyncValue.when` do?** Lets the UI show loading / error / data states safely.
34. **Why `skipLoadingOnReload: true`?** When providers refresh after sync the list should not flicker back to a spinner.
35. **How would you scale to thousands of records?** Use `orderBy/startAt` queries or `updatedAt > lastSync` delta pulls instead of downloading a whole collection.

---

## 8. How to demo offline mode (script)

1. Sign in with an account (online). Wait for badge **Synced**.
2. Create trip **"Ella escape"** (budget 50000). Open it, add a stop, an expense and two packing items. Badge returns to **Synced**.
3. Open Firebase console -> Realtime Database -> `users/<uid>/trips` - show the data is there.
4. On the phone turn on **Airplane mode**. Badge becomes **Offline**.
5. Add an expense (LKR 1,200), tick a packing item, edit the stop. Show dashboard/budget ring updating instantly. Badge: **Offline - 3 pending**.
6. Open Settings: Connection = Offline, Pending = 3.
7. **Close the app completely and reopen it** (still airplane mode) - data and login are still there.
8. Turn **Airplane mode off**. Badge -> **Syncing...** -> **Synced**. Settings: Pending = 0.
9. Refresh Firebase console - the new expense and checked item appear.
10. (Optional) delete the trip, show it disappears in the console after sync.

Say while demoing: *"Reads come from SQLite, writes are marked dirty, and SyncService pushes them with PUT when the connection returns."*

---

## 9. Code walkthrough plan (about 2 minutes)

1. `record_repository.dart` - `save()`: stamp `updatedAt`, `upsert` dirty.
2. `local_store.dart` - table and `dirtyRows()`.
3. `sync_service.dart` - push loop, pull merge, `shouldApplyRemote`.
4. `rtdb_api.dart` - `_send()` with token, retry on 401.
5. `providers.dart` - `SyncController.syncNow()` and `ChildListNotifier`.
6. `budget_ring.dart` - CustomPainter.
