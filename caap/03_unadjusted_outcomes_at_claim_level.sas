
/* 
outcome:
1. rejection | rj
2. abandonment | rv
3. OOP spending per claim before coupon assistance | 

(1) Patients experiencing any denial, % 은 "rj" 변수 at patient level, 
(2) Patients experiencing any abandonment, % 은 "rv" 변수 at patient level, 
(3) Percentage of claims denied, mean (SD) 은 "rj" 변수 at claim level, 
(4) Percentage of claims abandoned, mean (SD) 은  "rv" 변수 at claim level, 
(5) OOP spending per claim before coupon assistance, $, mean (SD) 은 "oop_bf_coupon" if encnt_outcm_cd in ('PD','RV') 변수 at claim level, 
(6) OOP spending per claim after coupon assistance, $, mean (SD)은 "final_opc_amt" if encnt_outcm_cd in ('PD','RV') 변수 at claim level, 
(7) Annual OOP spending before coupon assistance, $, mean (SD) 은 sum of "oop_bf_coupon" for given year if encnt_outcm_cd in ('PD','RV') 변수 at claim level, 
(8) Annual OOP spending after coupon assistance, $, mean (SD) 은 sum of "final_opc_amt" for given year if encnt_outcm_cd in ('PD','RV') 변수 at claim level, 
(9) Total drug spending per claim 은 "total_cost_complete" at claim level, 
(10) Annual total drug spending per patient 은 sum of "total_cost_complete" for given year at patient level이야.

proc print data=input.caap1725_long_v00 (obs=20); 
where coupon=1;
var
encnt_outcm_cd
final_status
assistance_type    /* ??? what is "no_flagged_coupon_route" */
coupon
coupon1
coupon2
coupon_primary_amt
coupon_secondary_amt
coupon_public_route 
dual_coupon_routes 

; run;


group 
1. plan_type
2. market (USC3 level)
3. market_class_adj (USC4 level)


1. rejection: 0 or 1

2. market (USC3 level)
antiarthritics
anticoagulants
antimigraine
antipsycotics
diabetes
immunomodulator
obesity
others
steroid_inhaled


3. market_class (USC4 level) -> market_class_adj
ANALOGS OF HUMAN INSULIN -> insulin
ANTI-DIABETIC HORMONE ANALOGS -> GLP1 RA (diabetes)
ANTIARTH, BIOLOGICAL RESPONSE -> others
ANTICOAGULANTS, OTHER -> anticoagulants
ANTIPSYCHOTICS, OTHER -> others
CGRP MODULATORS -> CGRP modulators
DPP-4 INHIBITOR -> DPP-4i
HIV ANTIVIRAL COMBINATIONS -> HIV antiviral
INCRETIN PEPTIDE ANALOGS -> GLP1 RA (obesity)
MONOCLONAL ANTIBODIES -> monoclonal antibodies
SODIUM-GLUCOSE CO TRANSPORTER -> SGLT2i
STEROID,INHALED BRONCHIAL -> others
others -> others

data input.caap1725_long_v00;
  set input.caap1725_long_v00;
  length market_class_adj $25;

  select (upcase(strip(market_class)));
    when ('ANALOGS OF HUMAN INSULIN')       market_class_adj = 'insulin';
    when ('ANTI-DIABETIC HORMONE ANALOGS')  market_class_adj = 'GLP1 RA (diabetes)';
    when ('ANTIARTH, BIOLOGICAL RESPONSE')  market_class_adj = 'others';
    when ('ANTICOAGULANTS, OTHER')          market_class_adj = 'anticoagulants';
    when ('ANTIPSYCHOTICS, OTHER')          market_class_adj = 'others';
    when ('CGRP MODULATORS')                market_class_adj = 'CGRP modulators';
    when ('DPP-4 INHIBITOR')                market_class_adj = 'DPP-4i';
    when ('HIV ANTIVIRAL COMBINATIONS')     market_class_adj = 'HIV antiviral';
    when ('INCRETIN PEPTIDE ANALOGS')       market_class_adj = 'GLP1 RA (obesity)';
    when ('MONOCLONAL ANTIBODIES')          market_class_adj = 'monoclonal antibodies';
    when ('SODIUM-GLUCOSE CO TRANSPORTER')  market_class_adj = 'SGLT2i';
    when ('STEROID,INHALED BRONCHIAL')      market_class_adj = 'others';
    when ('OTHERS')                         market_class_adj = 'others';
    otherwise                               market_class_adj = 'UNMATCHED';
  end;
run;

data input.caap1725_long_v00; set input.caap1725_long_v00; if missing(ban) then ban=0; run;

coupon_use
data input.caap1725_long_v00(compress=yes); set input.caap1725_long_v00; 
	if coupon=1 and encnt_outcm_cd in ('PD','RV') then coupon_use=1; 
	else coupon_use=0;
run;

*/



/*==========================================================================================================================*
 |  1. outcome: rejection
 *==========================================================================================================================*/

/*****************************
	line graph
******************************/
%let indata = input.caap1725_long_v00;
%let pre = 8;
%let post = 8;

data input.rj_base;
	set &indata(where=(ban =1 and not missing (svc_dt) and not missing (eff_date)));

	rel_q0 = floor((svc_dt - eff_date) / (365.25/4));
	if rel_q0 >=0 then rel_q = rel_q0 + 1;
	else rel_q = rel_q0;

	if -&pre <= rel_q <= &post;

	rj = (upcase(strip(encnt_outcm_cd)) = "RJ");
	plan_type = lowcase(strip(plan_type));
run;

/* line graph by plan type */
proc sql;
	create table input.rj_q_plan as
	select plan_type,
		   rel_q, 
		   count(*) as n_claims, 
		   sum(rj) as n_rj,
		   100*mean(rj) as pct_rj format=8.2
	from input.rj_base
	group by plan_type, rel_q
	order by plan_type, rel_q;
quit;

proc sgplot data=input.rj_q_plan;
	series x=rel_q y=pct_rj / group=plan_type markers
							  lineattrs=(thickness=2)
							  markerattrs=(symbol=circlefilled);
	refline 0 / axis=x lineattrs=(pattern=dash color=gray)
				label="effective date" labelloc=inside;
	xaxis values=(-&pre to -1 by 1 1 to &post by 1)
			    label="Quarters from ban effective date";
	yaxis label="Rejection (%)" min=0;
	keylegend / title="Plan type" location=outside position=right;
run;

* Table with point estimate and 95% CI;
proc sql;
  create table input.rj_q_plan as
  select plan_type,
         rel_q,
         count(*)  as n_claims,
         sum(rj)   as n_rj,
         mean(rj)  as p,
         100 * calculated p as pct_rj format=8.2,
         100 * (calculated p - 1.96*sqrt(calculated p*(1 - calculated p)/calculated n_claims))
               as lcl format=8.2,
         100 * (calculated p + 1.96*sqrt(calculated p*(1 - calculated p)/calculated n_claims))
               as ucl format=8.2
  from input.rj_base
  group by plan_type, rel_q
  order by plan_type, rel_q;
quit;

proc print data=input.rj_q_plan noobs label;
  var plan_type rel_q n_claims n_rj pct_rj lcl ucl;
  format n_claims n_rj comma15.;
  label plan_type = "Plan type"
        rel_q     = "Quarter from eff_date"
        n_claims  = "Claims (N)"
        n_rj      = "Rejected (n)"
        pct_rj    = "Rejection (%)"
        lcl       = "95% CI lower"
        ucl       = "95% CI upper";
run;

/* line graph by market (USC3 level) */
proc sql;
	create table input.rj_q_usc3 as
	select market,
		   rel_q, 
		   count(*) as n_claims, 
		   sum(rj) as n_rj,
		   100*mean(rj) as pct_rj format=8.2
	from input.rj_base
	group by market, rel_q
	order by market, rel_q;
quit;

proc sgplot data=input.rj_q_usc3;
	series x=rel_q y=pct_rj / group=market markers
							  lineattrs=(thickness=2)
							  markerattrs=(symbol=circlefilled);
	refline 0 / axis=x lineattrs=(pattern=dash color=gray)
				label="effective date" labelloc=inside;
	xaxis values=(-&pre to -1 by 1 1 to &post by 1)
			    label="Quarters from ban effective date";
	yaxis label="Rejection (%)" min=0;
	keylegend / title="Market (USC3 level)" location=outside position=right;
run;


/* line graph by market (USC4 level) */
proc sql;
	create table input.rj_q_usc4 as
	select market_class_adj,
		   rel_q, 
		   count(*) as n_claims, 
		   sum(rj) as n_rj,
		   100*mean(rj) as pct_rj format=8.2
	from input.rj_base
	group by market_class_adj, rel_q
	order by market_class_adj, rel_q;
quit;

proc sgplot data=input.rj_q_usc4;
	series x=rel_q y=pct_rj / group=market_class_adj markers
							  lineattrs=(thickness=2)
							  markerattrs=(symbol=circlefilled);
	refline 0 / axis=x lineattrs=(pattern=dash color=gray)
				label="effective date" labelloc=inside;
	xaxis values=(-&pre to -1 by 1 1 to &post by 1)
			    label="Quarters from ban effective date";
	yaxis label="Rejection (%)" min=0;
	keylegend / title="Market (USC4 level)" location=outside position=right;
run;


/*****************************
	map graph
******************************/
%let indata = input.caap1725_long_v00;
%let stvar = patient_state;
%let win = 365;

data input.rj_bp;
	set &indata(where=(ban =1 and not missing (svc_dt) and not missing (eff_date)));
	length period $4 statecode $2;

	d = svc_dt - eff_date;
	if -&win <= d < 0 then period = "Pre";
	else if 0 <= d < &win then period = "Post";
	else delete;
	statecode = upcase(strip(&stvar));
	rj = (upcase(strip(encnt_outcm_cd)) = "RJ");
run;

proc sql;
	create table input.rj_state as
	select statecode, period,
		   count(*) as n_claims, 
		   sum(rj) as n_rj,
		   100*mean(rj) as pct_rj format=8.2
	from input.rj_bp
	group by statecode, period;

	select floor(min(pct_rj)), ceil(max(pct_rj))
		into :cmin trimmed, :cmax trimmed
	from input.rj_state;
quit;

data rmap;
	length id $2 min max $10 colormodel1 colormodel2 $10;
	id='rj';
	min = "&cmin"; max="&cmax";
	colormodel1 = 'CXFEE5D0';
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
	left join input.rj_state(where=(period = "&p")) as r
		on m.statecode = r.statecode
	order by m.ord;
quit;

data _plot;
	set _m(in=a rename=(x=x1 y=y1 polyid=id1) drop=pct_rj)
		_m(in=a rename=(x=x2 y=y2 polyid=id2 pct_rj=resp) where =(not missing(resp))); 
run;

title "Rejection (%) by state: &p (&win days)";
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


/*==========================================================================================================================*
 |  2. outcome: other than rejections
 *==========================================================================================================================*/





