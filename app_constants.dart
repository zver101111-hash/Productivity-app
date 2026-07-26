/// Central place for enums and constant values used across the app.
library app_constants;

/// How often a "short repeat" reminder should re-fire on the same day
/// until the user logs their entry.
enum ShortRepeatInterval {
  everyHour(1, 'Every 1 hour'),
  everyTwoHours(2, 'Every 2 hours'),
  everyThreeHours(3, 'Every 3 hours');

  final int hours;
  final String label;

  const ShortRepeatInterval(this.hours, this.label);

  static ShortRepeatInterval fromHours(int hours) {
    return ShortRepeatInterval.values.firstWhere(
      (e) => e.hours == hours,
      orElse: () => ShortRepeatInterval.everyTwoHours,
    );
  }
}

/// How often the whole reminder schedule repeats (long-term cadence).
enum LongRepeatType {
  daily('daily', 'Every day', 1),
  everyTwoDays('every_2_days', 'Every 2 days', 2),
  weekly('weekly', 'Every week', 7);

  final String key;
  final String label;
  final int dayInterval;

  const LongRepeatType(this.key, this.label, this.dayInterval);

  static LongRepeatType fromKey(String key) {
    return LongRepeatType.values.firstWhere(
      (e) => e.key == key,
      orElse: () => LongRepeatType.daily,
    );
  }
}

class AppConstants {
  AppConstants._();

  static const String dbName = 'productivity_assistant.db';
  static const int dbVersion = 1;

  static const String calorieEntriesTable = 'calorie_entries';
  static const String reminderSettingsTable = 'reminder_settings';

  // Single-row settings table primary key.
  static const int settingsRowId = 1;

  // Notification channel info.
  static const String reminderChannelId = 'calorie_reminder_channel';
  static const String reminderChannelName = 'Calorie Reminder';
  static const String reminderChannelDescription =
      'Reminders to log your daily calorie deficit or surplus';

  // Safety caps to keep pre-scheduled notification volume sane.
  static const int maxScheduledOccurrences = 180; // ~6 months of daily reminders
  static const int maxShortRepeatsPerDay = 8; // hard ceiling regardless of interval
}
