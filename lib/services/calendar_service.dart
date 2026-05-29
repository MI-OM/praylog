import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/prayer_model.dart';

/// Adds a prayer reminder to the device's native calendar (Google / iCal).
class CalendarService {
  /// Opens the native calendar app with the event pre-filled.
  /// Returns true if the user confirmed / calendar opened successfully.
  static Future<bool> addPrayerReminder(Prayer prayer, DateTime reminderTime) async {
    final event = Event(
      title: '🙏 Pray: ${prayer.title}',
      description: [
        'Praying for: ${prayer.personName}',
        if (prayer.note.isNotEmpty) '\n${prayer.note}',
      ].join('\n'),
      location: prayer.location,
      startDate: reminderTime,
      endDate: reminderTime.add(const Duration(minutes: 15)),
      recurrence: _buildRecurrence(prayer, reminderTime),
    );
    return Add2Calendar.addEvent2Cal(event);
  }

  static Recurrence? _buildRecurrence(Prayer prayer, DateTime startDate) {
    return switch (prayer.duration) {
      PrayerDuration.oneTime => null,          // single event
      PrayerDuration.custom  => Recurrence(   // repeats for N days
          frequency: Frequency.daily,
          endDate: startDate.add(Duration(days: prayer.customDays ?? 7)),
        ),
      PrayerDuration.push    => Recurrence(   // repeats indefinitely
          frequency: Frequency.daily,
        ),
    };
  }
}
