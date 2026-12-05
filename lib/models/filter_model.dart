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

        //Sorts the jobs in each city list based on salary in ascending or descending order
        //Checks to make sure salary and job location are not null or empty before sorting for each entry
        for (List<Job> cityList in filteredList){
          if (filterType == "ascending" && jobList[i].salary > jobList[j].salary && jobList[i].jobLocation == jobList[j].jobLocation && jobList[i].jobLocation != "" && jobList[j].jobLocation != "" && jobList[i].salary != 0.0 && jobList[j].salary != 0.0) {swapJobs(jobList, j, j + 1);} 
          else if (filterType == "descending" && jobList[i].salary < jobList[j].salary && jobList[i].jobLocation == jobList[j].jobLocation && jobList[i].jobLocation != "" && jobList[j].jobLocation != "" && jobList[i].salary != 0.0 && jobList[j].salary != 0.0) {swapJobs(jobList, j, j + 1);}  
        }
      }
    }
    return filteredList;
  }

  


 
}