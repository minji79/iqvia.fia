
directory: cd /dcs07/hpm/data/iqvia_fia
cd /dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/

cd /dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2017
caap_long_updated

cd /dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/longitudinal
caap_long_updated.sas7bvew
plan_pt_yr.sas7bvew

/* session 정리 */
;*';*";*/;quit;run;
%mend;


/* run sas */
rm ~/.config/chromium/Singleton*
srun --pty --x11 --partition sas bash
module load sas
sas -helpbrowser SAS -xrm "SAS.webBrowser:'/usr/bin/chromium-browser'" -xrm "SAS.helpBrowser:'/usr/bin/chromium-browser'"

/* set library */
libname input "/dcs07/hpm/data/iqvia_fia/caap";   /* my own directory */

libname long "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/longitudinal";
libname yr2017 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2017";
libname yr2018 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2018";
libname yr2019 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2019";
libname yr2020 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2020";
libname yr2021 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2021";
libname yr2022 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2022";
libname yr2023 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2023";
libname yr2024 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2024";
libname yr2025 "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_data_pipeline/copay_accumulator_minji/analyst_starter/v1.0.0_2026-11-21/annual/2025";

libname coupon "/dcs07/hpm/data/iqvia_fia/glp1_disc/glp1_coupon";   /* glp1 coupon */
libname disc "/dcs07/hpm/data/iqvia_fia/glp1_disc";   /* discontinuation study data */
libname home "/dcs07/hpm/data/iqvia_fia";   /* home directory */
libname fia100 "/dcs07/hpm/data/iqvia_fia/full_raw";   /* 100% rqw data */
libname ref "/dcs07/hpm/data/iqvia_fia/ref";   /* reference files */
libname red "/dcs07/hpm/data/iqvia_fia/reduced";   /* reference files */
libname glp1 "/dcs04/hpm/data/iqvia_fia/glp1_paper/data";
libname biosim "/dcs07/hpm/data/iqvia_fia/biosim";   /* for reference files */
libname fast "/fastscratch/myscratch/mkim";   /* my fastbarch with 1 TB memory */


/* test */
data input.caap17_long_v00 (compress=yes); set yr2017.caap_ready; where include_updated = 1; run;
data input.caap17_legacy_1725_v00 (compress=yes); set yr2017.caap_ready; where include_legacy_1725 = 1; run;
proc contents data=input.caap17_long_v00; run;
proc contents data=input.caap17_legacy_1725_v00; run;
proc delete data=input.caap17_legacy_1725_v00 input.caap17_long_v00; run;

/* yearly files */
data view=yr2017.caap_long_legacy_1725; describe; run; /* to check */ 

data input.caap17_long_v00 (compress=yes); set yr2017.caap_ready; where include_updated = 1; run;
data input.caap18_long_v00 (compress=yes); set yr2018.caap_ready; where include_updated = 1; run;
data input.caap19_long_v00 (compress=yes); set yr2019.caap_ready; where include_updated = 1; run;
data input.caap20_long_v00 (compress=yes); set yr2020.caap_ready; where include_updated = 1; run;
data input.caap21_long_v00 (compress=yes); set yr2021.caap_ready; where include_updated = 1; run;
data input.caap22_long_v00 (compress=yes); set yr2022.caap_ready; where include_updated = 1; run;
data input.caap23_long_v00 (compress=yes); set yr2023.caap_ready; where include_updated = 1; run;
data input.caap24_long_v00 (compress=yes); set yr2024.caap_ready; where include_updated = 1; run;
data input.caap25_long_v00 (compress=yes); set yr2025.caap_ready; where include_updated = 1; run;

proc contents data=input.caap17_long_v00; run;
proc freq data=input.caap17_long_v00; table plan_type; run;
proc freq data=input.caap17_long_v00; table market; run;
proc freq data=input.caap17_long_v00; table market2; run;



/* from longitudinal file */
data view=long.caap_long_updated; describe; run; /* to check */ 
data view=long.caap_ready;        describe; run; /* to check */ 
data view=long.plan_pt_yr;        describe; run; /* to check */ 

data input.plan_pt_yr(compress=yes);
  length patient_id $24 main_plan $20;  
  set yr2017.plan_pt_yr yr2018.plan_pt_yr yr2019.plan_pt_yr
      yr2020.plan_pt_yr yr2021.plan_pt_yr yr2022.plan_pt_yr
      yr2023.plan_pt_yr yr2024.plan_pt_yr yr2025.plan_pt_yr;
run;

/*
data input.caap1725_long_v00(compress=yes);
  set yr2017.caap_ready yr2018.caap_ready yr2019.caap_ready
      yr2020.caap_ready yr2021.caap_ready yr2022.caap_ready
      yr2023.caap_ready yr2024.caap_ready yr2025.caap_ready;
  where include_updated = 1;
run;
*/

proc contents data=input.plan_pt_yr; run;
proc print data=input.plan_pt_yr  (obs=20); run;









/*==========================================================================================================================*
 | Marge with files:
 *==========================================================================================================================*/
 
/* convert data */
LevyPDRJRV_25.dta


/* 2025 ~ sep */
proc contents data=biosim.RxFact2025_clean; run;
proc means data=biosim.RxFact2025_clean; var svc_dt; run;
proc print data=biosim.RxFact2025_clean (obs=10); var svc_dt; where svc_dt > "01OCT2025"d; run;


proc contents data=input.RxFact_2018_2024_ili; run; /* 2018-2024 */



* new product files;
"/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_pipeline_release_hardened/scratch/v1.0.0_2017_2025_full_year_hardened_candidate/enriched/product_reference.parquet"

/* 2017-2024 raw data */
/*  1-3Q 2025 raw data */
/*  4Q 2025 raw data */
/dcs07/hpm/data/iqvia_fia/full_raw/2025_addon/Q42025RxFact.txt



proc contents data=input.RxFact_2018_2024_ili; run;

proc contents data=biosim.rxfact2025; run;
proc contents data=biosim.patient; run;
proc contents data=biosim.plan; run;
proc freq data=biosim.plan; table model_type_name; run;
proc freq data=biosim.plan; table model_type; run;


proc contents data=biosim.provider; run;
proc contents data=input.LevyPDRJRV; run;
proc contents data=input.redbook2019; run;
proc print data=coupon.redbook2019 (obs=5); run;

/* redbook location : /dcs07/hpm/data/iqvia_fia/ref/redbook */
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/Xredbook2025.dta" out=input.redbook2025 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/Xredbook2024.dta" out=input.redbook2024 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2023.dta" out=input.redbook2023 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2022.dta" out=input.redbook2022 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2021.dta" out=input.redbook2021 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2020.dta" out=input.redbook2020 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2019.dta" out=input.redbook2019 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2018.dta" out=input.redbook2018 dbms=dta replace; run;
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/redbook/redbook2017.dta" out=input.redbook2017 dbms=dta replace; run;

/* usc4 file location : /dcs07/hpm/data/iqvia_fia/ref/usc4 */
proc import datafile="/dcs07/hpm/data/iqvia_fia/ref/usc4.dta" out=input.usc4 dbms=dta replace; run;

/* PDRJRV full year 2025 : /dcs07/hpm/data/iqvia_fia/ref/usc4 */
proc import datafile="/dcs07/hpm/data/iqvia_fia/full_raw/2025_addon/LevyPDRJRV_25.dta" out=biosim.LevyPDRJRV_25_full dbms=dta replace; run;

/* product files */
proc contents data=biosim.product; run; /* 18-24 */

/* convert parquet -> sas file
"/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_pipeline_release_hardened/scratch/v1.0.0_2017_2025_full_year_hardened_candidate/enriched/product_reference.parquet"
It has a ~4000 more ndcs than the older one, which I think makes sense (it was the 9 new months of product launches) 
To your question on specialty, is there any meaningful difference between the variable?  I thought one is the abbreviation and description is the full name? IE FM = Family Medicine. Or is it something else?
I think the codebook is just saying we are taking IQVIA for its word that those are what the abbreviations mean, we don’t have some versioned taxonomy. But im not entirely sure./
*/

srun --pty --x11 --partition sas bash
module load R
module load rstudio
rstudio

library(arrow)
library(haven)

in_file  <- "/dcs07/hpm/data/iqvia_fia/codex_levy/rxfact_pipeline_release_hardened/scratch/v1.0.0_2017_2025_full_year_hardened_candidate/enriched/product_reference.parquet"
out_file <- "/dcs07/hpm/data/iqvia_fia/biosim/product_25sep.dta" 

df <- read_parquet(in_file)

* check
dim(df)
str(df)

# save into dta
write_dta(df, out_file, version = 15)



/*============================================================*
 | 1. set yealy datasets
 *============================================================*/
* from 2025;
data input.rx25sep_v00; set biosim.RxFact2025_clean; run;

* from 2017-2024;
data input.rx17_v00; set disc.RxFact_2018_2024_ili; if year=2017; run;
data input.rx18_v00; set disc.RxFact_2018_2024_ili; if year=2018; run;
data input.rx19_v00; set disc.RxFact_2018_2024_ili; if year=2019; run;
data input.rx20_v00; set disc.RxFact_2018_2024_ili; if year=2020; run;
data input.rx21_v00; set disc.RxFact_2018_2024_ili; if year=2021; run;
data input.rx22_v00; set disc.RxFact_2018_2024_ili; if year=2022; run;
data input.rx23_v00; set disc.RxFact_2018_2024_ili; if year=2023; run;
data input.rx24_v00; set disc.RxFact_2018_2024_ili; if year=2024; run;




/*============================================================*
 | 2. merge with patient file
 *============================================================*/
proc contents data=biosim.patient; run;

%macro yearly(data=, refer=);
proc sql;
	create table &data as
 	select distinct a.*, b.patient_birth_year, b.patient_gender, b.patient_state
	from &refer as a
 	left join biosim.patient as b
  	on a.patient_id = b.patient_id;
quit;

%mend yearly;
%yearly(data=input.rx18_v01, refer=input.rx18_v00);
%yearly(data=input.rx19_v01, refer=input.rx19_v00);
%yearly(data=input.rx20_v01, refer=input.rx20_v00);
%yearly(data=input.rx21_v01, refer=input.rx21_v00);
%yearly(data=input.rx22_v01, refer=input.rx22_v00);
%yearly(data=input.rx23_v01, refer=input.rx23_v00);
%yearly(data=input.rx24_v01, refer=input.rx24_v00); 
%yearly(data=input.rx25sep_v01, refer=input.rx25sep_v00); 

%yearly(data=input.rx17_v01, refer=input.rx17_v00); /* did */


/* age = age_at_claim */






* remove the duplication;
%macro yearly(data=, dup=, refer=);
proc sort data=&refer; by patient_id claim_id; run;
data &dup; set &refer; by patient_id claim_id; if first.claim_id = 0 or first.patient_id = 0; run;
data &data; merge &refer (in=a) &dup (in=b); by patient_id claim_id; if a and not b; run;

%mend yearly;
%yearly(data=input.rx17_v02, dup=rx17_dup, refer=input.rx17_v01);
%yearly(data=input.rx18_v02, dup=rx18_dup, refer=input.rx18_v01);
%yearly(data=input.rx19_v02, dup=rx19_dup, refer=input.rx19_v01);
%yearly(data=input.rx20_v02, dup=rx20_dup, refer=input.rx20_v01);
%yearly(data=input.rx21_v02, dup=rx21_dup, refer=input.rx21_v01);
%yearly(data=input.rx22_v02, dup=rx22_dup, refer=input.rx22_v01);
%yearly(data=input.rx23_v02, dup=rx23_dup, refer=input.rx23_v01);
%yearly(data=input.rx24_v02, dup=rx24_dup, refer=input.rx24_v01);     /* 235,586,076 */

/*============================================================*
 | 2. merge with product file
 *============================================================*/
proc contents data=biosim.product; run; /* 18-24 */


%macro yearly(data=, refer=);
proc sql;
	create table &data as
 	select distinct a.*, b.patient_birth_year, b.patient_gender, b.patient_state, b.patient_zip3
	from &refer as a
 	left join input.patient_clean as b
  	on a.patient_id = b.patient_id and a.year = b.year;
quit;

%mend yearly;
%yearly(data=input.rx17_v01, refer=input.rx17_v00);
%yearly(data=input.rx18_v01, refer=input.rx18_v00);
%yearly(data=input.rx19_v01, refer=input.rx19_v00);
%yearly(data=input.rx20_v01, refer=input.rx20_v00);
%yearly(data=input.rx21_v01, refer=input.rx21_v00);
%yearly(data=input.rx22_v01, refer=input.rx22_v00);
%yearly(data=input.rx23_v01, refer=input.rx23_v00);
%yearly(data=input.rx24_v01, refer=input.rx24_v00); 
%yearly(data=input.rx25sep_v01, refer=input.rx25sep_v00); 




