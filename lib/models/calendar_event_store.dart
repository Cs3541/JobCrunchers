import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CalendarEvent {
  const CalendarEvent({
    required this.time,
    required this.description,
    this.id,
  });

  final String? id;
  final TimeOfDay time;
  final String description;

  int get minutesSinceMidnight => time.hour * 60 + time.minute;
}

class CalendarEventStore extends ChangeNotifier {
  CalendarEventStore({
    String? userId,
    FirebaseFirestore? firestore,
  }) : _userId = userId,
       _firestore = firestore {
    if (userId != null && firestore != null) {
      _subscription = _eventsCollection.snapshots().listen(
        _receiveSnapshot,
        onError: (Object error) {
          _syncError = error;
          notifyListeners();
        },
      );
    }
  }

  final String? _userId;
  final FirebaseFirestore? _firestore;

  final Map<DateTime, List<CalendarEvent>> _eventsByDate = {};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _subscription;

  Object? _syncError;

  static int _nextLocalId = 0;

  List<({DateTime start, CalendarEvent event})> upcoming() {
    final now = DateTime.now();

    final items = <({DateTime start, CalendarEvent event})>[];

    for (final entry in _eventsByDate.entries) {
      final date = entry.key;

      for (final event in entry.value) {
        final start = DateTime(
          date.year,
          date.month,
          date.day,
          event.time.hour,
          event.time.minute,
        );

        if (start.isAfter(now)) {
          items.add((start: start, event: event));
        }
      }
    }

    return items..sort((a, b) => a.start.compareTo(b.start));
  }

  Object? get syncError => _syncError;

  CollectionReference<Map<String, dynamic>> get _eventsCollection =>
      _firestore!
          .collection('users')
          .doc(_userId!)
          .collection('calendarEvents');

  List<CalendarEvent> eventsFor(DateTime date) {
    final dateKey = DateUtils.dateOnly(date);

    return List.unmodifiable(_eventsByDate[dateKey] ?? const []);
  }

  Future<void> add(DateTime date, CalendarEvent event) async {
    final dateKey = DateUtils.dateOnly(date);

    final storedEvent = _userId != null && _firestore != null
        ? event.copyWith(id: _eventsCollection.doc().id)
        : event.copyWith(
            id: event.id ??
                'local-${DateTime.now().microsecondsSinceEpoch}-${_nextLocalId++}',
          );

    if (storedEvent.id != null &&
        _userId != null &&
        _firestore != null) {
      await _eventsCollection.doc(storedEvent.id).set({
        'date': _dateKey(dateKey),
        'hour': event.time.hour,
        'minute': event.time.minute,
        'description': event.description,
      });
    }

    final events = _eventsByDate.putIfAbsent(dateKey, () => []);

    if (!events.any((existing) => existing.id == storedEvent.id)) {
      events.add(storedEvent);
    }

    events.sort(
      (a, b) => a.minutesSinceMidnight.compareTo(
        b.minutesSinceMidnight,
      ),
    );

    _syncError = null;
    notifyListeners();
  }

  Future<void> remove(DateTime date, CalendarEvent event) async {
    final dateKey = DateUtils.dateOnly(date);
    final events = _eventsByDate[dateKey];

    if (events == null || !events.contains(event)) {
      return;
    }

    if (event.id != null && _userId != null && _firestore != null) {
      await _eventsCollection.doc(event.id).delete();
    }

    events.remove(event);

    if (events.isEmpty) {
      _eventsByDate.remove(dateKey);
    }

    _syncError = null;
    notifyListeners();
  }

  void _receiveSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    _eventsByDate.clear();

    for (final document in snapshot.docs) {
      final data = document.data();

      final date = DateTime.parse(data['date'] as String);
      final dateKey = DateUtils.dateOnly(date);

      final event = CalendarEvent(
        id: document.id,
        time: TimeOfDay(
          hour: data['hour'] as int,
          minute: data['minute'] as int,
        ),
        description: data['description'] as String,
      );

      _eventsByDate.putIfAbsent(dateKey, () => []).add(event);
    }

    for (final events in _eventsByDate.values) {
      events.sort(
        (a, b) => a.minutesSinceMidnight.compareTo(
          b.minutesSinceMidnight,
        ),
      );
    }

    _syncError = null;
    notifyListeners();
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

extension on CalendarEvent {
  CalendarEvent copyWith({String? id}) => CalendarEvent(
    id: id ?? this.id,
    time: time,
    description: description,
  );
}