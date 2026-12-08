import 'package:job_crunchers/models/job_model.dart';

class SearchModel {

  //A search method that returns a list of jobs that match the search query based on job title. It returns null if no matches are found.
  List<Job>? searchJobTitle(List<Job> jobs, String query) {
    final normalizedQuery = query.trim().toLowerCase();
    List<Job> matchingJobs = [];
    if (normalizedQuery.isEmpty) {
      return null;
    }

    for (final job in jobs) {
      final jobTitle = job.jobTitle;
      if (jobTitle != null && jobTitle.trim().toLowerCase() == normalizedQuery) {
        matchingJobs.add(job);
      }
    }

    return matchingJobs.isNotEmpty ? matchingJobs : null;
  }

  //A search method that returns a list of jobs that match the search query based on primary skill. It returns null if no matches are found.
  List<Job>? searchJobSkills(List<Job> jobs, String skillQuery) {
    final normalizedQuery = skillQuery.trim().toLowerCase();
    List<Job> matchingJobs = [];
    if (normalizedQuery.isEmpty) {
      return null;
    }

    for (final job in jobs) {
      final jobSkill = job.primarySkill;
      if (jobSkill != null && jobSkill.trim().toLowerCase() == normalizedQuery) {
        matchingJobs.add(job);
      }
    }

    return matchingJobs.isNotEmpty ? matchingJobs : null;
  }
  
  //An unused search method
  List<Job> searchJobs(List<Job> jobs, String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return List<Job>.of(jobs);
    }

    return jobs.where((job) {
      final jobTitle = job.jobTitle;
      return jobTitle != null &&
          jobTitle.toLowerCase().contains(normalizedQuery);
    }).toList();
  }
}
