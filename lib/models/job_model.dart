class Job{

  //Criteria for both datasets
  final String companyName;
  final double salary;

  //Criteria for the Software Engineering Salaries Dataset
  final double? companyRating;
  final String? jobTitle;
  final String? jobLocation;
  final int? datePosted;

  //Criteria for the Future of AI Jobs Dataset
  final String? country;
  final String? experienceLevel;
  final String? educationLevel;
  final int? year;
  final double? aiRiskScore;
  final String? primarySkill;
  final int? skillDemand;
  final int? jobOpenings;
  final int? jobSurvivalClass;
  final String? salaryBucket;
  final String? riskCatagory;

  Job({
    required this.companyName,
    required this.salary,
    this.companyRating,
    this.jobTitle,
    this.jobLocation,
    this.datePosted,
    this.country,
    this.experienceLevel,
    this.educationLevel,
    this.year,
    this.aiRiskScore,
    this.primarySkill,
    this.skillDemand,
    this.jobOpenings,
    this.jobSurvivalClass,
    this.salaryBucket,
    this.riskCatagory
  });
}