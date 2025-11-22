* Author: Meifeng Yang
* Created on: 3/4/2022
* Description: After generating DWS dta by year, append them together and clean/gen new variables 

clear all
set more off 
cap log close

log using "$dir_logs\step1_NBER_append_clean.log", replace 

************************************************************************
*** NBER DWS ***
* Start appending 
* read in 1996 first and append the following years til 2022
use "$dir_root\data_in\converted_data_dta\cpsfeb1996.dta", clear 

gen hryear4 = 1900 + hryear 

forv i = 1998(2)2000 {
	append using "$dir_root\data_in\converted_data_dta\cpsfeb`i'.dta"
}

forv i = 2002(2)2022 {
	append using "$dir_root\data_in\converted_data_dta\cpsjan`i'.dta", force
}

* add 88-90
append using  "$dir_root\data_in\converted_data_dta\cpsjan1990.dta"
append using  "$dir_root\data_in\converted_data_dta\cpsjan1988.dta"

*add 92-94
append using  "$dir_root\data_in\converted_data_dta\cpsjan1992.dta"
append using  "$dir_root\data_in\converted_data_dta\cpsfeb1994.dta"

save "$dir_datapath\cps8822all_raw.dta", replace
*/

********************************************************************************
*Data cleaning and variable construction 

use "$dir_datapath\cps8822all_raw.dta", clear
* generate an indicator for whether interviewed for dws 
bys hryear4: tab prdispwk
gen dws_interview = 0
replace dws_interview = 1 if prsupsat==2 & hryear4>=1996
replace dws_interview = 1 if dws_interview==0 & inrange(prdispwk,0,1) & hryear4<1996
bys hryear4: tab dws_interview

keep if dws_interview==1
* only keeping DWS related variables and some demographic variables 
keep pesd* ptsd18a pescow1 pes1icd prsdind pes1ocd prsdocc pesenh1o peseh1oa putsce5 prshr prsupsat pwsupwgt prdispwk prslwkly prscwkly ptsd25 pwsupwgt ///
hryear4 hrmonth pemlr peeduca pesex peage prtage prnmchld pemaritl prwkstat prhrusl gestfips pwsswgt prchld ///
pehrusl1 pehrusl2 pehract1 pehract2 prhrusl peernhry ///
perace ptdtrace prhspnon pehspnon /// // pehspnon starts from 2004; prhspnon pre 2004
hrhhid  hrhhid2 huhhnum hrsample hrsersuf pulineno hrmis ///
peio1ocd peio2ocd prdtocc1 prdtocc2 prmjocc1 prmjocc2 prmjocgr ///  occupation 
peio1icd peio2icd prdtind1 prdtind2 prmjind1 prmjind2 pragna /// industry 
peio1cow peio2cow prcow1 prcow2 prdtcow1 prdtcow2 yr_schooling_raw /// class of worker at survey date 
gereg gestcen gestfips gecmsa gemsa geco gemsast gemetsta geindvcc gemsasz gecmsasz gtcbsa gtco gtcbsast gtmetsta gtindvpc gtcbsasz gtcsa /// geographic info
pehrwant pehrrsn1 pehrrsn2 pehrrsn3 

* merge in cpiu 
merge m:1 hryear4 hrmonth using "$dir_datapath\cpiu.dta"
drop if _merge==2
drop _merge 


******************************************************************************
* generate new variable *
******************************************************************************

* years ago last worked at lost job 
cap drop lostjob_yrago
gen lostjob_yrago = .
replace lostjob_yrago = 1 if pesd3==3 & hryear4>1992 & hryear4!=.
replace lostjob_yrago = 2 if pesd3==2 & hryear4>1992 & hryear4!=.
replace lostjob_yrago = 3 if pesd3==1 & hryear4>1992 & hryear4!=.
* before 1994, 5 years of history
replace lostjob_yrago = 0 if pesd3==6 & hryear4<=1992 & hryear4!=.
replace lostjob_yrago = 1 if pesd3==5 & hryear4<=1992 & hryear4!=.
replace lostjob_yrago = 2 if pesd3==4 & hryear4<=1992 & hryear4!=.
replace lostjob_yrago = 3 if pesd3==3 & hryear4<=1992 & hryear4!=.
replace lostjob_yrago = 4 if pesd3==2 & hryear4<=1992 & hryear4!=.
replace lostjob_yrago = 5 if pesd3==1 & hryear4<=1992 & hryear4!=.

* year displaced 
cap drop year_displaced
gen year_displaced = hryear4 - lostjob_yrago
tab year_displaced,m

* merge in cpi 
merge m:1 year_displaced using "$dir_datapath\cpiu_annual.dta"
drop if _merge==2
drop _merge 

* reason displaced - usually use 1-3 as the sample 
gen reason_displaced = .
replace reason_displaced = 1 if pesd2 == 1 // Plant or company closed down or moved
replace reason_displaced = 2 if pesd2 == 2 // Plant or company operating but lost/left job because of insufficient work
replace reason_displaced = 3 if pesd2 == 3 // Plant or company operating but lost/left job because position or shift abolished
replace reason_displaced = 4 if pesd2 == 4 // Plant or company operating but lost/left job because seasonal job completed
replace reason_displaced = 5 if pesd2 == 5 // self-operated business failed 
replace reason_displaced = 6 if pesd2 == 6 // Other
tab reason_displaced


* whether lost job in the past three-five years
gen lostjob = . 
replace lostjob = 1 if pesd1==1
replace lostjob = 0 if pesd1==2


* Worked full time hours at lost job; we ignore those hours varies 
gen lostjob_ft = .
replace lostjob_ft = 0 if pesd19 == 2
replace lostjob_ft = 1 if pesd19 == 1

* Member of union or employee association at lost job
gen lostjob_union = .
replace lostjob_union = 1 if pesd16 == 1
replace lostjob_union = 0 if pesd16 == 2
// pesd16 does not exist in 1988 and 1990 - that's why Ruhm brought in the unionization rate 

* Received unemployment benefits
gen ub_rec_postdisp = .
replace ub_rec_postdisp = 1 if pesd20 == 1
replace ub_rec_postdisp = 0 if pesd20 == 2

* Exhausted unemployment benefits
gen ub_exh_postdisp = .
replace ub_exh_postdisp = 1 if pesd21 == 1
replace ub_exh_postdisp = 0 if pesd21 == 2

* class of worker for lost job 
* the harmonization has done separately in each rawdata generation do file, e.g., cpsjan88.do and cpsjan90.do
gen lostjob_class = .
replace lostjob_class = pescow1 
replace lostjob_class = . if pescow1==-9 | pescow1==-1 | pescow1==. | pescow1==-5 //1994 has -5 as missing

* values before 1994 are different 
/* values up til 1992
1=private
2=federal govocc_u_
3=state gov
4=local gov
5=self-emp-incorporated
6=self-emp -not incorporated
7=without pay
9=no response 

* value starting from 1994
1=federal gov
2=state gov
3=local gov
4=private for profit
5=private, nonprofit
8=without pay
9=unknow
10 government, level unknown
11=self-emp, incorporation status unknown 
-5=no response 
*/

* Number of jobs since losing  reference job
* the harmonization has done separately in each rawdata generation do file, e.g., cpsjan88.do and cpsjan90.do
gen lostjob_numjobs = pesd26
replace lostjob_numjobs = . if pesd26<0

* generate a more correct variable that meausre whether has at least one job postdisp
gen reemp = 0
replace reemp = 1 if lostjob_numjobs>0 & lostjob_numjobs!=.

* Weekly earnings at lost job
gen wk_earning_predisp = prslwkly 
replace wk_earning_predisp = prslwkly/100 if hryear4>=2012 // starting in 2012 they do not have the two decimals
replace wk_earning_predisp = . if prslwkly <0 | prslwkly==9999 | prslwkly==9998
bys hryear4: sum wk_earning_predisp, det

* Hourly wage at lost job
gen hr_wage_predisp = pesenh1o 
replace hr_wage_predisp = pesenh1o/100 if hryear4>=2012 // starting in 2012 they do not have the two decimals
replace hr_wage_predisp = . if pesenh1o<0
bys hryear4: sum hr_wage_predisp,det
// no hourly wage for the year of 1988 and 1990

* Weekly earnings at current job
gen wk_earning_postdisp = prscwkly   
replace wk_earning_postdisp = prscwkly/100 if hryear4>=2012 // starting in 2012 they do not have the two decimals
replace wk_earning_postdisp = . if prscwkly<0 | prscwkly==9999 | prscwkly==9998
bys hryear4: sum wk_earning_postdisp, det

* Hourly wage at current job
gen hr_wage_postdisp = peseh1oa 
replace hr_wage_postdisp = peseh1oa/100 if hryear4>=2012 // starting in 2012 they do not have the two decimals
replace hr_wage_postdisp = . if peseh1oa<0
sum hr_wage_postdisp
bys hryear4: sum hr_wage_postdisp, det
// no hourly wage for the year of 1988 and 1990

* Hours worked each week at current job
gen hr_postdisp = putsce5
replace hr_postdisp = . if putsce5<0
// no hours at pre-displacement for the year of 1988 and 1990

****************************************************************  
* for industry and occ, need to come up with a consistent measure for the change in 2002
* Industry for lost job
gen lostjob_ind = prsdind 
replace lostjob_ind = . if prsdind <0
replace lostjob_ind = . if prsdind==99 

gen lostjob_ind_major = pes1icd
replace lostjob_ind_major=. if pes1icd<0

* Occupation for lost job
gen lostjob_occ = prsdocc 
replace lostjob_occ = . if prsdocc<0
replace lostjob_occ = . if prsdocc==99 
tab lostjob_occ 

gen lostjob_occ_major = pes1ocd
replace lostjob_occ_major=. if pes1ocd<0

************* using Huckfeldt 2021  ******************
bro hryear4 hrmonth year_displaced cpi* prslwkly prscwkly if prscwkly!=.
* Weekly earnings at lost job
gen wk_rearning_predisp = wk_earning_predisp / cpi_predisp * 100
replace wk_rearning_predisp = . if prslwkly <0

* Weekly earnings at current job
gen wk_rearning_postdisp = wk_earning_postdisp / cpiaucsl * 100   
replace wk_rearning_postdisp = . if prscwkly<0
sum wk_earning_predisp wk_rearning_predisp

* Hourly wage at lost job
gen hr_rwage_predisp = hr_wage_predisp / cpi_predisp * 100  
replace hr_rwage_predisp = . if pesenh1o<0
// no hourly wage in 1988 and 1990 

* Hourly wage at current job
gen hr_rwage_postdisp = hr_wage_postdisp / cpiaucsl * 100 
replace hr_rwage_postdisp = . if peseh1oa<0
sum  hr_wage_postdisp hr_rwage_postdisp
// no hourly wage in 1988 and 1990 


***********************************************************
* generate change of earnings info
***********************************************************
gen hr_wage_change = hr_wage_postdisp - hr_wage_predisp
gen hr_rwage_change = hr_rwage_postdisp - hr_rwage_predisp
sum hr_wage_change hr_rwage_change

gen wk_earning_change = wk_earning_postdisp - wk_earning_predisp
gen wk_rearning_change = wk_rearning_postdisp - wk_rearning_predisp
sum wk_earning_change wk_rearning_change

* earnings in log term instead 
gen ln_hr_wage_predisp = log(hr_wage_predisp)
gen ln_hr_wage_postdisp = log(hr_wage_postdisp)
gen ln_hr_wage_change = ln_hr_wage_postdisp - ln_hr_wage_predisp

gen ln_wk_earning_predisp = log(wk_earning_predisp)
gen ln_wk_earning_postdisp = log(wk_earning_postdisp)
gen ln_wk_earning_change = ln_wk_earning_postdisp - ln_wk_earning_predisp

* log real term 
gen ln_hr_rwage_predisp = log(hr_rwage_predisp)
gen ln_hr_rwage_postdisp = log(hr_rwage_postdisp)
gen ln_hr_rwage_change = ln_hr_rwage_postdisp - ln_hr_rwage_predisp

gen ln_wk_rearning_predisp = log(wk_rearning_predisp)
gen ln_wk_rearning_postdisp = log(wk_rearning_postdisp)
gen ln_wk_rearning_change = ln_wk_rearning_postdisp - ln_wk_rearning_predisp



***********************************************************
* generate other new vars 
***********************************************************
* education 
gen educ4 = .
replace educ4 = 1 if inrange(peeduca,31,38)  // lths
replace educ4 = 2 if peeduca==39  // hs
replace educ4 = 3 if inrange(peeduca,40,42) // some college 
replace educ4 = 4 if inrange(peeduca,43,46) // college or above 
tab educ4

* age 
gen age = peage 
replace age = prtage if age==.
replace age = . if peage<0 | prtage<0

* age2
gen age2 = age^2 

* generate a category variable to indicate lf status 
gen lfstatus = .
replace lfstatus = 1 if pemlr == 1 | pemlr==2 // employed 
replace lfstatus = 2 if pemlr ==3 | pemlr ==4 // unemployed 
replace lfstatus = 3 if inrange(pemlr, 5, 7) // not in the lf 
label def lfstatusL ///
	1 "Employed" ///
	2 "Unemployed" ///
	3 "Not in LF", replace 
	
label val lfstatus lfstatusL
tab lfstatus, gen(D_lfstatus)
rename (D_lfstatus1 D_lfstatus2 D_lfstatus3) (D_lfstatus_ft D_lfstatus_pt D_lfstatus_nilf)

* generate a dummy to indicate employed 
gen employed = .
replace employed = 1 if lfstatus == 1
replace employed = 0 if lfstatus == 2 

* generate a dummy indicating unemployment 
gen unemp = .
replace unemp = 0 if lfstatus == 1 
replace unemp = 1 if lfstatus==2
tab unemp

* age group. breakdowns similar to BLS
gen age4 = .
replace age4 = 1 if age>=20 & age<=24
replace age4 = 2 if age>=25 & age<=44
replace age4 = 3 if age>=45 & age<=54
replace age4 = 4 if age>=55 & age<=64
tab age4
label def age4L ///
	1 "20-24" ///
	2 "25-44" ///
	3 "45-54" /// 
	4 "55-64", replace 
label values age4 age4L 

gen age5 = .
replace age5 = 1 if age>=20 & age<=24
replace age5 = 2 if age>=25 & age<=34
replace age5 = 3 if age>=35 & age<=44
replace age5 = 4 if age>=45 & age<=54 
replace age5 = 5 if age>=55 & age<=64
label def age5L ///
	1 "20-24" ///
	2 "25-34" ///
	3 "35-44" ///
	4 "45-54" /// 
	5 "55-64", replace 
label values age5 age5L 

tab age5, gen(D_age_)
rename (D_age_1 D_age_2 D_age_3 D_age_4 D_age_5) (D_age_20to24 D_age_25to34 D_age_35to44 D_age_45to54 D_age_55to64)

* full time or part time at the time of the survey 
gen ft = .
replace ft = 1 if prwkstat==1 & hryear4==1988
replace ft = 0 if (prwkstat==2 | prwkstat==4 ) & hryear4==1988 & ft == .
replace ft = 1 if prwkstat==2 & (hryear4==1990|hryear4==1992) & ft == .
replace ft = 0 if inrange(prwkstat, 3,5) & (hryear4==1990|hryear4==1992) & ft == .
replace ft = 1 if (prwkstat==2 | prwkstat==4  | prwkstat==5 | prwkstat==8 |prwkstat==9) & hryear4>=1994 & ft ==.
replace ft = 0 if (prwkstat == 3 | prwkstat == 6 | prwkstat == 7 | prwkstat == 10) & hryear>=1994 & ft == .
tab ft,m 

* another measure (seems more accurate) to use usual hours worked 
* the harmonization for prhrusl has done separately in each rawdata generation do file, e.g., cpsjan88.do and cpsjan90.do
gen D_pt_hr = .
replace D_pt_hr = 1 if (inrange(prhrusl, 1, 2) | prhrusl==8) 
replace D_pt_hr = 0 if inrange(prhrusl, 3, 7)
gen D_ft_hr = .
replace D_ft_hr =0 if D_pt_hr == 1
replace D_ft_hr = 1 if D_pt_hr == 0

* new way of generating ever employed after job loss 
cap gen reemp = 0
cap replace reemp = 1 if lostjob_numjobs>0 & lostjob_numjobs!=.

* usual hours worked : HOW MANY HOURS PER WEEK DO YOU USUALLY WORK AT YOUR MAIN JOB?  
gen usualhr = .
replace usualhr = pehrusl1 if pehrusl1>0
sum usualhr,det

* class of worker to define whether it is self-employed at first only job at survey date 
* peio1cow is harmonized in cpsjan88 and cpsjan90.do
gen self_emp = 0
replace self_emp = 1 if (peio1cow==6|peio1cow==7)
replace self_emp = . if peio1cow==-1 | peio1cow==.
tab self_emp,m

* all occupation values changed from 2002 to 2004; using first job only 
* major occ - though not exist in DWS
gen occ_maj = prmjocc1
replace occ_maj = . if prmjocc1==-1 
* detailed occ at 2-digit
gen occ_broad = prdtocc1
replace occ_broad = . if prdtocc1==-1 
* detailed occ at 3-digit
gen occ_finer = peio1ocd
replace occ_finer = . if peio1ocd==-1

* industry value seems consistent 
* major ind 
gen ind_maj = prmjind1
replace ind_maj = . if prmjind1==-1 
* detailed ind at 2-digit
gen ind_broad = prdtind1
replace ind_broad = . if prdtind1==-1 
* detailed ind at 3-digit
gen ind_finer = peio1icd
replace ind_finer = . if peio1icd==-1


* generate a board occ switch dummy 
gen D_occbroad_switch = .
replace D_occbroad_switch = 0 if occ_broad == lostjob_occ
replace D_occbroad_switch = 1 if occ_broad != lostjob_occ & occ_broad!=. & lostjob_occ!=.
tab D_occbroad_switch
* generate a finer occ switch dummy 
gen D_occfiner_switch = .
replace D_occfiner_switch = 0 if occ_finer == lostjob_occ_major
replace D_occfiner_switch = 1 if occ_finer != lostjob_occ_major & occ_finer!=. & lostjob_occ_major!=.
tab D_occfiner_switch
tab hryear4 D_occfiner_switch
tab hryear4 D_occfiner_switch if year_displaced !=.

* generate a board ind switch dummy 
gen D_indbroad_switch = .
replace D_indbroad_switch = 0 if ind_broad == lostjob_ind
replace D_indbroad_switch = 1 if ind_broad != lostjob_ind & ind_broad!=. & lostjob_ind!=.
tab D_indbroad_switch
* generate a finer ind switch dummy 
gen D_indfiner_switch = .
replace D_indfiner_switch = 0 if ind_finer == lostjob_ind_major
replace D_indfiner_switch = 1 if ind_finer != lostjob_ind_major & ind_finer!=. & lostjob_ind_major!=.
tab D_indfiner_switch
tab hryear4 D_indfiner_switch
bro ind_finer 


********************************************************************
* Ruhm's 1994 controls 

* years of schooling (censored at 17 years)
gen yr_school = .
* censor year of schooling at 17 years 
replace yr_school = yr_schooling_raw if hryear4<=1990 // for 1990 and prior, no peeduca 
replace yr_school = 17 if yr_schooling_raw>17 & yr_schooling_raw!=. &  hryear4<=1990
* for years starting in 1996
replace yr_school = 0 if peeduca==31 & yr_school==. // I count less than 1st grade as 0 years of schooling 
replace yr_school = 2 if peeduca== 32 & yr_school==. // 1-4th grade as two years of schooling 
replace yr_school = 5 if peeduca== 33 & yr_school==. // 5 or 6th grade 
replace yr_school = 7 if peeduca== 34 & yr_school==. // 7 or 8th grade 
replace yr_school = 9 if peeduca== 35 & yr_school==. // 9th grade
replace yr_school = 10 if peeduca== 36 & yr_school==. // 10th grade
replace yr_school = 11 if peeduca== 37 & yr_school==. // 11th grade
replace yr_school = 12 if (peeduca== 38|peeduca==39) & yr_school==. //  12th Grade No Diploma and High School Grad-Diploma 
replace yr_school = 13 if peeduca== 40  & yr_school==. // Some College But No degree 
replace yr_school = 14 if (peeduca== 41|peeduca==42)  & yr_school==. // AS degree 
replace yr_school = 16 if peeduca== 43  & yr_school==. // BS degree 
replace yr_school = 17 if peeduca>= 44 & peeduca!=.  & yr_school==. // master degree , professional, Doctoral 
tab yr_school,m 

* year schooling squared 
gen yr_school2 = yr_school^2 

* tenure at lost job in years 
gen temp = pesd18a
replace temp = . if pesd18a < 0 | pesd18a>=98
replace temp = ptsd18a if temp==.
replace temp = . if ptsd18a < 0 

* tenure in days 
gen temp1 = temp
replace temp1 = temp*7 if pesd18b==2
replace temp1 = temp*30 if pesd18b==3
replace temp1 = temp*365 if pesd18b==4
* convert into years of tenure, round 
gen temp2 = round(temp1/365, 1) if hryear4>=1996
* gen tenure in year - in 1988 and 1990, already in year 
gen lostjob_tenure = .
replace lostjob_tenure = temp2 if hryear4>=1996
replace lostjob_tenure = temp if hryear4<=1994 & lostjob_tenure == . 
// replace lostjob_tenure = . if lostjob_tenure<0
replace lostjob_tenure = 30 if lostjob_tenure>30 & lostjob_tenure!=. // tenure in year is topcoded in 30
sum lostjob_tenure

* generating bracketed tenure to use as control 
gen lostjob_tenure_bk = .
replace lostjob_tenure_bk = 1 if lostjob_tenure<1 // less than one year of tenure
replace lostjob_tenure_bk = 2 if lostjob_tenure>= 1 & lostjob_tenure<=3 // 1-3
replace lostjob_tenure_bk = 3 if lostjob_tenure> 3 & lostjob_tenure<=6 // 3-6
replace lostjob_tenure_bk = 4 if lostjob_tenure> 6 & lostjob_tenure<=12 // 6-12
replace lostjob_tenure_bk = 5 if lostjob_tenure> 12 & lostjob_tenure!=. // more than 12 years
tab lostjob_tenure_bk, gen(D_lostjob_tenure)
rename (D_lostjob_tenure1 D_lostjob_tenure2 D_lostjob_tenure3 D_lostjob_tenure4 D_lostjob_tenure5) ///
	   (D_lostjob_tenure_lt1 D_lostjob_tenure_1to3 D_lostjob_tenure_4to6 D_lostjob_tenure_7to12 D_lostjob_tenure_12plus)

* merge in aggregate ur pre-disp (year_displaced) - annual 
merge m:1 year_displaced using "$dir_datapath\ur_agg_predisp.dta"
count if year_displaced!=. & _merge == 1 // check that all observations merged 
drop if _merge==2
drop _merge 

* merge in V/U (HWI), postdisp
merge m:1 hryear4 hrmonth using "$dir_datapath\vu_hwi_postdisp"
drop if _merge == 2 // 2022
drop _merge 

* female  
gen female = .
replace female = 1 if pesex == 2
replace female = 0 if pesex == 1

* black only 
gen black = 0
replace black = 1 if perace==2 // start from 2004 no obs 
replace black = 1 if ptdtrace==2 // black only 
replace black = . if perace==. & ptdtrace==.

* previous pt in predisplacement job ; we ignore those with varying hours worked
gen D_lostjob_pt = .
replace D_lostjob_pt = 1 if pesd19 == 2
replace D_lostjob_pt = 0 if pesd19 == 1

* displaced by plant closing = job terminated due to plant closure of relocation 
gen reason_disp_close = 0
replace reason_disp_close = 1 if pesd2==1
replace reason_disp_close = . if reason_displaced==.

* displaced N years previous 
gen disp_1yr = 0
replace disp_1yr = 1 if lostjob_yrago<=1
replace disp_1yr = . if lostjob_yrago==.

gen disp_2yr = 0
replace disp_2yr = 1 if lostjob_yrago==2
replace disp_2yr = . if lostjob_yrago==.

gen disp_3yr = 0
replace disp_3yr = 1 if lostjob_yrago==3
replace disp_3yr = . if lostjob_yrago==.

gen disp_4yr = . 
replace disp_4yr = 1 if lostjob_yrago==4 & hryear4<=1992
replace disp_4yr = 0 if (inrange(lostjob_yrago, 1, 3)|lostjob_yrago==5) & hryear4<=1992

gen disp_5yr = . 
replace disp_5yr = 1 if lostjob_yrago==5 & hryear4<=1992
replace disp_5yr = 0 if (inrange(lostjob_yrago, 1, 4)) & hryear4<=1992

gen disp_3yrorplus = 0
replace disp_3yrorplus = 1 if lostjob_yrago>=3
replace disp_3yrorplus = . if lostjob_yrago==.


*Create bracketed schooling dummies
*<HS
cap drop D_lths
gen D_lths=.
replace D_lths = 1 if yr_school<12 & yr_school!=.
replace D_lths = 0 if D_lths==. & yr_school!=.
*=HS
cap drop D_hs
gen D_hs=.
replace D_hs = 1 if yr_school==12 & yr_school!=.
replace D_hs = 0 if D_hs==. & yr_school!=.
*Some college
cap drop D_sc
gen D_sc=.
replace D_sc = 1 if yr_school>12 & yr_school<16 & yr_school!=.
replace D_sc = 0 if D_sc==. & yr_school!=.
*College
cap drop D_coll
gen D_coll=.
replace D_coll = 1 if yr_school==16 & yr_school!=.
replace D_coll = 0 if D_coll==. & yr_school!=.
*College+
cap drop D_coll_plus
gen D_coll_plus=.
replace D_coll_plus = 1 if yr_school>16 & yr_school!=.
replace D_coll_plus = 0 if D_coll_plus==. & yr_school!=.


************************************************************************
***  see which industry and occ are more affected by AN ***
* 4/26
* occ 
gen occ_2digit_broad = .
replace occ_2digit_broad = occ_maj if hryear>=2004 // take 2004-2020 as the baseline, and map 2002 and before into this 
replace occ_2digit_broad = 1 if occ_maj==1 & occ_2digit_broad==. & hryear<=2002 // Management, business, and financial occupations
replace occ_2digit_broad = 2 if inrange(occ_maj,2,3) & occ_2digit_broad==. & hryear<=2002 // Professional and related occupations    
replace occ_2digit_broad = 3 if inrange(occ_maj,6,8) & occ_2digit_broad==. & hryear<=2002 // Service occupations       
replace occ_2digit_broad = 4 if occ_maj==4 & occ_2digit_broad==. & hryear<=2002 // Sales and related occupations   
replace occ_2digit_broad = 5 if occ_maj==5 & occ_2digit_broad==. & hryear<=2002 // Office and administrative support occupations   
replace occ_2digit_broad = 6 if occ_maj==13 & occ_2digit_broad==. & hryear<=2002 // Farming, fishing, and forestry occupations            
replace occ_2digit_broad = 7 if occ_maj==12 & occ_2digit_broad==. & hryear<=2002 //Construction and extraction occupations   
replace occ_2digit_broad = 8 if occ_maj==9 & occ_2digit_broad==. & hryear<=2002 // Installation, maintenance, and repair occupations   
replace occ_2digit_broad = 9 if occ_maj==10 & occ_2digit_broad==. & hryear<=2002 // Production occupations      
replace occ_2digit_broad = 10 if occ_maj==11 & occ_2digit_broad==. & hryear<=2002 // Transportation and material moving occupations   
replace occ_2digit_broad = 11 if occ_maj==14 & occ_2digit_broad==. & hryear<=2002 // Armed Forces 

label var occ_2digit_broad "Occ. 2-digit Recoded ranges from 1 to 11"
label define occ2dig 	1 "Management, business, and financial occupations" ///
						2 "Professional and related occupations" ///
						3 "Service occupations"  ///      
						4 "Sales and related occupations"  ///  
						5 "Office and administrative support occupations" ///
						6 "Farming, fishing, and forestry occupations"   ///      
						7 "Construction and extraction occupations"    ///
						8 "Installation, maintenance, and repair occupations"    ///
						9 "Production occupations"       ///
						10 "Transportation and material moving occupations"    ///
						11 "Armed Forces" 
label values occ_2digit_broad occ2dig

* ind 
gen ind_2digit_broad = .
replace ind_2digit_broad = ind_maj if hryear>=2004 // take 2004-2020 as the baseline, and map 2002 and before into this   
replace ind_2digit_broad = 1 if (ind_maj==1|ind_maj==21) & ind_2digit_broad==. & hryear<=2002 // Agriculture, forestry, fishing, and hunting    
replace ind_2digit_broad = 2 if ind_maj==2 & ind_2digit_broad==. & hryear<=2002 // Mining
replace ind_2digit_broad = 3 if ind_maj==3 & ind_2digit_broad==. & hryear<=2002 // Construction                                      
replace ind_2digit_broad = 4 if inrange(ind_maj,4,5) & ind_2digit_broad==. & hryear<=2002 // Manufacturing                               
replace ind_2digit_broad = 5 if inrange(ind_maj,9,10) & ind_2digit_broad==. & hryear<=2002 // Wholesale and retail trade     
replace ind_2digit_broad = 6 if (ind_maj==6|ind_maj==8) & ind_2digit_broad==. & hryear<=2002 // Transportation and utilities
replace ind_2digit_broad = 7 if ind_maj==7 & ind_2digit_broad==. & hryear<=2002 // Information   
replace ind_2digit_broad = 8 if ind_maj==11 & ind_2digit_broad==. & hryear<=2002 // Financial activities 
replace ind_2digit_broad = 9 if (ind_maj==13 |  ind_maj==19 | ind_maj==20) & ind_2digit_broad==. & hryear<=2002 // Professional and business services     
replace ind_2digit_broad = 10 if inrange(ind_maj,16,18) & ind_2digit_broad==. & hryear<=2002 // Educational and health services
replace ind_2digit_broad = 11 if ind_maj==15 & ind_2digit_broad==. & hryear<=2002 // Leisure and hospitality  
replace ind_2digit_broad = 12 if (ind_maj==12|ind_maj==14) & ind_2digit_broad==. & hryear<=2002 // Other services   
replace ind_2digit_broad = 13 if ind_maj==22 & ind_2digit_broad==. & hryear<=2002 // Public administration  
replace ind_2digit_broad = 14 if ind_maj==23 & ind_2digit_broad==. & hryear<=2002 // Armed Forces 

label var ind_2digit_broad "Ind. 2-digit Recoded ranges from 1 to 14"
label define ind2dig 	1 "Agriculture, forestry, fishing, and hunting " ///
						2 "Mining" ///
						3 "Construction"  ///      
						4 "Manufacturing"  ///  
						5 "Wholesale and retail trade   " ///
						6 "Transportation and utilities"   ///      
						7 "Information"    ///
						8 "Financial activities"    ///
						9 "Professional and business services"       ///
						10 "Educational and health services"    ///
						11 "Leisure and hospitality" ///
						12 "Other services" ///
						13 "Public administration" ///
						14 "Armed Forces" 
label values ind_2digit_broad ind2dig



*** map lostjob from broad to major
* occupation 
gen lostjob_occ_maj = .
* 1988-2002
replace lostjob_occ_maj = 1 if inrange(lostjob_occ,1,3) & hryear<=2002
replace lostjob_occ_maj = 2 if inrange(lostjob_occ,4,12) & hryear<=2002
replace lostjob_occ_maj = 3 if inrange(lostjob_occ,13,15) & hryear<=2002
replace lostjob_occ_maj = 4 if inrange(lostjob_occ,16,20) & hryear<=2002
replace lostjob_occ_maj = 5 if inrange(lostjob_occ,21,26) & hryear<=2002
replace lostjob_occ_maj = 6 if lostjob_occ==27 & hryear<=2002
replace lostjob_occ_maj = 7 if lostjob_occ==28 & hryear<=2002
replace lostjob_occ_maj = 8 if inrange(lostjob_occ,29,32) & hryear<=2002
replace lostjob_occ_maj = 9 if inrange(lostjob_occ,33,35) & hryear<=2002
replace lostjob_occ_maj = 10 if inrange(lostjob_occ,36,37) & hryear<=2002
replace lostjob_occ_maj = 11 if inrange(lostjob_occ,38,39) & hryear<=2002
replace lostjob_occ_maj = 12 if inrange(lostjob_occ,40,42) & hryear<=2002
replace lostjob_occ_maj = 13 if inrange(lostjob_occ,43,45) & hryear<=2002
replace lostjob_occ_maj = 14 if lostjob_occ==46 & hryear<=2002
* 2004-2020
replace lostjob_occ_maj = 1 if inrange(lostjob_occ,1,2) & hryear>2002 
replace lostjob_occ_maj = 2 if inrange(lostjob_occ,3,10) & hryear>2002
replace lostjob_occ_maj = 3 if inrange(lostjob_occ,11,15) & hryear>2002
replace lostjob_occ_maj = 4 if lostjob_occ==16 & hryear>2002
replace lostjob_occ_maj = 5 if lostjob_occ==17 & hryear>2002
replace lostjob_occ_maj = 6 if lostjob_occ==18 & hryear>2002
replace lostjob_occ_maj = 7 if lostjob_occ==19 & hryear>2002
replace lostjob_occ_maj = 8 if lostjob_occ==20 & hryear>2002
replace lostjob_occ_maj = 9 if lostjob_occ==21 & hryear>2002
replace lostjob_occ_maj = 10 if lostjob_occ==22 & hryear>2002
replace lostjob_occ_maj = 11 if lostjob_occ==23 & hryear>2002


* industry  
gen lostjob_ind_maj = .
* 1988
replace lostjob_ind_maj = 1 if inrange(lostjob_ind,1,2) & hryear==1988
replace lostjob_ind_maj = 2 if inrange(lostjob_ind,3,3) & hryear==1988
replace lostjob_ind_maj = 3 if inrange(lostjob_ind,4,4) & hryear==1988
replace lostjob_ind_maj = 4 if inrange(lostjob_ind,5,17) & hryear==1988
replace lostjob_ind_maj = 5 if inrange(lostjob_ind,18,27) & hryear==1988
replace lostjob_ind_maj = 6 if lostjob_ind==28 & hryear==1988
replace lostjob_ind_maj = 7 if lostjob_ind==29 & hryear==1988
replace lostjob_ind_maj = 8 if inrange(lostjob_ind,30,31) & hryear==1988
replace lostjob_ind_maj = 9 if inrange(lostjob_ind,32,32) & hryear==1988
replace lostjob_ind_maj = 10 if inrange(lostjob_ind,33,34) & hryear==1988
replace lostjob_ind_maj = 11 if inrange(lostjob_ind,35,36) & hryear==1988
replace lostjob_ind_maj = 12 if inrange(lostjob_ind,37,37) & hryear==1988
replace lostjob_ind_maj = 13 if inrange(lostjob_ind,38,39) & hryear==1988
replace lostjob_ind_maj = 14 if lostjob_ind==40 & hryear==1988
replace lostjob_ind_maj = 15 if lostjob_ind==41 & hryear==1988
replace lostjob_ind_maj = 16 if lostjob_ind==42 & hryear==1988
replace lostjob_ind_maj = 17 if lostjob_ind==43 & hryear==1988
replace lostjob_ind_maj = 18 if lostjob_ind==44 & hryear==1988
replace lostjob_ind_maj = 19 if lostjob_ind==45 & hryear==1988
replace lostjob_ind_maj = 20 if lostjob_ind==46 & hryear==1988
replace lostjob_ind_maj = 21 if lostjob_ind==47 & hryear==1988
replace lostjob_ind_maj = 22 if inrange(lostjob_ind,48,51) & hryear==1988

* 1990-1992
replace lostjob_ind_maj = 1 if inrange(lostjob_ind,1,2) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 2 if inrange(lostjob_ind,3,3) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 3 if inrange(lostjob_ind,4,4) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 4 if inrange(lostjob_ind,5,18) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 5 if inrange(lostjob_ind,19,28) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 6 if lostjob_ind==29 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 7 if lostjob_ind==30 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 8 if inrange(lostjob_ind,31,31) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 9 if inrange(lostjob_ind,32,32) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 10 if inrange(lostjob_ind,33,33) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 11 if inrange(lostjob_ind,34,35) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 12 if inrange(lostjob_ind,36,36) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 13 if inrange(lostjob_ind,37,38) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 14 if lostjob_ind==39 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 15 if lostjob_ind==40 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 16 if lostjob_ind==41 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 17 if lostjob_ind==42 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 18 if lostjob_ind==43 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 19 if lostjob_ind==44 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 20 if lostjob_ind==45 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 21 if lostjob_ind==46 & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 22 if inrange(lostjob_ind,47,50) & hryear<=1992 & hryear>=1990
replace lostjob_ind_maj = 23 if lostjob_ind==51 & hryear<=1992 & hryear>=1990

* 1994-2002
replace lostjob_ind_maj = 1 if inrange(lostjob_ind,1,2) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 2 if inrange(lostjob_ind,3,3) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 3 if inrange(lostjob_ind,4,4) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 4 if inrange(lostjob_ind,5,18) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 5 if inrange(lostjob_ind,19,28) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 6 if lostjob_ind==29 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 7 if lostjob_ind==30 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 8 if inrange(lostjob_ind,31,31) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 9 if inrange(lostjob_ind,32,32) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 10 if inrange(lostjob_ind,33,34) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 11 if inrange(lostjob_ind,35,36) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 12 if inrange(lostjob_ind,37,37) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 13 if inrange(lostjob_ind,38,39) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 14 if lostjob_ind==40 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 15 if lostjob_ind==41 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 16 if lostjob_ind==42 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 17 if lostjob_ind==43 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 18 if lostjob_ind==44 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 19 if lostjob_ind==45 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 20 if lostjob_ind==46 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 21 if lostjob_ind==47 & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 22 if inrange(lostjob_ind,48,51) & hryear<=2002 & hryear>=1994
replace lostjob_ind_maj = 23 if lostjob_ind==52 & hryear<=2002 & hryear>=1994

* 2004-2020; note that 2018 does not have the last category
replace lostjob_ind_maj = 1 if inrange(lostjob_ind,1,2) & hryear>2002
replace lostjob_ind_maj = 2 if inrange(lostjob_ind,3,3) & hryear>2002
replace lostjob_ind_maj = 3 if inrange(lostjob_ind,4,4) & hryear>2002
replace lostjob_ind_maj = 4 if inrange(lostjob_ind,5,20) & hryear>2002
replace lostjob_ind_maj = 5 if inrange(lostjob_ind,21,22) & hryear>2002
replace lostjob_ind_maj = 6 if inrange(lostjob_ind,23,24) & hryear>2002
replace lostjob_ind_maj = 7 if inrange(lostjob_ind,25,31) & hryear>2002
replace lostjob_ind_maj = 8 if inrange(lostjob_ind,32,35) & hryear>2002
replace lostjob_ind_maj = 9 if inrange(lostjob_ind,36,39) & hryear>2002
replace lostjob_ind_maj = 10 if inrange(lostjob_ind,40,43) & hryear>2002
replace lostjob_ind_maj = 11 if inrange(lostjob_ind,44,46) & hryear>2002
replace lostjob_ind_maj = 12 if inrange(lostjob_ind,47,50) & hryear>2002
replace lostjob_ind_maj = 13 if lostjob_ind==51 & hryear>2002
replace lostjob_ind_maj = 14 if lostjob_ind==52 & hryear>2002 & hryear!=2018

* occ 
gen lostjob_occ_2digit_broad = .
replace lostjob_occ_2digit_broad = lostjob_occ_maj if hryear>=2004 // take 2004-2020 as the baseline, and map 2002 and before into this 
replace lostjob_occ_2digit_broad = 1 if lostjob_occ_maj==1 & lostjob_occ_2digit_broad==. & hryear<=2002 // Management, business, and financial occupations
replace lostjob_occ_2digit_broad = 2 if inrange(lostjob_occ_maj,2,3) & lostjob_occ_2digit_broad==. & hryear<=2002 // Professional and related occupations    
replace lostjob_occ_2digit_broad = 3 if inrange(lostjob_occ_maj,6,8) & lostjob_occ_2digit_broad==. & hryear<=2002 // Service occupations       
replace lostjob_occ_2digit_broad = 4 if lostjob_occ_maj==4 & lostjob_occ_2digit_broad==. & hryear<=2002 // Sales and related occupations   
replace lostjob_occ_2digit_broad = 5 if lostjob_occ_maj==5 & lostjob_occ_2digit_broad==. & hryear<=2002 // Office and administrative support occupations   
replace lostjob_occ_2digit_broad = 6 if lostjob_occ_maj==13 & lostjob_occ_2digit_broad==. & hryear<=2002 // Farming, fishing, and forestry occupations            
replace lostjob_occ_2digit_broad = 7 if lostjob_occ_maj==12 & lostjob_occ_2digit_broad==. & hryear<=2002 //Construction and extraction occupations   
replace lostjob_occ_2digit_broad = 8 if lostjob_occ_maj==9 & lostjob_occ_2digit_broad==. & hryear<=2002 // Installation, maintenance, and repair occupations   
replace lostjob_occ_2digit_broad = 9 if lostjob_occ_maj==10 & lostjob_occ_2digit_broad==. & hryear<=2002 // Production occupations      
replace lostjob_occ_2digit_broad = 10 if lostjob_occ_maj==11 & lostjob_occ_2digit_broad==. & hryear<=2002 // Transportation and material moving occupations   
replace lostjob_occ_2digit_broad = 11 if lostjob_occ_maj==14 & lostjob_occ_2digit_broad==. & hryear<=2002 // Armed Forces 

label values lostjob_occ_2digit_broad occ2dig


* ind 
gen lostjob_ind_2digit_broad = .
replace lostjob_ind_2digit_broad = lostjob_ind_maj if hryear>=2004 // take 2004-2020 as the baseline, and map 2002 and before into this   
replace lostjob_ind_2digit_broad = 1 if (lostjob_ind_maj==1|lostjob_ind_maj==21) & lostjob_ind_2digit_broad==. & hryear<=2002 // Agriculture, forestry, fishing, and hunting    
replace lostjob_ind_2digit_broad = 2 if lostjob_ind_maj==2 & lostjob_ind_2digit_broad==. & hryear<=2002 // Mining
replace lostjob_ind_2digit_broad = 3 if lostjob_ind_maj==3 & lostjob_ind_2digit_broad==. & hryear<=2002 // Construction                                      
replace lostjob_ind_2digit_broad = 4 if inrange(lostjob_ind_maj,4,5) & lostjob_ind_2digit_broad==. & hryear<=2002 // Manufacturing                               
replace lostjob_ind_2digit_broad = 5 if inrange(lostjob_ind_maj,9,10) & lostjob_ind_2digit_broad==. & hryear<=2002 // Wholesale and retail trade     
replace lostjob_ind_2digit_broad = 6 if (lostjob_ind_maj==6|lostjob_ind_maj==8) & lostjob_ind_2digit_broad==. & hryear<=2002 // Transportation and utilities
replace lostjob_ind_2digit_broad = 7 if lostjob_ind_maj==7 & lostjob_ind_2digit_broad==. & hryear<=2002 // Information   
replace lostjob_ind_2digit_broad = 8 if lostjob_ind_maj==11 & lostjob_ind_2digit_broad==. & hryear<=2002 // Financial activities 
replace lostjob_ind_2digit_broad = 9 if (lostjob_ind_maj==13 |  lostjob_ind_maj==19 | lostjob_ind_maj==20) & lostjob_ind_2digit_broad==. & hryear<=2002 // Professional and business services     
replace lostjob_ind_2digit_broad = 10 if inrange(lostjob_ind_maj,16,18) & lostjob_ind_2digit_broad==. & hryear<=2002 // Educational and health services
replace lostjob_ind_2digit_broad = 11 if lostjob_ind_maj==15 & lostjob_ind_2digit_broad==. & hryear<=2002 // Leisure and hospitality  
replace lostjob_ind_2digit_broad = 12 if (lostjob_ind_maj==12|lostjob_ind_maj==14) & lostjob_ind_2digit_broad==. & hryear<=2002 // Other services   
replace lostjob_ind_2digit_broad = 13 if lostjob_ind_maj==22 & lostjob_ind_2digit_broad==. & hryear<=2002 // Public administration  
replace lostjob_ind_2digit_broad = 14 if lostjob_ind_maj==23 & lostjob_ind_2digit_broad==. & hryear<=2002 // Armed Forces 

label values lostjob_ind_2digit_broad ind2dig

bys hryear: sum lostjob_ind_2digit_broad lostjob_occ_2digit_broad // some years do not have armed forces 


* generate switcher based on the new variable lostjob_ind_2digit_broad, which is consistent across 1988-2020
* generate a board 2 digit occ switch dummy 
cap drop D_occbroad2_switch
gen D_occbroad2_switch = .
replace D_occbroad2_switch = 0 if occ_2digit_broad == lostjob_occ_2digit_broad 
replace D_occbroad2_switch = 1 if occ_2digit_broad != lostjob_occ_2digit_broad 
replace D_occbroad2_switch = . if occ_2digit_broad ==. | lostjob_occ_2digit_broad ==.
tab D_occbroad2_switch
tab hryear4 D_occbroad2_switch // few numbers for 1988 

* generate a board 2 digit ind switch dummy 
cap drop D_indbroad2_switch
gen D_indbroad2_switch = .
replace D_indbroad2_switch = 0 if ind_2digit_broad == lostjob_ind_2digit_broad 
replace D_indbroad2_switch = 1 if ind_2digit_broad != lostjob_ind_2digit_broad 
replace D_indbroad2_switch = . if ind_2digit_broad ==. | lostjob_ind_2digit_broad ==.
tab D_indbroad2_switch
tab hryear4 D_indbroad2_switch

***********************************************************************
* year_displacement variables 
gen year_displaced_cat = 1 if year_displaced == 1990 & hryear4 == 1992
replace year_displaced_cat = 1 if year_displaced == 1991 
replace year_displaced_cat = 2 if year_displaced == 2001 
replace year_displaced_cat = 3 if year_displaced == 2008 | year_displaced == 2009 
replace year_displaced_cat = 4 if year_displaced == 2020 
replace year_displaced_cat = 5 if year_displaced_cat ==. & year_displaced !=. 

tab year_displaced_cat 
* generate dummies 
cap drop D_year_displaced_*
tab year_displaced_cat, gen(D_year_displaced_)
rename (D_year_displaced_1 D_year_displaced_2 D_year_displaced_3 D_year_displaced_4 D_year_displaced_5) /// 
	(D_year_displaced_1990 D_year_displaced_2001 D_year_displaced_2008 D_year_displaced_2020 D_year_displaced_expansion)

label def year_displaced_catL 1 "1990-1991" 2 "2001" 3 "2008-2009" 4 "2020" 5 "Other", replace 
label val year_displaced_cat year_displaced_catL 
tab year_displaced_cat

foreach i of numlist 1990 2001 2008 2020 {
	tab year_displaced hryear4 if D_year_displaced_`i' == 1
}

****------------------- recall variable: 3-digit -------------------***
* replace the "current occupation/ind" variables as missing if unemployed at survey 
foreach var of varlist occ_finer ind_finer D_occfiner_switch D_indfiner_switch {
	replace `var' = . if employed == 0 
}

* generate a "non-swtich" variable -- stay at same occupation/ind 
local occ_ind "occ ind" 
foreach i of local occ_ind {
	gen D_`i'finer_stay = 1 if `i'_finer == lostjob_`i'_major & ///
								`i'_finer != . 
	replace D_`i'finer_stay = 0 if `i'_finer != lostjob_`i'_major & /// 
								`i'_finer != . & lostjob_`i'_major != . 
}

count if D_occfiner_stay == 0 & occ_finer == .

gen D_recall_finer = 1 if D_occfiner_stay == 1 & D_indfiner_stay == 1 // both occ and ind are the same 
replace D_recall_finer = 0 if D_occfiner_stay == 0 | D_indfiner_stay == 0 
tab D_recall_finer

tab D_recall_finer employed // all employed 

label var D_recall_finer "Recalled"



************************************************************************
* label variables 
label define gestfipsL ///
	1 "AL" 2 "AK" 4 "AZ" 5 "AR" 6 "CA" 8 "CO" 9 "CT" 10 "DE" 11 "DC" 12 "FL" ///
	13 "GA" 15 "HI" 16 "ID" 17 "IL" 18 "IN" 19 "IA" 20 "KS" 21 "KY" 22 "LA" ///
	23 "ME" 24 "MD" 25 "MA" 26 "MI" 27 "MN" 28 "MS" 29 "MO" 30 "MT" 31 "NE" ///
	32 "NV" 33 "NH" 34 "NJ" 35 "NM" 36 "NY" 37 "NC" 38 "ND" 39 "OH" 40 "OK" ///
	41 "OR" 42 "PA" 44 "RI" 45 "SC" 46 "SD" 47 "TN" 48 "TX" 49 "UT" 50 "VT" ///
	51 "VA" 53 "WA" 54 "WV" 55 "WI" 56 "WY", replace 
label val gestfips gestfipsL 
	
rename (pwsupwgt pwsswgt) (DWSweight CPSweight)


label var hryear4 "Survey Year"
label var year_displaced "Displacement Year"

label var D_year_displaced_1990 "Displaced in 1990-91" 
label var D_year_displaced_2001 "Displaced in 2001" 
label var D_year_displaced_2008 "Displaced in 2008-09"
label var D_year_displaced_2020 "Displaced in 2020"  

lab var D_lostjob_tenure_lt1 "$<$1 yr of tenure"
lab var D_lostjob_tenure_1to3 "1-3 yrs of tenure"
lab var D_lostjob_tenure_4to6 "4-6 yrs of tenure"
lab var D_lostjob_tenure_7to12 "7-12 yrs of tenure"
lab var D_lostjob_tenure_12plus ">12 yrs of tenure"

lab var D_lths "Less than High School"
lab var D_hs "High School"
lab var D_sc "Some College"
lab var D_coll "College"
lab var D_coll_plus "Above College"

lab var ln_wk_rearning_predisp "Log Wkly Real Earnings Pre"
lab var ln_wk_rearning_postdisp "Log Wkly Real Earnings Post"
lab var ln_wk_rearning_change "Log Wkly Real Earnings Change"

label var disp_2yr "Displaced 2 yrs ago"
label var disp_3yr "Displaced 3 yrs ago"

label var D_ft_hr "Works >=35 hours in current job"
label var D_lostjob_pt "Worked <35 hours in lost job"
label var ft "Employed Full-Time"

label var D_age_20to24 "Age 20-24"
label var D_age_25to34 "Age 25-34"
label var D_age_35to44 "Age 35-44"
label var D_age_45to54 "Age 45-54"
label var D_age_55to64 "Age 55-64"

label var ub_rec_postdisp "Received UI Benefits"
label var vu_hwi_postdisp "Tightness"

*Keep the variables we use for analysis 
keep hryear4 year_displaced year_displaced_cat ///
	D_year_displaced_* ///
	wk_earning_* ln_wk_rearning_* ///
	ur_* vu_* ///
	lfstatus employed ///
	D_lostjob_pt D_ft_hr ///
	D_lostjob_tenure* D_lths D_hs D_sc D_coll D_coll_plus ///
	disp_* female black age D_age_* self_emp lostjob_class ///
	lostjob_ind* ind_maj lostjob_occ* occ_maj ///
	ub_rec_postdisp *weight D_recall_finer ///
	reason_displaced gestfips 

*Save
save "$dir_datapath\DWS8822all.dta", replace 

cap log close 