import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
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
    this.profileImageBase64 = '',
  });

  final String fullName;
  final String email;
  final String targetRole;
  final String preferredLocation;
  final String experience;
  final String salaryExpectation;
  final String skills;
  final String summary;
  final String profileImageBase64;

  JobSeekerProfile copyWith({
    String? fullName,
    String? email,
    String? targetRole,
    String? preferredLocation,
    String? experience,
    String? salaryExpectation,
    String? skills,
    String? summary,
    String? profileImageBase64,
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
      profileImageBase64: profileImageBase64 ?? this.profileImageBase64,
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
      summary.isEmpty &&
      profileImageBase64.isEmpty;

  List<String> get skillList => skills
      .split(',')
      .map((skill) => skill.trim())
      .where((skill) => skill.isNotEmpty)
      .toList();
}

class JobSeekerProfileStore extends ChangeNotifier {
  JobSeekerProfileStore({
    String? userId,
    FirebaseFirestore? firestore,
  }) : _userId = userId,
       _firestore = firestore {
    if (userId != null && firestore != null) {
      _loadFuture = _load().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          _loadError = error;
          notifyListeners();
        },
      );
    }
  }

  static const int _maxImageBytes = 500 * 1024;

  final String? _userId;
  final FirebaseFirestore? _firestore;
  JobSeekerProfile _profile = const JobSeekerProfile();
  Future<void>? _loadFuture;
  Object? _loadError;

  JobSeekerProfile get profile => _profile;
  Object? get loadError => _loadError;
  Future<void> get ready => _loadFuture ?? Future<void>.value();

  Future<void> save(JobSeekerProfile profile) async {
    if (_userId != null && _firestore != null) {
      await _profileDocument.set(_toMap(profile), SetOptions(merge: true));
    }
    _profile = profile;
    notifyListeners();
  }

  Future<void> uploadProfileImage(File file) async {
    final imageBytes = await file.readAsBytes();
    if (imageBytes.isEmpty) {
      throw StateError('The selected image is empty. Please choose another image.');
    }
    if (imageBytes.length > _maxImageBytes) {
      throw StateError(
        'The image is too large to save. Choose a smaller image (under 500 KB).',
      );
    }

    final encodedImage = base64Encode(imageBytes);
    final updatedProfile = _profile.copyWith(
      profileImageBase64: encodedImage,
    );

    if (_userId != null && _firestore != null) {
      await _profileDocument.set({
        'profileImageBase64': encodedImage,
      }, SetOptions(merge: true));
    }

    _profile = updatedProfile;
    notifyListeners();
  }

  void updateLoginDetails({required String fullName, required String email}) {
    _profile = _profile.copyWith(
      fullName: fullName.trim(),
      email: email.trim(),
    );
    notifyListeners();
  }

  DocumentReference<Map<String, dynamic>> get _profileDocument => _firestore!
      .collection('users')
      .doc(_userId!)
      .collection('profile')
      .doc('details');

  Future<void> _load() async {
    final snapshot = await _profileDocument.get();
    final data = snapshot.data();
    if (data == null) return;

    _profile = JobSeekerProfile(
      fullName: data['fullName'] as String? ?? '',
      email: data['email'] as String? ?? '',
      targetRole: data['targetRole'] as String? ?? '',
      preferredLocation: data['preferredLocation'] as String? ?? '',
      experience: data['experience'] as String? ?? '',
      salaryExpectation: data['salaryExpectation'] as String? ?? '',
      skills: data['skills'] as String? ?? '',
      summary: data['summary'] as String? ?? '',
      profileImageBase64: data['profileImageBase64'] as String? ?? '',
    );
    _loadError = null;
    notifyListeners();
  }

  Map<String, Object?> _toMap(JobSeekerProfile profile) => {
    'fullName': profile.fullName,
    'email': profile.email,
    'targetRole': profile.targetRole,
    'preferredLocation': profile.preferredLocation,
    'experience': profile.experience,
    'salaryExpectation': profile.salaryExpectation,
    'skills': profile.skills,
    'summary': profile.summary,
    'profileImageBase64': profile.profileImageBase64,
  };
}
