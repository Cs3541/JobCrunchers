import 'package:job_crunchers/models/job_model.dart';

class FilterModel{

void swapJobs(List<Job> jobList, int firstIndex, int secondIndex) {
    if (firstIndex == secondIndex) return;
    final temp = jobList[firstIndex];
    jobList[firstIndex] = jobList[secondIndex];
    jobList[secondIndex] = temp;
  }

  List<List<Job>> filterJobsBySalary(List<Job> jobList, String filterType){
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
        for (int i = 0; i < filteredList.length; i++){
          for (int g = 0; g < filteredList[i].length - 1; g++){
            if (filterType == "ascending" && jobList[i].salary > jobList[g].salary && jobList[i].jobLocation == jobList[g].jobLocation && jobList[i].jobLocation != "" && jobList[g].jobLocation != "" && jobList[i].salary != 0.0 && jobList[g].salary != 0.0) {swapJobs(jobList, g, g + 1);} 
            else if (filterType == "descending" && jobList[i].salary < jobList[g].salary && jobList[i].jobLocation == jobList[g].jobLocation && jobList[i].jobLocation != "" && jobList[g].jobLocation != "" && jobList[i].salary != 0.0 && jobList[g].salary != 0.0) {swapJobs(jobList, g, g + 1);}  
          }
        }
      }
    }
    return filteredList;
  }
  
  //Filters the job list by AI risk score and groups them by country. It returns a list of lists, where each inner list contains jobs from the same country. The jobs within each country list are sorted based on the specified filter type (ascending or descending) of AI risk score.
  List<List<Job>> filterJobsByAIRisk(List<Job> jobList, String filterType){
    List<List<Job>> filteredList = [];
    bool countryExists = false;
    for (int i = 0; i < jobList.length - 1; i++){
      for (int j = i+1; j < jobList.length - 1; j++){
        countryExists = false;
        if (jobList[i].aiRiskScore == null){
          i = j;
          j++;
        }
        if (jobList[j].aiRiskScore == null){
          j++;
        }

        // Check if the current job's location matches any existing country list
        for (List<Job> countryList in filteredList){
          if (countryList[0].country == jobList[i].country){
            countryList.add(jobList[i]);
            countryExists = true;
            break;
          }
        }
        // If the current job's location doesn't match any existing country list, create a new list for that country
        if (countryExists == false){
          filteredList.add([jobList[i]]);
          i++;
        }

        //Sorts the jobs in each country list based on salary in ascending or descending order
        //Checks to make sure salary and job location are not null or empty before sorting for each entry
        for (int i = 0; i < filteredList.length; i++){
          for (int g = 0; g < filteredList[i].length - 1; g++){
            if (filterType == "ascending" && jobList[i].aiRiskScore != null && jobList[g].aiRiskScore != null && jobList[i].aiRiskScore! > jobList[g].aiRiskScore! && jobList[i].country == jobList[g].country && jobList[i].country != "" && jobList[g].country != "" && jobList[i].aiRiskScore != 0.0 && jobList[g].aiRiskScore != 0.0) {swapJobs(jobList, g, g + 1);} 
            else if (filterType == "descending" && jobList[i].aiRiskScore != null && jobList[g].aiRiskScore != null && jobList[i].aiRiskScore! < jobList[g].aiRiskScore! && jobList[i].country == jobList[g].country && jobList[i].country != "" && jobList[g].country != "" && jobList[i].aiRiskScore != 0.0 && jobList[g].aiRiskScore != 0.0) {swapJobs(jobList, g, g + 1);}  
          }
        }
        
      }
    }
    return filteredList;
  }

}