import '../database/database.dart';

enum ExperienceLevel { entry, mid, senior }

class Job {
  final int id;
  final String jobTitle;
  final String country;
  final String experienceLevel;
  final String educationLevel;
  final int year;
  final double salary;
  final double aiRiskScore;
  final String primarySkill;
  final int skillDemandScore;
  final int jobOpenings;
  final int jobSurvivalClass;
  final String salaryBucket;
  final String aiRiskCategory;

  const Job({
    required this.id,
    required this.jobTitle,
    required this.country,
    required this.experienceLevel,
    required this.educationLevel,
    required this.year,
    required this.salary,
    required this.aiRiskScore,
    required this.primarySkill,
    required this.skillDemandScore,
    required this.jobOpenings,
    required this.jobSurvivalClass,
    required this.salaryBucket,
    required this.aiRiskCategory,
  });

  static Future<List<Job>> searchByCountry(String country) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'future_jobs',
      where: 'country LIKE ? COLLATE NOCASE',
      whereArgs: ['%${country.trim()}%'],
    );
    return List.generate(maps.length, (i) => Job.fromMap(maps[i]));
  }

  static Future<List<String>> fetchAvailablePrimarySkills() async {
  final db = await AppDatabase.instance;
  final List<Map<String, Object?>> rows = await db.rawQuery('''
    SELECT primary_skill, MAX(skill_demand_score) AS max_demand
    FROM future_jobs
    WHERE primary_skill IS NOT NULL AND TRIM(primary_skill) != ''
    GROUP BY LOWER(TRIM(primary_skill))
    ORDER BY max_demand DESC, primary_skill ASC
  ''');
  return rows
      .map((r) => (r['primary_skill'] as String).trim())
      .where((s) => s.isNotEmpty)
      .toList();
}

static Future<List<Job>> searchBySkills(List<String> skills) async {
  final cleaned = skills
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  if (cleaned.isEmpty) {
    return fetchAllJobs();
  }

  final db = await AppDatabase.instance;
  final placeholders = List.filled(cleaned.length, '?').join(', ');
  final List<Map<String, Object?>> maps = await db.query(
    'future_jobs',
    where: 'TRIM(primary_skill) COLLATE NOCASE IN ($placeholders)',
    whereArgs: cleaned,
    orderBy: 'skill_demand_score DESC',
  );
  return List.generate(maps.length, (i) => Job.fromMap(maps[i]));
}

  static Future<List<Job>> searchByTitleOrCountry(String query) async {
  final db = await AppDatabase.instance;
  final q = '%${query.trim()}%';
  final List<Map<String, Object?>> maps = await db.query(
    'future_jobs',
    where: 'job_title LIKE ? COLLATE NOCASE OR country LIKE ? COLLATE NOCASE',
    whereArgs: [q, q],
  );
  return List.generate(maps.length, (i) => Job.fromMap(maps[i]));
  }

  static Future<List<Job>> searchByTitleOrCountryOrderedByAiRisk(
  String query, {
  required bool ascending,
}) async {
  final db = await AppDatabase.instance;
  final trimmed = query.trim();
  final orderBy = ascending ? 'ai_risk_score ASC' : 'ai_risk_score DESC';

  if (trimmed.isEmpty) {
    final List<Map<String, Object?>> maps = await db.query(
      'future_jobs',
      orderBy: orderBy,
    );
    return List.generate(maps.length, (i) => Job.fromMap(maps[i]));
  }

  final q = '%$trimmed%';
  final List<Map<String, Object?>> maps = await db.query(
    'future_jobs',
    where: 'job_title LIKE ? COLLATE NOCASE OR country LIKE ? COLLATE NOCASE',
    whereArgs: [q, q],
    orderBy: orderBy,
  );
  return List.generate(maps.length, (i) => Job.fromMap(maps[i]));
  }

  factory Job.fromMap(Map<String, Object?> map) {
    return Job(
      id: map['id'] as int,
      jobTitle: map['job_title'] as String,
      country: map['country'] as String,
      experienceLevel: map['experience_level'] as String,
      educationLevel: map['education_level'] as String,
      year: map['year'] as int,
      salary: (map['salary'] as num).toDouble(),
      aiRiskScore: (map['ai_risk_score'] as num).toDouble(),
      primarySkill: map['primary_skill'] as String,
      skillDemandScore: map['skill_demand_score'] as int,
      jobOpenings: map['job_openings'] as int,
      jobSurvivalClass: map['job_survival_class'] as int,
      salaryBucket: map['salary_bucket'] as String,
      aiRiskCategory: map['ai_risk_category'] as String,
    );
  }

  factory Job.fromDatabaseRow(Map<String, Object?> row) {
    return Job(
      id: row['id'] as int,
      jobTitle: row['job_title'] as String,
      country: row['country'] as String,
      experienceLevel: row['experience_level'] as String,
      educationLevel: row['education_level'] as String,
      year: row['year'] as int,
      salary: (row['salary'] as num).toDouble(),
      aiRiskScore: (row['ai_risk_score'] as num).toDouble(),
      primarySkill: row['primary_skill'] as String,
      skillDemandScore: row['skill_demand_score'] as int,
      jobOpenings: row['job_openings'] as int,
      jobSurvivalClass: row['job_survival_class'] as int,
      salaryBucket: row['salary_bucket'] as String,
      aiRiskCategory: row['ai_risk_category'] as String,
    );
  }

  static Future<List<Job>> fetchAllJobs() async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query('future_jobs');
    return List.generate(maps.length, (i) {
      return Job.fromMap(maps[i]);
    });
  }

  static Future<List<Job>> searchByTitle(String title) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'future_jobs',
      where: 'job_title LIKE ?',
      whereArgs: ['%$title%'],
    );
    return List.generate(maps.length, (i) {
      return Job.fromMap(maps[i]);
    });
  }

  static Future<List<Job>> getJobsBySalaryRange(
    double minSalary,
    double maxSalary,
  ) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'future_jobs',
      where: 'salary >= ? AND salary <= ?',
      whereArgs: [minSalary, maxSalary],
    );
    return List.generate(maps.length, (i) {
      return Job.fromMap(maps[i]);
    });
  }

  static Future<List<Job>> getJobsByExperienceLevel(
    ExperienceLevel level,
  ) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'future_jobs',
      // The database stores 'Entry', 'Mid', 'Senior'; enum names are lowercase.
      where: 'experience_level = ? COLLATE NOCASE',
      whereArgs: [level.name],
    );
    return List.generate(maps.length, (i) {
      return Job.fromMap(maps[i]);
    });
  }

  static Future<List<Job>> getJobsByCountry(String country) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'future_jobs',
      where: 'country = ?',
      whereArgs: [country],
    );
    return List.generate(maps.length, (i) {
      return Job.fromMap(maps[i]);
    });
  }
}

void main() async {
  final jobs = await Job.fetchAllJobs();
  for (var job in jobs) {
    print('Job Title: ${job.jobTitle}, Salary: ${job.salary}');
  }
}