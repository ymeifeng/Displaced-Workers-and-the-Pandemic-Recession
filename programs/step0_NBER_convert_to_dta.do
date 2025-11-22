********
* Author: Angela Guo and Meifeng Yang
* Created: 12/12/2022
* this file runs through all the do files to convert the .dat files to .dta format for 1988-2018
* Input folder: \data_in\rawdata
* Output folder: \data_in\converted_data_dta
cd "$dir_root\data_in\rawdata"

*Globals for step 0 
global dir_save_step0 "$dir_root\data_in\converted_data_dta"

cap log close 
log using "$dir_logs\step0_NBER_convert_to_dta.log", replace 

local files "cpsjan88 cpsjan90 cpsjan92 cpsfeb94 cpsfeb96 cpsfeb98 cpsfeb00 cpsjan02 cpsjan04 cpsjan06 cpsjan08 cpsjan10 cpsjan12 cpsjan14 cpsjan16 cpsjan18 cpsjan20 cpsjan22"

foreach file of local files {
    di "Start: `file'"
    include "$dir_programs\step0_NBER_convert_to_dta\\`file'.do"
	di "End."
}
log close 