/********************************************************************
FIGURE 3: SCHEDULED CASTE - GENERAL CASTE DIFFERENCES IN
OBSERVABLE RISK FACTORS, DELIVERY COMPLICATIONS, AND CARE

India, NFHS-4 and NFHS-5 pooled

Solid circle = Public; open circle = Private
Whiskers show 95% confidence intervals.
********************************************************************/

clear all
set more off

do "$paths"
use "$dataset", clear

keep if inlist(round,4,5)
keep if public==1 | private==1
keep if inlist(s116,1,4)

capture drop psu_id
egen psu_id = group(round state psu)

capture drop sc
gen byte sc = (s116==1)


*------------------------------------------------------------
* Construct variables
*------------------------------------------------------------

* Care measures among neonatal survivors

capture drop skin_live
gen skin_live = skin if nnm==0

capture drop eibf_live
gen eibf_live = eibf if nnm==0

capture drop firstbirth
gen byte firstbirth = (birth_order==1) if !missing(birth_order)

capture drop highbord
gen byte highbord = (birth_order>=4) if !missing(birth_order)

local vars illiterate momunder20 prior firstbirth highbord ///
    multiples male breech prolonged csection skin_live eibf_live


*------------------------------------------------------------
* Estimate weighted caste differences separately
* by facility type
*------------------------------------------------------------

tempname results_handle
tempfile results

postfile `results_handle' ///
    str35 outcome str10 facility ///
    double estimate se lb ub ///
    using `results', replace

foreach f in public private {

    foreach y of local vars {

        quietly regress `y' i.sc [aw=v005] ///
            if `f'==1 & !missing(`y'), ///
            vce(cluster psu_id)

        matrix T = r(table)

        scalar b  = T[1,2]
        scalar s  = T[2,2]
        scalar lo = T[5,2]
        scalar hi = T[6,2]

        post `results_handle' ///
            ("`y'") ("`f'") (b) (s) (lo) (hi)

    }

}

postclose `results_handle'

use `results', clear


*------------------------------------------------------------
* Order outcomes from top to bottom
*------------------------------------------------------------

gen order = .

local j = 12

foreach y of local vars {

    replace order = `j' if outcome=="`y'"

    local j = `j' - 1

}

* Separate public and private estimates vertically

gen yplot = order + cond(facility=="public", .17, -.17)


*------------------------------------------------------------
* Figure
*------------------------------------------------------------

#delimit ;

twoway

    (rcap lb ub yplot if facility=="public",
        horizontal
        lcolor(gs6)
        lwidth(vthin)
        msize(small))

    (scatter yplot estimate if facility=="public",
        msymbol(O)
        mcolor(black)
        mfcolor(black)
        mlcolor(black)
        mlwidth(thin)
        msize(medsmall))

    (rcap lb ub yplot if facility=="private",
        horizontal
        lcolor(gs6)
        lwidth(vthin)
        msize(small))

    (scatter yplot estimate if facility=="private",
        msymbol(O)
        mcolor(black)
        mfcolor(white)
        mlcolor(black)
        mlwidth(thin)
        msize(medsmall)),

    xline(0,
        lpattern(dash)
        lcolor(gs9)
        lwidth(thin))

    ylabel(
        1  "Breastfed within 1 hour"
        2  "Skin-to-skin contact"
        3  "C-section"
        4  "Prolonged labor"
        5  "Breech presentation"
        6  "Male child"
        7  "Multiple birth"
        8  "Birth order 4+"
        9  "Birth order 1"
        10 "Prior neonatal death"
        11 "Mother under age 20"
        12 "Mother illiterate",
        angle(0)
        noticks
        nogrid
        labsize(small)
    )

    yscale(range(.5 12.5))

    ytitle("")

    xtitle("Scheduled Caste − General Caste",
        size(small))

    xlabel(-.05(.05).15,
        format(%5.2f)
        nogrid
        labsize(small))

    legend(
        order(2 "Public" 4 "Private")
        rows(1)
        position(6)
        size(small)
        region(lcolor(none))
    )

    xsize(6.5)
    ysize(6.8)

    graphregion(color(white))
    plotregion(color(white))

    name(g_selection, replace);

#delimit cr


*------------------------------------------------------------
* Export
*------------------------------------------------------------

graph save ///
    "figures/sc general differences risk care public private.gph", ///
    replace

graph export ///
    "figures/sc general differences risk care public private.png", ///
    as(png) replace width(1800)
