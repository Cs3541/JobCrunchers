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
}
