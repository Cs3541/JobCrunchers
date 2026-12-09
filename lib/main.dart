import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/auth_model.dart';
import 'models/calendar_event_store.dart';
import 'models/job_seeker_profile.dart';
import 'views/calendar_page.dart';
import 'views/profile_screen.dart';
import 'views/login.dart';

void main() => runApp(const MyApp());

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
      title: 'JobCrunchers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF315C9B),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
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
  static const _weekdayNames = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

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
        builder: (context) => CalendarPage(
          eventStore: widget.eventStore,
        ),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ProfileScreen(
          profileStore: widget.profileStore,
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

  Widget _logoutButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      shape: const CircleBorder(),
      color: colors.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: 'Log out',
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout),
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

              final hasEvents =
                  widget.eventStore.eventsFor(date).isNotEmpty;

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
                          color: isToday
                              ? colors.primary
                              : colors.outlineVariant,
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
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall,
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

  Widget _buildExpandedDayView(
    BuildContext context,
    DateTime date,
  ) {
    final colors = Theme.of(context).colorScheme;

    final events = widget.eventStore.eventsFor(date);

    return Padding(
      key: ValueKey(
        'expanded-home-day-${date.year}-${date.month}-${date.day}',
      ),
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
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: colors.onSurfaceVariant),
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

    final sunday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday % 7,
    );

    final week = List.generate(
      7,
      (index) => DateTime(
        sunday.year,
        sunday.month,
        sunday.day + index,
      ),
    );

    final isExpanded = _expandedDate != null;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final compact = height < 420;

            final weekHeight =
                (height * 0.25).clamp(138.0, 220.0);

            final expandedHeight =
                (height - 80).clamp(138.0, double.infinity);

            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: 64,
                  left: 0,
                  right: 0,
                  bottom: compact ? 0 : weekHeight + 16,
                  child: IgnorePointer(
                    ignoring: isExpanded && !compact,
                    child: const JobBrowser(),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  right: 8,
                  child: Row(
                    children: [
                      _profileButton(context),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'JobCrunchers',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (compact) ...[
                        _calendarButton(context),
                        const SizedBox(width: 8),
                      ],
                      _logoutButton(context),
                    ],
                  ),
                ),
                if (!compact)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        16,
                      ),
                      child: AnimatedContainer(
                        key: const Key('homeSection'),
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        width: double.infinity,
                        height: isExpanded
                            ? expandedHeight
                            : weekHeight,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerLow,
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                          child: isExpanded
                              ? _buildExpandedDayView(
                                  context,
                                  _expandedDate!,
                                )
                              : _buildWeekView(context, week, today),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class JobRecord {
  const JobRecord({
    required this.title,
    required this.country,
    required this.experience,
    required this.education,
    required this.salary,
    required this.risk,
    required this.riskCategory,
    required this.skill,
  });

  final String title;
  final String country;
  final String experience;
  final String education;
  final double salary;
  final double risk;
  final String riskCategory;
  final String skill;
}

class JobBrowser extends StatefulWidget {
  const JobBrowser({super.key});

  @override
  State<JobBrowser> createState() => _JobBrowserState();
}

class _JobBrowserState extends State<JobBrowser> {
  final _searchController = TextEditingController();

  List<JobRecord> _jobs = const [];

  String _query = '';
  String _country = 'All countries';
  String _risk = 'All risk levels';

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadJobs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadJobs() async {
    try {
      final csv = await rootBundle.loadString(
        'lib/Future of Jobs AI Dataset.csv',
      );

      final jobs = <JobRecord>[];

      for (final line in csv.split('\n').skip(1)) {
        if (line.trim().isEmpty) continue;

        final values = _splitCsvLine(line);

        if (values.length < 13) continue;

        jobs.add(
          JobRecord(
            title: values[0],
            country: values[1],
            experience: values[2],
            education: values[3],
            salary: double.tryParse(values[5]) ?? 0,
            risk: double.tryParse(values[6]) ?? 0,
            skill: values[7],
            riskCategory: values[12],
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        _jobs = jobs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = 'Could not load the job dataset.';
        _loading = false;
      });
    }
  }

  List<String> _splitCsvLine(String line) {
    final values = <String>[];
    final buffer = StringBuffer();

    var quoted = false;

    for (final char in line.split('')) {
      if (char == '"') {
        quoted = !quoted;
      } else if (char == ',' && !quoted) {
        values.add(buffer.toString().trim());
        buffer.clear();
      } else {
        buffer.write(char);
      }
    }

    values.add(buffer.toString().trim());

    return values;
  }

  List<JobRecord> get _filteredJobs {
    final query = _query.trim().toLowerCase();

    final filtered = _jobs.where((job) {
      final matchesQuery =
          query.isEmpty ||
          job.title.toLowerCase().contains(query) ||
          job.skill.toLowerCase().contains(query);

      final matchesCountry =
          _country == 'All countries' || job.country == _country;

      final matchesRisk =
          _risk == 'All risk levels' || job.riskCategory == _risk;

      return matchesQuery && matchesCountry && matchesRisk;
    }).toList()
      ..sort((a, b) => b.salary.compareTo(a.salary));

    return filtered;
  }

  List<String> get _countries {
    final countries = _jobs
        .map((job) => job.country)
        .toSet()
        .toList()
      ..sort();

    return ['All countries', ...countries];
  }

  String _compactCurrency(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }

    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }

    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _filteredJobs;

    final averageSalary = jobs.isEmpty
        ? 0.0
        : jobs.fold<double>(
              0,
              (sum, job) => sum + job.salary,
            ) /
            jobs.length;

    final averageRisk = jobs.isEmpty
        ? 0.0
        : jobs.fold<double>(
              0,
              (sum, job) => sum + job.risk,
            ) /
            jobs.length;

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF167D69),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final horizontal = compact ? 20.0 : 48.0;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    horizontal,
                    20,
                    horizontal,
                    24,
                  ),
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (!compact) ...[
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFF167D69),
                                borderRadius:
                                    BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.work_outline,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 10),
                          ],
                          const Expanded(
                            child: Text(
                              'Find work for the future',
                              style: TextStyle(
                                fontSize: 32,
                                height: 1.05,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (!compact)
                            Text(
                              '${_jobs.length} roles',
                              style: const TextStyle(
                                color: Color(0xFF69766F),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Compare salaries, skills, and AI risk across global roles.',
                        style: TextStyle(
                          fontSize: 15,
                          color: Color(0xFF69766F),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) =>
                            setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search job title or skill',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                          filled: true,
                          fillColor: const Color(0xFFF5F7F6),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(8),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _FilterDropdown(
                            value: _country,
                            items: _countries,
                            icon: Icons.public,
                            onChanged: (value) =>
                                setState(() => _country = value),
                          ),
                          _FilterDropdown(
                            value: _risk,
                            items: const [
                              'All risk levels',
                              'Low Risk',
                              'Medium Risk',
                              'High Risk',
                            ],
                            icon: Icons.shield_outlined,
                            onChanged: (value) =>
                                setState(() => _risk = value),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontal,
                  20,
                  horizontal,
                  40,
                ),
                sliver: _loading
                    ? const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      )
                    : _error != null
                    ? SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: Text(_error!)),
                      )
                    : SliverList.list(
                        children: [
                          LayoutBuilder(
                            builder: (context, metricConstraints) {
                              final metricWidth = compact
                                  ? (metricConstraints.maxWidth -
                                          12) /
                                      2
                                  : (metricConstraints.maxWidth -
                                          24) /
                                      3;

                              return Wrap(
                                spacing: 12,
                                runSpacing: 12,
                                children: [
                                  _MetricCard(
                                    width: metricWidth,
                                    label: 'Matching roles',
                                    value: jobs.length.toString(),
                                    icon: Icons.grid_view_rounded,
                                    color:
                                        const Color(0xFF167D69),
                                  ),
                                  _MetricCard(
                                    width: metricWidth,
                                    label: 'Avg. salary',
                                    value:
                                        '\$${_compactCurrency(averageSalary)}',
                                    icon: Icons.payments_outlined,
                                    color:
                                        const Color(0xFFB56A26),
                                  ),
                                  _MetricCard(
                                    width: metricWidth,
                                    label: 'Avg. AI risk',
                                    value:
                                        '${(averageRisk * 100).round()}%',
                                    icon:
                                        Icons.auto_awesome_outlined,
                                    color:
                                        const Color(0xFF4D5EAA),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 18),
                          Wrap(
                            alignment:
                                WrapAlignment.spaceBetween,
                            crossAxisAlignment:
                                WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${jobs.length} roles',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Text(
                                'Highest salary',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF69766F),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (jobs.isEmpty)
                            const _EmptyState()
                          else
                            for (final job in jobs.take(100))
                              _JobCard(job: job),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterDropdown extends StatelessWidget {
  const _FilterDropdown({
    required this.value,
    required this.items,
    required this.icon,
    required this.onChanged,
  });

  final String value;
  final List<String> items;
  final IconData icon;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      width: 225,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: value,
          icon: const Icon(
            Icons.keyboard_arrow_down,
            size: 18,
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(item),
                ),
              )
              .toList(),
          onChanged: (newValue) {
            if (newValue != null) onChanged(newValue);
          },
          selectedItemBuilder: (context) => items
              .map(
                (item) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 17,
                      color: const Color(0xFF69766F),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        item,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 96),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFE1E7E3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF69766F),
            ),
          ),
        ],
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job});

  final JobRecord job;

  @override
  Widget build(BuildContext context) {
    final riskColor = job.riskCategory == 'Low Risk'
        ? const Color(0xFF167D69)
        : job.riskCategory == 'High Risk'
        ? const Color(0xFFB44A3F)
        : const Color(0xFFB56A26);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFE1E7E3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _DetailChip(
                      icon: Icons.public,
                      label: job.country,
                    ),
                    _DetailChip(
                      icon: Icons.school_outlined,
                      label: job.education,
                    ),
                    _DetailChip(
                      icon: Icons.timeline,
                      label: job.experience,
                    ),
                    _DetailChip(
                      icon: Icons.code,
                      label: job.skill,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${job.salary.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: riskColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${(job.risk * 100).round()}% risk',
                  style: TextStyle(
                    fontSize: 11,
                    color: riskColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: const Color(0xFF69766F),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF69766F),
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: const Color(0xFFE1E7E3),
        ),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.search_off,
            size: 32,
            color: Color(0xFF69766F),
          ),
          SizedBox(height: 10),
          Text(
            'No roles match these filters',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}