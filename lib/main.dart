import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JobCrunchers',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF167D69)),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
      ),
      home: const JobBrowser(),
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
    }).toList()..sort((a, b) => b.salary.compareTo(a.salary));
    return filtered;
  }

  List<String> get _countries {
    final countries = _jobs.map((job) => job.country).toSet().toList()..sort();
    return ['All countries', ...countries];
  }

  String _compactCurrency(double value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    final jobs = _filteredJobs;
    final averageSalary = jobs.isEmpty
        ? 0.0
        : jobs.fold<double>(0, (sum, job) => sum + job.salary) / jobs.length;
    final averageRisk = jobs.isEmpty
        ? 0.0
        : jobs.fold<double>(0, (sum, job) => sum + job.risk) / jobs.length;

    return Scaffold(
      body: SafeArea(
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
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: const Color(0xFF167D69),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.work_outline,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'JobCrunchers',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Spacer(),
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
                        const SizedBox(height: 28),
                        const Text(
                          'Find work for the future',
                          style: TextStyle(
                            fontSize: 32,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                          ),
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
                          onChanged: (value) => setState(() => _query = value),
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
                              borderRadius: BorderRadius.circular(8),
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
                  padding: EdgeInsets.fromLTRB(horizontal, 20, horizontal, 40),
                  sliver: _loading
                      ? const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: CircularProgressIndicator()),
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
                                    ? (metricConstraints.maxWidth - 10) / 2
                                    : (metricConstraints.maxWidth - 24) / 3;
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: [
                                    _MetricCard(
                                      width: metricWidth,
                                      label: 'Matching roles',
                                      value: jobs.length.toString(),
                                      icon: Icons.grid_view_rounded,
                                      color: const Color(0xFF167D69),
                                    ),
                                    _MetricCard(
                                      width: metricWidth,
                                      label: 'Avg. salary',
                                      value:
                                          '\$${_compactCurrency(averageSalary)}',
                                      icon: Icons.payments_outlined,
                                      color: const Color(0xFFB56A26),
                                    ),
                                    _MetricCard(
                                      width: metricWidth,
                                      label: 'Avg. AI risk',
                                      value: '${(averageRisk * 100).round()}%',
                                      icon: Icons.auto_awesome_outlined,
                                      color: const Color(0xFF4D5EAA),
                                    ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Text(
                                  '${jobs.length} roles',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Spacer(),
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
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F7F6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          icon: const Icon(Icons.keyboard_arrow_down, size: 18),
          items: items
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (newValue) {
            if (newValue != null) onChanged(newValue);
          },
          selectedItemBuilder: (context) => items
              .map(
                (item) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 17, color: const Color(0xFF69766F)),
                    const SizedBox(width: 7),
                    Text(item),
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
        border: Border.all(color: const Color(0xFFE1E7E3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF69766F)),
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
        border: Border.all(color: const Color(0xFFE1E7E3)),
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
                    _DetailChip(icon: Icons.public, label: job.country),
                    _DetailChip(
                      icon: Icons.school_outlined,
                      label: job.education,
                    ),
                    _DetailChip(icon: Icons.timeline, label: job.experience),
                    _DetailChip(icon: Icons.code, label: job.skill),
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
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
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
  const _DetailChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF69766F)),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Color(0xFF69766F)),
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
        border: Border.all(color: const Color(0xFFE1E7E3)),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off, size: 32, color: Color(0xFF69766F)),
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
