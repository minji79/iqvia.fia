
/*****************************************************************************
  CAAP - Table 1. Unadjusted comparisons of prescription access, utilization,
  and spending outcomes by state ban adoption in the pre- and post-adoption
  periods

  Sample  : Never = claims with ban = 0 (all years)
            Pre   = ban = 1, svc_dt <  eff_date, year in pffy - 2, -1
            Post  = ban = 1, svc_dt >= eff_date, year in pffy + 0, +1
            (pffy = policy_first_full_year)
  Total   : Never + Pre + Post
  Diff    : Post - Pre among ever adopters
            - mean / % rows : linear regression, SE clustered by patient_id
            - median row    : Post median - Pre median, Wilcoxon rank-sum p
            - N rows        : no test
*****************************************************************************/

/*============================================================================
  STEP 1. Claim level: assign group (Never / Pre / Post)
============================================================================*/
%let indata = input.caap1725_long_v00;   /* analysis dataset */

data input.t1_claim;
  set &indata(keep=patient_id usc4 svc_dt ban eff_date policy_first_full_year
                   patient_state patient_age patient_gender plan_type market
                   total_cost_complete coupon_use);
  where not missing(svc_dt) and not missing(usc4);
  length grp $5 statecode $2;
  yr = year(svc_dt);

  if ban = 0 then grp = 'Never';
  else if ban = 1 then do;
    pffy = policy_first_full_year;
    if missing(pffy) and not missing(eff_date) then
       pffy = year(eff_date) + (eff_date > mdy(1,1,year(eff_date)));
    rel_yr = yr - pffy;
    if      svc_dt <  eff_date and rel_yr in (-2, -1) then grp = 'Pre';
    else if svc_dt >= eff_date and rel_yr in ( 0,  1) then grp = 'Post';
    else delete;
  end;
  else delete;

  post      = (grp = 'Post');
  statecode = upcase(strip(patient_state));
  plan_type = lowcase(strip(plan_type));
run;

proc freq data=input.t1_claim;
  tables grp plan_type / missing;
run;


/*============================================================================
  STEP 2. Patient-level dataset (one row per patient per column, Total incl.)
============================================================================*/
/* 2-1. Age and sex */
proc sql;
  create table _pt_demo as
  select patient_id, grp,
         min(patient_age)                        as age,
         100 * max(upcase(patient_gender) = 'F') as female
  from input.t1_claim
  group by patient_id, grp
  union all
  select patient_id, 'Total' as grp,
         min(patient_age),
         100 * max(upcase(patient_gender) = 'F')
  from input.t1_claim
  group by patient_id;

/* 2-2. Plan type with the most claims */
  create table _pt_plan as
  select patient_id, grp, plan_type, count(*) as n
  from input.t1_claim
  group by patient_id, grp, plan_type
  union all
  select patient_id, 'Total' as grp, plan_type, count(*) as n
  from input.t1_claim
  group by patient_id, plan_type;
quit;

proc sort data=_pt_plan;
  by patient_id grp descending n;
run;

data _pt_plan;
  set _pt_plan;
  by patient_id grp;
  if first.grp;
  keep patient_id grp plan_type;
run;

/* 2-3. Merge */
proc sort data=_pt_demo; by patient_id grp; run;

data input.t1_pt;
  merge _pt_demo _pt_plan;
  by patient_id grp;
  post     = (grp = 'Post');
  pt_state = 100 * (plan_type = 'state');
  pt_hix   = 100 * (plan_type = 'hix');
  pt_oth   = 100 * (plan_type = 'other_commercials');
run;

proc freq data=input.t1_pt;
  tables grp grp*plan_type / missing;
run;


/*============================================================================
  STEP 3. Top 10 USC3 markets by number of claims (all years, Total column)
          'Other' is excluded from the ranking
============================================================================*/
proc freq data=input.t1_claim order=freq noprint;
  tables market / out=_mk;
run;

/* save the top 10 with their table row numbers (ord 14-23) */
data input.top10_mk;
  set _mk(where=(not missing(market)
                 and upcase(strip(market)) not in ('OTHER', 'OTHERS'))
          obs=10);
  rank = _n_;
  ord  = 13 + rank;
  length mk_name $60;
  mk_name = market;
  call symputx(cats('mk', rank), market, 'G');
  keep market mk_name rank ord count percent;
run;

proc print data=input.top10_mk noobs; run;

/* claim-level indicators (0/100) for the top 10 markets */
data input.t1_claim_v / view=input.t1_claim_v;
  set input.t1_claim;
  mk1  = 100 * (market = "&mk1");
  mk2  = 100 * (market = "&mk2");
  mk3  = 100 * (market = "&mk3");
  mk4  = 100 * (market = "&mk4");
  mk5  = 100 * (market = "&mk5");
  mk6  = 100 * (market = "&mk6");
  mk7  = 100 * (market = "&mk7");
  mk8  = 100 * (market = "&mk8");
  mk9  = 100 * (market = "&mk9");
  mk10 = 100 * (market = "&mk10");
run;


/*============================================================================
  STEP 4. Macros (numbers only; labels are added in STEP 6)
============================================================================*/
proc datasets lib=work nolist;
  delete t1_raw;
quit;

/* 4-0. Stack result rows (keeps all variables) */
%macro addrow;
  %if %sysfunc(exist(t1_raw)) %then %do;
    data t1_raw;
      set t1_raw _row;
    run;
  %end;
  %else %do;
    data t1_raw;
      set _row;
    run;
  %end;
%mend addrow;

/* 4-1. N rows: Total / Never / Pre / Post */
%macro cnt(data=, stat=, ord=);
  proc sql;
    create table _c as
    select 'Total' as grp length=5, &stat as v from &data
    union all
    select grp, &stat as v from &data group by grp;
  quit;

  proc transpose data=_c out=_ct(drop=_name_) prefix=v_;
    id grp;
    var v;
  run;

  data _row;
    length rtype $4;
    set _ct;
    ord = &ord;
    rtype = 'cnt';
  run;

  %addrow;
%mend cnt;

/* 4-2. mean (SD) or N (%) rows + Post - Pre test */
/*      type=mean : var is continuous                 */
/*      type=pct  : var is 0/100 indicator            */
/*      hastot=Y  : Total rows already in the data    */
%macro mrow(data=, var=, ord=, type=mean, hastot=N);

  %if &hastot = Y %then %do;
    proc means data=&data noprint nway;
      class grp;
      var &var;
      output out=_s mean=m std=s sum=sm;
    run;
  %end;
  %else %do;
    proc means data=&data noprint;
      class grp;
      types () grp;
      var &var;
      output out=_s mean=m std=s sum=sm;
    run;
  %end;

  data _s;
    set _s;
    if _type_ = 0 then grp = 'Total';
    n = sm / 100;
  run;

  proc transpose data=_s out=_m(drop=_name_)  prefix=m_; id grp; var m; run;
  proc transpose data=_s out=_sd(drop=_name_) prefix=s_; id grp; var s; run;
  proc transpose data=_s out=_n(drop=_name_)  prefix=n_; id grp; var n; run;

  ods select ParameterEstimates;
  proc surveyreg data=&data(where=(grp in ('Pre','Post')));
    cluster patient_id;
    model &var = post / solution clparm;
    ods output ParameterEstimates=_pe;
  run;
  ods select all;

  data _row;
    length rtype $4;
    merge _m _sd _n
          _pe(where=(upcase(Parameter) = 'POST')
              keep=Parameter Estimate LowerCL UpperCL Probt);
    ord = &ord;
    rtype = "&type";
    drop Parameter;
  run;

  %addrow;
%mend mrow;


/*============================================================================
  STEP 5. Rows
============================================================================*/
/* States, Unique patients */
%cnt(data=input.t1_claim, stat=count(distinct statecode),  ord=1);
%cnt(data=input.t1_claim, stat=count(distinct patient_id), ord=2);

/* Patient characteristics */
%mrow(data=input.t1_pt, var=age,      ord=4, type=mean, hastot=Y);
%mrow(data=input.t1_pt, var=female,   ord=5, type=pct,  hastot=Y);
%mrow(data=input.t1_pt, var=pt_state, ord=7, type=pct,  hastot=Y);
%mrow(data=input.t1_pt, var=pt_hix,   ord=8, type=pct,  hastot=Y);
%mrow(data=input.t1_pt, var=pt_oth,   ord=9, type=pct,  hastot=Y);

/* Claim characteristics */
%cnt(data=input.t1_claim, stat=count(*), ord=12);

/* Top 10 USC3 markets: claims N (% of claims in the column) */
%mrow(data=input.t1_claim_v, var=mk1,  ord=14, type=pct);
%mrow(data=input.t1_claim_v, var=mk2,  ord=15, type=pct);
%mrow(data=input.t1_claim_v, var=mk3,  ord=16, type=pct);
%mrow(data=input.t1_claim_v, var=mk4,  ord=17, type=pct);
%mrow(data=input.t1_claim_v, var=mk5,  ord=18, type=pct);
%mrow(data=input.t1_claim_v, var=mk6,  ord=19, type=pct);
%mrow(data=input.t1_claim_v, var=mk7,  ord=20, type=pct);
%mrow(data=input.t1_claim_v, var=mk8,  ord=21, type=pct);
%mrow(data=input.t1_claim_v, var=mk9,  ord=22, type=pct);
%mrow(data=input.t1_claim_v, var=mk10, ord=23, type=pct);

/* Total drug cost per claim: median (IQR) */
proc means data=input.t1_claim noprint qmethod=p2;
  class grp;
  types () grp;
  var total_cost_complete;
  output out=_s median=med q1=q1 q3=q3;
run;

data _s;
  set _s;
  if _type_ = 0 then grp = 'Total';
run;

proc transpose data=_s out=_md(drop=_name_) prefix=med_; id grp; var med; run;
proc transpose data=_s out=_q1(drop=_name_) prefix=q1_;  id grp; var q1;  run;
proc transpose data=_s out=_q3(drop=_name_) prefix=q3_;  id grp; var q3;  run;

ods select WilcoxonTest;
proc npar1way data=input.t1_claim(where=(grp in ('Pre','Post'))) wilcoxon;
  class grp;
  var total_cost_complete;
  ods output WilcoxonTest=_w;
run;
ods select all;

data _w2;
  set _w;
  Probt = Prob2;                 /* two-sided p, normal approximation */
  keep Probt;
run;

data _row;
  length rtype $4;
  merge _md _q1 _q3 _w2;
  ord = 25;
  rtype = 'med';
  Estimate = med_Post - med_Pre;
run;

%addrow;

/* save results so STEP 5 does not need to be rerun */
data input.t1_raw;
  set t1_raw;
run;


/*============================================================================
  STEP 6. Format the table
============================================================================*/
data t1_raw;
  set input.t1_raw;
run;

data _hdr;
  length rtype $4;
  input ord rtype $;
  datalines;
3 hdr
6 hdr
11 hdr
13 hdr
;
run;

data t1_all;
  set t1_raw _hdr;
run;

proc sort data=t1_all; by ord; run;

proc sort data=input.top10_mk(keep=ord mk_name) out=_lbl;
  by ord;
run;

data t1_all;
  merge t1_all(in=x) _lbl;
  by ord;
  if x;
run;

data input.table1;
  set t1_all;
  length characteristic $80 total never pre_ever post_ever $35 diff $40 pval $10;

  select (ord);
    when (1)  characteristic = 'States, N';
    when (2)  characteristic = 'Unique patients, N';
    when (3)  characteristic = 'Patient characteristics';
    when (4)  characteristic = 'Age, mean (SD)';
    when (5)  characteristic = 'Female, N (%)';
    when (6)  characteristic = 'Plan Type, N (%)';
    when (7)  characteristic = '   State';
    when (8)  characteristic = '   HIX';
    when (9)  characteristic = '   Other commercials';
    when (11) characteristic = 'Claim characteristics';
    when (12) characteristic = 'Prescription claims, N';
    when (13) characteristic = 'Most common USC level 3 therapeutic markets, N (%)';
    when (14, 15, 16, 17, 18, 19, 20, 21, 22, 23)
              characteristic = '   ' || strip(mk_name);
    when (25) characteristic = 'Total drug cost per claim, $ median (IQR)';
    otherwise;
  end;

  if rtype = 'cnt' then do;
    total     = put(v_Total, comma15.);
    never     = put(v_Never, comma15.);
    pre_ever  = put(v_Pre,   comma15.);
    post_ever = put(v_Post,  comma15.);
  end;
  else if rtype = 'mean' then do;
    total     = catx(' ', put(m_Total, comma12.1), cats('(', put(s_Total, comma12.1), ')'));
    never     = catx(' ', put(m_Never, comma12.1), cats('(', put(s_Never, comma12.1), ')'));
    pre_ever  = catx(' ', put(m_Pre,   comma12.1), cats('(', put(s_Pre,   comma12.1), ')'));
    post_ever = catx(' ', put(m_Post,  comma12.1), cats('(', put(s_Post,  comma12.1), ')'));
  end;
  else if rtype = 'pct' then do;
    total     = catx(' ', put(n_Total, comma15.), cats('(', put(m_Total, 8.1), ')'));
    never     = catx(' ', put(n_Never, comma15.), cats('(', put(m_Never, 8.1), ')'));
    pre_ever  = catx(' ', put(n_Pre,   comma15.), cats('(', put(m_Pre,   8.1), ')'));
    post_ever = catx(' ', put(n_Post,  comma15.), cats('(', put(m_Post,  8.1), ')'));
  end;
  else if rtype = 'med' then do;
    total     = catx(' ', put(med_Total, comma12.1),
                     cats('(', put(q1_Total, comma12.1), '-', put(q3_Total, comma12.1), ')'));
    never     = catx(' ', put(med_Never, comma12.1),
                     cats('(', put(q1_Never, comma12.1), '-', put(q3_Never, comma12.1), ')'));
    pre_ever  = catx(' ', put(med_Pre, comma12.1),
                     cats('(', put(q1_Pre, comma12.1), '-', put(q3_Pre, comma12.1), ')'));
    post_ever = catx(' ', put(med_Post, comma12.1),
                     cats('(', put(q1_Post, comma12.1), '-', put(q3_Post, comma12.1), ')'));
  end;

  if rtype in ('mean', 'pct') then do;
    diff = catx(' ', put(Estimate, comma10.1),
                cats('(', put(LowerCL, comma10.1), ', ', put(UpperCL, comma10.1), ')'));
    pval = put(Probt, pvalue6.4);
  end;
  else if rtype = 'med' then do;
    diff = put(Estimate, comma10.1);
    pval = put(Probt, pvalue6.4);
  end;

  keep characteristic total never pre_ever post_ever diff pval;
run;

proc print data=input.table1 noobs label;
  label characteristic = "Characteristic"
        total          = "Total"
        never          = "Never adopters"
        pre_ever       = "Pre-policy (ever adopters)"
        post_ever      = "Post-policy (ever adopters)"
        diff           = "Differential change (95% CI)"
        pval           = "p-value";
run;

proc export data=input.table1
  outfile="/dcs07/hpm/data/iqvia_fia/caap/table1.xlsx"
  dbms=xlsx replace;
run;



/*============================================================================
  Table: Top 5 USC3 markets by patient-level coupon use, 2017 and 2025
         Columns: Total / Never adopters / Ever adopters
         Cell   : coupon users N (% of patients with a claim in the market)
============================================================================*/
%let mkdata = input.caap1725_long_v00;
%let min_pt = 1000;     /* exclude markets with fewer Total patients from ranking */

/* 1. Claims in 2017 and 2025; assign group */
data mk_claim;
  set &mkdata(keep=patient_id svc_dt usc4 ban market coupon_use
              where=(not missing(svc_dt) and not missing(usc4)
                     and not missing(market) and ban in (0, 1)));
  yr = year(svc_dt);
  if yr in (2017, 2025);
  if upcase(strip(market)) in ('OTHER', 'OTHERS') then delete;
  length grp $5;
  if ban = 1 then grp = 'Ever';
  else            grp = 'Never';
run;

/* 2. Patient x market x year x group: any coupon use (Total included) */
proc sql;
  create table mk_pt as
  select yr, market, grp, patient_id, max(coupon_use) as cp
  from mk_claim
  group by yr, market, grp, patient_id
  union all
  select yr, market, 'Total' as grp, patient_id, max(coupon_use) as cp
  from mk_claim
  group by yr, market, patient_id;

/* 3. Market x year x group: patients, coupon users, % */
  create table mk_sum as
  select yr, market, grp,
         count(*) as n_pt,
         sum(cp)  as n_cp,
         100 * calculated n_cp / calculated n_pt as pct format=8.1
  from mk_pt
  group by yr, market, grp;
quit;

/* 4. Top 5 markets per year (ranked by % in Total column) */
proc sort data=mk_sum(where=(grp = 'Total' and n_pt >= &min_pt)) out=_rank;
  by yr descending pct;
run;

data _rank;
  set _rank;
  by yr;
  if first.yr then rank = 0;
  rank + 1;
  if rank <= 5;
  keep yr market rank;
run;

/* 5. Reshape groups into columns */
proc sql;
  create table _w as
  select r.yr, r.rank, r.market,
         max(case when s.grp = 'Total' then s.n_cp end) as c_tot,
         max(case when s.grp = 'Total' then s.n_pt end) as d_tot,
         max(case when s.grp = 'Total' then s.pct  end) as p_tot,
         max(case when s.grp = 'Never' then s.n_cp end) as c_nev,
         max(case when s.grp = 'Never' then s.n_pt end) as d_nev,
         max(case when s.grp = 'Never' then s.pct  end) as p_nev,
         max(case when s.grp = 'Ever'  then s.n_cp end) as c_evr,
         max(case when s.grp = 'Ever'  then s.n_pt end) as d_evr,
         max(case when s.grp = 'Ever'  then s.pct  end) as p_evr
  from _rank as r
  inner join mk_sum as s
    on r.yr = s.yr and r.market = s.market
  group by r.yr, r.rank, r.market
  order by r.yr, r.rank;
quit;

/* 6. Format the table */
data input.table_mk;
  length characteristic $80 total never ever $40;
  set _w;
  by yr;

  if first.yr then do;
    characteristic = catx(' ', 'Top 5 USC level 3 markets by patient coupon use,', yr);
    total = ''; never = ''; ever = '';
    output;
  end;

  characteristic = '   ' || strip(market);
  total = catx(' ', put(c_tot, comma12.), '/', put(d_tot, comma12.),
               cats('(', put(p_tot, 8.1), ')'));
  never = catx(' ', put(c_nev, comma12.), '/', put(d_nev, comma12.),
               cats('(', put(p_nev, 8.1), ')'));
  ever  = catx(' ', put(c_evr, comma12.), '/', put(d_evr, comma12.),
               cats('(', put(p_evr, 8.1), ')'));
  if missing(c_nev) then never = '';
  if missing(c_evr) then ever  = '';
  output;

  keep characteristic total never ever;
run;

proc print data=input.table_mk noobs label;
  label characteristic = "USC level 3 market"
        total          = "Total"
        never          = "Never adopters"
        ever           = "Ever adopters";
run;

proc export data=input.table_mk
  outfile="/dcs07/hpm/data/iqvia_fia/caap/table_mk.xlsx"
  dbms=xlsx replace;
run;
