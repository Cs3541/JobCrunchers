import 'package:flutter/material.dart';

import 'models/calendar_event_store.dart';
import 'models/job_seeker_profile.dart';
import 'views/calendar_page.dart';
import 'views/profile_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final CalendarEventStore _eventStore = CalendarEventStore();
  final JobSeekerProfileStore _profileStore = JobSeekerProfileStore();
  final ValueNotifier<bool> _isDarkMode = ValueNotifier(false);

  @override
  void dispose() {
    _eventStore.dispose();
    _profileStore.dispose();
    _isDarkMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _isDarkMode,
      builder: (context, isDarkMode, child) => MaterialApp(
        title: 'Job Crunchers',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C9B)),
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF315C9B),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
        home: HomePage(
          eventStore: _eventStore,
          profileStore: _profileStore,
          isDarkMode: _isDarkMode,
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.eventStore,
    required this.profileStore,
    required this.isDarkMode,
  });

  final CalendarEventStore eventStore;
  final JobSeekerProfileStore profileStore;
  final ValueNotifier<bool> isDarkMode;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _weekdayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  DateTime? _expandedDate;

  @override
  void initState() {
    super.initState();
    widget.eventStore.addListener(_eventsChanged);
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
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
    if (mounted) {
      setState(() {});
    }
  }

  void _openCalendar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => CalendarPage(eventStore: widget.eventStore),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ProfileScreen(
          profileStore: widget.profileStore,
          isDarkMode: widget.isDarkMode,
        ),
      ),
    );
  }

  void _expandDay(DateTime date) {
    setState(() {
      _expandedDate = DateUtils.dateOnly(date);
    });
  }

  Widget _calendarButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      shape: const CircleBorder(),
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: 'Calendar',
        onPressed: _openCalendar,
        icon: const Icon(Icons.calendar_month),
      ),
    );
  }

  Widget _profileButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      shape: const CircleBorder(),
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: 'Profile',
        onPressed: _openProfile,
        icon: const Icon(Icons.person_outline),
      ),
    );
  }

  Widget _buildWeekView(
    BuildContext context,
    List<DateTime> week,
    DateTime today,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      key: const ValueKey('home-week'),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'This week',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              _calendarButton(context),
            ],
          ),
          Row(
            children: week.map((date) {
              final isToday = DateUtils.isSameDay(date, today);
              final hasEvents = widget.eventStore.eventsFor(date).isNotEmpty;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    key: ValueKey(
                      'home-day-${date.year}-${date.month}-${date.day}',
                    ),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _expandDay(date),
                    child: Container(
                      height: 64,
                      decoration: BoxDecoration(
                        color: isToday
                            ? colors.primaryContainer
                            : hasEvents
                                ? colors.secondaryContainer
                                : colors.surface,
                        border: Border.all(
                          color: isToday ? colors.primary : colors.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 3,
                            left: 4,
                            child: Text(
                              '${date.day}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    color: isToday
                                        ? colors.onPrimaryContainer
                                        : colors.onSurface,
                                    fontWeight: isToday
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                            ),
                          ),
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 3),
                              child: Text(
                                _weekdayNames[date.weekday % 7],
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                          ),
                          if (hasEvents)
                            Positioned(
                              top: 5,
                              right: 4,
                              child: Icon(
                                Icons.event,
                                size: 12,
                                color: colors.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedDayView(BuildContext context, DateTime date) {
    final colors = Theme.of(context).colorScheme;
    final events = widget.eventStore.eventsFor(date);

    return Padding(
      key: ValueKey('expanded-home-day-${date.year}-${date.month}-${date.day}'),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Back to week',
                onPressed: () => setState(() => _expandedDate = null),
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                child: Text(
                  '${_weekdayNames[date.weekday % 7]}, '
                  '${date.month}/${date.day}/${date.year}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              _calendarButton(context),
            ],
          ),
          const Divider(),
          Expanded(
            child: events.isEmpty
                ? Center(
                    child: Text(
                      'No events for this day.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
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
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final sunday = today.subtract(Duration(days: today.weekday % 7));
    final week = List.generate(
      7,
      (index) => sunday.add(Duration(days: index)),
    );
    final isExpanded = _expandedDate != null;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  key: const Key('homeSection'),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: double.infinity,
                  height: constraints.maxHeight * (isExpanded ? 0.88 : 0.30),
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: isExpanded
                        ? _buildExpandedDayView(context, _expandedDate!)
                        : _buildWeekView(context, week, today),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: _profileButton(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
