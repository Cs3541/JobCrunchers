import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/calendar_event_store.dart';
import '../services/interview_alarms.dart';

class AlarmPage extends StatefulWidget {
  const AlarmPage({
    super.key,
    required this.event,
    required this.start,
  });

  final CalendarEvent event;
  final DateTime start;

  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage> {
  static const options = {
    0: 'At interview time',
    5: '5 minutes before',
    15: '15 minutes before',
    30: '30 minutes before',
    60: '1 hour before',
    1440: '1 day before',
  };

  int? _minutes;
  DateTime? _practice;
  bool _busy = true;
  bool _loaded = false;
  String? _error;
  String? _permission;

  String _stamp(DateTime date) =>
      '${MaterialLocalizations.of(context).formatMediumDate(date)} · '
      '${TimeOfDay.fromDateTime(date).format(context)}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await InterviewAlarms.read(widget.event.id!);
      final reminder = values['interview'];

      if (reminder != null) {
        final lead = widget.start
            .difference(DateTime.fromMillisecondsSinceEpoch(reminder))
            .inMinutes;

        if (options.containsKey(lead)) {
          _minutes = lead;
        }
      }

      if (values['practice'] != null) {
        _practice = DateTime.fromMillisecondsSinceEpoch(
          values['practice']!,
        );
      }

      _loaded = true;
    } on MissingPluginException {
      _error = 'Open JobCrunchers on Android to set alarms.';
    } catch (_) {
      _error = 'Could not load alarms. Reopen this page to try again.';
    }

    if (mounted) {
      setState(() => _busy = false);
    }
  }

  Future<void> _choosePractice() async {
    final now = DateTime.now();

    if (!widget.start.isAfter(now)) {
      setState(() => _error = 'Choose an upcoming interview.');
      return;
    }

    final suggested = widget.start.subtract(
      const Duration(days: 1),
    );

    final initial =
        _practice ?? (suggested.isAfter(now) ? suggested : now);

    final date = await showDatePicker(
      context: context,
      helpText: 'Practice date',
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: now,
      lastDate: widget.start,
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      helpText: 'Practice time',
      initialTime: TimeOfDay.fromDateTime(initial),
    );

    if (time == null || !mounted) return;

    final chosen = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    setState(() {
      if (!chosen.isAfter(DateTime.now()) ||
          !chosen.isBefore(widget.start) ||
          chosen.hour != time.hour ||
          chosen.minute != time.minute) {
        _error = 'Pick a future practice time before the interview.';
      } else {
        _practice = chosen;
        _error = null;
      }
    });
  }

  Future<void> _openSettings() async {
    try {
      await InterviewAlarms.settings(_permission!);
    } catch (_) {
      if (!mounted) return;

      setState(
        () => _error =
            'Open Android settings and check permissions for JobCrunchers.',
      );
    }
  }

  Future<void> _save() async {
    final when = _minutes == null
        ? null
        : widget.start.subtract(Duration(minutes: _minutes!));

    final now = DateTime.now();

    if (when != null && !when.isAfter(now)) {
      setState(
        () => _error = 'That reminder has passed. Choose a later time.',
      );
      return;
    }

    if (_practice != null &&
        (!_practice!.isAfter(now) ||
            !_practice!.isBefore(widget.start))) {
      setState(
        () => _error = 'Pick a future practice time before the interview.',
      );
      return;
    }

    setState(() {
      _error = null;
      _permission = null;
      _busy = true;
    });

    try {
      await InterviewAlarms.save(
        id: widget.event.id!,
        label: '${widget.event.description} · ${_stamp(widget.start)}',
        interview: when,
        practice: _practice,
      );

      if (!mounted) return;

      Navigator.pop(
        context,
        when == null && _practice == null
            ? 'Alarms off for this event.'
            : 'Alarms saved on this device.',
      );
    } on PlatformException catch (e) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = e.message ?? 'Could not save alarms.';

        if (e.code == 'exact' || e.code == 'notifications') {
          _permission = e.code;
          _error = '$_error Then return and tap Save alarms again.';
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _busy = false;
        _error = 'Could not save alarms. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Interview alarms'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.event.description,
              style: theme.textTheme.headlineSmall,
            ),

            const SizedBox(height: 6),

            Text(
              _stamp(widget.start),
              style: theme.textTheme.titleMedium,
            ),

            const SizedBox(height: 24),

            if (_busy) const LinearProgressIndicator(),

            if (_loaded) ...[
              DropdownButtonFormField<int>(
                initialValue: _minutes ?? -1,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Interview reminder',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.alarm),
                ),
                items: [
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Off'),
                  ),
                  for (final option in options.entries)
                    DropdownMenuItem(
                      value: option.key,
                      child: Text(option.value),
                    ),
                ],
                onChanged: _busy
                    ? null
                    : (value) => setState(() {
                        _minutes = value == -1 ? null : value;
                        _error = null;
                      }),
              ),

              const SizedBox(height: 20),

              Text(
                'Interview practice',
                style: theme.textTheme.titleMedium,
              ),

              const SizedBox(height: 6),

              const Text('When would you like to practice?'),

              const SizedBox(height: 8),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.edit_calendar_outlined),
                      label: Text(
                        _practice == null
                            ? 'Set practice time'
                            : _stamp(_practice!),
                      ),
                      onPressed: _busy ? null : _choosePractice,
                    ),
                  ),

                  if (_practice != null)
                    IconButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _practice = null;
                              _error = null;
                            }),
                      tooltip: 'Remove practice reminder',
                      icon: const Icon(Icons.close),
                    ),
                ],
              ),

              const SizedBox(height: 20),

              Text(
                'These one-time reminders are saved on this Android device. Signing out clears them.',
                style: theme.textTheme.bodySmall,
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 12),

              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),

              if (_permission != null)
                TextButton(
                  onPressed: _openSettings,
                  child: const Text('Open settings'),
                ),
            ],

            const SizedBox(height: 16),

            if (_loaded)
              FilledButton(
                onPressed: _busy ? null : _save,
                child: const Text('Save alarms'),
              ),
          ],
        ),
      ),
    );
  }
}