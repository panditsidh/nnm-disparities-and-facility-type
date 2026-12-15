/********************************************************************
FIGURE:
PRIVATE-PUBLIC DIFFERENCES IN MATERNAL AND BIRTH CHARACTERISTICS

COMPARISONS:
    Wealth:
        Poorest quintile
        Richest quintile

    Social group:
        Dalit
        General Hindu

PANELS:
    1. Mother illiterate
    2. Maternal age at birth
    3. Prior neonatal death
    4. Projected maternal underweight
    5. Birth order
    6. Preceding birth interval

Within each panel:
    Each bar = Private - Public difference
    Whiskers = 95% confidence intervals

Each panel:
    - has its own y-axis scale
    - has zero centered vertically
    - uses sparse y-axis labels
    - uses the same blue bar styling throughout
********************************************************************/


*------------------------------------------------------------*
* LOAD DATA
*------------------------------------------------------------*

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

replace prior = 0 if missing(prior)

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

keep if up_bihar==1


*------------------------------------------------------------*
* UNIQUE PSU ACROSS ROUND / STATE
*------------------------------------------------------------*

capture drop psu_id
egen psu_id = group(round state psu)


*------------------------------------------------------------*
* CREATE PRECEDING BIRTH INTERVAL
*------------------------------------------------------------*

capture drop birth_spacing

gen birth_spacing = b11 if bord > 1 & !missing(b11)

label variable birth_spacing ///
    "Preceding birth interval (months)"


*------------------------------------------------------------*
* VARIABLES
*------------------------------------------------------------*

local vars ///
    illiterate ///
    moagebirth ///
    prior ///
    underweight_projected ///
    bord ///
    birth_spacing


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
    * GENERAL HINDU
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
        ("General Hindu") ///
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
*     3.5 = Dalit
*     4.5 = General Hindu
*
* Small gap between wealth and social-group pairs
*------------------------------------------------------------*

gen x = .

replace x = 1   if comparison=="Poorest"
replace x = 2   if comparison=="Richest"

replace x = 3.5 if comparison=="Dalit"
replace x = 4.5 if comparison=="General Hindu"


*------------------------------------------------------------*
* GRAPH LABELS
*------------------------------------------------------------*

local title1 "Mother illiterate"
local title2 "Maternal age at birth"
local title3 "Prior neonatal death"
local title4 "Projected maternal underweight"
local title5 "Birth order"
local title6 "Preceding birth interval"

local var1 "illiterate"
local var2 "moagebirth"
local var3 "prior"
local var4 "underweight_projected"
local var5 "bord"
local var6 "birth_spacing"


*------------------------------------------------------------*
* SPARSE Y-AXIS LABELS
*
* Same clean style as previous figure
*------------------------------------------------------------*

local ylab1 "-.08(.04).08"
local ylab2 "-1(.5)1"
local ylab3 "-.03(.015).03"
local ylab4 "-.08(.04).08"
local ylab5 "-.4(.2).4"
local ylab6 "-6(3)6"


*------------------------------------------------------------*
* MAKE SIX PANELS
*------------------------------------------------------------*

forvalues i = 1/6 {

    local y "`var`i''"
    local ttl "`title`i''"

    * Find largest absolute CI bound
    quietly summarize lb if outcome=="`y'", meanonly
    local minlb = r(min)

    quietly summarize ub if outcome=="`y'", meanonly
    local maxub = r(max)

    local ymax = max(abs(`minlb'), abs(`maxub'))

    * Add 10% padding
    local ymax = 1.10*`ymax'
    local ymin = -`ymax'

    * Fallback if everything equals zero
    if `ymax' == 0 {
        local ymin = -.1
        local ymax = .1
    }

    twoway ///
        (bar estimate x if outcome=="`y'", ///
            barwidth(.55) ///
            color(eltblue)) ///
        (rcap ub lb x if outcome=="`y'", ///
            lcolor(cranberry)), ///
        xlabel( ///
            1   "Poorest quintile" ///
            2   "Richest quintile" ///
            3.5 "Dalit" ///
            4.5 "High-caste Hindu", ///
            noticks nogrid labsize(small) ///
        ) ///
        ylabel(`ylab`i'', angle(0) labsize(small)) ///
        xscale(range(.4 5.1)) ///
        yscale(range(`ymin' `ymax')) ///
        yline(0, lpattern(dash)) ///
        xtitle("") ///
        ytitle("Private - public", size(small)) ///
        title("`ttl'", size(medlarge)) ///
        legend(off) ///
        name(g`i', replace)
}


*------------------------------------------------------------*
* COMBINE PANELS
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
    "figures/figure 3 private_public_characteristics_wealth_social_group_panels.pdf", ///
    as(pdf) replace
