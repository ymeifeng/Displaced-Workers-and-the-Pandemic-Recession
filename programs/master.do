* Last updated: 12/8/2022
* master.do
* this file runs the do files to clean data, produce tables, and figure
********************************************************************************
*Change directory path
global dir_root = "O:\Krolikowski\GuoKrolikowskiMeifeng_DWS\ReplicationCode\20230512_share"

global dir_datapath "$dir_root\data_out"
global dir_logs = "$dir_root\logs"
global dir_figures = "$dir_root\figures"
global dir_programs = "$dir_root\programs"
global dir_tables = "$dir_root\tables"
cd "$dir_root"

* STEP 0: convert DWS .dat files to .dta format for 1988-2018. Uncomment if necessary. 
include "$dir_programs/step0_NBER_convert_to_dta.do"

* STEP 1: append NBER data, clean, and create variables 
include "$dir_programs/step1_NBER_append_clean.do"

* STEP 2: create tables/figures 
include "$dir_programs/step2_analysis.do"

* STEP 3: format tables for publishing 
include "$dir_programs/step3_format_tables.do"