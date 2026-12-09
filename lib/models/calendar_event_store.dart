import 'package:flutter/material.dart';

class CalendarEvent {
  const CalendarEvent({required this.time, required this.description});

  final TimeOfDay time;
  final String description;

  int get minutesSinceMidnight => time.hour * 60 + time.minute;
}

class CalendarEventStore extends ChangeNotifier {
  final Map<DateTime, List<CalendarEvent>> _eventsByDate = {};

  List<CalendarEvent> eventsFor(DateTime date) {
    final dateKey = DateUtils.dateOnly(date);
    return List.unmodifiable(_eventsByDate[dateKey] ?? const []);
  }

  void add(DateTime date, CalendarEvent event) {
    final dateKey = DateUtils.dateOnly(date);
    final events = _eventsByDate.putIfAbsent(dateKey, () => []);
    events.add(event);
    events.sort(
      (a, b) => a.minutesSinceMidnight.compareTo(b.minutesSinceMidnight),
    );
    notifyListeners();
  }

  void remove(DateTime date, CalendarEvent event) {
    final dateKey = DateUtils.dateOnly(date);
    final events = _eventsByDate[dateKey];
    if (events == null || !events.remove(event)) {
      return;
    }

    if (events.isEmpty) {
      _eventsByDate.remove(dateKey);
    }
    notifyListeners();
  }
}
