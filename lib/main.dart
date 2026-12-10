import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:job_crunchers/database/database.dart';

import 'models/auth_model.dart';
import 'models/calendar_event_store.dart';
import 'models/job_seeker_profile.dart';
import 'views/calendar_page.dart';
import 'views/login.dart';
import 'views/profile_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.auth = const AuthModel()});

  final AuthModel auth;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  CalendarEventStore _eventStore = CalendarEventStore();
  JobSeekerProfileStore _profileStore = JobSeekerProfileStore();

  bool _entered = false;

  void _enter() => setState(() => _entered = true);

  // Return to the login screen and start the next session with empty data.
  void _logout() {
    final oldEventStore = _eventStore;
    final oldProfileStore = _profileStore;

    setState(() {
      _entered = false;
      _eventStore = CalendarEventStore();
      _profileStore = JobSeekerProfileStore();
    });

    // Dispose the old stores after HomePage has left the tree
    // and removed its listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldEventStore.dispose();
      oldProfileStore.dispose();
    });
  }

  @override
  void dispose() {
    _eventStore.dispose();
    _profileStore.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      
      title: 'Job Crunchers',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C9B)),
        useMaterial3: true,
      ),
      home: !_entered
          ? LoginScreen(
              auth: widget.auth,
              onLogin: (_) => _enter(),
              onGuest: _enter,
            )
          : HomePage(
              eventStore: _eventStore,
              profileStore: _profileStore,
              onLogout: _logout,
            ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.eventStore,
    required this.profileStore,
    required this.onLogout,
  });

  final CalendarEventStore eventStore;
  final JobSeekerProfileStore profileStore;
  final VoidCallback onLogout;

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
        builder: (context) => ProfileScreen(profileStore: widget.profileStore),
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

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'Calendar events and profile details from this session will be cleared.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    widget.onLogout();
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
                    .titleSmall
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
                      height: 54,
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
                              style: TextStyle(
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
                                style: Theme.of(context).textTheme.labelSmall,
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

  Future<void> readUsers(Database db) async {
  // 1. Run the query (returns a List of Maps)
  final List<Map<String, Object?>> rows = await db.query('job_title');
  ListView.builder(
    itemCount: rows.length,
    itemBuilder: (context, index) {
      final row = rows[index];
      return ListTile(
        title: Text(row['name'] as String),
        subtitle: Text(row['country'] as String? ?? ''),
      );
    },
  );
}

  Widget searchBar(BuildContext context) {
    return SizedBox(
      width: 400,
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search items',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainer,
        ),
        onSubmitted: (keyword) async {
          final db = await AppDatabase.instance;  
          final results = await searchItems(db, keyword);
          if (!mounted) return;
          // Handle the search results (e.g., display them in a dialog or navigate to a results page)
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Search Results'),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final item = results[index];
                    return ListTile(
                      title: Text(item['name']),
                      subtitle: Text(item['description'] ?? ''),
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<List<Map<String, dynamic>>> searchItems(Database db, String keyword) async {
  // Searches the 'items' table where 'name' contains the keyword
  final List<Map<String, dynamic>> results = await db.query(
    'items',
    where: 'name LIKE ?',
    whereArgs: ['%$keyword%'],
  );

  return results;
  }

  Widget endDrawerButton(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      onSelected: (value) {
        switch (value) {
          case 'profile':
            _openProfile();
            break;
          case 'logout':
            _confirmLogout();
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'profile',
          child: Text('Profile'),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Text('Log out'),
        ),
      ],
      icon: const Icon(Icons.more_vert),
    );
  }

  
  @override
  Widget build(BuildContext context){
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
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Job Crunchers',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      searchBar(context),
                      const SizedBox(width: 200),
                      endDrawerButton(context),
                      const SizedBox(width: 8),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.center,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: FutureBuilder<Database>(
                    future: AppDatabase.instance,
                    builder: (context, dbSnapshot) {
                      if (dbSnapshot.connectionState == ConnectionState.waiting) {
                        return const CircularProgressIndicator();
                      }

                      if (dbSnapshot.hasError) {
                        return Text('Database error: ${dbSnapshot.error}');
                      }

                      if (!dbSnapshot.hasData) {
                        return const Text('Database unavailable');
                      }

                      final db = dbSnapshot.data!;

                      return FutureBuilder<List<Map<String, Object?>>>(
                        future: db.query('job_title'),
                        builder: (context, usersSnapshot) {
                          if (usersSnapshot.connectionState == ConnectionState.waiting) {
                            return const CircularProgressIndicator();
                          }

                          if (!usersSnapshot.hasData) {
                            return const Text('No users found');
                          }

                          final rows = usersSnapshot.data!;

                          return ListView.builder(
                            itemCount: rows.length,
                            itemBuilder: (context, index) {
                              final row = rows[index];
                              return ListTile(
                                title: Text(row['name'] as String),
                                subtitle: Text(row['country'] as String? ?? ''),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  key: const Key('homeSection'),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: double.infinity,
                  height: constraints.maxHeight * (isExpanded ? 0.88 : 0.25),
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
            ],
          ),
        ),
      ),
    );
  }
}