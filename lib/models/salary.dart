import '../database/database.dart';

class Salary {
  final int id;
  final String company;
  final double? companyScore;
  final String jobTitle;
  final String? location;
  final String? city;
  final String? state;
  final String? dateRaw;
  final String? salaryRaw;
  final int? salaryMin;
  final int? salaryMax;
  final bool salaryIsEstimate;

  const Salary({
    required this.id,
    required this.company,
    this.companyScore,
    required this.jobTitle,
    this.location,
    this.city,
    this.state,
    this.dateRaw,
    this.salaryRaw,
    this.salaryMin,
    this.salaryMax,
    required this.salaryIsEstimate,
  });

  factory Salary.fromMap(Map<String, Object?> map) {
    return Salary(
      id: map['id'] as int,
      company: map['company'] as String,
      companyScore: (map['company_score'] as num?)?.toDouble(),
      jobTitle: map['job_title'] as String,
      location: map['location'] as String?,
      city: map['city'] as String?,
      state: map['state'] as String?,
      dateRaw: map['date_raw'] as String?,
      salaryRaw: map['salary_raw'] as String?,
      salaryMin: map['salary_min'] as int?,
      salaryMax: map['salary_max'] as int?,
      salaryIsEstimate: map['salary_is_estimate'] == 1,
    );
  }

  static Future<List<Salary>> fetchAllSalaries() async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query('salaries');
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchByJobTitleOrCity(String query) async {
    final db = await AppDatabase.instance;
    final q = '%${query.trim()}%';
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where:
          'job_title LIKE ? COLLATE NOCASE OR city LIKE ? COLLATE NOCASE OR location LIKE ? COLLATE NOCASE',
      whereArgs: [q, q, q],
    );
    return List.generate(maps.length, (i) => Salary.fromMap(maps[i]));
  }

  static Future<List<Salary>> searchByCity(String cityQuery) async {
    final db = await AppDatabase.instance;
    final q = '%${cityQuery.trim()}%';
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: '(city LIKE ? COLLATE NOCASE OR location LIKE ? COLLATE NOCASE)',
      whereArgs: [q, q],
    );
    return List.generate(maps.length, (i) => Salary.fromMap(maps[i]));
  }

  static Future<List<Salary>> fetchSalariesByJobTitle(String jobTitle) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'job_title = ?',
      whereArgs: [jobTitle],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchByCompany(String company) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'company LIKE ?',
      whereArgs: ['%$company%'],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchByLocation(String location) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'location LIKE ?',
      whereArgs: ['%$location%'],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchBySalaryRange(
    int minSalary,
    int maxSalary,
  ) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'salary_min >= ? AND salary_max <= ?',
      whereArgs: [minSalary, maxSalary],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchByDate(String date) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'date_raw = ?',
      whereArgs: [date],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchByEstimate(bool isEstimate) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'salary_is_estimate = ?',
      whereArgs: [isEstimate ? 1 : 0],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> searchByCompanyAndJobTitle(
    String company,
    String jobTitle,
  ) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'company LIKE ? AND job_title LIKE ?',
      whereArgs: ['%$company%', '%$jobTitle%'],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }

  static Future<List<Salary>> search(
    String company,
    String jobTitle,
    String location,
    int minSalary,
    int maxSalary,
  ) async {
    final db = await AppDatabase.instance;
    final List<Map<String, Object?>> maps = await db.query(
      'salaries',
      where: 'company LIKE ? AND job_title LIKE ? AND location LIKE ? AND salary_min >= ? AND salary_max <= ?',
      whereArgs: [
        '%$company%',
        '%$jobTitle%',
        '%$location%',
        minSalary,
        maxSalary,
      ],
    );
    return List.generate(maps.length, (i) {
      return Salary.fromMap(maps[i]);
    });
  }
}
