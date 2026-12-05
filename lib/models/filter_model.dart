import 'package:job_crunchers/models/job_model.dart';

class Filter_Model{

void swapJobs(List<Job> jobList, int firstIndex, int secondIndex) {
    if (firstIndex == secondIndex) return;
    final temp = jobList[firstIndex];
    jobList[firstIndex] = jobList[secondIndex];
    jobList[secondIndex] = temp;
  }

  List<List<Job>> filterJobsByCity(List<Job> jobList, String filterType){
    List<List<Job>> filteredList = [];
    bool cityExists = false;
    for (int i = 0; i < jobList.length - 1; i++){
      for (int j = i+1; j < jobList.length - 1; j++){
        cityExists = false;
        if (jobList[i].jobLocation == null){
          i = j;
          j++;
        }
        if (jobList[j].jobLocation == null){
          j++;
        }

        // Check if the current job's location matches any existing city list
        for (List<Job> cityList in filteredList){
          if (cityList[0].jobLocation == jobList[i].jobLocation){
            cityList.add(jobList[i]);
            cityExists = true;
            break;
          }
        }
        // If the current job's location doesn't match any existing city list, create a new list for that city
        if (cityExists == false){
          filteredList.add([jobList[i]]);
          i++;
        }

        for (List<Job> cityList in filteredList){
          if (filterType == "ascending" && jobList[i].salary > jobList[j].salary) {swapJobs(jobList, j, j + 1);} 
          else if (filterType == "descending" && jobList[i].salary < jobList[j].salary) {swapJobs(jobList, j, j + 1);}  
        }
      }
    }
    return filteredList;
  }

  List<List<Job>> filterJobsByRiskAnalysis(List<Job> jobList, String filterType){
    List<List<Job>> filteredList = [];
    bool cityExists = false;
    for (int i = 0; i < jobList.length - 1; i++){
      for (int j = i+1; j < jobList.length - 1; j++){
        cityExists = false;
        if (jobList[i].jobLocation == null){
          i = j;
          j++;
        }
        if (jobList[j].jobLocation == null){
          j++;
        }

        // Check if the current job's location matches any existing city list
        for (List<Job> cityList in filteredList){
          if (cityList[0].jobLocation == jobList[i].jobLocation){
            cityList.add(jobList[i]);
            cityExists = true;
            break;
          }
        }
        // If the current job's location doesn't match any existing city list, create a new list for that city
        if (cityExists == false){
          filteredList.add([jobList[i]]);
          i++;
        }

        for (List<Job> cityList in filteredList){
          if (filterType == "ascending" && jobList[i].salary > jobList[j].salary) {swapJobs(jobList, j, j + 1);} 
          else if (filterType == "descending" && jobList[i].salary < jobList[j].salary) {swapJobs(jobList, j, j + 1);}  
        }
      }
    }
    return filteredList;
  }


  List<Job> filterJobs(List<Job> myJobList, String? type, String? filter){
    int i = 0;
    int j = 0;
    for (i = 0; i < myJobList.length -1; i++){
      for (j = 0; j < myJobList.length - 1; j++){
        final currentValue = _jobSortValue(myJobList[j], type);
        final nextValue = _jobSortValue(myJobList[j + 1], type);
        if (filter == "ascending" && currentValue > nextValue) {swapJobs(myJobList, j, j + 1);} 
        else if (filter == "descending" && currentValue < nextValue) {swapJobs(myJobList, j, j + 1);}
      }
    }
    return myJobList;
  }
}