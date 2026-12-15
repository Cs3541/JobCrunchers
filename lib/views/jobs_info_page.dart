
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/job.dart';
import '../models/salary.dart';
import '../models/favorites_store.dart';

enum _InformationTab {
  cities,
  skills,
  resources,
  favorites,
}

class _InterviewResource {
  const _InterviewResource({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
  });

  final String id;
  final String title;
  final String description;
  final String url;
}

class _CityStats {
  _CityStats(this.name);

  final String name;
  double totalSalary = 0;
  int salaryCount = 0;

  double get averageSalary =>
      salaryCount == 0 ? 0 : totalSalary / salaryCount;
}

class _SkillStats {
  _SkillStats(this.name);

  final String name;
  double totalDemand = 0;
  int demandCount = 0;
  int totalOpenings = 0;

  double get averageDemand =>
      demandCount == 0 ? 0 : totalDemand / demandCount;
}

class JobsInformationPage extends StatefulWidget {
  const JobsInformationPage({
    super.key,
    required this.favorites,
  });

  // This must be the same FavoritesStore instance used by HomeScreen.
  final FavoritesStore favorites;

  @override
  State<JobsInformationPage> createState() => _JobsInformationPageState();
}

class _JobsInformationPageState extends State<JobsInformationPage> {
  _InformationTab _selectedTab = _InformationTab.cities;

  late Future<void> _loadFuture;

  List<Salary> _salaryRecords = [];
  List<Job> _aiJobs = [];
  List<_CityStats> _topCities = [];
  List<_SkillStats> _topSkills = [];

  FavoritesStore get _favorites => widget.favorites;

  static const List<_InterviewResource> _resources = [
    _InterviewResource(
      id: 'leetcode',
      title: 'LeetCode',
      description: 'Practice coding problems and technical interviews.',
      url: 'https://leetcode.com/',
    ),
    _InterviewResource(
      id: 'hackerrank',
      title: 'HackerRank',
      description: 'Practice programming and technical skills.',
      url: 'https://www.hackerrank.com/',
    ),
    _InterviewResource(
      id: 'interviewing',
      title: 'Interviewing.io',
      description: 'Practice technical interviews and get feedback.',
      url: 'https://interviewing.io/',
    ),
    _InterviewResource(
      id: 'biginterview',
      title: 'Big Interview',
      description: 'Prepare for behavioral and general interviews.',
      url: 'https://biginterview.com/',
    ),
    _InterviewResource(
      id: 'github',
      title: 'GitHub Interview Preparation',
      description: 'Explore interview preparation study materials.',
      url: 'https://github.com/topics/interview-preparation',
    ),
  ];

  double? _number(Object? value) {
    if (value == null) return null;
    if (value is num) {
      return value.isFinite ? value.toDouble() : null;
    }

    final cleaned = value.toString().replaceAll(
          RegExp(r'[^0-9.]'),
          '',
        );

    return double.tryParse(cleaned);
  }

  int _integer(Object? value) => _number(value)?.round() ?? 0;

  String _clean(String? value) => value?.trim() ?? '';

  @override
  void initState() {
    super.initState();
    _loadFuture = _initialize();
  }

  Future<void> _initialize() async {
    // HomeScreen owns this store. Do not create or dispose another instance here.
    await _favorites.initialize();

    final results = await Future.wait([
      Salary.fetchAllSalaries(),
      Job.fetchAllJobs(),
    ]);

    _salaryRecords = results[0] as List<Salary>;
    _aiJobs = results[1] as List<Job>;

    _buildCityRanking();
    _buildSkillRanking();
  }

  void _buildCityRanking() {
    final cityMap = <String, _CityStats>{};

    for (final job in _salaryRecords) {
      final city = _clean(job.city);
      if (city.isEmpty) continue;

      final minSalary = _number(job.salaryMin);
      final maxSalary = _number(job.salaryMax);

      final double? salary;
      if (minSalary != null && maxSalary != null) {
        salary = (minSalary + maxSalary) / 2;
      } else {
        salary = minSalary ?? maxSalary;
      }

      if (salary == null || salary <= 0) continue;

      final key = city.toLowerCase();
      final stats = cityMap.putIfAbsent(key, () => _CityStats(city));
      stats.totalSalary += salary;
      stats.salaryCount++;
    }

    _topCities = cityMap.values.toList()
      ..sort((a, b) => b.averageSalary.compareTo(a.averageSalary));

    _topCities = _topCities.take(10).toList();
  }

  void _buildSkillRanking() {
    final skillMap = <String, _SkillStats>{};

    for (final job in _aiJobs) {
      final skill = _clean(job.primarySkill);
      if (skill.isEmpty) continue;

      final key = skill.toLowerCase();
      final stats = skillMap.putIfAbsent(key, () => _SkillStats(skill));

      final demand = _number(job.skillDemandScore);
      if (demand != null) {
        stats.totalDemand += demand;
        stats.demandCount++;
      }

      stats.totalOpenings += _integer(job.jobOpenings);
    }

    _topSkills = skillMap.values.toList()
      ..sort((a, b) {
        final demandComparison =
            b.averageDemand.compareTo(a.averageDemand);
        if (demandComparison != 0) return demandComparison;
        return b.totalOpenings.compareTo(a.totalOpenings);
      });

    _topSkills = _topSkills.take(10).toList();
  }

  Future<void> _copyResource(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied to clipboard.')),
    );
  }

  Widget _favoriteButton({
    required bool selected,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: selected ? 'Remove favorite' : 'Add favorite',
      onPressed: onPressed,
      icon: Icon(
        selected ? Icons.star : Icons.star_border,
        color: selected ? Colors.amber : null,
      ),
    );
  }

  Widget _cityList() {
    if (_topCities.isEmpty) {
      return const Center(child: Text('No city salary data found.'));
    }

    return ListView.builder(
      itemCount: _topCities.length,
      itemBuilder: (context, index) {
        final city = _topCities[index];

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: ListTile(
            leading: CircleAvatar(child: Text('${index + 1}')),
            title: Text(city.name),
            subtitle: Text(
              'Average listed salary: \$${city.averageSalary.round()}',
            ),
            trailing: _favoriteButton(
              selected: _favorites.isCityFavorite(city.name),
              onPressed: () => _favorites.toggleCity(city.name),
            ),
          ),
        );
      },
    );
  }

  Widget _skillList() {
    if (_topSkills.isEmpty) {
      return const Center(child: Text('No skill data found.'));
    }

    return ListView.builder(
      itemCount: _topSkills.length,
      itemBuilder: (context, index) {
        final skill = _topSkills[index];

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: ListTile(
            leading: CircleAvatar(child: Text('${index + 1}')),
            title: Text(skill.name),
            subtitle: Text(
              'Average demand score: ${skill.averageDemand.toStringAsFixed(2)}\n'
              'Total job openings: ${skill.totalOpenings}',
            ),
            isThreeLine: true,
            trailing: _favoriteButton(
              selected: _favorites.isSkillFavorite(skill.name),
              onPressed: () => _favorites.toggleSkill(skill.name),
            ),
          ),
        );
      },
    );
  }

  Widget _resourceList() {
    return ListView.builder(
      itemCount: _resources.length,
      itemBuilder: (context, index) {
        final resource = _resources[index];

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(resource.title),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resource.description),
                const SizedBox(height: 5),
                InkWell(
                  onTap: () => _copyResource(resource.url),
                  child: Text(
                    resource.url,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
            isThreeLine: true,
            trailing: _favoriteButton(
              selected: _favorites.isResourceFavorite(resource.id),
              onPressed: () => _favorites.toggleResource(resource.id),
            ),
          ),
        );
      },
    );
  }

  Widget _favoritesList() {
    // The two posting types have separate ID sets in FavoritesStore.
    // This prevents an ID from one database being mistaken for the other.
    final favoriteSalaryJobs = _salaryRecords
        .where((job) => _favorites.isSalaryJobFavorite(job.id))
        .toList();

    final favoriteAiJobs = _aiJobs
        .where((job) => _favorites.isAiJobFavorite(job.id))
        .toList();

    final favoriteCities = _favorites.cities.toList()..sort();
    final favoriteSkills = _favorites.skills.toList()..sort();

    final favoriteResources = _resources
        .where((resource) => _favorites.isResourceFavorite(resource.id))
        .toList();

    final hasFavorites = favoriteSalaryJobs.isNotEmpty ||
        favoriteAiJobs.isNotEmpty ||
        favoriteCities.isNotEmpty ||
        favoriteSkills.isNotEmpty ||
        favoriteResources.isNotEmpty;

    if (!hasFavorites) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star_border, size: 48),
            SizedBox(height: 12),
            Text('You have not saved any favorites yet.'),
            SizedBox(height: 4),
            Text('Tap a star to save something here.'),
          ],
        ),
      );
    }

    return ListView(
      children: [
        if (favoriteSalaryJobs.isNotEmpty) ...[
          _sectionHeading('Favorite Software Engineer Postings'),
          ...favoriteSalaryJobs.map(
            (job) => ListTile(
              leading: const Icon(Icons.work_outline),
              title: Text(job.jobTitle),
              subtitle: Text(
                '${_clean(job.company)}'
                '${_clean(job.city).isEmpty ? '' : ' · ${_clean(job.city)}'}',
              ),
              trailing: _favoriteButton(
                selected: true,
                onPressed: () => _favorites.toggleSalaryJob(job.id),
              ),
            ),
          ),
        ],
        if (favoriteAiJobs.isNotEmpty) ...[
          _sectionHeading('Favorite AI Job Postings'),
          ...favoriteAiJobs.map(
            (job) => ListTile(
              leading: const Icon(Icons.work),
              title: Text(job.jobTitle),
              subtitle: Text(
                '${_clean(job.country)}'
                '${_clean(job.primarySkill).isEmpty ? '' : ' · ${_clean(job.primarySkill)}'}',
              ),
              trailing: _favoriteButton(
                selected: true,
                onPressed: () => _favorites.toggleAiJob(job.id),
              ),
            ),
          ),
        ],
        if (favoriteCities.isNotEmpty) ...[
          _sectionHeading('Favorite Cities'),
          ...favoriteCities.map(
            (city) => ListTile(
              leading: const Icon(Icons.location_city),
              title: Text(city),
              trailing: _favoriteButton(
                selected: true,
                onPressed: () => _favorites.toggleCity(city),
              ),
            ),
          ),
        ],
        if (favoriteSkills.isNotEmpty) ...[
          _sectionHeading('Favorite Skills'),
          ...favoriteSkills.map(
            (skill) => ListTile(
              leading: const Icon(Icons.code),
              title: Text(skill),
              trailing: _favoriteButton(
                selected: true,
                onPressed: () => _favorites.toggleSkill(skill),
              ),
            ),
          ),
        ],
        if (favoriteResources.isNotEmpty) ...[
          _sectionHeading('Favorite Resources'),
          ...favoriteResources.map(
            (resource) => ListTile(
              leading: const Icon(Icons.menu_book),
              title: Text(resource.title),
              trailing: _favoriteButton(
                selected: true,
                onPressed: () => _favorites.toggleResource(resource.id),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _selectedContent() {
    switch (_selectedTab) {
      case _InformationTab.cities:
        return _cityList();
      case _InformationTab.skills:
        return _skillList();
      case _InformationTab.resources:
        return _resourceList();
      case _InformationTab.favorites:
        return _favoritesList();
    }
  }

  String get _pageTitle {
    switch (_selectedTab) {
      case _InformationTab.cities:
        return 'Top 10 Cities';
      case _InformationTab.skills:
        return 'Top 10 Skills';
      case _InformationTab.resources:
        return 'Interview Resources';
      case _InformationTab.favorites:
        return 'My Favorites';
    }
  }

  // Do not dispose FavoritesStore here. HomeScreen owns the shared instance.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_pageTitle)),
      body: FutureBuilder<void>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Could not load job information:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return AnimatedBuilder(
            animation: _favorites,
            builder: (context, child) {
              return Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          _tabButton(
                            'Cities',
                            _InformationTab.cities,
                            Icons.location_city,
                          ),
                          _tabButton(
                            'Skills',
                            _InformationTab.skills,
                            Icons.code,
                          ),
                          _tabButton(
                            'Resources',
                            _InformationTab.resources,
                            Icons.menu_book_outlined,
                          ),
                          _tabButton(
                            'Favorites',
                            _InformationTab.favorites,
                            Icons.star_outline,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: _selectedContent()),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _tabButton(String label, _InformationTab tab, IconData icon) {
    final selected = _selectedTab == tab;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: ChoiceChip(
        selected: selected,
        avatar: Icon(icon, size: 18),
        label: Text(label),
        onSelected: (_) {
          setState(() => _selectedTab = tab);
        },
      ),
    );
  }
}
