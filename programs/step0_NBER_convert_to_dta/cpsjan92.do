clear all
set mem 500m

/*------------------------------------------------
  by Jean Roth Wed Nov  4 16:52:55 EST 2009
  Please report errors to jroth@nber.org
  NOTE:  This program is distributed under the GNU GPL. 
  See end of this file and http://www.gnu.org/licenses/ for details.
  Run with do cpsfeb96
----------------------------------------------- */

/* The following line should contain
   the complete path and name of the raw data file.
   On a PC, use backslashes in paths as in C:\  */   
*cd "C:\Users\12132\Dropbox (University of Michigan)\Advance_notice\DWS\rawdata\NBER"

local dat_name "cpsjan92.dat"

/* The following line should contain the path to your output '.dta' file */

local dta_name "cpsjan1992.dta"

/* The following line should contain the path to the data dictionary file */

local dct_name "cpsjan92.dct"

/* The line below does NOT need to be changed */

quietly infile using "`dct_name'", using("`dat_name'") clear

/*------------------------------------------------

  All items, except those with one character, also can have values
  of -1, -2, or -3 even if the values are not in the documentation
  The meaning is
       -1 .Blank or not in universe
       -2 .Don't know
       -3 .Refused

  The following changes in variable names have been made, if necessary:
      '$' to 'd';            '-' to '_';              '%' to 'p';
      ($ = unedited data;     - = edited data;         % = allocated data)

  Decimal places have been made explict in the dictionary file.  
  Stata resolves a missing value of -1 / # of decimal places as a missing value.  
 -----------------------------------------------*/

#delimit cr

replace hryear4=1990+hryear4

replace prdispwk = 0 if prdispwk==2 // to keep consistent with later years 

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

* whether have worked for pay since lost job 
rename pesd24 pesd24_old 
gen pesd24 = .
replace pesd24 = 1 if inrange(pesd25,1,99)
replace pesd24 = 2 if pesd24_old==1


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


* hispanic detail origin 
gen prhspnon = -1
replace prhspnon = 1 if inrange(a_reorgn,1,7)
replace prhspnon = 2 if a_reorgn==8
tab prhspnon,m


compress
saveold "$dir_save_step0\\`dta_name'" , replace

/*
Copyright 2009 shared by the National Bureau of Economic Research and Jean Roth

National Bureau of Economic Research.
1050 Massachusetts Avenue
Cambridge, MA 02138
jroth@nber.org

This program and all programs referenced in it are free software. You
can redistribute the program or modify it under the terms of the GNU
General Public License as published by the Free Software Foundation;
either version 2 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program; if not, write to the Free Software
Foundation, Inc., 59 Temple Place, Suite 330, Boston, MA  02111-1307
USA.
*/