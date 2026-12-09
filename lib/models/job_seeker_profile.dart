import 'package:flutter/foundation.dart';

@immutable
class JobSeekerProfile {
  const JobSeekerProfile({
    this.fullName = '',
    this.email = '',
    this.targetRole = '',
    this.preferredLocation = '',
    this.experience = '',
    this.salaryExpectation = '',
    this.skills = '',
    this.summary = '',
  });

  final String fullName;
  final String email;
  final String targetRole;
  final String preferredLocation;
  final String experience;
  final String salaryExpectation;
  final String skills;
  final String summary;

  JobSeekerProfile copyWith({
    String? fullName,
    String? email,
    String? targetRole,
    String? preferredLocation,
    String? experience,
    String? salaryExpectation,
    String? skills,
    String? summary,
  }) {
    return JobSeekerProfile(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      targetRole: targetRole ?? this.targetRole,
      preferredLocation: preferredLocation ?? this.preferredLocation,
      experience: experience ?? this.experience,
      salaryExpectation: salaryExpectation ?? this.salaryExpectation,
      skills: skills ?? this.skills,
      summary: summary ?? this.summary,
    );
  }

  bool get isEmpty =>
      fullName.isEmpty &&
      email.isEmpty &&
      targetRole.isEmpty &&
      preferredLocation.isEmpty &&
      experience.isEmpty &&
      salaryExpectation.isEmpty &&
      skills.isEmpty &&
      summary.isEmpty;

  List<String> get skillList => skills
      .split(',')
      .map((skill) => skill.trim())
      .where((skill) => skill.isNotEmpty)
      .toList();
}

class JobSeekerProfileStore extends ChangeNotifier {
  JobSeekerProfile _profile = const JobSeekerProfile();

  JobSeekerProfile get profile => _profile;

  void save(JobSeekerProfile profile) {
    _profile = profile;
    notifyListeners();
  }

  void updateLoginDetails({required String fullName, required String email}) {
    _profile = _profile.copyWith(
      fullName: fullName.trim(),
      email: email.trim(),
    );
    notifyListeners();
  }
}
