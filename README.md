# Field Visits

Offline-first Flutter app for field agents who log shop visits when signal is unreliable.

Every visit is saved on the phone first, shown on today's list with a sync badge, and pushed to a fake server with retries. Nothing waits on the network, and nothing is lost when it drops.

## What it does

**Core**
- Two screens: today's visits, and a form to log a visit (shop name, outcome, note)
- Visits are saved on the phone (`shared_preferences`) and survive app restarts
- Each visit shows its sync state: Pending sync → Syncing… → Synced / Sync failed
- Sync goes to a fake server that fails ~35% of uploads at random; each upload is retried up to 3 times

**Stretches**
- Optional photo of the shop front (camera or gallery), stored in the app's own folder
- Tests for the sync and retry logic (see [Tests](#tests))

**Extras**
- **Offline switch** in the app bar: while it's on, every sync fails, as if the phone had no signal. Switch it off and waiting visits sync straight away.
- Background retry every 20 seconds for anything pending or failed
- A visit left on "Syncing…" by a killed app is reset to pending on the next start
- Writes to storage are queued, so logging a visit during a sync can't overwrite it

## Run (one command)

```bash
flutter run
```

Needs the [Flutter SDK](https://docs.flutter.dev/get-started/install) and an Android emulator, iOS simulator or connected device. Built with Flutter stable on Dart 3.12.

On macOS there are two helper scripts (double-click in Finder or run in Terminal):

- `./setup_emulator.command` – one-time: downloads the Android emulator + an Android 15 image (~1.5 GB), creates a virtual Pixel 7, then runs the app
- `./run_on_emulator.command` – boots the first Android emulator and runs the app on it

Other commands:

```bash
flutter test      # unit + widget tests
flutter analyze
```

## Try the failure handling

1. Turn on the **Offline** switch in the app bar. A red banner appears.
2. Log a visit. Its badge goes Pending → Syncing… → **Sync failed**, with the error under it.
3. Restart the app: the visit is still there.
4. Turn the switch off. The visit syncs straight away and shows **Synced**.

With the switch off you'll still see the odd failed upload (35% random failure), which the retries usually hide.

## How it works

1. **Log visit** creates a `Visit` with `syncStatus: pending`, copies the photo (if any) into app storage, and saves the visit immediately.
2. **VisitStore** keeps all visits as JSON on the device. Writes run one at a time.
3. **SyncService** uploads pending and failed visits through **FakeSyncClient**. Each round gives a visit up to 3 attempts with a short backoff, then marks it `failed`. It keeps going until every visit waiting at the time has been tried, including ones logged mid-sync.
4. **AppState** triggers sync on start, after each new visit, on pull-to-refresh / the sync button, when the Offline switch is turned off, and every 20 seconds.
5. Today's list filters to the local calendar day.

```
lib/
  main.dart
  app_state.dart                  # state for both screens, sync triggers, offline switch
  models/visit.dart
  services/visit_store.dart       # on-device storage
  services/photo_store.dart       # shop-front photos in app storage
  services/sync_client.dart       # fake server (random failures + offline mode)
  services/sync_service.dart      # retry logic
  screens/today_visits_screen.dart
  screens/log_visit_screen.dart
  widgets/                        # visit card, sync badge
test/
  sync_service_test.dart          # sync + retry
  visit_model_test.dart
  widget_test.dart
```

## Tests

`test/sync_service_test.dart` covers:
- fails twice then succeeds → synced after 3 attempts
- fails 3 times → marked failed with the error
- a failed visit is really retried on the next sync and then syncs
- a visit stuck on "Syncing…" after a restart is recovered and synced
- offline mode fails every attempt; turning it off syncs the visit
- a visit logged during a sync is synced in the same run
- 10 concurrent saves keep all 10 visits
- visits survive a store reload; synced visits are skipped

`test/widget_test.dart` logs a visit through the form and checks it shows as synced, and checks the Offline switch shows the banner.

## What I'd do next

- Replace the fake client with a real HTTPS API and upload photos with the visit
- Use real connectivity (`connectivity_plus`) and a background job (WorkManager / BGTaskScheduler) to sync when signal returns, even with the app closed
- Exponential backoff with jitter instead of a fixed 20-second retry

**One thing I'd change:** move from a JSON blob in SharedPreferences to a real local database (Drift/SQLite). It would give proper transactions instead of my write queue, and scale to long visit histories.

## Not included

- Screen recording
