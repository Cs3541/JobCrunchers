import 'package:flutter/material.dart';

import '../models/calendar_event_store.dart';
import '../models/auth_model.dart';
import '../models/job.dart';
import '../models/job_seeker_profile.dart';
import '../models/salary.dart';
import 'calendar_page.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.eventStore,
    required this.profileStore,
    required this.auth,
    required this.onLogout,
    required this.onToggleDarkMode,
    this.loadJobs = Job.fetchAllJobs,
  });

  final CalendarEventStore eventStore;
  final JobSeekerProfileStore profileStore;
  final AuthModel auth;
  final Future<void> Function() onLogout;
  final VoidCallback onToggleDarkMode;
  final Future<List<Job>> Function() loadJobs;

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
  DateTime? _expandedDate;
  Object? _lastEventSyncError;
  late Future<List<Job>> _jobs;
  List<String> _availableSkills = <String>[];
  final Set<String> _selectedSkills = <String>{};
  final Set<String> _deletedSkills = <String>{};
  final Map<String, String> _renamedSkills = <String, String>{};
  final TextEditingController _newSkillController = TextEditingController();

  String _displaySkillName(String rawSkill) {
  return _renamedSkills[rawSkill] ?? rawSkill;
}

Future<void> _loadSkillsFromDb() async {
  final dbSkills = await Job.fetchAvailablePrimarySkills();
  final merged = <String>{
    ...dbSkills.where((s) => !_deletedSkills.contains(s)),
    ..._renamedSkills.values.where((s) => !_deletedSkills.contains(s)),
  };
  if (!mounted) return;
  setState(() {
    _availableSkills = merged.toList()..sort();
  });
}

void _refreshResults() {
  setState(() {
    _jobs = widget.loadJobs();
  });
}

void _addCustomSkill(String input) {
  final skill = input.trim();
  if (skill.isEmpty) return;

  _deletedSkills.remove(skill);
  setState(() {
    if (!_availableSkills.any((s) => s.toLowerCase() == skill.toLowerCase())) {
      _availableSkills = [..._availableSkills, skill]..sort();
    }
    _selectedSkills.add(skill);
    _newSkillController.clear();
  });
  _refreshResults();
}

List<String> _querySkillFilters() {
  final reverseRenamed = <String, String>{
    for (final entry in _renamedSkills.entries) entry.value: entry.key,
  };
  return _selectedSkills
      .map((selected) => reverseRenamed[selected] ?? selected)
      .toList();
}

Future<void> _editSkill(String existingSkill) async {
  final controller = TextEditingController(text: existingSkill);
  final updated = await showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Edit skill'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Skill name'),
        onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();

  if (updated == null || updated.isEmpty || updated == existingSkill) return;

  setState(() {
    _renamedSkills[existingSkill] = updated;
    final idx = _availableSkills.indexOf(existingSkill);
    if (idx != -1) {
      _availableSkills[idx] = updated;
      _availableSkills.sort();
    }
    if (_selectedSkills.remove(existingSkill)) {
      _selectedSkills.add(updated);
    }
  });
  _refreshResults();
}

void _deleteSkill(String skill) {
  setState(() {
    _deletedSkills.add(skill);
    _selectedSkills.remove(skill);
    _availableSkills.remove(skill);
  });
  _refreshResults();
}

    @override
  void initState() {
    super.initState();
    _jobs = widget.loadJobs();
    _loadSkillsFromDb();
    widget.eventStore.addListener(_eventsChanged);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loadJobs != widget.loadJobs) {
      _jobs = widget.loadJobs();
    }
    if (oldWidget.eventStore != widget.eventStore) {
      oldWidget.eventStore.removeListener(_eventsChanged);
      widget.eventStore.addListener(_eventsChanged);
    }
  }

  @override
  void dispose() {
    widget.eventStore.removeListener(_eventsChanged);
    _newSkillController.dispose();
    super.dispose();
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

  Widget _jobTile(Job job) {
    return ListTile(
      key: ValueKey('job-${job.id}'),
      onTap: () => _scheduleInterview(job),
      title: Text(job.jobTitle),
      subtitle: Text('${job.country} · ${job.experienceLevel} · ${job.year}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('\$${job.salary.round()}'),
          IconButton(
            tooltip: 'Schedule interview for ${job.jobTitle}',
            onPressed: () => _scheduleInterview(job),
            icon: const Icon(Icons.event_available_outlined),
          ),
        ],
      ),
    );
  }

  Future<void> _scheduleInterview(Job job) async {
    final interviewAt = await showDialog<DateTime>(
      context: context,
      builder: (context) => _ScheduleInterviewDialog(
        jobTitle: job.jobTitle,
      ),
    );
    if (interviewAt == null || !mounted) return;

    final date = DateUtils.dateOnly(interviewAt);
    final time = TimeOfDay.fromDateTime(interviewAt);
    try {
      await widget.eventStore.add(
        date,
        CalendarEvent(
          time: time,
          description: 'Interview: ${job.jobTitle}',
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

  Widget _salaryTile(Salary salary) {
    final location = salary.location;
    return ListTile(
      title: Text(salary.jobTitle),
      subtitle: Text(
        location == null ? salary.company : '${salary.company} · $location',
      ),
      trailing: Text(
        salary.salaryMin == null || salary.salaryMax == null
            ? 'Not listed'
            : '\$${salary.salaryMin} - \$${salary.salaryMax}',
      ),
    );
  }

  Widget searchBar(BuildContext context, {double width = 400}) {
    return SizedBox(
      width: width,
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search job titles',
          prefixIcon: const Icon(Icons.search),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Theme.of(context).colorScheme.surfaceContainer,
        ),
        onSubmitted: (keyword) async {
          try {
            final jobs = await Job.searchByTitle(keyword);
            final salaries = await Salary.searchByCompanyAndJobTitle(
              '',
              keyword,
            );
            if (!context.mounted) return;

            final results = [
              ...salaries.map(_salaryTile),
              ...jobs.map(_jobTile),
            ];
            showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Search Results'),
                content: SizedBox(
                  width: double.maxFinite,
                  child: results.isEmpty
                      ? const Text('No matching jobs found.')
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: results.length,
                          itemBuilder: (context, index) => results[index],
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
          } on Exception catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('Search failed: $error')));
          }
        },
      ),
    );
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
        const PopupMenuItem(value: 'profile', child: Text('Profile')),
        const PopupMenuItem(value: 'logout', child: Text('Log out')),
      ],
      icon: const Icon(Icons.more_vert),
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
                              searchBar(context),
                              const SizedBox(width: 24),
                              endDrawerButton(context),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      key: const Key('homeJobList'),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: FutureBuilder<List<Job>>(
                        future: _jobs,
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

                          final jobs = snapshot.data ?? const <Job>[];
                          if (jobs.isEmpty) {
                            return const Text('No jobs found');
                          }

                          return ListView.builder(
                            itemCount: jobs.length,
                            itemBuilder: (context, index) =>
                                _jobTile(jobs[index]),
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
