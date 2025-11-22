***********************************************************************************************************************
Date: 5/22/2023
By: Angela Guo, Pawel Krolikowski, Meifeng Yang 
Read Me file for DWS Economics Letters replication 
***********************************************************************************************************************

*** folder structure ***
1. data_in: this folder contains DWS data and other data sources to merge
	1.) README_DataSource.txt: details the sources for each dataset
	2.) rawdata: contains DWS data from the NBER
		- Contains dat and dct files for the raw DWS data. (1988 to 2018)
		- Contains the .csv files for 2020 and 2022 DWSs. 
	3.) converted_data_dta: Contains .dta files of DWS data from 1988-2022 after running step0_NBER_convert_to_dta.do.

2. data_out: this folder contains data in dta format for creating to the full data set
	- Contains CPI data ("cpiu.dta," "cpiu_annual.dta"), unemployment data ("ur_agg_predisp.dta"), and HWI and JOLTS data ("vu_hwi_postdisp.dta")
	- Contains the raw DWS data from 1988-2022 from step1_NBER_append_clean.do: "cps8822_all_raw.dta"
	- Contains the data file we use in analysis from step1_NBER_append_clean.do: "DWS8822all.dta"

3. programs: this folder contains the do files to produce the data and results
	1.) master.do: this is the master do file to run through steps 0 to 3
	2.) step0_NBER_convert_to_dta.do: runs through .do files in \programs\step0_NBER_covert_to_dta from 1988-2018 to import .dat files and 2020-2022 .csv files from the \data_in\rawdata folder and convert to Stata format.
		- Produces DWS data in dta format in \data_in\converted_data_dta
	3.) step1_NBER_append.do: appends dta-formatted DWS data from 1988 to 2022, merges in other sources (BLS, JOLTS), and creates variables used in analysis.
		- produces the appended DWSs: "cps8822all_raw.dta"
		- produces the data we use for analysis: "DWS8822all.dta".
	4.) step2_analysis.do: produces estimation results in the tables folder and figure1 in the figures folder using "DWS8822all.dta". Includes the sample restriction within this do file. 
	5.) step3_format_tables.do: pulls the csv tables produced from step2 and re-formats the results in xlsx format. 


4. tables: this folder contains the published regression results in both csv format and xlsx format
	- main folder has the properly formatted tables (with headings and panels) in xlsx from step3_format_tables.do
		1.) table1_earnings.xlsx
		2.) table2_hours.xlsx
		3.) table3_employment.xlsx
		4.) apdx_tableA1_summ_stats.xlsx
		5.) apdx_tableA2_summ_stats.xlsx
	- "csv" subfolder: has the csv-formatted tables from step2_analysis.do		
		1.) table1_earnings.csv
		2.) table2_hours.csv
		3.) table3_employment.csv
		4.) apdx_tableA1_summ_stats.csv
		5.) apdx_tableA2_summ_stats.csv
5. figures
	1.) figure1_earnings_ur.pdf: log difference of pre- and post-earnings vs. UR in displacement year
	2.) figure1_earnings_ur.png 

6. logs: include log files for each .do file. 

