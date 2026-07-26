# Productivity Assistant

An offline-first Flutter app (Material 3, Clean Architecture, Riverpod)
whose first tool is **Enter Calorie Deficit Today** — a configurable,
self-repeating reminder that nudges you until you log your daily
calorie deficit/surplus, plus history, search, and a full statistics
dashboard with charts.

## Architecture

```
lib/
  core/                    # Cross-cutting, no feature knowledge
    constants/             # Enums: ShortRepeatInterval, LongRepeatType
    database/              # DatabaseHelper (sqflite open + migrations)
    error/                 # AppException hierarchy
    notifications/         # NotificationService (scheduling engine)
    theme/                 # Material 3 light/dark ThemeData
    utils/                 # DateHelper, StreakCalculator

  data/
    models/                # CalorieEntry, ReminderSettings (+ toMap/fromMap)
    repositories/          # SQLite implementations of the domain contracts

  domain/
    repositories/          # Abstract CalorieRepository, SettingsRepository

  presentation/
    providers/             # Riverpod providers/controllers (state mgmt)
    screens/                # One folder per feature screen
    widgets/                # Reusable, presentation-only widgets
    navigation/             # Named-route table

  main.dart                # Composition root
```

Data flows one direction: **screens** read Riverpod providers →
providers call **domain repository interfaces** → **data layer**
implements them against SQLite. Screens never touch `sqflite` or
`flutter_local_notifications` directly.

## Key design decisions

- **Entries are append-only.** Every submission is a new row keyed by
  `day_key` + `entered_at`; nothing is overwritten. History lets you
  explicitly edit or delete a specific row.
- **Notification IDs are deterministic**: `id = yyyymmdd * 100 + slot`
  (slot 0 = main reminder, 1..N = short-repeat follow-ups). This lets
  the app cancel "everything left for today" by recomputing the ID
  range, with no separate ID-tracking table needed.
- **Long-repeat cadence** (`daily` / `every_2_days` / `weekly`) is
  expanded up front into concrete calendar days between start and end
  date (capped at `AppConstants.maxScheduledOccurrences` to keep the
  scheduled-notification count sane), and each day is skipped if it's
  already logged.
- **Short-repeat cadence** (`1h` / `2h` / `3h`) is expanded per
  occurrence day into follow-up nudges from the main reminder time
  until just before midnight, capped at
  `AppConstants.maxShortRepeatsPerDay`.
- Submitting today's entry immediately calls
  `NotificationService.onEntrySubmittedFor(today)`, cancelling every
  remaining notification ID for today.
- On cold start and app-resume, `ReminderController.resyncSchedule()`
  re-reads the DB and rebuilds the schedule, so a day logged through
  any path never keeps nagging you.

## Getting started

This sandbox has no network access and no Flutter SDK installed, so
only the `lib/` Dart source and project config were generated here —
the native `android/`, `ios/`, etc. folders need to be scaffolded by
the Flutter CLI on your machine:

```bash
cd productivity_assistant
flutter create . --platforms=android,ios     # generates android/, ios/, etc.
flutter pub get
```

### Android — required manifest additions

After `flutter create .`, open `android/app/src/main/AndroidManifest.xml`
and add, inside `<manifest>` (above `<application>`):

```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.USE_EXACT_ALARM"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
<uses-permission android:name="android.permission.WAKE_LOCK"/>
<uses-permission android:name="android.permission.VIBRATE"/>
```

`flutter_local_notifications` merges its own receivers/services for
scheduled notifications automatically via its own manifest — no
further manual receiver wiring is needed for delivery itself.

**Known limitation — device reboot:** Android's `AlarmManager` clears
exact alarms on reboot. This app re-syncs and re-schedules on every
app open/resume (see `resyncSchedule()`), which covers the common
case, but a notification that would have fired while the phone was
off *and the app never reopened before that time* will be missed. For
guaranteed reboot-survival you'd add a `RECEIVE_BOOT_COMPLETED`
broadcast receiver that triggers a headless Dart callback (e.g. via
the `workmanager` package) to call `resyncSchedule()` — left out here
to keep the notification engine dependency-light, but straightforward
to add on top of the existing `NotificationService.rescheduleAll`.

### iOS — required Info.plist additions

`flutter_local_notifications`'s iOS support requests permissions at
runtime (already wired in `NotificationService.init()`), so no extra
`Info.plist` keys are required beyond what `flutter create` generates.
If you want background fetch as a belt-and-suspenders resync, enable
the "Background fetch" and "Remote notifications" capabilities in
Xcode.

### Run

```bash
flutter run
```

## Database schema

**`calorie_entries`**

| column      | type    | notes                              |
|-------------|---------|-------------------------------------|
| id          | INTEGER | PK, autoincrement                   |
| day_key     | TEXT    | `yyyy-MM-dd`, indexed                |
| entered_at  | TEXT    | ISO-8601 timestamp                  |
| value       | INTEGER | negative = deficit, positive = surplus |
| note        | TEXT    | optional                            |
| created_at  | TEXT    | ISO-8601                            |
| updated_at  | TEXT    | ISO-8601                            |

**`reminder_settings`** (single row, `id = 1`)

| column              | type    |
|---------------------|---------|
| reminder_hour       | INTEGER |
| reminder_minute     | INTEGER |
| start_date          | TEXT    |
| end_date            | TEXT    |
| short_repeat_hours  | INTEGER |
| long_repeat_type    | TEXT    |
| is_active           | INTEGER |
| updated_at          | TEXT    |

Migrations are handled in `DatabaseHelper._onUpgrade` with an
`if (oldVersion < N)` ladder — add a new block per future schema
version rather than editing released ones.

## Adding a new productivity tool

The Home screen is a simple list of `ToolCard`s
(`lib/presentation/screens/home_screen.dart`). To add a second tool,
give it its own `data/`, `domain/`, `presentation/screens/<tool>/`
slice following the same pattern as the calorie-deficit feature, and
add one more `ToolCard` to the Home screen's list.
