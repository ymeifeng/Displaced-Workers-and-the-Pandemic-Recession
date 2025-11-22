clear all
set more off 

#delimit;
infix byte pesd1 481-481 // A-S33: in the past 5 years, has lost or left a job 
  byte pesd2 482-482 // A-S34: which of these reasons describes why no longer working at the job?
  byte pesd5a 483-483 // A-S35: did expect a layoff or had received AN of a layoff or a plant or business closing?
  byte pesd5 484-484 // A-S36: had been given a written AN?
  byte pesd6 485-485 // A-S36A: how long before was to have been laid off did receive that notice?
  double pes1icd 487-489 // A-S37B: what kind of business was that?
  double pes1ocd 490-492 // A-S37B: what kind of business was that?
  byte pescow1 486-486 // A-S37E: class of worker
  byte pesd17 496-496 // A-S38: was included in a group health insurance plan at that job?
  byte pesd3 497-497 // A-S39: when did last work at that job?
  byte pesd18a 499-500 // A-S40: how many years had workered continuously there when that job ended?
  byte pesd19 498-498 // A-S41: ft or pt 
  double prslwkly 501-504 // A-S42: weekly earning at that job ended ; topcoded at 1923
  byte pesd20 505-505 // A-S43: received ub after that job ended?
  byte pesd21 506-506 // A-S43A: exhaust ub ?
  byte pesd23 507-507 // A-S44: since job loss have moved to a different city or county to look for work or to take a different job?
  byte pesd25 509-510 // A-S45: after losing that job, how many weeks went by before started working again at another job?
  byte pesd24 508-508 // A-S45A: 1 if has not worked since losing that job 
  byte pesd27 511-511 // A-S46: now covered by any group health ins plan that are not medicare or medicaid ?
  double prscwkly 512-515 // A-S49: weekly earnings at current job?
  byte pesd26 516-516 // A-S50: how many jobs has had since working at this job?
  byte prdispwk 519-519 // or prsupsat? A-SUPTYP: 1=displaced worker, 2 = not displaced worker, 3 = noninterview, 4 = not in universe
  byte prsdind 521-522 // A-SDIND: major industry at lost job
  byte prsdocc 523-524 // A-SDOCC: major occuaption at lost job
  double hrhhid 4-15 // unique household identifier 
  byte huhhnum 48
	byte pulineno 94-95
	byte hrmis 2
	byte peage 97-98
	byte pesex 101
	byte perace 100
	byte hispdetorg 155
	byte pemaritl 99
	byte prnmchld 440
	byte a_hga 103-104
	byte a_hgc 105
	byte gestfips 17-18
	byte pemlr 109 // employment status recode
	byte prwkstat 167 // full time or part time status
	byte pehrusl1 290-291 //usual hours worked per week
	byte prhrusl 52 // does usually work 35 hours or more a week at this job?
	byte peernhry 292 // is paid by the hour on this job?
	byte peio1ocd 377-379 // OCCUPATION CODE FOR PRIMARY JOB
	byte prdtocc1 370-371 // DETAILED OCCUPATION RECODE - JOB 1 
	byte prmjocc1 366-367 // MAJOR OCCUPATION RECODE - job 1
	byte peio1icd 221-222 // INDUSTRY CODE FOR PRIMARY JOB  
	byte prdtind1 223-224 // DETAILED INDUSTRY RECODE - JOB 1
	byte prmjind1 215-216 // MAJOR INDUSTRY RECODE - JOB 1    
	byte peio1cow 87 // INDIVIDUAL CLASS OF WORKER COD ON FIRST JOB
	byte prdtcow1 364-365 // DETAILED CLASS OF WORKER RECODE - JOB 1
	double pwsswgt 121-132 // final weight
using "cpsjan88.dat";
#delimit cr

gen hryear4 = 1988
gen hrmonth = 1 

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
// * part/full time status (CPS monthly)
// rename prwkstat prwkstat_old 
// gen prwkstat=.
// replace prwkstat=1 if prwkstat_old==0
// replace prwkstat=2 if prwkstat_old==1
// replace prwkstat=3 if prwkstat_old==2
// replace prwkstat=4 if prwkstat_old==4
// replace prwkstat=11 if prwkstat_old==3
// replace prwkstat=12 if prwkstat_old==5

* does usually work 35 hours or more a week at this job?
rename prhrusl prhrusl_old
gen prhrusl=.
replace prhrusl=3 if prhrusl_old==1
replace prhrusl=2 if prhrusl_old==2

* class of workers at survey time
rename peio1cow peio1cow_old
gen peio1cow=.
replace peio1cow = 1 if peio1cow_old==2 & peio1cow == . // all gov 
replace peio1cow = 4 if peio1cow_old==1 & peio1cow == . // private 
replace peio1cow = 6 if peio1cow_old==3 & peio1cow == . // self-emp, incorp 
replace peio1cow = 8 if peio1cow_old==4 & peio1cow == . // without pay
replace peio1cow = . if peio1cow_old==-9 | peio1cow_old==-1 |peio1cow_old==5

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
replace pemlr = 3 if pemlr_old ==3 // unemployed - looking
replace pemlr = 7 if inrange(pemlr_old,4,7) // nilf-other 
/* values in 1988: 
4: nilf - home
5: nilf - school 
6 : nilf - unavailable
7: other nilf (include retired)

values in 1996 and on:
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

*** generate fips code from census state code 
rename gestfips statecensus
gen gestfips = .
replace gestfips=1 if statecensus==63 // Alabama
replace gestfips=2 if statecensus==94 // Alaska
replace gestfips=4 if statecensus==86 // Arizona
replace gestfips=5 if statecensus==71 // Arkansas
replace gestfips=6 if statecensus==93 // California
replace gestfips=8 if statecensus==84 // Colorado
replace gestfips=9 if statecensus==16 // Connecticut
replace gestfips=10 if statecensus==51 // Delaware
replace gestfips=11 if statecensus==53 // Delaware
replace gestfips=12 if statecensus==59 // Florida
replace gestfips=13 if statecensus==58 // Georgia
replace gestfips=15 if statecensus==95 // Hawaii
replace gestfips=16 if statecensus==82 // Idaho
replace gestfips=17 if statecensus==33 // Illinois
replace gestfips=18 if statecensus==32 // Indiana
replace gestfips=19 if statecensus==42 // Iowa
replace gestfips=20 if statecensus==47 // Kansas
replace gestfips=21 if statecensus==61 // Kentucky
replace gestfips=22 if statecensus==72 // Louisiana
replace gestfips=23 if statecensus==11 // Maine
replace gestfips=24 if statecensus==52 // Maryland
replace gestfips=25 if statecensus==14 // Massachusetts
replace gestfips=26 if statecensus==34 // Michigan
replace gestfips=27 if statecensus==41 // Minnesota
replace gestfips=28 if statecensus==64 // Mississippi
replace gestfips=29 if statecensus==43 // Missouri
replace gestfips=30 if statecensus==81 // Montana
replace gestfips=31 if statecensus==46 // Nebraska
replace gestfips=32 if statecensus==88 // Nevada
replace gestfips=33 if statecensus==12 // New Hampshire
replace gestfips=34 if statecensus==22 // New Jersey
replace gestfips=35 if statecensus==85 // New Mexico
replace gestfips=36 if statecensus==21 // New York
replace gestfips=37 if statecensus==56 // North Carolina
replace gestfips=38 if statecensus==44 // North Dakota
replace gestfips=39 if statecensus==31 // Ohio
replace gestfips=40 if statecensus==73 // Oklahoma
replace gestfips=41 if statecensus==92 // Oregon
replace gestfips=42 if statecensus==23 // Pennsylvania
replace gestfips=44 if statecensus==15 // Rhode Island
replace gestfips=45 if statecensus==57 // South Carolina
replace gestfips=46 if statecensus==45 // South Dakota
replace gestfips=47 if statecensus==62 // Tennessee
replace gestfips=48 if statecensus==74 // Texas
replace gestfips=49 if statecensus==87 // Utah
replace gestfips=50 if statecensus==13 // Vermont
replace gestfips=51 if statecensus==54 // Virginia
replace gestfips=53 if statecensus==91 // Washington
replace gestfips=54 if statecensus==55 // West Virginia
replace gestfips=55 if statecensus==35 // Wisconsin
replace gestfips=56 if statecensus==83 // Wyoming


save  "$dir_save_step0\cpsjan1988.dta", replace 
