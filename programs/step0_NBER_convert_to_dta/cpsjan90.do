clear all
set more off 


#delimit;
infix byte pesd1 362-362 // A-S33: in the past 5 years, has lost or left a job 
  byte pesd2 363-363 // A-S34: which of these reasons describes why no longer working at the job?
  byte pesd5a 364-364 // A-S35: did expect a layoff or had received AN of a layoff or a plant or business closing?
  byte pesd5 365-365 // A-S36: had been given a written AN?
  byte pesd6 366-366 // A-S36A: how long before was to have been laid off did receive that notice?
  double pes1icd 367-369 // A-S37B: what kind of business was that?
  double pes1ocd 370-373 // A-S37B: what kind of business was that?
  byte pescow1 374-374 // A-S37E: class of worker
  byte pesd17 375-375 // A-S38: was included in a group health insurance plan at that job?
  byte pesd3 376-376 // A-S39: when did last work at that job?
  byte pesd18a 377-378 // A-S40: how many years had workered continuously there when that job ended?
  byte pesd19 379-379 // A-S41: ft or pt 
  double prslwkly 380-383 // A-S42: weekly earning at that job ended ; topcoded at 1923
  byte pesd20 384-384 // A-S43: received ub after that job ended?
  byte pesd21 385-385 // A-S43A: exhaust ub ?
  byte pesd23 386-386 // A-S44: since job loss have moved to a different city or county to look for work or to take a different job?
  byte pesd25 387-389 // A-S45: after losing that job, how many weeks went by before started working again at another job?
  byte pesd24 390-390 // A-S45A: 1 if has not worked since losing that job 
  byte pesd27 391-391 // A-S46: now covered by any group health ins plan that are not medicare or medicaid ?
  double prscwkly 394-397 // A-S49: weekly earnings at current job?
  byte pesd26 398-398 // A-S50: how many jobs has had since working at this job?
  byte prdispwk 399-399 // or prsupsat? A-SUPTYP: 1=displaced worker, 2 = not displaced worker, 3 = noninterview, 4 = not in universe
  byte prsdind 400-402 // A-SDIND: major industry at lost job
  byte prsdocc 403-405 // A-SDOCC: major occuaption at lost job
  byte hrmonth 3-4 // month of survey 
  double hrhhid 102-113 // unique household identifier 
  byte huhhnum 6-6
	byte pulineno 114-115
	byte hrmis 35
	byte peage 120-121
	byte pesex 125
	byte perace 130
	byte hispdetorg 194-195
	byte pemaritl 122
	byte prnmchld 276
	byte a_hga 127-128
	byte a_hgc 129
	byte gestfips 83-84
	byte pemlr 198
	byte prwkstat 202 // full time or part time status 
	byte pehrusl1 185-186
	byte prhrusl2 136 // does usually work 35 hours or more a week at this job?
	byte peernhry 187 // is paid by the hour on this job?
	int peio1ocd 163-165 // OCCUPATION CODE FOR PRIMARY JOB
	byte prdtocc1 222-223 // DETAILED OCCUPATION RECODE - JOB 1 
	byte prmjocc1 220-221 // MAJOR OCCUPATION RECODE - job 1
	byte prmjocgr 220-221 // MAJOR OCCUPATION RECODE - job 1
	int peio1icd 160-162 // INDUSTRY CODE FOR PRIMARY JOB  
	byte prdtind1 218-219 // DETAILED INDUSTRY RECODE - JOB 1
	byte prmjind1 216-217 // MAJOR INDUSTRY RECODE - JOB 1    
	byte pragna 215 // AGRICULTURE/NON-AGRICULTURE INDUSTRY 
	byte peio1cow 166 // INDIVIDUAL CLASS OF WORKER COD ON FIRST JOB
	byte prdtcow1 227-228 // DETAILED CLASS OF WORKER RECODE - JOB 1
	double pwsswgt 248-256 // final weight
	byte prhrusl 207-208
using "cpsjan90.dat";
#delimit cr


gen hryear4 = 1990

replace pwsswgt=pwsswgt/100

replace prdispwk = 0 if prdispwk==2 // to keep consistent with later years 

* reformat household id 
tostring hrhhid, gen(hrhhidtemp) format(%18.0g)
rename hrhhid hrhhid_num 
rename hrhhidtemp hrhhid

*** clean up year-specific variable 

* class of workers values are different from 1996 and on. make earlier years consistent 
rename pescow1 pescow1_old
gen pescow1=.
replace pescow1 = 1 if pescow1_old==2 & pescow1 == . // federal gov 
replace pescow1 = 2 if pescow1_old==3 & pescow1 == . // state gov 
replace pescow1 = 3 if pescow1_old==4 & pescow1 == . // local gov 
replace pescow1 = 4 if pescow1_old==1 & pescow1 == . // private 
replace pescow1 = 8 if pescow1_old==7 & pescow1 == . // without pay
replace pescow1 = 11 if (pescow1_old==5| pescow1_old==6 ) & pescow1 == . // self-emp, incorporation status unknown 
replace pescow1 = . if pescow1_old==-9 | pescow1_old==-1

* Number of jobs since losing  reference job
rename pesd26 pesd26_old
gen pesd26 = .
replace pesd26 = pesd26_old 
replace pesd26 = pesd26_old-1 if inrange(pesd26_old, 1, 6) & pesd26==. // ranges from 1 to 6, which should subtract 1 to get 0 to 5 like in other years 

* whether have worked for pay since lost job 
rename pesd24 pesd24_old 
gen pesd24 = .
replace pesd24 = 1 if inrange(pesd25,1,99)
replace pesd24 = 2 if pesd24_old==1

* Not harmonized here. See step1.
* part/full time status (CPS monthly)
// rename prwkstat prwkstat_old 
// gen prwkstat=.
// replace prwkstat=1 if prwkstat_old==1
// replace prwkstat=2 if prwkstat_old==2
// replace prwkstat=3 if prwkstat_old==3
// replace prwkstat=6 if prwkstat_old==5
// replace prwkstat=7 if prwkstat_old==4
// replace prwkstat=11 if prwkstat_old==6
// replace prwkstat=12 if prwkstat_old==7

* does usually work 35 hours or more a week at this job?
rename prhrusl2 prhrusl2_old
gen prhrusl2=.
replace prhrusl2=3 if prhrusl2_old==1
replace prhrusl2=2 if prhrusl2_old==2


* using the above variable limits observation numbers.
* try a different version of prhrusl 
rename prhrusl prhrusl_old 
gen prhrusl = .
replace prhrusl=1 if prhrusl_old >= 6 & prhrusl_old <= 8 & prhrusl_old != . // 0-20
replace prhrusl=2 if prhrusl_old == 9 | prhrusl_old == 10 // 21-34
replace prhrusl=3 if prhrusl_old == 11 // 35-39
replace prhrusl=4 if prhrusl_old == 12 // 40
replace prhrusl=5 if prhrusl_old == 13 | prhrusl_old == 14 // 41-49
replace prhrusl=6 if prhrusl_old == 15 | prhrusl_old == 16 // 50+ 




* class of workers at survey time
rename peio1cow peio1cow_old
gen peio1cow=.
replace peio1cow = 1 if peio1cow_old==2 & peio1cow == . // federal gov 
replace peio1cow = 2 if peio1cow_old==3 & peio1cow == . // state gov 
replace peio1cow = 3 if peio1cow_old==4 & peio1cow == . // local gov 
replace peio1cow = 4 if peio1cow_old==1 & peio1cow == . // private 
replace peio1cow = 6 if peio1cow_old==5 & peio1cow == . // self-emp, incorp 
replace peio1cow = 7 if peio1cow_old==6 & peio1cow == . // self-emp, nonincorp 
replace peio1cow = 8 if peio1cow_old==7 & peio1cow == . // without pay
replace peio1cow = . if peio1cow_old==-9 | peio1cow_old==-1 | peio1cow_old==8

* gen a unit in year for tenure so can append easier later 
gen pesd18b=.
replace pesd18b=4 if pesd18a!=. & pesd18a<=59 // topcoded at 59

* number of child need to be recode by subtracting 1 to fit later year's label
rename prnmchld prnmchld_old 
gen prnmchld = .
replace prnmchld = -1 if prnmchld_old==0
replace prnmchld = prnmchld_old-1 if prnmchld_old>0
tab prnmchld

* labor force recode 
rename pemlr pemlr_old
gen pemlr = .
replace pemlr = 1 if pemlr_old ==1 // employed - at work 
replace pemlr = 2 if pemlr_old ==2 // employed - absent 
replace pemlr = 3 if pemlr_old ==4 // unemployed - on layoff 
replace pemlr = 4 if pemlr_old ==3 // unemployed - looking
replace pemlr = 7 if inrange(pemlr_old,5,7) // nilf-other 
/* values in 1990 and 1992: 
5: nilf - working w/o pay <15 hrs. temp. absent from w/o pay job 
6 : nilf - unavailable
7: other nilf

values in 1994 and on:
5   NOT IN LABOR FORCE-RETIRED
6   NOT IN LABOR FORCE-DISABLED
7   NOT IN LABOR FORCE-OTHER
*/


* years of schooling 
gen highestgrade = .
replace highestgrade = a_hga if a_hgc==1
replace highestgrade = a_hga-1 if a_hga>0 & a_hgc==2 & highestgrade==.

gen yr_schooling_raw = highestgrade
tab yr_schooling_raw

* generate a harmonized peeduca for appending later 
gen peeduca = .
replace peeduca = 31 if highestgrade==0 // none 
replace peeduca = 32 if inrange(highestgrade, 1,4) 
replace peeduca = 33 if inrange(highestgrade, 5,6) 
replace peeduca = 34 if inrange(highestgrade, 7,8) 
replace peeduca = 35 if highestgrade==9
replace peeduca = 36 if highestgrade==10
replace peeduca = 37 if highestgrade==11
replace peeduca = 38 if a_hga==12 & a_hgc==2
replace peeduca = 39 if highestgrade==12
replace peeduca = 40 if inrange(highestgrade, 13, 15) 
// replace peeduca = 41 if inrange(highestgrade, 1, 4) cannot be mapped, will overcount if do 
// replace peeduca = 42 if inrange(highestgrade, 1, 4) cannot be mapped, will overcount if do 
replace peeduca = 43 if highestgrade==16
replace peeduca = 44 if highestgrade==17
// replace peeduca = 45 if highestgrade==17 cannot be mapped, will overcount if do 
replace peeduca = 46 if highestgrade==18

* hispanic detail origin 
gen prhspnon = -1
replace prhspnon = 1 if inrange(hispdetorg,1,7)
replace prhspnon = 2 if hispdetorg==8
tab prhspnon,m


save  "$dir_save_step0\cpsjan1990.dta", replace 