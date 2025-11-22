*Import 2020 data 

import delimited "$dir_root\data_in\rawdata\jan20pub (1).csv", clear 
gen obs=_n
tempfile cpsjan2020_monthly
save "`cpsjan2020_monthly'.dta", replace 

* then clean up dws and merge into monthly to obtain other variabels 
import delimited "$dir_root\data_in\rawdata\jan20pub.csv", clear 
gen obs=_n
merge 1:1 obs using "`cpsjan2020_monthly'.dta" //hrhhid hrhhid2 prtage pesex pulineno - replacce prtage pesex = . if == -1
format hrhhid hrhhid2 %18.0g
tostring hrhhid, gen(hrhhidtemp) format(%18.0g)
tostring hrhhid2, gen(hrhhid2temp) format(%18.0g)
rename hrhhid hrhhid_num 
rename hrhhidtemp hrhhid
rename hrhhid2 hrhhid2_num 
rename hrhhid2temp hrhhid2
 
* 2020's DWS and cps final weights need to be divided by 10000
replace pwsupwgt = pwsupwgt/10000 if hryear4==2020
replace pwsswgt = pwsswgt/10000 if hryear4==2020

save "$dir_save_step0\cpsjan2020.dta", replace 