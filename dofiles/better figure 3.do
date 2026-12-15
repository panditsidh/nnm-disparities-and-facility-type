/********************************************************************
FIGURE:
DIFFERENTIAL SELECTION INTO PRIVATE FACILITIES
AMONG DISADVANTAGED GROUPS

PANEL A:
    Poorest quintile vs richest quintile

PANEL B:
    Dalit vs high-caste Hindu

For each characteristic, estimate:

    (Private - Public among disadvantaged)
    -
    (Private - Public among advantaged)

All displayed characteristics are coded so that:
    1 = characteristic associated with higher neonatal mortality

Positive estimates therefore indicate relatively more adverse
selection into private facilities among the disadvantaged group.

Whiskers:
    95% confidence intervals
********************************************************************/


*------------------------------------------------------------*
* LOAD DATA
*------------------------------------------------------------*

clear all
set more off

do "$paths"
use "$dataset", clear


*------------------------------------------------------------*
* POOREST INDICATOR
*------------------------------------------------------------*

capture drop poorest

gen byte poorest = .
replace poorest = 1 if v190==1
replace poorest = 0 if v190==5


*------------------------------------------------------------*
* SAMPLE
*------------------------------------------------------------*

keep if inlist(round,4,5)
keep if rural==1

* UP and Bihar only
keep if up_bihar==1
* Public/private facility births only
keep if public==1 | private==1

* Social groups used in paper
keep if inlist(group,2,3,4,5)

drop if missing(v005)
drop if missing(psu)
drop if missing(state)


*------------------------------------------------------------*
* UNIQUE PSU
*------------------------------------------------------------*

capture drop psu_id
egen psu_id = group(round state psu)


/********************************************************************
CREATE CHARACTERISTICS
********************************************************************/


*------------------------------------------------------------*
* 1. MOTHER ILLITERATE
*------------------------------------------------------------*

capture drop risk_illiterate

gen byte risk_illiterate = illiterate ///
    if !missing(illiterate)

label var risk_illiterate "Mother illiterate"


*------------------------------------------------------------*
* 2. MOTHER UNDER AGE 20
*------------------------------------------------------------*

capture drop risk_youngmother

gen byte risk_youngmother = momunder20 ///
    if !missing(momunder20)

label var risk_youngmother "Mother under age 20"


*------------------------------------------------------------*
* 3. PRIOR NEONATAL DEATH
*------------------------------------------------------------*

capture drop risk_priornnm

gen byte risk_priornnm = prior ///
    if !missing(prior)

label var risk_priornnm "Prior neonatal death"


*------------------------------------------------------------*
* 4. FIRST BIRTH
*------------------------------------------------------------*

capture drop risk_firstbirth

gen byte risk_firstbirth = .
replace risk_firstbirth = 1 ///
    if birth_order==1 & !missing(birth_order)

replace risk_firstbirth = 0 ///
    if birth_order>1 & !missing(birth_order)

label var risk_firstbirth "Birth order 1"


*------------------------------------------------------------*
* 5. HIGH BIRTH ORDER
*
* Define high birth order as 4+
*------------------------------------------------------------*

capture drop risk_highbord

gen byte risk_highbord = .
replace risk_highbord = 1 ///
    if birth_order>=4 & !missing(birth_order)

replace risk_highbord = 0 ///
    if birth_order<4 & !missing(birth_order)

label var risk_highbord "Birth order 4+"


*------------------------------------------------------------*
* 6. MULTIPLE BIRTH
*------------------------------------------------------------*

capture drop risk_multiple

gen byte risk_multiple = multiples ///
    if !missing(multiples)

label var risk_multiple "Multiple birth"


*------------------------------------------------------------*
* 7. MALE CHILD
*------------------------------------------------------------*

capture drop risk_male

gen byte risk_male = male ///
    if !missing(male)

label var risk_male "Male child"


/********************************************************************
VARIABLE LIST
********************************************************************/

local riskvars ///
    risk_illiterate ///
    risk_youngmother ///
    risk_priornnm ///
    risk_firstbirth ///
    risk_highbord ///
    risk_multiple ///
    risk_male


/********************************************************************
RESULTS FILE
********************************************************************/

tempname results_handle
tempfile results

postfile `results_handle' ///
    str35 outcome ///
    str20 panel ///
    double estimate ///
    double se ///
    double lb ///
    double ub ///
    using `results', replace


/********************************************************************
PANEL A:
POOREST VS RICHEST

Interaction coefficient:

    (Private - Public among poorest)
    -
    (Private - Public among richest)
********************************************************************/

foreach y of local riskvars {

    quietly regress `y' ///
        i.private##i.poorest ///
        [aw=v005] ///
        if inlist(v190,1,5) ///
        & !missing(`y') ///
        & !missing(private), ///
        vce(cluster psu_id)

    scalar b  = _b[1.private#1.poorest]
    scalar s  = _se[1.private#1.poorest]
    scalar lo = b - 1.96*s
    scalar hi = b + 1.96*s

    post `results_handle' ///
        ("`y'") ///
        ("Wealth") ///
        (b) ///
        (s) ///
        (lo) ///
        (hi)
}


/********************************************************************
PANEL B:
DALIT VS HIGH-CASTE HINDU

group==2 = Dalit
group==4 = high-caste Hindu

Interaction coefficient:

    (Private - Public among Dalit)
    -
    (Private - Public among high-caste Hindu)
********************************************************************/

capture drop dalit_compare

gen byte dalit_compare = .
replace dalit_compare = 1 if group==2
replace dalit_compare = 0 if group==4


foreach y of local riskvars {

    quietly regress `y' ///
        i.private##i.dalit_compare ///
        [aw=v005] ///
        if inlist(group,2,4) ///
        & !missing(`y') ///
        & !missing(private), ///
        vce(cluster psu_id)

    scalar b  = _b[1.private#1.dalit_compare]
    scalar s  = _se[1.private#1.dalit_compare]
    scalar lo = b - 1.96*s
    scalar hi = b + 1.96*s

    post `results_handle' ///
        ("`y'") ///
        ("Social group") ///
        (b) ///
        (s) ///
        (lo) ///
        (hi)
}


postclose `results_handle'


/********************************************************************
LOAD RESULTS
********************************************************************/

use `results', clear


*------------------------------------------------------------*
* ORDER VARIABLES
*------------------------------------------------------------*

gen order = .

replace order = 7 if outcome=="risk_illiterate"
replace order = 6 if outcome=="risk_youngmother"
replace order = 5 if outcome=="risk_priornnm"
replace order = 4 if outcome=="risk_firstbirth"
replace order = 3 if outcome=="risk_highbord"
replace order = 2 if outcome=="risk_multiple"
replace order = 1 if outcome=="risk_male"


/********************************************************************
PANEL A:
POOREST VS RICHEST
********************************************************************/

twoway ///
    (rcap lb ub order ///
        if panel=="Wealth", ///
        horizontal ///
        lcolor(cranberry)) ///
    ///
    (scatter order estimate ///
        if panel=="Wealth", ///
        msymbol(O) ///
        msize(medium) ///
        mcolor(eltblue)), ///
    ///
    xline(0, ///
        lpattern(dash) ///
        lcolor(black)) ///
    ///
    ylabel( ///
        1 "Male child" ///
        2 "Multiple birth" ///
        3 "Birth order 4+" ///
        4 "Birth order 1" ///
        5 "Prior neonatal death" ///
        6 "Mother under age 20" ///
        7 "Mother illiterate", ///
        angle(0) ///
        noticks ///
        nogrid ///
        labsize(small) ///
    ) ///
    ///
    title("Poorest — richest quintile") ///
    ///
    xtitle( ///
        "Difference in adverse selection into private facilities", ///
        size(medsmall) ///
    ) ///
    ///
    ytitle("") ///
    legend(off) ///
    ///
    name(g1, replace)


/********************************************************************
PANEL B:
DALIT VS HIGH-CASTE HINDU
********************************************************************/

twoway ///
    (rcap lb ub order ///
        if panel=="Social group", ///
        horizontal ///
        lcolor(cranberry)) ///
    ///
    (scatter order estimate ///
        if panel=="Social group", ///
        msymbol(O) ///
        msize(medium) ///
        mcolor(eltblue)), ///
    ///
    xline(0, ///
        lpattern(dash) ///
        lcolor(black)) ///
    ///
    ylabel( ///
        1 "Male child" ///
        2 "Multiple birth" ///
        3 "Birth order 4+" ///
        4 "Birth order 1" ///
        5 "Prior neonatal death" ///
        6 "Mother under age 20" ///
        7 "Mother illiterate", ///
        angle(0) ///
        noticks ///
        nogrid ///
        labsize(small) ///
    ) ///
    ///
    title("Dalit — high-caste Hindu") ///
    ///
    xtitle( ///
        "Difference in adverse selection into private facilities", ///
        size(medsmall) ///
    ) ///
    ///
    ytitle("") ///
    legend(off) ///
    ///
    name(g2, replace)


/********************************************************************
COMBINE
********************************************************************/

graph combine ///
    g1 g2, ///
    cols(2) ///
    imargin(small)


/********************************************************************
EXPORT
********************************************************************/

graph export ///
    "figures/figure3_differential_selection_forest.pdf", ///
    as(pdf) replace
