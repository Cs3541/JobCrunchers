import 'package:flutter/material.dart';

import '../models/calendar_event_store.dart';
import '../services/interview_alarms.dart';
import 'alarm_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({
    super.key,
    required this.eventStore,
  });

  final CalendarEventStore eventStore;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _weekdayNames = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  DateTime _displayedMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
  );

  DateTime? _expandedDate;

  @override
  void initState() {
    super.initState();
    widget.eventStore.addListener(_eventsChanged);
  }

  @override
  void didUpdateWidget(covariant CalendarPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.eventStore != widget.eventStore) {
      oldWidget.eventStore.removeListener(_eventsChanged);
      widget.eventStore.addListener(_eventsChanged);
    }
  }

  @override
  void dispose() {
    widget.eventStore.removeListener(_eventsChanged);
    super.dispose();
  }

  void _eventsChanged() {
    if (mounted) setState(() {});
  }

  List<DateTime> get _calendarDays {
    final firstOfMonth = DateTime(
      _displayedMonth.year,
      _displayedMonth.month,
    );

    final leadingDays = firstOfMonth.weekday % 7;

    return List.generate(
      42,
      (index) => DateTime(
        _displayedMonth.year,
        _displayedMonth.month,
        index - leadingDays + 1,
      ),
    );
  }

  void _changeMonth(int offset) {
    setState(() {
      _displayedMonth = DateTime(
        _displayedMonth.year,
        _displayedMonth.month + offset,
      );
    });
  }

  Future<void> _openAlarms(
    DateTime date,
    CalendarEvent event,
  ) async {
    final start = DateTime(
      date.year,
      date.month,
      date.day,
      event.time.hour,
      event.time.minute,
    );

    if (!start.isAfter(DateTime.now()) || event.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select an upcoming event to set alarms.'),
        ),
      );
      return;
    }

    final message = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => AlarmPage(
          event: event,
          start: start,
        ),
      ),
    );

    if (message != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _pickInterview() async {
    final items = widget.eventStore.upcoming();

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Select a day and add a future interview first.',
          ),
        ),
      );
      return;
    }

    final index = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: items.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Text(
                  'Choose an interview',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              );
            }

            final item = items[i - 1];

            return ListTile(
              leading: const Icon(Icons.alarm_add),
              title: Text(item.event.description),
              subtitle: Text(
                '${MaterialLocalizations.of(context).formatMediumDate(item.start)} · '
                '${item.event.time.format(context)}',
              ),
              onTap: () => Navigator.pop(context, i - 1),
            );
          },
        ),
      ),
    );

    if (index != null && mounted) {
      await _openAlarms(
        items[index].start,
        items[index].event,
      );
    }
  }

  Future<void> _addEvent(DateTime date) async {
    final event = await showDialog<CalendarEvent>(
      context: context,
      builder: (context) => _AddEventDialog(
        title:
            '${_monthNames[date.month - 1]} ${date.day}, ${date.year}',
      ),
    );

    if (event == null || !mounted) {
      return;
    }

    try {
      await widget.eventStore.add(date, event);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save event: $error'),
          ),
        );
      }
      return;
    }

    if (mounted) setState(() {});
  }

  Future<void> _removeEvent(
    DateTime date,
    CalendarEvent event,
  ) async {
    try {
      await widget.eventStore.remove(date, event);

      if (event.id != null) {
        try {
          await InterviewAlarms.cancel(id: event.id);
        } catch (_) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Event removed. Could not clear its alarms.',
              ),
            ),
          );
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not remove event: $error'),
          ),
        );
      }
      return;
    }

    if (mounted) setState(() {});
  }

  Widget _buildMonthView(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      key: const ValueKey('calendar-month'),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),

              Expanded(
                child: Text(
                  '${_monthNames[_displayedMonth.month - 1]} '
                  '${_displayedMonth.year}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),

              IconButton(
                tooltip: 'Next month',
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),

          Row(
            children: _weekdayNames
                .map(
                  (name) => Expanded(
                    child: Center(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: GridView.builder(
              itemCount: _calendarDays.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 4,
                mainAxisSpacing: 4,
                childAspectRatio: 0.75,
              ),
              itemBuilder: (context, index) {
                final date = _calendarDays[index];

                final isCurrentMonth =
                    date.year == _displayedMonth.year &&
                    date.month == _displayedMonth.month;

                final dateKey = DateUtils.dateOnly(date);

                final events = widget.eventStore.eventsFor(dateKey);

                final preview = events.isEmpty
                    ? null
                    : '${events.first.time.format(context)}: '
                          '${events.first.description}';

                return InkWell(
                  key: ValueKey(
                    'calendar-day-${date.year}-${date.month}-${date.day}',
                  ),
                  borderRadius: BorderRadius.circular(8),
                  onTap: isCurrentMonth
                      ? () => setState(() => _expandedDate = dateKey)
                      : null,
                  child: Semantics(
                    button: isCurrentMonth,
                    label:
                        '${_monthNames[date.month - 1]} ${date.day}'
                        '${preview == null ? '' : ', $preview'}',
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLow,
                        border: Border.all(
                          color: colors.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 4,
                            left: 5,
                            child: Text(
                              '${date.day}',
                              style: TextStyle(
                                color: isCurrentMonth
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                              ),
                            ),
                          ),

                          if (isCurrentMonth)
                            Positioned(
                              top: 1,
                              right: 1,
                              child: Icon(
                                events.isEmpty
                                    ? Icons.add
                                    : Icons.event_note_outlined,
                                size: 15,
                                color: colors.primary,
                              ),
                            ),

                          if (preview != null)
                            Positioned(
                              top: 24,
                              left: 5,
                              right: 4,
                              child: Text(
                                events.length == 1
                                    ? preview
                                    : '$preview\n+${events.length - 1} more',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedDayView(
    BuildContext context,
    DateTime date,
  ) {
    final colors = Theme.of(context).colorScheme;
    final dateKey = DateUtils.dateOnly(date);
    final events = widget.eventStore.eventsFor(dateKey);

    return Padding(
      key: ValueKey(
        'expanded-day-${date.year}-${date.month}-${date.day}',
      ),
      padding: const EdgeInsets.all(12),
      child: Container(
        key: const Key('expandedDay'),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border.all(
            color: colors.outlineVariant,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to month',
                    onPressed: () => setState(
                      () => _expandedDate = null,
                    ),
                    icon: const Icon(Icons.arrow_back),
                  ),

                  Text(
                    '${date.day}',
                    style: Theme.of(context)
                        .textTheme
                        .displaySmall
                        ?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      '${_weekdayNames[date.weekday % 7]}, '
                      '${_monthNames[date.month - 1]} ${date.year}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),

              const Divider(),

              Expanded(
                child: events.isEmpty
                    ? const Center(
                        child: Text('No events yet. Add one below.'),
                      )
                    : ListView.separated(
                        itemCount: events.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final event = events[index];

                          return Card(
                            child: ListTile(
                              title: Text(
                                '${event.time.format(context)}: '
                                '${event.description}',
                              ),

                              leading: IconButton(
                                tooltip: 'Set alarms',
                                icon: const Icon(Icons.alarm_add),
                                onPressed: () => _openAlarms(
                                  date,
                                  event,
                                ),
                              ),

                              trailing: IconButton(
                                tooltip: 'Remove event',
                                onPressed: () => _removeEvent(
                                  date,
                                  event,
                                ),
                                icon: const Icon(
                                  Icons.delete_outline,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: () => _addEvent(date),
                icon: const Icon(Icons.add),
                label: const Text('Add event'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final syncError = widget.eventStore.syncError;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          IconButton(
            tooltip: 'Interview alarms',
            onPressed: _pickInterview,
            icon: const Icon(Icons.alarm),
          ),
        ],
      ),
      body: Column(
        children: [
          if (syncError != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.errorContainer,
              child: Text(
                'Calendar sync failed: $syncError',
                style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onErrorContainer,
                ),
              ),
            ),

          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(
                    scale: animation,
                    child: child,
                  ),
              child: _expandedDate == null
                  ? _buildMonthView(context)
                  : _buildExpandedDayView(
                      context,
                      _expandedDate!,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddEventDialog extends StatefulWidget {
  const _AddEventDialog({
    required this.title,
  });

  final String title;

  @override
  State<_AddEventDialog> createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<_AddEventDialog> {
  final _descriptionController = TextEditingController();

  TimeOfDay _eventTime = TimeOfDay.now();

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final selectedTime = await showTimePicker(
                context: context,
                initialTime: _eventTime,
              );

              if (selectedTime != null && mounted) {
                setState(() => _eventTime = selectedTime);
              }
            },
            icon: const Icon(Icons.access_time),
            label: Text(_eventTime.format(context)),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _descriptionController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'For example, Interview',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: _descriptionController.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(
                  CalendarEvent(
                    time: _eventTime,
                    description: _descriptionController.text.trim(),
                  ),
                ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}