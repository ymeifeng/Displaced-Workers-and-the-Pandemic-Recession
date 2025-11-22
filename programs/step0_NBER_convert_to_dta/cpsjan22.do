*Clean the 2022 csv file for the monthly data 
import delimited "$dir_root\data_in\rawdata\jan22pub (1).csv", clear 
tempfile cpsjan2022_monthly
save "`cpsjan2022_monthly'.dta", replace 

* then clean up dws and merge into monthly to obtain other variabels 
import delimited "$dir_root\data_in\rawdata\jan22pub.csv", clear 
* merging guidance: https://www2.census.gov/programs-surveys/cps/methodology/How%20To%20Link%20CPS%20Public%20Use%20Files.pdf. prtage, pusex, pulineno are -1 in dws but . in basic. adjust those then merge 
replace prtage = . if prtage == -1
replace pulineno = . if pulineno == -1
replace pesex = . if pesex == -1

merge 1:1 hrhhid hrhhid2 prtage pesex pulineno using "`cpsjan2022_monthly'.dta"
drop _merge // all merged
format hrhhid hrhhid2 %18.0g
tostring hrhhid, gen(hrhhidtemp) format(%18.0g)
tostring hrhhid2, gen(hrhhid2temp) format(%18.0g)
rename hrhhid hrhhid_num 
rename hrhhidtemp hrhhid
rename hrhhid2 hrhhid2_num 
rename hrhhid2temp hrhhid2
* 2022 renamed the occupation code. change to make consistent 
rename ptio1ocd peio1ocd
foreach var of varlist qstnum occurnum {
	tostring `var', replace 
}
* 2022's DWS and cps final weights need to be divided by 10000
replace pwsupwgt = pwsupwgt/10000 if hryear4==2022 
replace pwsswgt = pwsswgt/10000 if hryear4==2022

save "$dir_save_step0\cpsjan2022.dta", replace 
