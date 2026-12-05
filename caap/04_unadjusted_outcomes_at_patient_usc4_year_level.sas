

/*==========================================================================================================================*
 |  1. outcome: rejection
 *==========================================================================================================================*/

/*****************************
	1단계: claim마다 그룹(Never / Pre / Post) 지정
******************************/
%let indata = input.caap1725_long_v00;

data input.t2_claim;
  set &indata(keep=patient_id usc4 svc_dt ban eff_date policy_first_full_year
                   rj rv encnt_outcm_cd oop_bf_coupon final_opc_amt
                   total_cost_complete molecule_name coupon_use offset);
  where not missing(svc_dt) and not missing(usc4);
  length grp $5;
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

  paid = (upcase(strip(encnt_outcm_cd)) in ('PD','RV'));
  if paid then do;
    oop_bf_paid = oop_bf_coupon;
    opc_paid    = final_opc_amt;
	offset_paid = coalesce(offset, 0);     /* NEW: 0 if no coupon offset */
  end;
run;

proc freq data=input.t2_claim; tables grp grp*rel_yr / missing list; run;

/*****************************
	2단계: patient–usc4–year 단위 데이터셋 (분석 단위)
******************************/
proc sql;
  create table input.t2_unit as
  select patient_id, usc4, yr, grp,
         (grp = 'Post')                 as post,
         count(*)                       as n_claims,
         100 * max(rj)                  as any_rj,          
         100 * max(rv)                  as any_rv,           
         100 * mean(rj)                 as pct_rj,          
         100 * mean(rv)                 as pct_rv,          
         count(distinct molecule_name)  as n_drugs,          
         mean(oop_bf_paid)              as oop_bf_per_claim,
         mean(opc_paid)                 as opc_per_claim, 
         coalesce(sum(oop_bf_paid), 0)  as oop_bf_annual,    
         coalesce(sum(opc_paid), 0)     as opc_annual,      
         mean(total_cost_complete)      as cost_per_claim 
  from input.t2_claim
  group by patient_id, usc4, yr, grp
  order by patient_id, usc4, yr;

/* patient-year */
  create table input.t2_ptyr as
  select patient_id, yr, grp,
         (grp = 'Post')           as post,
         sum(total_cost_complete) as cost_annual
  from input.t2_claim
  group by patient_id, yr, grp
  order by patient_id, yr;
quit;

/* 같은 patient-usc4-year가 두 그룹에 걸친 경우(연중 이사 등) 확인 */
proc sql;
  select count(*) as n_units_multi_grp
  from (select patient_id, usc4, yr
        from input.t2_unit
        group by patient_id, usc4, yr
        having count(*) > 1);
quit;

proc freq data=input.t2_unit; tables grp; run;   /* 그룹별 단위 수 (N) */



/*****************************
	3단계: 각 table 2 의 값 계산하는 macro
******************************/
%macro t2(data=, var=, base=t2_raw);

  /* 1) mean (SD) and median (IQR) per group */
  proc means data=&data noprint nway;
    class grp;
    var &var;
    output out=_s mean=m std=s median=med q1=q1 q3=q3;
  run;

  proc transpose data=_s out=_m(drop=_name_)  prefix=m_;   id grp; var m;   run;
  proc transpose data=_s out=_sd(drop=_name_) prefix=s_;   id grp; var s;   run;
  proc transpose data=_s out=_md(drop=_name_) prefix=med_; id grp; var med; run;
  proc transpose data=_s out=_q1(drop=_name_) prefix=q1_;  id grp; var q1;  run;
  proc transpose data=_s out=_q3(drop=_name_) prefix=q3_;  id grp; var q3;  run;

  /* 2) ever adopters: Post - Pre, SE clustered by patient */
  ods select ParameterEstimates;
  proc surveyreg data=&data(where=(grp in ('Pre','Post')));
    cluster patient_id;
    model &var = post / solution clparm;
    ods output ParameterEstimates=_pe;
  run;
  ods select all;

  /* 3) one row */
  data _row;
    length var $32;
    merge _m _sd _md _q1 _q3
          _pe(where=(upcase(Parameter) = 'POST')
              keep=Parameter Estimate LowerCL UpperCL Probt);
    var = "&var";
    drop Parameter;
  run;

  proc append base=&base data=_row force;
  run;

%mend t2;
%t2(data=input.t2_unit, var=any_rj);            /* (1)  */
%t2(data=input.t2_unit, var=any_rv);            /* (2)  */
%t2(data=input.t2_unit, var=pct_rj);            /* (3)  */
%t2(data=input.t2_unit, var=pct_rv);            /* (4)  */
%t2(data=input.t2_unit, var=n_drugs);           /* unique drugs */
%t2(data=input.t2_unit, var=oop_bf_per_claim);  /* (5)  */
%t2(data=input.t2_unit, var=opc_per_claim);     /* (6)  */
%t2(data=input.t2_unit, var=oop_bf_annual);     /* (7)  */
%t2(data=input.t2_unit, var=opc_annual);        /* (8)  */
%t2(data=input.t2_unit, var=cost_per_claim);    /* (9)  */
%t2(data=input.t2_ptyr, var=cost_annual);       /* (10) */

proc print data=t2_raw noobs; run;  

/*****************************
	4단계: 표 모양으로 정리 (label, mean (SD), CI, p-value)
******************************/

data input.table2;
  set t2_raw;
  length outcome $80 never pre_ever post_ever $30 diff $45 pval $10;

  select (var);
    when ('any_rj')           outcome = 'Patients experiencing any denial, %';
    when ('any_rv')           outcome = 'Patients experiencing any abandonment, %';
    when ('pct_rj')           outcome = 'Percentage of claims denied, mean (SD)';
    when ('pct_rv')           outcome = 'Percentage of claims abandoned, mean (SD)';
    when ('n_drugs')          outcome = 'Unique drugs used, mean (SD)';
    when ('oop_bf_per_claim') outcome = 'OOP spending per claim before coupon assistance, $, mean (SD)';
    when ('opc_per_claim')    outcome = 'OOP spending per claim after coupon assistance, $, mean (SD)';
    when ('oop_bf_annual')    outcome = 'Annual OOP spending before coupon assistance, $, mean (SD)';
    when ('opc_annual')       outcome = 'Annual OOP spending after coupon assistance, $, mean (SD)';
    when ('cost_per_claim')   outcome = 'Total drug spending per claim';
    when ('cost_annual')      outcome = 'Annual total drug spending per patient';
    otherwise                 outcome = var;
  end;

  /* remain % for %row, otherwise mean (SD) */
  if var in ('any_rj', 'any_rv') then do;
    never     = put(m_Never, 8.1);
    pre_ever  = put(m_Pre,   8.1);
    post_ever = put(m_Post,  8.1);
  end;
  else do;
    never     = catx(' ', put(m_Never, comma12.2), cats('(', put(s_Never, comma12.2), ')'));
    pre_ever  = catx(' ', put(m_Pre,   comma12.2), cats('(', put(s_Pre,   comma12.2), ')'));
    post_ever = catx(' ', put(m_Post,  comma12.2), cats('(', put(s_Post,  comma12.2), ')'));
  end;

  diff = catx(' ', put(Estimate, comma10.2),
              cats('(', put(LowerCL, comma10.2), ', ', put(UpperCL, comma10.2), ')'));
  pval = put(Probt, pvalue6.4);

  keep outcome never pre_ever post_ever diff pval;
run;

proc print data=input.table2 noobs label;
  label outcome   = "Outcome"
        never     = "Never adopters"
        pre_ever  = "Pre-policy (ever adopters)"
        post_ever = "Post-policy (ever adopters)"
        diff      = "Differential change (95% CI)"
        pval      = "p-value (unadjusted)";
run;



/*==========================================================================================================================*
 |  3. outcome: coupon use (separate table)
 *==========================================================================================================================*/

/*****************************
  Step 1: analysis datasets
******************************/
proc sql;
  /* patient - usc4 - year */
  create table input.t3_unit as
  select patient_id, usc4, yr, grp,
         (grp = 'Post')                                as post,
         100 * max(coupon_use)                         as any_cp,           /* (1) */
         100 * mean(case when paid = 1 then coupon_use end)
                                                       as pct_cp_claims,    /* (2) */
         mean(offset_paid)                             as offset_per_claim  /* (4) */
  from input.t2_claim
  group by patient_id, usc4, yr, grp
  order by patient_id, usc4, yr;

  /* patient - year */
  create table input.t3_ptyr as
  select patient_id, yr, grp,
         (grp = 'Post')                as post,
         case when max(coupon_use) = 1 then sum(coupon_use) end
                                       as n_cp_claims,                      /* (3) coupon users only */
         coalesce(sum(offset_paid), 0) as offset_annual                     /* (5) */
  from input.t2_claim
  group by patient_id, yr, grp
  order by patient_id, yr;
quit;

/*****************************
  Step 2: compute rows
******************************/
proc datasets lib=work nolist;
  delete t3_raw;
quit;

%t2(data=input.t3_unit, var=any_cp,           base=t3_raw);   /* (1) */
%t2(data=input.t3_unit, var=pct_cp_claims,    base=t3_raw);   /* (2) */
%t2(data=input.t3_ptyr, var=n_cp_claims,      base=t3_raw);   /* (3) */
%t2(data=input.t3_unit, var=offset_per_claim, base=t3_raw);   /* (4) */
%t2(data=input.t3_ptyr, var=offset_annual,    base=t3_raw);   /* (5) */

proc print data=t3_raw noobs; run;

/*****************************
  Step 3: format the table
******************************/
data input.table3;
  set t3_raw;
  length outcome $80 never pre_ever post_ever $30 diff $45 pval $10;

  select (var);
    when ('any_cp')           outcome = 'Patients using any coupon, %';
    when ('pct_cp_claims')    outcome = 'Claims using any coupon, %';
    when ('n_cp_claims')      outcome = 'Number of claims using any coupon among coupon users, mean (SD)';
    when ('offset_per_claim') outcome = 'Coupon offset value per claim, $, mean (SD)';
    when ('offset_annual')    outcome = 'Coupon offset value per patient, $, mean (SD)';
    otherwise                 outcome = var;
  end;

  /* % rows: % only; other rows: mean (SD) */
  if var in ('any_cp', 'pct_cp_claims') then do;
    never     = put(m_Never, 8.1);
    pre_ever  = put(m_Pre,   8.1);
    post_ever = put(m_Post,  8.1);
  end;
  else do;
    never     = catx(' ', put(m_Never, comma12.2), cats('(', put(s_Never, comma12.2), ')'));
    pre_ever  = catx(' ', put(m_Pre,   comma12.2), cats('(', put(s_Pre,   comma12.2), ')'));
    post_ever = catx(' ', put(m_Post,  comma12.2), cats('(', put(s_Post,  comma12.2), ')'));
  end;

  diff = catx(' ', put(Estimate, comma10.2),
              cats('(', put(LowerCL, comma10.2), ', ', put(UpperCL, comma10.2), ')'));
  pval = put(Probt, pvalue6.4);

  keep outcome never pre_ever post_ever diff pval;
run;

proc print data=input.table3 noobs label;
  label outcome   = "Outcome"
        never     = "Never adopters"
        pre_ever  = "Pre-policy (ever adopters)"
        post_ever = "Post-policy (ever adopters)"
        diff      = "Differential change (95% CI)"
        pval      = "p-value (unadjusted)";
run;




/*==========================================================================================================================*
 |  2. outcome: rejection & Figure
 *==========================================================================================================================*/


/*****************************
	line graph for plan type
******************************/

%let indata = input.caap1725_long_v00;
%let pre    = 8;
%let post   = 8;

/* 1) at claim: ever adopter(ban=1), eff_date */
data q_claim;
  set &indata(keep=patient_id usc4 svc_dt eff_date ban rj plan_type
              where=(ban = 1 and not missing(svc_dt)
                     and not missing(eff_date) and not missing(usc4)));
  rel_q0 = floor((svc_dt - eff_date) / (365.25/4));
  if rel_q0 >= 0 then rel_q = rel_q0 + 1;
  else rel_q = rel_q0;
  if -&pre <= rel_q <= &post;
  plan_type = lowcase(strip(plan_type));
run;

/* 2) patient - usc4 - quarter level */
proc sql;
  create table q_unit as
  select patient_id, usc4, rel_q, plan_type,
         max(rj)        as any_rj,      /* more than 1 reject at the given quarter */
         100 * mean(rj) as pct_rj       /* % rejection among claims at the given quarter */
  from q_claim
  group by patient_id, usc4, rel_q, plan_type;

/* 3) plan_type x quarter % + 95% CI */
  create table input.rj_q_plan_unit as
  select plan_type, rel_q,
         count(*)     as n_units,
         sum(any_rj)  as n_units_rj,
         mean(any_rj) as p,
         100 * calculated p as pct_rj format=8.1,
         100 * (calculated p - 1.96*sqrt(calculated p*(1 - calculated p)/calculated n_units))
               as lcl format=8.1,
         100 * (calculated p + 1.96*sqrt(calculated p*(1 - calculated p)/calculated n_units))
               as ucl format=8.1
  from q_unit
  group by plan_type, rel_q
  order by plan_type, rel_q;
quit;

proc print data=input.rj_q_plan_unit noobs;
  var plan_type rel_q n_units n_units_rj pct_rj lcl ucl;
  format n_units n_units_rj comma15.;
run;

/* 4) graph */
proc sgplot data=input.rj_q_plan_unit;
  band x=rel_q lower=lcl upper=ucl / group=plan_type transparency=0.7;
  series x=rel_q y=pct_rj / group=plan_type markers name='lines'
                lineattrs=(thickness=2)
                markerattrs=(symbol=circlefilled);
  refline 0 / axis=x lineattrs=(pattern=dash color=gray)
        label="effective date" labelloc=inside;
  xaxis values=(-&pre to -1 by 1 1 to &post by 1)
        label="Quarters from ban effective date";
  yaxis label="Patient-drug class units with any rejection (%)" min=0;
  keylegend 'lines' / title="Plan type" location=outside position=right;
run;


/*****************************
	line graph for usc3 or usc4 or map
******************************/

%let indata = input.caap1725_long_v00;
%let pre    = 8;
%let post   = 8;
%let win    = 365;  

data q_claim;
  set &indata(keep=patient_id usc4 svc_dt eff_date ban rj plan_type
                   market market_class_adj patient_state
              where=(ban = 1 and not missing(svc_dt)
                     and not missing(eff_date) and not missing(usc4)));
  length statecode $2 period $4;

  /* qarter - line */
  rel_q0 = floor((svc_dt - eff_date) / (365.25/4));
  if rel_q0 >= 0 then rel_q = rel_q0 + 1;
  else rel_q = rel_q0;

  /* pre/post map */
  d = svc_dt - eff_date;
  if      -&win <= d < 0    then period = 'Pre';
  else if  0    <= d < &win then period = 'Post';

  plan_type = lowcase(strip(plan_type));
  statecode = upcase(strip(patient_state));
run;

%macro rjline(grp=, label=, out=, band=N);

  /* patient - usc4 - quarter */
  proc sql;
    create table _u as
    select patient_id, usc4, rel_q, &grp,
           max(rj) as any_rj
    from q_claim
    where -&pre <= rel_q <= &post
    group by patient_id, usc4, rel_q, &grp;

  /* group x quarter % + 95% CI */
    create table input.&out as
    select &grp, rel_q,
           count(*)     as n_units,
           sum(any_rj)  as n_units_rj,
           mean(any_rj) as p,
           100 * calculated p as pct_rj format=8.1,
           100 * (calculated p - 1.96*sqrt(calculated p*(1 - calculated p)/calculated n_units))
                 as lcl format=8.1,
           100 * (calculated p + 1.96*sqrt(calculated p*(1 - calculated p)/calculated n_units))
                 as ucl format=8.1
    from _u
    group by &grp, rel_q
    order by &grp, rel_q;
  quit;

  proc sgplot data=input.&out;
    %if &band = Y %then %do;
      band x=rel_q lower=lcl upper=ucl / group=&grp transparency=0.7;
    %end;
    series x=rel_q y=pct_rj / group=&grp markers name='lines'
                  lineattrs=(thickness=2)
                  markerattrs=(symbol=circlefilled);
    refline 0 / axis=x lineattrs=(pattern=dash color=gray)
          label="effective date" labelloc=inside;
    xaxis values=(-&pre to -1 by 1 1 to &post by 1)
          label="Quarters from ban effective date";
    yaxis label="Patient-drug class units with any rejection (%)" min=0;
    keylegend 'lines' / title="&label" location=outside position=right;
  run;

%mend rjline;

%rjline(grp=market,           label=Market (USC3 level), out=rj_q_usc3_unit);
%rjline(grp=market_class_adj, label=Market (USC4 level), out=rj_q_usc4_unit);

/* patient - usc4 - 기간 - 주 단위 */
proc sql;
  create table _u_st as
  select patient_id, usc4, period, statecode,
         max(rj) as any_rj
  from q_claim
  where period in ('Pre','Post')
  group by patient_id, usc4, period, statecode;

  create table rj_state as
  select statecode, period,
         count(*)            as n_units,
         100 * mean(any_rj)  as pct_rj format=8.1
  from _u_st
  group by statecode, period;

  select floor(min(pct_rj)), ceil(max(pct_rj))
    into :cmin trimmed, :cmax trimmed
  from rj_state;
quit;

proc print data=rj_state noobs; run;

data rmap;
  length id $2 min max $10 colormodel1 colormodel2 $10;
  id = 'rj';
  min = "&cmin";  max = "&cmax";
  colormodel1 = 'CXFEE5D9';
  colormodel2 = 'CX99000D';
run;

data us_map;
  set mapsgfk.us(keep=statecode segment x y);
  length polyid $12;
  polyid = cats(statecode, '_', segment);
  ord = _n_;
run;

%macro rjmap(p=);
  proc sql;
    create table _m as
    select m.*, r.pct_rj
    from us_map as m
    left join rj_state(where=(period = "&p")) as r
      on m.statecode = r.statecode
    order by m.ord;
  quit;

  data _plot;
    set _m(in=a rename=(x=x1 y=y1 polyid=id1) drop=pct_rj)
        _m(in=b rename=(x=x2 y=y2 polyid=id2 pct_rj=resp)
           where=(not missing(resp)));
  run;

  title "Patient-drug class units with any rejection (%) by state: &p (&win days)";
  proc sgplot data=_plot rattrmap=rmap noborder aspect=0.62;
    polygon x=x1 y=y1 id=id1 / fill outline
            fillattrs=(color=CXEEEEEE) lineattrs=(color=gray thickness=0.5);
    polygon x=x2 y=y2 id=id2 / fill outline name='m'
            colorresponse=resp rattrid=rj
            lineattrs=(color=gray thickness=0.5);
    gradlegend 'm' / title="Rejection (%)";
    xaxis display=none;
    yaxis display=none;
  run;
  title;
%mend rjmap;

%rjmap(p=Pre);
%rjmap(p=Post);
