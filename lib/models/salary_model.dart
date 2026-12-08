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
}
