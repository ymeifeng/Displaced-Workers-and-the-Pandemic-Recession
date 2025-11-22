* Angela Guo and Meifeng Yang
* 12/12/2022
* imports csv files from step2 and reformats to excel files for publishing format 
* Input: 
* tables\csv\table1_earnings.csv
* tables\csv\table2_hours.csv
* tables\csv\table3_employment.csv
* tables\csv\apdx_tableA1_summ_stats.csv
* tables\csv\apdx_tableA2_summ_stats.csv

*Output: 
* tables\table1_earnings.xlsx
* tables\table2_hours.xlsx
* tables\table3_employment.xlsx
* tables\apdx_tableA1_summ_stats.xlsx
* tables\apdx_tableA2_summ_stats.xlsx

********************************************************************************
cap log close 
log using "$dir_logs\step3_format_tables.log", replace 

*Files for summary statistics output 
local files "apdx_tableA1_summ_stats apdx_tableA2_summ_stats"
foreach file of local files {
	import delimited "$dir_tables\csv\\`file'.csv", clear delimiter(",")
	*Remove delimiter values 
	foreach var of varlist v* {
		replace `var' = subinstr(`var',"=","",.)
		replace `var' = subinstr(`var',`"""' ,"",.)
	}
	*Drop empty rows 
	drop if v1 == "" & v2 == "" & v3 == ""
	
	*Add some empty rows for headers 
	insobs 1, before(2)
	insobs 2, before(5) 
	insobs 1, before(11) // "Previous occupation (percent)"
	insobs 1, before(16) // Tenure on lost job 
	insobs 1, before(22) // Demographic data (percent of total)
	insobs 1, before(25) // Age in years 
	insobs 1, before(31) // Education
	insobs 1, before(37) // Other variables 
	
	*Reformat the observation count by adding commas
	foreach var of varlist v2-v6 {
		replace `var' = substr(`var',1,1) + "," + substr(`var', 2,3) ///
			if v1 == "Observations" & `var' != "" & strlen(`var') == 4
		replace `var' = substr(`var',1,2) + "," + substr(`var', 3,3) ///
			if v1 == "Observations" & `var' != "" & strlen(`var') == 5 & strpos(`var', ",") == 0
		}
		
	*Variable names already pre-populated in the excel file 
	drop v1 
	export excel using "$dir_tables\\`file'.xlsx", sheetmodify keepcellfmt cell(B1)
}

********************************************************************************
*Files for regression output 
local files "table1_earnings table2_hours table3_employment" 
foreach file of local files {
	import delimited "$dir_tables\csv\\`file'.csv", clear delimiter(",")
	
	*Remove delimiter values 
	foreach var of varlist v* {
		replace `var' = subinstr(`var',"=","",.)
		replace `var' = subinstr(`var',`"""' ,"",.)
	}

	*Add empty rows
	insobs 1, before(2) // observation for "Panel A"

	*Spacing is slightly different for each table 
	if "`file'" == "table2_hours" { // has the additional "Worked <35 Hours in Lost Job" variable
		insobs 2, before(23)
		insobs 1, before(30)
	}
	else if "`file'" == "table3_employment" { // does not have recall variable 
		insobs 2, before(19) // before p-values 
		insobs 1, before(26) // before observation 	
	}
	* probit hours or earnings 
	else { 
		insobs 2, before(21) // before p-values 
		insobs 1, before(28) // before observation 	
	}

	* format observation count and p-values 
	cap gen v7 = ""
	foreach var of varlist v2-v7 {
		*Reformat the observation count by adding commas
		replace `var' = substr(`var',1,2) + "," + substr(`var', 3,3) ///
			if v1 == "Observations" & `var' != ""
		
		*Reformat p-values to <0.001 if it is "0.000" (very small)
		replace `var' = "<0.001" if `var' == "0.000" & ///
		(v1 == "p_all" | v1 == "p_prev" | v1 == "p1990" | v1 == "p2001" | v1 == "p2008")
	}
	
	drop v1 // column A is pre-populated in the excel 
	export excel using "$dir_tables\\`file'.xlsx", sheetmodify keepcellfmt cell(B1)
}

log close 