 class Job{

  //Criteria for both datasets
  String companyName = "";
  double salary = 0.0;

  //Criteria for the Software Engineering Salaries Dataset
  double? companyRating;
  String? jobTitle;
  String? jobLocation;
  int? datePosted;

  //Criteria for the Future of AI Jobs Dataset
  String? country; 
  String? experienceLevel;
  String? educationLevel;
  int? year;
  double? aiRiskScore;
  String? primarySkill;
  int? skillDemand;
  int? jobOpenings;
  int? jobSurvivalClass;
  String? salaryBucket;
  String? riskCatagory;

  Job.software(
    this.companyName,
    this.salary,
    double? companyRating,
    String? jobTitle,
    String? jobLocation,
    int? datePosted,
  ) : companyRating = companyRating ?? 0.0,
       jobTitle = jobTitle ?? "",
       jobLocation = jobLocation ?? "",
       datePosted = datePosted ?? 0;

  Job.ai(
    this.companyName,
    this.salary,
    String? country,
    String? experienceLevel,
    String? educationLevel,
    int? year,
    double? aiRiskScore,
    String? primarySkill,
    int? skillDemand,
    int? jobOpenings,
    int? jobSurvivalClass,
    String? salaryBucket,
    String? riskCatagory,
  ) : country = country ?? "",
       experienceLevel = experienceLevel ?? "",
       educationLevel = educationLevel ?? "",
       year = year ?? 0,
       aiRiskScore = aiRiskScore ?? 0.0,
       primarySkill = primarySkill ?? "",
       skillDemand = skillDemand ?? 0,
       jobOpenings = jobOpenings ?? 0,
       jobSurvivalClass = jobSurvivalClass ?? 0,
       salaryBucket = salaryBucket ?? "",
       riskCatagory = riskCatagory ?? "";
}