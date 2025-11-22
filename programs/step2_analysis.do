* Angela Guo and Meifeng Yang
* Created: 8/31/2022
* This file uses data from step1 and imposes sample restrictions, creates the figure and tables
*Input: data_out\DWS8822all.dta 
*Output: 
* figures\figure1.pdf
* figures\figure1.png 
* tables\csv\table1_earnings.csv
* tables\csv\table2_hours.csv
* tables\csv\table3_employment.csv
* tables\csv\apdx_tableA1_summ_stats.csv
* tables\csv\apdx_tableA2_summ_stats.csv

cd "$dir_root"

cap log close 
log using "$dir_logs\step2_analysis.log", replace 
use "$dir_datapath\DWS8822all.dta", clear 
	
********************************************************************************
* Globals for regressions
global D "D_year_displaced_1990 D_year_displaced_2001 D_year_displaced_2008 D_year_displaced_2020"
global X1 "disp_2yr disp_3yr female D_lths D_sc D_coll D_coll_plus D_lostjob_tenure_1to3 D_lostjob_tenure_4to6 D_lostjob_tenure_7to12 D_lostjob_tenure_12plus black D_age_20to24 D_age_25to34 D_age_35to44 D_age_45to54"
global Ind "i.lostjob_ind_2digit_broad i.lostjob_occ_2digit_broad"
global UI "ub_rec_postdisp"
global weight "CPSweight"
global Recall "D_recall_finer"

*ADD STATE INDICATORS TO $X1
global X "disp_2yr disp_3yr female D_lths D_sc D_coll D_coll_plus D_lostjob_tenure_1to3 D_lostjob_tenure_4to6 D_lostjob_tenure_7to12 D_lostjob_tenure_12plus black D_age_20to24 D_age_25to34 D_age_35to44 D_age_45to54 i.gestfips"


*******************************************************************************
* SAMPLE RESTRICTION
*******************************************************************************
********************************************************************************
* RE-EMPLOYMENT sample restriction: "in_sample"
* in_sample = sample used for employment analysis (least restrictive)
********************************************************************************
gen in_sample = .
replace in_sample = 1 if hryear >= 1990 & hryear!=.  & /// survey years 1990-2022
	age >= 20 & age <= 64  & /// age restriction, 20-64 
	(reason_displaced==1|reason_displaced==2|reason_displaced==3) // big 3 reasons
	
*Restrict to workers who were displaced no more than 3 years ago for earlier surveys 1990-1992 
replace in_sample = . if (disp_4yr==1|disp_5yr==1)
tab year_displaced if in_sample == 1 

*Replace missing if individual has empty response to currently employed 
replace in_sample = . if employed == . // (8155 observations removed)

*Replace missing if individual is not displaced or has a missing year_displaced variable 
replace in_sample = . if year_displaced == . // (2164 observations removed)

*Replace in_sample as missing if they have a missing controls
di "$X1" // Controls that we use. This doesn't have i.gestfips because i.gestfips is always nonmissing 
foreach var of global X1 {
	di "`var'"
	qui replace in_sample = . if `var' == .
}


*Replace missings if individual does not report industry/occupation of lost job 
* the variables we use are in the global $Ind
replace in_sample = . if lostjob_ind_2digit_broad == . // 536 replaced
replace in_sample = . if lostjob_occ_2digit_broad == . // 215 replaced


* industry restrictions 
*** be careful here: before 2004, lostjob_ind_major ranges from 10 to 991; starting from 2004, it ranges from 170 to 9990

* before 2004
replace in_sample = . if (lostjob_ind_major==10 | lostjob_ind_major==11 /// agriculture
	| lostjob_ind_major==20 /// landscape and horiculture
	| lostjob_ind_major==21 | lostjob_ind_major==30 | lostjob_ind_major==31 /// agriculture, forestry 
	| lostjob_ind_major==952 | lostjob_ind_major==991 | lostjob_ind_major==999 | lostjob_ind_major==0 | lostjob_ind_major==.) /// drop armed forces, missings 
	& hryear4<=2002 
* INDUSTRY CODES 1992-2002: https://cps.ipums.org/cps/codes/ind_19922002_codes.shtml

* after 2004
replace in_sample = . if (lostjob_ind_major==170 | lostjob_ind_major==180 | lostjob_ind_major==190 /// agriculture, forestry
	| lostjob_ind_major==270  | lostjob_ind_major==280  | lostjob_ind_major==290 /// forestry, fishing 
	| lostjob_ind_major==2180  | lostjob_ind_major==3070 /// agriculture
	| lostjob_ind_major==9890 | lostjob_ind_major==9990 | lostjob_ind_major==.) & hryear4>2002 // drop armed forces, missings 

*** dropping post job arg. and armed forces 
replace in_sample = . if (ind_maj==1|ind_maj==21|ind_maj==23) & hryear<=2002 // arg., forestry and fisheries, armed forces in 1988-2002
replace in_sample = . if (ind_maj==1|ind_maj==14) & hryear>2002 // arg., forestry, fisheries and hunting, armed forces in 2004-2020


/*INDUSTRY CODES: 2003-2008 (2002 CENSUS CLASSIFICATION SCHEME)
https://cps.ipums.org/cps/codes/ind_20032008_codes.shtml
0170
Crop production
0180
Animal production
0190
Forestry except logging
0270
Logging
0280
Fishing, hunting, and trapping
0290
Support activities for agriculture and forestry
0770
Construction
2180
Agricultural chemical manufacturing
3070
Agricultural implement manufacturing

3080
Construction mining and oil field machinery manufacturing
3090
Commercial and service industry machinery manufacturing
4090
Lumber and other construction materials

9890
Armed forces

INDUSTRY CODES: 2009-2013 (2007 CENSUS CLASSIFICATION SCHEME)
https://cps.ipums.org/cps/codes/ind_2009_codes.shtml

INDUSTRY CODES: 2014-2019 (2012 CENSUS CLASSIFICATION SCHEME)
https://cps.ipums.org/cps/codes/ind_2014_codes.shtml
*/

* making sure broad category of agr. workers are dropped 
tab lostjob_ind_2digit_broad if in_sample == 1
replace in_sample=. if lostjob_ind_2digit_broad==1

*Self-emp terminating workers - drop if self-employed pre-displacement 
replace in_sample=. if lostjob_class == 11 & hryear4<=1994
replace in_sample=. if (lostjob_class == 6 | lostjob_class==7 | lostjob_class==11 ) & hryear4>=1996 // no observation because we keep only big three reasons
replace in_sample=. if lostjob_class==. // drop persons terminating self-employment 

*Replace as missing if currently self-employed
replace in_sample = .  if self_emp==1 // 3,265 missing 

*Replace as missing if the UI receipt variable is missing 
replace in_sample = . if $UI == . // 592 missing 
tab in_sample 

******************************************************************************
*Employment sample restriction: "in_sample_all" includes those NILF for robustness check
******************************************************************************
gen in_sample_all = .
replace in_sample_all = 1 if hryear >= 1990 & hryear!=.  & /// survey years 1990-2022
	age >= 20 & age <= 64  & /// age restriction, 20-64 
	(reason_displaced==1|reason_displaced==2|reason_displaced==3) // big 3 reasons
	
*Restrict to workers who were displaced no more than 3 years ago for earlier surveys 1990-1992 
replace in_sample_all = . if (disp_4yr==1|disp_5yr==1)
tab year_displaced if in_sample_all == 1 

* generate employed_all dummy: includes people who exited lf 
gen employed_all = . 
tab lfstatus, nol
replace employed_all = 1 if lfstatus == 1 
replace employed_all = 0 if lfstatus == 2 | lfstatus == 3

* replace with missing if lfstatus missing 
replace in_sample_all = . if employed_all == . 

*Replace missing if individual is not displaced or has a missing year_displaced variable 
replace in_sample_all = . if year_displaced == . // (2164 observations removed )

* Replace in_sample as missing if they have a missing controls. we want to have a consistent sample 
di "$X1" // for controls we use. this doesn't have i.gestfips because i.gestfips is always available 
foreach var of global X1 {
	qui replace in_sample_all = . if `var' == .
}


*Replace missings if individual does not report industry/occupation of lost job 
* the variables we use are in the global $Ind
replace in_sample_all = . if lostjob_ind_2digit_broad == . // 536 dropped  
replace in_sample_all = . if lostjob_occ_2digit_broad == . // 215 dropped

* industry restrictions 
*** be careful here: before 2004, lostjob_ind_major ranges from 10 to 991; starting from 2004, it ranges from 170 to 9990

* before 2004
replace in_sample_all = . if (lostjob_ind_major==10 | lostjob_ind_major==11 /// agriculture
	| lostjob_ind_major==20 /// landscape and horiculture
	| lostjob_ind_major==21 | lostjob_ind_major==30 | lostjob_ind_major==31 /// agriculture, forestry 
	| lostjob_ind_major==952 | lostjob_ind_major==991 | lostjob_ind_major==999 | lostjob_ind_major==0 | lostjob_ind_major==.) /// drop armed forces, missings 
	& hryear4<=2002 
* INDUSTRY CODES 1992-2002: https://cps.ipums.org/cps/codes/ind_19922002_codes.shtml

* after 2004
replace in_sample_all = . if (lostjob_ind_major==170 | lostjob_ind_major==180 | lostjob_ind_major==190 /// agriculture, forestry
	| lostjob_ind_major==270  | lostjob_ind_major==280  | lostjob_ind_major==290 /// forestry, fishing 
	| lostjob_ind_major==2180  | lostjob_ind_major==3070 /// agriculture
	| lostjob_ind_major==9890 | lostjob_ind_major==9990 | lostjob_ind_major==.) & hryear4>2002 // drop armed forces, missings 

*** dropping post job arg. and armed forces 
replace in_sample_all = . if (ind_maj==1|ind_maj==21|ind_maj==23) & hryear<=2002 // arg., forestry and fisheries, armed forces in 1988-2002
replace in_sample_all = . if (ind_maj==1|ind_maj==14) & hryear>2002 // arg., forestry, fisheries and hunting, armed forces in 2004-2020


/*INDUSTRY CODES: 2003-2008 (2002 CENSUS CLASSIFICATION SCHEME)
https://cps.ipums.org/cps/codes/ind_20032008_codes.shtml
0170
Crop production
0180
Animal production
0190
Forestry except logging
0270
Logging
0280
Fishing, hunting, and trapping
0290
Support activities for agriculture and forestry
0770
Construction
2180
Agricultural chemical manufacturing
3070
Agricultural implement manufacturing

3080
Construction mining and oil field machinery manufacturing
3090
Commercial and service industry machinery manufacturing
4090
Lumber and other construction materials

9890
Armed forces

INDUSTRY CODES: 2009-2013 (2007 CENSUS CLASSIFICATION SCHEME)
https://cps.ipums.org/cps/codes/ind_2009_codes.shtml

INDUSTRY CODES: 2014-2019 (2012 CENSUS CLASSIFICATION SCHEME)
https://cps.ipums.org/cps/codes/ind_2014_codes.shtml
*/

* making sure broad category of arg. workers are dropped 
tab lostjob_ind_2digit_broad if in_sample_all == 1
replace in_sample_all =. if lostjob_ind_2digit_broad==1

* self-emp terminating workers - drop if self-employed pre-displacement 
replace in_sample_all =. if lostjob_class == 11 & hryear4<=1994
replace in_sample_all =. if (lostjob_class == 6 | lostjob_class==7 | lostjob_class==11 ) & hryear4>=1996 // no observation because we keep only big three reason of lost job class 
replace in_sample_all =. if lostjob_class==. // drop persons terminating self-employment 

*Replace as missing if currently self-employed
replace in_sample_all = .  if self_emp==1 // 3,265 missing 

*Replace as missing if the UI receipt variable is missing 
replace in_sample_all = . if $UI == . // 592 missing 

tab in_sample_all
tab lfstatus if in_sample_all == 1
tab year_displaced lfstatus if in_sample_all == 1, row


******************************************************************************
*Sample restriction for earnings analysis 
******************************************************************************
/* dropping topcoded earnings
- 1988 postdisp at 999 and predisp at 1999
- 1992: 1999
- 1990-1996: 1923; 
- 1998-2022: topcoded at 2884.61
*/
gen in_sample_earnings = in_sample // start with 46,366

*1990-1996 
replace in_sample_earnings = . if (wk_earning_postdisp==1923 | wk_earning_predisp==1923) & hryear4>1988 & hryear4<=1996 // drop 90

* 1992 
replace in_sample_earnings = . if wk_earning_predisp==1999 & hryear4<=1992 // (13 observations removed)

* remove topcoded earnings for 1998-2022 
* Need to generate a string variable before dropping otherwise 0 obs are dropped.
gen tempearn = string(wk_earning_postdisp)
gen tempearn2 = string(wk_earning_predisp)
replace in_sample_earnings = . if (tempearn=="2884.61" | tempearn2=="2884.61") & hryear4>1996 & hryear<=2022 // (839 observations removed)
drop tempearn tempearn2 

* remove if missing post/pre disp earnings 
replace in_sample_earnings = . if wk_earning_postdisp == . | wk_earning_predisp == . // (17,081 observations removed)

* remove if ln_wk_rearning_change == . 
replace in_sample_earnings = . if ln_wk_rearning_change == . // (111 observations removed)
// while wk_earning_postdisp, wk_earning_predisp may not be missing, the can be equal to zero. and when we take the log of 0, ln(0) = missing 

* triming the bottom earnings by 1%
sum ln_wk_rearning_change, det
gen tempp1 = r(p1)
gen tempp99 = r(p99)

* dropping those below 1% earnings 
replace in_sample_earnings = . if ln_wk_rearning_change<=tempp1 // (146 observations removed)
replace in_sample_earnings = . if ln_wk_rearning_change>=tempp99 & ln_wk_rearning_change!=. // (274 observations removed)
drop tempp1 tempp99 
tab in_sample_earnings // 27,782 in our earnings sample 


******************************************************************************
* sample restriction for hours analysis 
******************************************************************************
gen in_sample_hours = in_sample 
replace in_sample_hours = . if D_lostjob_pt == . // (1423 observations removed)
replace in_sample_hours = . if D_ft_hr == . //  (11801 observations removed)
tab in_sample_hours // 33,112 

******************************************************************************
*Create "intensive margin" sample 
*This is the sample of observations that are in both hours and earnings samples
******************************************************************************
cap drop in_sample_intensive 
tab in_sample_earnings in_sample_hours, m // to see where observations are missing 
gen in_sample_intensive = 1 if in_sample_earnings == 1 & in_sample_hours == 1 
tab in_sample_intensive  // 26,971 observations 


******************************************************************************
*Summary statistics
******************************************************************************
label def year_displaced_catL ///
		1 "1990-1991" ///
		2 "2001" ///
		3 "2008-2009" /// 
		4 "2020" /// 
		5 "Expansions", replace 
label var year_displaced_cat "Displacement Period"
label val year_displaced_cat year_displaced_catL

label def uiL ///
		0 "No" 1 "Yes", replace 
label val $UI uiL 
tab year_displaced_cat if in_sample == 1
tab year_displaced_cat $UI, row

* generate indicators for industry of lost job / lost occ 
tab lostjob_ind_2digit_broad if in_sample == 1, gen(D_ind) // 12 categories 
tab lostjob_occ_2digit_broad if in_sample == 1, gen(D_occ)  // 10 categories 
forvalues i=1/12 {
	qui gen D_ind`i'_100 = D_ind`i'*100
}
forvalues i=1/10 {
	qui gen D_occ`i'_100 = D_occ`i'*100
}
label var D_ind1_100 "Mining"
label var D_ind2_100 "Construction"
label var D_ind3_100 "Manufacturing"
label var D_ind4_100 "Wholesale & retail trade"
label var D_ind5_100 "Transportation & utilities"
label var D_ind6_100 "Information"
label var D_ind7_100 "Financial activities"
label var D_ind8_100 "Prof. and bus. services"
label var D_ind9_100 "Educ. and health services"
label var D_ind10_100 "Leisure and hopsitality"
label var D_ind11_100 "Other services"
label var D_ind12_100 "Public admin." 

label var D_occ1_100 "Mgmt. bus. financial"
label var D_occ2_100  "Prof. and related"
label var D_occ3_100 "Service" 
label var D_occ4_100 "Sales and related"
label var D_occ5_100  "Office and admin. support"
label var D_occ6_100 "Farming fishing forestry"
label var D_occ7_100 "Construction"
label var D_occ8_100 "Installation maintenance repair"
label var D_occ9_100 "Production"
label var D_occ10_100 "Transportation"

* FT hours of lost job 
gen D_lostjob_ft = 1 if D_lostjob_pt == 0
replace D_lostjob_ft = 0 if D_lostjob_pt == 1 
gen D_lostjob_ft_100 = D_lostjob_ft*100 
label var D_lostjob_ft_100 "Full-time hours (percent of total)"

local varlist "female black D_lths D_hs D_sc D_coll D_coll_plus D_lostjob_tenure_lt1 D_lostjob_tenure_1to3 D_lostjob_tenure_4to6 D_lostjob_tenure_7to12 D_lostjob_tenure_12plus D_age_20to24 D_age_25to34 D_age_35to44 D_age_45to54 D_age_55to64"
foreach var of local varlist {
	qui gen `var'_100 = `var'*100 
}

label var female_100 "Female"
label var black_100 "Black"
label var D_lths_100 "Less than high school"
label var D_hs_100 "High school"
label var D_sc_100 "Some college"
label var D_coll_100 "College"
label var D_coll_plus_100 "More than college"
label var D_lostjob_tenure_lt1_100 "Less than 1 year"
label var D_lostjob_tenure_1to3_100 "1 to 3 years"
label var D_lostjob_tenure_4to6_100 "3 to 6 years"
label var D_lostjob_tenure_7to12_100 "6 to 12 years"
label var D_lostjob_tenure_12plus_100 "More than 12 years"
label var D_age_20to24_100 "20-24"
label var D_age_25to34_100 "25-34"
label var D_age_35to44_100 "35-44"
label var D_age_45to54_100 "45-54"
label var D_age_55to64_100 "55-64"

** Other data. In this section include “Mean years since displacement” and “Recalled (percent of total)” and “Received UI benefits (percent of total)”.
gen years_since_disp = .
replace years_since_disp = 1 if disp_1yr == 1
replace years_since_disp = 2 if disp_2yr == 1
replace years_since_disp = 3 if disp_3yr == 1
label var years_since_disp "Mean years since displacement"
gen D_ub_100 = $UI*100 
label var D_ub_100 "Received UI benefits (percent of total)"

* generate sample vars for the loop
gen sample1 = in_sample 
gen sample2 = in_sample_intensive 

* Loop for summary stats by period 
* Below are the industries & occupations that we will display in summary stats 
* industries: cons (2), manuf (3), trade (4), L&H (10)
* occupations: mgmt (1), prof (2), service (3), production (9) 
eststo clear 
* list of variables for our summary stats 
local variables "D_ind2_100 D_ind3_100 D_ind4_100 D_ind10_100 D_occ1_100 D_occ2_100 D_occ3_100 D_occ9_100 D_lostjob_tenure_lt1_100 D_lostjob_tenure_1to3_100 D_lostjob_tenure_4to6_100 D_lostjob_tenure_7to12_100 D_lostjob_tenure_12plus_100 female_100 black_100 D_age_20to24_100 D_age_25to34_100 D_age_35to44_100 D_age_45to54_100 D_age_55to64_100 D_lths_100 D_hs_100 D_sc_100 D_coll_100 D_coll_plus_100 years_since_disp D_ub_100"
local sample "sample1 sample2" // both samples 
local periods "1990 2001 2008 2020 expansion"
foreach i_sample of local sample {
	foreach i of local periods {
		eststo s_`i'_`i_sample' : estpost tabstat `variables' /// 
			if `i_sample'==1 & D_year_displaced_`i' == 1,	///
			statistics(mean n)  columns(statistics) listwise 
	}
}

* separate tables for the two samples (no SE)
esttab  s_1990_sample1 ///
		s_2001_sample1 ///
		s_2008_sample1 ///
		s_2020_sample1 ///
		s_expansion_sample1 ///
		using "$dir_tables\csv\apdx_tableA1_summ_stats.csv", ///
	main(mean)  nostar b(%8.1f) ///
	mtitles("1990-91" "2001" "2008-09" "2020" "Expansion") label nogaps /// 
	title("Summary statistics (unemployed/employed)") replace 
	
esttab  s_1990_sample2 ///
		s_2001_sample2 ///
		s_2008_sample2 ///
		s_2020_sample2 ///
		s_expansion_sample2 ///
		using "$dir_tables\csv\apdx_tableA2_summ_stats.csv", ///
	main(mean) aux(semean) nostar b(%8.1f) unstack ///
	mtitles("1990-91" "2001" "2008-09" "2020" "Expansion") label nogaps /// 
	title("Summary statistics (employed)") replace 
drop sample1 sample2 *_100 years_since_disp D_ind* D_occ*

*-------------- Sample Restriction END -------------*


********************************************************************************
* START FIGURE 
********************************************************************************
*Obtain data to weight the circles by number of people in overall sample 
preserve
keep if in_sample == 1
gen count_predisp=1 
rename (year_displaced hryear4) (predisp postdisp)
collapse (sum) total_predisp=count_predisp, by(predisp)
gen predisp_drop1year = predisp
list
tempfile disp_sum
save "`disp_sum'.dta", replace 
restore 
		

*Start figure 
preserve 
clonevar ln_wk_rearning_change_100 = ln_wk_rearning_change
replace ln_wk_rearning_change_100=ln_wk_rearning_change*100

rename ur_agg_* ur_*
rename (year_displaced hryear4) (predisp postdisp)
keep if in_sample_intensive == 1 // Can only do earnings losses for people who are reemployed

gen constant = .
reg ln_wk_rearning_change_100 if in_sample_intensive == 1 
local mean = _b[_cons]
local mean_lab : di %3.2f _b[_cons] 
di "Mean earnings change: `mean_lab'"

cap gen count = 1 
collapse (mean) ln_wk_rearning_change_100 (mean) ur_predisp (semean) se=ln_wk_rearning_change_100 (sum) total_disp = count, by(predisp)

qui merge 1:1 predisp using "`disp_sum'.dta", nogen 

label var ur_predisp "Unemployment Rate at Displacement"
order predisp ur_predisp ln_wk_rearning_change

* for confidence intervals 
sort predisp
gen lower = ln_wk_rearning_change-1.96*se  
gen upper = ln_wk_rearning_change+1.96*se

* this is used to calculate the position of the mean labeling 
qui su ur
local x = r(max)
reg ln_wk_rearning_change_100 ur [fweight=total_disp]
predict predict 
predict resid, resid
list predisp ln_wk_rearning_change_100 predict resid

local r2 = e(r2)
di "R-Squared of fitted line: `r2'"

*slope, constant, se 
local b: di %3.2f _b[ur]
local cons : di %3.2f _b[_cons]
local se : di %3.2f _se[ur]

di "Slope of fitted line: `b' (`se')"
* position for labeling 
local pos = `x'*`b' + `cons'

* generate a recession indicator 
qui gen recession = 0 
foreach i of numlist 1990 1991 2001 2008 2009 2020 {
	qui replace recession = 1 if predisp == `i'
}

* two number year labeling 
qui gen predisp_string = string(predisp)
qui gen predisp_2 = substr(predisp_string,3,2)
qui replace predisp_2 = "'" + predisp_2

*Visualization trick so that weights don't get obscured when charting by different colors
qui expand 2
qui gen temp_ur = ur
qui replace ur = . if recession == 0
qui gen ur_exp = temp_ur if recession == 0

qui gen ln_wk_rearning_change_orig = ln_wk_rearning_change_100 // keep original line for the lfit 
qui replace ln_wk_rearning_change_100 = . if recession == 0 
qui gen ln_wk_rearning_change_100_exp = ln_wk_rearning_change_orig if recession == 0

*Start scatter plot 
scatter ln_wk_rearning_change_100_exp ur_exp [fweight=total_predisp], ///
	mcolor(research_blue) msymbol(Oh) || ///
scatter ln_wk_rearning_change_100 ur_predisp [fweight=total_predisp], ///
	mcolor(research_red) msymbol(Oh)  || ///
scatter ln_wk_rearning_change_100_exp ur_exp if recession == 0, /// labeling for recessions 
	mlabel(predisp_2) msize(huge) mcolor(research_blue%00) mlabcolor(research_blue) mlabsize(small) || ///
scatter ln_wk_rearning_change_100 ur_predisp if recession == 1 & predisp!=1991 & predisp != 2001 & predisp != 2009, /// labeling for recessions (not larger ones)
	mlabel(predisp_2) msize(huge) mcolor(%00) mlabcolor(research_red) mlabsize(small) || ///
scatter ln_wk_rearning_change_100 ur_predisp if recession == 1 & (predisp == 1991 | predisp == 2001 | predisp == 2009), /// labeling for recessions (larger)
	mlabel(predisp_2) msize(0.8cm) mcolor(%00) mlabcolor(research_red) mlabsize(small) || ///
lfit ln_wk_rearning_change_orig temp_ur [fweight=total_disp], lcolor(research_purple) lwidth(thin) ///
	, ///
	ttext(`pos' `x' "  Slope: `b' (`se')", color(research_purple) place(e) size(vsmall) j(left)) ///
	ytitle("Percent Earnings Change") ///
	xlabel(,format(%4.1f)) ///
	yline(0, lwidth(vthin) lcolor(black)) ///
	legend(order(1 "Expansion" 2 "Recession") ring(0) position(8) cols(1) size(small) region(lstyle(none) fcolor(%00))) ///
	graphregion(color(white)) ///
	xtitle("Unemployment Rate at Displacement") /// 
	yla(-25(5)5, gmax gmin)  ///
	xla(3(1)11)  ///
	yline(`mean', lcolor(black) lwidth(vthin) lpattern(dash)) /// 
	name(figure1,replace )
	qui graph export "$dir_figures\figure1.png", replace 
	qui graph export "$dir_figures\figure1.pdf", replace 
restore 

**** START REGRESSIONS
******************************************************************************
*Table 1: Earnings 
******************************************************************************
eststo clear 

eststo r1: reg ln_wk_rearning_change $D if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r2: reg ln_wk_rearning_change $D $X if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r3: reg ln_wk_rearning_change $D $X $Ind if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r4: reg ln_wk_rearning_change $D $X $Ind $Recall if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r5: reg ln_wk_rearning_change $D $X $Ind $Recall $UI if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r6: reg ln_wk_rearning_change $D $X $Ind vu_hwi_postdisp $Recall $UI if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

esttab r1 r2 r3 r4 r5 r6, ///
	se(%8.3f) b(%8.3f) keep($D $Recall $UI vu_hwi_postdisp _cons)  ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace

esttab r1 r2 r3 r4 r5 r6 using "$dir_tables\csv\table1_earnings.csv", ///
	se(%8.3f) b(%8.3f) keep($D $Recall $UI vu_hwi_postdisp _cons)  ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace
	
	
************************************************** 
* Earnings -- weighted 
*************************************************
eststo clear 
eststo r1: reg ln_wk_rearning_change $D [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r2: reg ln_wk_rearning_change $D $X [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r3: reg ln_wk_rearning_change $D $X $Ind [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r4: reg ln_wk_rearning_change $D $X $Ind $Recall [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r5: reg ln_wk_rearning_change $D $X $Ind $Recall $UI [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r6: reg ln_wk_rearning_change $D $X $Ind vu_hwi_postdisp $Recall $UI [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

	
esttab r1 r2 r3 r4 r5 r6, ///
	se(%8.3f) b(%8.3f) keep($D $Recall $UI vu_hwi_postdisp _cons)  ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace


******************************************************************************
*Table 2: Hours 
******************************************************************************
eststo clear 

eststo r1: reg D_ft_hr D_lostjob_pt $D if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r2: reg D_ft_hr D_lostjob_pt $D $X if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r3: reg D_ft_hr D_lostjob_pt $D $X $Ind if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r4: reg D_ft_hr D_lostjob_pt $D $X $Ind $Recall if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r5: reg D_ft_hr D_lostjob_pt $D $X $Ind $Recall $UI if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r6: reg D_ft_hr D_lostjob_pt $D $X $Ind vu_hwi_postdisp $Recall $UI if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

esttab r1 r2 r3 r4 r5 r6, ///
	se(%8.3f) b(%8.3f) keep($D $Recall $UI D_lostjob_pt vu_hwi_postdisp _cons) order($D D_lostjob_pt $Recall $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace

esttab r1 r2 r3 r4 r5 r6 using "$dir_tables\csv\table2_hours.csv", ///
	se(%8.3f) b(%8.3f) keep($D $Recall $UI D_lostjob_pt vu_hwi_postdisp _cons) order($D D_lostjob_pt $Recall $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace


********************************************************************************
*Hours probit 
/* Uncomment for probit
********************************************************************************

eststo clear 
probit D_ft_hr D_lostjob_pt $D if in_sample_intensive == 1
eststo r1: margins, dydx($D D_lostjob_pt) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit D_ft_hr D_lostjob_pt $D $X if in_sample_intensive == 1
eststo r2: margins, dydx($D female D_lostjob_pt) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit D_ft_hr D_lostjob_pt $D $X $Ind if in_sample_intensive == 1
eststo r3: margins, dydx($D D_lostjob_pt female 2.lostjob_ind_2digit_broad) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit D_ft_hr D_lostjob_pt $D $X $Ind $Recall if in_sample_intensive == 1
eststo r4: margins, dydx($D $Recall D_lostjob_pt female 2.lostjob_ind_2digit_broad) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit D_ft_hr D_lostjob_pt $D $X $Ind $Recall $UI if in_sample_intensive == 1
eststo r5: margins, dydx($D $UI $Recall D_lostjob_pt female 2.lostjob_ind_2digit_broad) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit D_ft_hr D_lostjob_pt $D $X $Ind $Recall $UI vu_hwi_postdisp if in_sample_intensive == 1
eststo r6: margins, dydx($D D_lostjob_pt $Recall $UI vu_hwi_postdisp female 2.lostjob_ind_2digit_broad) post 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

esttab r1 r2 r3 r4 r5 r6, ///
	se(%8.3f) b(%8.3f) /// 
	keep($D $UI $Recall D_lostjob_pt vu_hwi_postdisp) order($D D_lostjob_pt $Recall $UI vu_hwi_postdisp) ///
	indicate("Worker Characteristics = female" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	 addnotes("Notes: This display displays margins of the probit model so the constant term is excluded.") ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) /// ///
	obslast replace
*/

*********************************************
*Hours -- weighted 
**********************************************
eststo clear 
eststo r1: reg D_ft_hr D_lostjob_pt $D [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r2: reg D_ft_hr D_lostjob_pt $D $X [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r3: reg D_ft_hr D_lostjob_pt $D $X $Ind [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r4: reg D_ft_hr D_lostjob_pt $D $X $Ind $Recall [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r5: reg D_ft_hr D_lostjob_pt $D $X $Ind $Recall $UI [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r6: reg D_ft_hr D_lostjob_pt $D $X $Ind vu_hwi_postdisp $Recall $UI [aweight=$weight] if in_sample_intensive == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

esttab r1 r2 r3 r4 r5 r6, ///
	se(%8.3f) b(%8.3f) keep($D $Recall $UI D_lostjob_pt vu_hwi_postdisp _cons) order($D D_lostjob_pt $Recall $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace

********************************************************************************
*Table 3: Employment 
********************************************************************************
eststo clear 
eststo r1: reg employed $D if in_sample == 1 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r2: reg employed $D $X if in_sample == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r3: reg employed $D $X $Ind if in_sample == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r4: reg employed $D $X $Ind $UI if in_sample == 1 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r5: reg employed $D $X $Ind $UI vu_hwi_postdisp if in_sample == 1 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

esttab r1 r2 r3 r4 r5, ///
	se(%8.3f) b(%8.3f) keep($D $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace

esttab r1 r2 r3 r4 r5 using "$dir_tables\csv\table3_employment.csv", ///
	se(%8.3f) b(%8.3f) keep($D $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace

	

********************************************************************************
*Employment probit 
/* Uncomment for probit
********************************************************************************
eststo clear 
probit employed $D if in_sample == 1
eststo r1: margins, dydx($D) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit employed $D $X if in_sample == 1
eststo r2: margins, dydx($D female) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit employed $D $X $Ind if in_sample == 1
eststo r3: margins, dydx($D female 2.lostjob_ind_2digit_broad) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit employed $D $X $Ind $UI if in_sample == 1
eststo r4: margins, dydx($D $UI female 2.lostjob_ind_2digit_broad) atmeans post
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

probit employed $D $X $Ind $UI vu_hwi_postdisp if in_sample == 1
eststo r5: margins, dydx($D $UI vu_hwi_postdisp female 2.lostjob_ind_2digit_broad) post 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

esttab r1 r2 r3 r4 r5, ///
	se(%8.3f) b(%8.3f) /// 
	keep($D $UI vu_hwi_postdisp) ///
	indicate("Worker Characteristics = female" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	 addnotes("Notes: This display displays margins of the probit model so the constant term is excluded.") ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) /// ///
	obslast replace
*/


***************************************
* Employment -- weighted 
****************************************
eststo clear 
eststo r1: reg employed $D  [aweight=$weight] if in_sample == 1 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r2: reg employed $D $X  [aweight=$weight]  if in_sample == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}
eststo r3: reg employed $D $X $Ind [aweight=$weight]  if in_sample == 1
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r4: reg employed $D $X $Ind $UI [aweight=$weight]  if in_sample == 1 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}

eststo r5: reg employed $D $X $Ind $UI vu_hwi_postdisp  [aweight=$weight]  if in_sample == 1 
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
	estadd scalar p_all = r(p)
	test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	estadd scalar p_prev = r(p)
		* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		estadd scalar p`i' = r(p)
}


esttab r1 r2 r3 r4 r5, ///
	se(%8.3f) b(%8.3f) keep($D $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	scalar(p_all p_prev p1990 p2001 p2008) star(* 0.1 ** 0.05 *** 0.01) ///
	obslast replace
	
********************************************************************************
*Employment -- including those NILF (robustness check)
*Results consistent with employment-unemployment sample 
********************************************************************************
eststo clear 

eststo r1: reg employed_all $D if in_sample_all == 1 
test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
local p1 : di %8.3f r(p)
		test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	local p1_2 : di %8.3f r(p)
	* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		local p`i'_1 : di %8.3f r(p)
}

eststo r2: reg employed_all $D $X if in_sample_all == 1
test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
local p2 : di %8.3f r(p)
		test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	local p2_2 : di %8.3f r(p)
	* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		local p`i'_2 : di %8.3f r(p)
}

eststo r3: reg employed_all $D $X $Ind if in_sample_all == 1
test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
local p3 : di %8.3f r(p)
		test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	local p3_2 : di %8.3f r(p)
	* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		local p`i'_3 : di %8.3f r(p)
}

eststo r4: reg employed_all $D $X $Ind $UI if in_sample_all == 1 
test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
local p4 : di %8.3f r(p)
		test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	local p4_2 : di %8.3f r(p)
	* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		local p`i'_4 : di %8.3f r(p)
}

eststo r5: reg employed_all $D $X $Ind $UI vu_hwi_postdisp if in_sample_all == 1 
test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008 = D_year_displaced_2020
local p5 : di %8.3f r(p)
		test D_year_displaced_1990 = D_year_displaced_2001 = D_year_displaced_2008
	local p5_2 : di %8.3f r(p)
	* retrieve f-test values 
	foreach i of numlist 1990 2001 2008 {
		test D_year_displaced_`i' = D_year_displaced_2020
		local p`i'_5 : di %8.3f r(p)
}

esttab r1 r2 r3 r4 r5, ///
	se(%8.3f) b(%8.3f) keep($D $UI vu_hwi_postdisp _cons) ///
	indicate("Worker Characteristics = disp_2yr" "Ind. & Occ. on Lost Job = 2.lostjob_ind_2digit_broad") ///
	label nomtitles nogaps ///
	 addnotes( "P-values of equality, `p1', `p2', `p3', `p4', `p5'" ///
	"P-value (1990 & 2001 & 2008), `p1_2', `p2_2', `p3_2', `p4_2',`p5_2',`p6_2'" ///
	"P-value (1990 and 2020), `p1990_1', `p1990_2', `p1990_3', `p1990_4', `p1990_5'" ///
	"P-value (2001 and 2020), `p2001_1', `p2001_2', `p2001_3', `p2001_4', `p2001_5'" ///
	"P-value (2008 and 2020), `p2008_1', `p2008_2', `p2008_3', `p2008_4', `p2008_5'"  ///
	"Notes: worker characteristics include state indicators. ") ///
	obslast title("Reemployment") replace
	
log close 