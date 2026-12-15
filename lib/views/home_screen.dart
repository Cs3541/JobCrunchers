import 'package:flutter/material.dart';

import '../models/calendar_event_store.dart';
import '../models/auth_model.dart';
import '../models/job.dart';
import '../models/job_seeker_profile.dart';
import '../models/salary.dart';
import 'calendar_page.dart';
import 'profile_screen.dart';
import '../views/jobs_info_page.dart';
import '../models/favorites_store.dart';

enum _SearchFilterMode { all, title, city }
enum _SortMetric { salary, aiRisk }
enum _SortDirection { ascending, descending }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.eventStore,
    required this.profileStore,
    required this.auth,
    required this.onLogout,
    required this.onToggleDarkMode,
    this.loadJobs = Job.fetchAllJobs,
    this.loadSalaries = Salary.fetchAllSalaries,
    this.loadSkills = Job.fetchAvailablePrimarySkills,
  });

  final CalendarEventStore eventStore;
  final JobSeekerProfileStore profileStore;
  final AuthModel auth;
  final Future<void> Function() onLogout;
  final VoidCallback onToggleDarkMode;
  final Future<List<Job>> Function() loadJobs;
  final Future<List<Salary>> Function() loadSalaries;
  final Future<List<String>> Function() loadSkills;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _collapsedWeekHeight = 140.0;
  static const _weekdayNames = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _newSkillController = TextEditingController();

  DateTime? _expandedDate;
  Object? _lastEventSyncError;
  String _activeSearchKeyword = '';
  _SearchFilterMode _searchFilterMode = _SearchFilterMode.all;
  _SortMetric _sortMetric = _SortMetric.salary;
  _SortDirection _sortDirection = _SortDirection.descending;
  late Future<List<dynamic>> _resultsFuture;
  List<String> _availableSkills = <String>[];
  final Set<String> _selectedSkills = <String>{};
  final Set<String> _deletedSkills = <String>{};
  final FavoritesStore _favorites = FavoritesStore();

  Future<void> _loadSkillsFromDb() async {
    final dbSkills = await widget.loadSkills();
    final merged = <String>{
      ...dbSkills.where((s) => !_deletedSkills.contains(s)),
      //..._renamedSkills.values.where((s) => !_deletedSkills.contains(s)),
    };
    if (!mounted) return;
    setState(() {
      _availableSkills = merged.toList()..sort();
    });
  }

  void _openJobsInformation() {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => JobsInformationPage(
        favorites: _favorites,
      ),
    ),
  );
}

  void _addCustomSkill(String input) {
    final skill = input.trim();
    if (skill.isEmpty) return;

    _deletedSkills.removeWhere((d) => d.toLowerCase() == skill.toLowerCase());
    final alreadyExists = _availableSkills.any(
      (s) => s.toLowerCase() == skill.toLowerCase(),
    );
    final canonicalSkill = _availableSkills.firstWhere(
      (s) => s.toLowerCase() == skill.toLowerCase(),
      orElse: () => skill,
    );

    setState(() {
      if (!alreadyExists) {
        _availableSkills = [..._availableSkills, skill]
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      }
      _selectedSkills.add(canonicalSkill);
      _newSkillController.clear();
      _resultsFuture = _fetchFilteredItems();
    });
  }

  void _deleteSkill(String skill) {
    setState(() {
      _deletedSkills.add(skill.toLowerCase());
      _selectedSkills.remove(skill);
      _availableSkills.remove(skill);
      _resultsFuture = _fetchFilteredItems();
    });
  }

  @override
  void initState() {
    super.initState();
    _resultsFuture = _fetchFilteredItems();
    _loadSkillsFromDb();
    widget.eventStore.addListener(_eventsChanged);
    _favorites.initialize();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadJobs != widget.loadJobs) {
      _resultsFuture = _fetchFilteredItems();
    }
    if (oldWidget.eventStore != widget.eventStore) {
      oldWidget.eventStore.removeListener(_eventsChanged);
      widget.eventStore.addListener(_eventsChanged);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _newSkillController.dispose();
    widget.eventStore.removeListener(_eventsChanged);
    super.dispose();
    _favorites.dispose();
  }

  void _refreshResults() {
    setState(() {
      _resultsFuture = _fetchFilteredItems();
    });
  }

  void _eventsChanged() {
    if (mounted) {
      final error = widget.eventStore.syncError;
      if (error != null && error != _lastEventSyncError) {
        _lastEventSyncError = error;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Calendar sync failed: $error')));
      } else if (error == null) {
        _lastEventSyncError = null;
      }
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
          auth: widget.auth,
          onToggleDarkMode: widget.onToggleDarkMode,
        ),
      ),
    );
  }

  void _expandDay(DateTime date) {
    setState(() {
      _expandedDate = DateUtils.dateOnly(date);
    });
  }

  String? _rawLocation(dynamic item) {
    if (item is Salary) {
      final city = item.city?.trim();
      if (city != null && city.isNotEmpty) return city;
      final loc = item.location?.trim();
      return (loc == null || loc.isEmpty) ? null : loc;
    }
    if (item is Job) {
      final country = item.country.trim();
      return country.isEmpty ? null : country;
    }
    return null;
  }

  double? _salarySortValue(dynamic item) {
    if (item is Salary) {
      return _parseSalary(item.salaryMax) ?? _parseSalary(item.salaryMin);
    }
    if (item is Job) {
      return _parseSalary(item.salary);
    }
    return null;
  }

  List<String> _querySkillFilters() => _selectedSkills.toList();

  double? _parseSalary(dynamic value) {
    if (value == null) return null;
    if (value is num) {
      return value.isFinite && value > 0 ? value.toDouble() : null;
    }
    if (value is String) {
      final cleaned = value.replaceAll(RegExp(r'[^0-9.]'), '');
      if (cleaned.isEmpty) return null;
      final parsed = double.tryParse(cleaned);
      return (parsed != null && parsed.isFinite && parsed > 0) ? parsed : null;
    }
    return null;
  }

  Future<List<dynamic>> _fetchFilteredItems() async {
    final trimmed = _activeSearchKeyword.trim();

    if (_sortMetric == _SortMetric.aiRisk) {
      final ascending = _sortDirection == _SortDirection.ascending;
      List<Job> jobs = await Job.searchByTitleOrCountryOrderedByAiRisk(
        trimmed,
        ascending: ascending,
      );

      if (_selectedSkills.isNotEmpty) {
        final skillJobs = await Job.searchBySkills(_querySkillFilters());
        final allowedIds = skillJobs.map((j) => j.id).toSet();
        jobs = jobs.where((j) => allowedIds.contains(j.id)).toList();
      }

      final filteredJobs = jobs.where((j) => _rawLocation(j) != null).toList()
        ..sort((a, b) => ascending
            ? a.aiRiskScore.compareTo(b.aiRiskScore)
            : b.aiRiskScore.compareTo(a.aiRiskScore));

      return filteredJobs;
    }

    late List<Job> jobs;
    late final List<Salary> salaries;

    if (trimmed.isEmpty) {
      jobs = await widget.loadJobs();
      salaries = await widget.loadSalaries();
    } else if (_searchFilterMode == _SearchFilterMode.city) {
      jobs = await Job.searchByCountry(trimmed);
      salaries = await Salary.searchByCity(trimmed);
    } else if (_searchFilterMode == _SearchFilterMode.title) {
      jobs = await Job.searchByTitle(trimmed);
      salaries = await Salary.searchByCompanyAndJobTitle('', trimmed);
    } else {
      jobs = await Job.searchByTitleOrCountry(trimmed);
      salaries = await Salary.searchByJobTitleOrCity(trimmed);
    }

    if (_selectedSkills.isNotEmpty) {
      final skillJobs = await Job.searchBySkills(_querySkillFilters());
      final allowedIds = skillJobs.map((j) => j.id).toSet();
      jobs = jobs.where((j) => allowedIds.contains(j.id)).toList();
    }

    final combined = <dynamic>[
      ...salaries.where((s) => _rawLocation(s) != null),
      ...jobs.where((j) => _rawLocation(j) != null),
    ];

    combined.sort((a, b) {
      final aSal = _salarySortValue(a);
      final bSal = _salarySortValue(b);

      if (aSal == null && bSal == null) return 0;
      if (aSal == null) return 1;
      if (bSal == null) return -1;

      return _sortDirection == _SortDirection.descending
          ? bSal.compareTo(aSal)
          : aSal.compareTo(bSal);
    });

    return combined;
  }

  Widget _resultTile(dynamic item) {
    final place = _rawLocation(item);
    if (place == null) return const SizedBox.shrink();

    final salaryVal = _salarySortValue(item);
    final salaryLabel =
        salaryVal == null ? 'Salary not listed' : '\$${salaryVal.round()}';

    if (item is Job) {
      final isAiRiskSort = _sortMetric == _SortMetric.aiRisk;
      final aiRiskLabel = 'AI Risk: ${item.aiRiskScore.toStringAsFixed(1)}';
      final trailingPrimary = isAiRiskSort ? aiRiskLabel : salaryLabel;
      final trailingSecondary = isAiRiskSort ? salaryLabel : aiRiskLabel;

      return ListTile(
        key: ValueKey('job-${item.id}'),
        onTap: () => _scheduleInterview(item.jobTitle),
        title: Text(item.jobTitle),
        subtitle: Text(
          '$place · ${item.primarySkill} (Demand ${item.skillDemandScore}) · ${item.experienceLevel}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  trailingPrimary,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Text(
                  trailingSecondary,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Schedule interview for ${item.jobTitle}',
              onPressed: () => _scheduleInterview(item.jobTitle),
              icon: const Icon(Icons.event_available_outlined),
            ),
            IconButton(
              tooltip: _favorites.isAiJobFavorite(item.id)
                  ? 'Remove favorite'
                  : 'Save favorite',
              onPressed: () async {
                await _favorites.toggleAiJob(item.id);
                if (mounted) setState(() {});
              },
              icon: Icon(
                _favorites.isAiJobFavorite(item.id)
                    ? Icons.star
                    : Icons.star_border,
                color: _favorites.isAiJobFavorite(item.id)
                    ? Colors.amber
                    : null,
              ),
            ),
          ],
        ),
      );
    }

    if (item is Salary) {
      return ListTile(
        key: ValueKey('salary-${item.id}'),
        onTap: () => _scheduleInterview(item.jobTitle),
        title: Text(item.jobTitle),
        subtitle: Text('$place · ${item.company}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(salaryLabel),
          IconButton(
            tooltip: 'Schedule interview for ${item.jobTitle}',
            onPressed: () => _scheduleInterview(item.jobTitle),
            icon: const Icon(Icons.event_available_outlined),
          ),
            IconButton(
            tooltip: _favorites.isSalaryJobFavorite(item.id)
                ? 'Remove favorite'
                : 'Save favorite',
              icon: Icon(
                _favorites.isSalaryJobFavorite(item.id)
                    ? Icons.star
                    : Icons.star_border,
                color: _favorites.isSalaryJobFavorite(item.id)
                    ? Colors.amber
                    : null,
              ),
              onPressed: () async {
                await _favorites.toggleSalaryJob(item.id);
                if (mounted) {
                  setState(() {});
                }
              },
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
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

    try {
      await widget.onLogout();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not log out: $error')));
      }
    }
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
                style: Theme.of(context).textTheme.titleSmall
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
                  '${_weekdayNames[date.weekday % 7]}, ' '${date.month}/${date.day}/${date.year}',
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
                      style: Theme.of(context).textTheme.bodyLarge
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

  Future<void> _scheduleInterview(String jobTitle) async {
    final interviewAt = await showDialog<DateTime>(
      context: context,
      builder: (context) => _ScheduleInterviewDialog(jobTitle: jobTitle),
    );
    if (interviewAt == null || !mounted) return;

    final date = DateUtils.dateOnly(interviewAt);
    final time = TimeOfDay.fromDateTime(interviewAt);
    try {
      await widget.eventStore.add(
        date,
        CalendarEvent(
          time: time,
          description: 'Interview: $jobTitle',
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not schedule interview: $error')),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Interview scheduled for ${date.month}/${date.day}/${date.year} '
            'at ${time.format(context)}.',
          ),
        ),
      );
    }
  }

  Widget _filterAndSortControls(BuildContext context) {
    final isAscending = _sortDirection == _SortDirection.ascending;
    final metricLabel =
        _sortMetric == _SortMetric.aiRisk ? 'AI Risk' : 'Salary';
    final scopeIcon = switch (_searchFilterMode) {
      _SearchFilterMode.all => Icons.filter_list,
      _SearchFilterMode.title => Icons.work_outline,
      _SearchFilterMode.city => Icons.location_city,
    };

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PopupMenuButton<_SearchFilterMode>(
          tooltip: 'Filter by title or city',
          initialValue: _searchFilterMode,
          icon: Icon(scopeIcon),
          onSelected: (mode) {
            setState(() => _searchFilterMode = mode);
            _refreshResults();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _SearchFilterMode.all,
              child: Text('Title or city'),
            ),
            PopupMenuItem(
              value: _SearchFilterMode.title,
              child: Text('Title only'),
            ),
            PopupMenuItem(
              value: _SearchFilterMode.city,
              child: Text('City only'),
            ),
          ],
        ),
        const SizedBox(width: 4),
        PopupMenuButton<_SortMetric>(
          tooltip: 'Sort metric',
          initialValue: _sortMetric,
          onSelected: (metric) {
            setState(() => _sortMetric = metric);
            _refreshResults();
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _SortMetric.salary,
              child: Text('Sort by Salary'),
            ),
            PopupMenuItem(
              value: _SortMetric.aiRisk,
              child: Text('Sort by AI Risk'),
            ),
          ],
          child: Chip(
            label: Text(metricLabel),
          ),
        ),
        const SizedBox(width: 4),
        IconButton.filledTonal(
          tooltip: isAscending
              ? 'Sorting $metricLabel: Ascending (Low → High)'
              : 'Sorting $metricLabel: Descending (High → Low)',
          onPressed: () {
            setState(() {
              _sortDirection = isAscending
                  ? _SortDirection.descending
                  : _SortDirection.ascending;
            });
            _refreshResults();
          },
          icon: Icon(
            isAscending ? Icons.arrow_upward : Icons.arrow_downward,
          ),
        ),
      ],
    );
  }

  Widget searchBar(BuildContext context, {double? width}) {
    final hint = switch (_searchFilterMode) {
      _SearchFilterMode.all => 'Search job titles or cities',
      _SearchFilterMode.title => 'Search job titles',
      _SearchFilterMode.city => 'Search by city',
    };

    return SizedBox(
      width: width,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: hint,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainer,
              ),
              onSubmitted: (keyword) {
                setState(() => _activeSearchKeyword = keyword.trim());
                _refreshResults();
              },
            ),
          ),
          const SizedBox(width: 6),
          _filterAndSortControls(context),
        ],
      ),
    );
  }

  Widget endDrawerButton(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Menu',
      onSelected: (value) {
        switch (value) {
          case 'jobs':
            _openJobsInformation();
            break;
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
          value: 'jobs',
          child: Row(
            children: [
              Icon(Icons.work_outline),
              SizedBox(width: 10),
              Text('Jobs Information'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.person_outline),
              SizedBox(width: 10),
              Text('Profile'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout),
              SizedBox(width: 10),
              Text('Log out'),
            ],
          ),
        ),
      ],
      icon: const Icon(Icons.more_vert),
    );
  } 

  Widget _skillFilterPanel(BuildContext context) {
    final demandBySkill = <String, int>{};

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Skills & Demand',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const Spacer(),
              if (_selectedSkills.isNotEmpty)
                TextButton(
                  onPressed: () {
                    setState(() => _selectedSkills.clear());
                    _refreshResults();
                  },
                  child: const Text('Clear selection'),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _newSkillController,
                  decoration: const InputDecoration(
                    hintText: 'Add a custom skill to compare or filter',
                    isDense: true,
                  ),
                  onSubmitted: _addCustomSkill,
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: () => _addCustomSkill(_newSkillController.text),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_availableSkills.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _availableSkills.map((skill) {
                  final isSelected = _selectedSkills.contains(skill);
                  final demandScore = demandBySkill[skill];
                  final chipLabel =
                      demandScore != null ? '$skill · $demandScore' : skill;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InputChip(
                      selected: isSelected,
                      label: Text(chipLabel),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedSkills.add(skill);
                          } else {
                            _selectedSkills.remove(skill);
                          }
                        });
                        _refreshResults();
                      },
                      onDeleted: () => _deleteSkill(skill),
                      deleteIcon: const Icon(Icons.close, size: 16),
                      deleteButtonTooltipMessage: 'Delete $skill',
                    ),
                  );
                }).toList(),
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
    final week = List.generate(7, (index) => sunday.add(Duration(days: index)));
    final isExpanded = _expandedDate != null;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            fit: StackFit.expand,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Material(
                    color: Theme.of(context).colorScheme.surface,
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: LayoutBuilder(
                        builder: (context, headerConstraints) {
                          if (headerConstraints.maxWidth < 640) {
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Job Crunchers',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                    ),
                                    endDrawerButton(context),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                searchBar(
                                  context,
                                  width: headerConstraints.maxWidth,
                                ),
                              ],
                            );
                          }

                          return Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Job Crunchers',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              Expanded(child: searchBar(context)),
                              const SizedBox(width: 24),
                              endDrawerButton(context),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  _skillFilterPanel(context),
                  Expanded(
                    child: Padding(
                      key: const Key('homeJobList'),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: FutureBuilder<List<dynamic>>(
                        future: _resultsFuture,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          if (snapshot.hasError) {
                            return Text('Database error: ${snapshot.error}');
                          }

                          final items = snapshot.data ?? const <dynamic>[];
                          if (items.isEmpty) {
                            return const Text(
                              'No matching jobs or salaries found',
                            );
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.only(
                              bottom: _collapsedWeekHeight + 16,
                            ),
                            itemCount: items.length,
                            itemBuilder: (context, index) =>
                                _resultTile(items[index]),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  key: const Key('homeSection'),
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  width: double.infinity,
                  height: isExpanded
                      ? constraints.maxHeight * 0.88
                      : _collapsedWeekHeight,
                  margin: EdgeInsets.fromLTRB(16, 0, 16, isExpanded ? 16 : 0),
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
class _ScheduleInterviewDialog extends StatefulWidget {
  const _ScheduleInterviewDialog({required this.jobTitle});

  final String jobTitle;

  @override
  State<_ScheduleInterviewDialog> createState() =>
      _ScheduleInterviewDialogState();
}

class _ScheduleInterviewDialogState extends State<_ScheduleInterviewDialog> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _time = TimeOfDay.now();

  Future<void> _selectDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: today,
      lastDate: DateTime(today.year + 10),
    );
    if (selected != null && mounted) {
      setState(() => _date = DateUtils.dateOnly(selected));
    }
  }

  Future<void> _selectTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (selected != null && mounted) {
      setState(() => _time = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Schedule interview'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.jobTitle),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('interview-date'),
            onPressed: _selectDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text('${_date.month}/${_date.day}/${_date.year}'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('interview-time'),
            onPressed: _selectTime,
            icon: const Icon(Icons.access_time),
            label: Text(_time.format(context)),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('schedule-interview-save'),
          onPressed: () => Navigator.of(context).pop(
            DateTime(
              _date.year,
              _date.month,
              _date.day,
              _time.hour,
              _time.minute,
            ),
          ),
          child: const Text('Schedule'),
        ),
      ],
    );
  }
}