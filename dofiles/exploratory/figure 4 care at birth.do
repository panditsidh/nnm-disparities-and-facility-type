/********************************************************************
FIGURE:
PRIVATE-PUBLIC DIFFERENCES IN CARE AT BIRTH
AND DELIVERY CIRCUMSTANCES

ORDER OF PANELS:
    1. Prolonged labor
    2. C-section
    3. Skin-to-skin contact
    4. Early initiation of breastfeeding
    5. Prelacteal feeding
    6. Postnatal check within 24 hours

Within each panel:
    Bar 1 = Private - Public difference among poorest quintile
    Bar 2 = Private - Public difference among richest quintile
    Bar 3 = Private - Public difference among Dalit mothers
    Bar 4 = Private - Public difference among High-caste Hindu mothers

Whiskers = 95% confidence intervals

Each panel:
    - has its own y-axis scale
    - uses sparse y-axis labels
    - uses blue bars throughout
********************************************************************/


*------------------------------------------------------------*
* LOAD DATA
*------------------------------------------------------------*

clear all
set more off

do "$paths"
use "$dataset", clear


*------------------------------------------------------------*
* SAMPLE
*------------------------------------------------------------*

keep if inlist(round,4,5)
keep if rural==1

* Facility births only
keep if public==1 | private==1

* Main five social groups only
keep if inlist(group,1,2,3,4,5)

drop if missing(v005)
drop if missing(psu)
drop if missing(state)


*------------------------------------------------------------*
* EAG STATES
*------------------------------------------------------------*

capture drop eag

gen byte eag = inlist(state, ///
    104, /// Uttarakhand
    107, /// Rajasthan
    108, /// Uttar Pradesh
    109, /// Bihar
    119, /// Jharkhand
    120, /// Odisha
    121, /// Chhattisgarh
    122)   // Madhya Pradesh

keep if eag==1


*------------------------------------------------------------*
* UNIQUE PSU
*------------------------------------------------------------*

capture drop psu_id
egen psu_id = group(round state psu)


*------------------------------------------------------------*
* CREATE POSTNATAL CHECK WITHIN 24 HOURS
*------------------------------------------------------------*

capture drop pnc_24h

gen byte pnc_24h = 0 if inlist(m70,0,1)

replace pnc_24h = 1 ///
    if inrange(m71,100,123)

replace pnc_24h = . if m70==8

replace pnc_24h = . ///
    if m70==1 & inlist(m71,199,998)

replace pnc_24h = . ///
    if m70==1 & missing(m71)

label variable pnc_24h ///
    "Postnatal check within 24 hours"


*------------------------------------------------------------*
* CREATE PRELACTEAL FEEDING
*------------------------------------------------------------*

capture drop prelac
gen prelac = .

capture confirm variable m55a

if !_rc {

    foreach v in ///
        m55a m55b m55c m55d m55e ///
        m55f m55g m55h m55i m55j m55x {

        capture replace `v' = . if `v' >= 8
    }

    capture drop prelac_any

    egen prelac_any = rowmax( ///
        m55a m55b m55c m55d m55e ///
        m55f m55g m55h m55i m55j m55x ///
    )

    replace prelac = 1 if prelac_any==1
    replace prelac = 0 if prelac_any==0

    drop prelac_any
}

label variable prelac "Prelacteal feeding"


*------------------------------------------------------------*
* CREATE C-SECTION IF NEEDED
*------------------------------------------------------------*

capture confirm variable csection

if _rc {

    capture confirm variable m17

    if !_rc {

        gen byte csection = .

        replace csection = 1 if m17==1
        replace csection = 0 if m17==0

        label variable csection "C-section birth"
    }
}


*------------------------------------------------------------*
* VARIABLES
*
* ORDER MATCHES FINAL PANEL ORDER
*------------------------------------------------------------*

local vars ///
    prolongedlabour ///
    csection ///
    skin ///
    eibf ///
    prelac ///
    pnc_24h


*------------------------------------------------------------*
* CHECK VARIABLES
*------------------------------------------------------------*

foreach y of local vars {

    capture confirm variable `y'

    if _rc {
        di as error "Variable `y' not found."
        exit 111
    }
}


*------------------------------------------------------------*
* RESULTS FILE
*------------------------------------------------------------*

tempname results_handle
tempfile results

postfile `results_handle' ///
    str35 outcome ///
    str20 comparison ///
    double estimate ///
    double se ///
    double lb ///
    double ub ///
    using `results', replace


*------------------------------------------------------------*
* ESTIMATE PRIVATE-PUBLIC DIFFERENCES
*------------------------------------------------------------*

foreach y of local vars {


    *--------------------------------------------------------*
    * POOREST QUINTILE
    *--------------------------------------------------------*

    quietly regress `y' ///
        i.private ///
        [aw=v005] ///
        if v190==1 & !missing(`y'), ///
        vce(cluster psu_id)

    scalar b  = _b[1.private]
    scalar s  = _se[1.private]
    scalar lo = b - 1.96*s
    scalar hi = b + 1.96*s

    post `results_handle' ///
        ("`y'") ///
        ("Poorest") ///
        (b) ///
        (s) ///
        (lo) ///
        (hi)


    *--------------------------------------------------------*
    * RICHEST QUINTILE
    *--------------------------------------------------------*

    quietly regress `y' ///
        i.private ///
        [aw=v005] ///
        if v190==5 & !missing(`y'), ///
        vce(cluster psu_id)

    scalar b  = _b[1.private]
    scalar s  = _se[1.private]
    scalar lo = b - 1.96*s
    scalar hi = b + 1.96*s

    post `results_handle' ///
        ("`y'") ///
        ("Richest") ///
        (b) ///
        (s) ///
        (lo) ///
        (hi)


    *--------------------------------------------------------*
    * DALIT
    *
    * group==2 in your current coding
    *--------------------------------------------------------*

    quietly regress `y' ///
        i.private ///
        [aw=v005] ///
        if group==2 & !missing(`y'), ///
        vce(cluster psu_id)

    scalar b  = _b[1.private]
    scalar s  = _se[1.private]
    scalar lo = b - 1.96*s
    scalar hi = b + 1.96*s

    post `results_handle' ///
        ("`y'") ///
        ("Dalit") ///
        (b) ///
        (s) ///
        (lo) ///
        (hi)


    *--------------------------------------------------------*
    * HIGH-CASTE / FORWARD HINDU
    *
    * group==4 in your current coding
    *--------------------------------------------------------*

    quietly regress `y' ///
        i.private ///
        [aw=v005] ///
        if group==4 & !missing(`y'), ///
        vce(cluster psu_id)

    scalar b  = _b[1.private]
    scalar s  = _se[1.private]
    scalar lo = b - 1.96*s
    scalar hi = b + 1.96*s

    post `results_handle' ///
        ("`y'") ///
        ("High-caste Hindu") ///
        (b) ///
        (s) ///
        (lo) ///
        (hi)
}

postclose `results_handle'


*------------------------------------------------------------*
* LOAD RESULTS
*------------------------------------------------------------*

use `results', clear


*------------------------------------------------------------*
* X POSITIONS
*
* Pair 1:
*     1 = Poorest
*     2 = Richest
*
* Pair 2:
*     4 = Dalit
*     5 = High-caste Hindu
*------------------------------------------------------------*

gen x = .

replace x = 1 if comparison=="Poorest"
replace x = 2 if comparison=="Richest"

replace x = 4 if comparison=="Dalit"
replace x = 5 if comparison=="High-caste Hindu"


*------------------------------------------------------------*
* GRAPH LABELS
*------------------------------------------------------------*

local title1 "Prolonged labor"
local title2 "C-section"
local title3 "Skin-to-skin contact"
local title4 "Early initiation of breastfeeding"
local title5 "Prelacteal feeding"
local title6 "Postnatal check within 24 hours"

local var1 "prolongedlabour"
local var2 "csection"
local var3 "skin"
local var4 "eibf"
local var5 "prelac"
local var6 "pnc_24h"


*------------------------------------------------------------*
* CLEAN Y-AXIS LABELS
*------------------------------------------------------------*

local ylab1 "-.1(.05).1"
local ylab2 "-.2(.1).5"
local ylab3 "-.25(.125).25"
local ylab4 "-.2(.1).2"
local ylab5 "-.2(.1).3"
local ylab6 "-.1(.05).1"


*------------------------------------------------------------*
* MAKE SIX PANELS
*------------------------------------------------------------*

forvalues i = 1/6 {

    local y "`var`i''"
    local ttl "`title`i''"

    twoway ///
        (bar estimate x if outcome=="`y'", ///
            barwidth(.75) ///
            color(eltblue)) ///
        (rcap ub lb x if outcome=="`y'", ///
            lcolor(cranberry)), ///
        xlabel( ///
            1 "Poorest quintile" ///
            2 "Richest quintile" ///
            4 "Dalit" ///
            5 "High-caste Hindu", ///
            noticks labsize(vsmall) ///
        ) ///
        ylabel(`ylab`i'', angle(0)) ///
        xscale(range(.4 5.6)) ///
        yline(0, lpattern(dash)) ///
        xtitle("") ///
        ytitle("Private - public", size(small)) ///
        title("`ttl'", size(medsmall)) ///
        legend(off) ///
        name(g`i', replace)
}


*------------------------------------------------------------*
* COMBINE PANELS
*
* Timeline:
*
* Top:
*   Prolonged labor | C-section
*
* Middle:
*   Skin-to-skin | EIBF
*
* Bottom:
*   Prelacteal feeding | PNC <=24h
*------------------------------------------------------------*

graph combine ///
    g1 g2 ///
    g3 g4 ///
    g5 g6, ///
    cols(2) ///
    imargin(small)


*------------------------------------------------------------*
* EXPORT
*------------------------------------------------------------*

graph export ///
    "figures/figure 3 private_public_care_birth_wealth_social_group_panels.pdf", ///
    as(pdf) replace
