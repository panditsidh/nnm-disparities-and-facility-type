/********************************************************************
FIGURE 1:
NEONATAL MORTALITY AND FACILITY BIRTHS BY SOCIAL GROUP
ACROSS NFHS-1 TO NFHS-5

Dots and whiskers: neonatal mortality and 95% confidence intervals
Bars: percentage of births in health facilities

Single integrated figure with shared horizontal axis and legend
********************************************************************/

clear all
set more off

do "$paths"


*------------------------------------------------------------
* Set up postfiles
*------------------------------------------------------------

tempfile nnm_results facility_results
tempname nnm_handle facility_handle

postfile `nnm_handle' ///
    int round ///
    byte caste ///
    double mortality mortality_se mortality_lb mortality_ub ///
    using `nnm_results', replace

postfile `facility_handle' ///
    int round ///
    byte caste ///
    double facility facility_se facility_lb facility_ub ///
    using `facility_results', replace


*------------------------------------------------------------
* Estimate outcomes separately for each NFHS round
*------------------------------------------------------------

foreach r in 1 2 3 4 5 {

    local data "nfhs`r'br"
    use "$`data'", clear


    *--------------------------------------------------------
    * Survey design
    *--------------------------------------------------------

    egen strata = group(v000 v024 v025)
    egen psu    = group(v000 v001 v024 v025)

    svyset psu [pweight=v005], ///
        strata(strata) ///
        vce(linearized) ///
        singleunit(centered)


    *--------------------------------------------------------
    * Harmonized social group
    *--------------------------------------------------------

    gen caste = .

    if `r'==1 {
        replace caste = 1 if v131==0
        replace caste = 2 if v131==1
    }

    if `r'==2 {
        replace caste = 1 if v131==1
        replace caste = 2 if v131==2
        replace caste = 3 if v131==3
        replace caste = 4 if v131==4
    }

    if `r'==3 {
        replace caste = 1 if s118==1
        replace caste = 2 if s118==2
        replace caste = 3 if s118==3
        replace caste = 4 if s118==4
    }

    if inlist(`r',4,5) {
        replace caste = 1 if s116==1
        replace caste = 2 if s116==2
        replace caste = 3 if s116==3
        replace caste = 4 if s116==4
    }


    *--------------------------------------------------------
    * Neonatal mortality
    *
    * Preserve the original Figure 1A sample restrictions
    *--------------------------------------------------------

    preserve

        gen child_age_mo = v008-b3

        gen nnm = 0 if child_age_mo>0
        replace nnm = 1000 if nnm==0 & b7==0

        replace nnm = . if child_age_mo==0
        replace nnm = . if child_age_mo>60

        drop if missing(nnm)


        foreach c in 1 2 3 4 {

            quietly count if caste==`c'

            if r(N)>0 {

                quietly svy, subpop(if caste==`c'): ///
                    mean nnm

                matrix M = r(table)

                post `nnm_handle' ///
                    (`r') (`c') ///
                    (M[1,1]) ///
                    (M[2,1]) ///
                    (M[5,1]) ///
                    (M[6,1])
            }
        }

    restore


    *--------------------------------------------------------
    * Facility births
    *
    * Preserve the original Figure 1B sample and definitions
    *--------------------------------------------------------

    gen public  = inrange(m15,20,29)
    gen private = inrange(m15,30,39)

    * NFHS-3 NGO/trust hospital

    replace private = 1 if `r'==3 & m15==41

    replace public  = . if inlist(m15,96,99) | missing(m15)
    replace private = . if inlist(m15,96,99) | missing(m15)

    gen facility = public==1 | private==1 ///
        if !missing(public) & !missing(private)


    foreach c in 1 2 3 4 {

        quietly count if caste==`c' & !missing(facility)

        if r(N)>0 {

            quietly svy, subpop(if caste==`c'): ///
                mean facility

            matrix M = r(table)

            post `facility_handle' ///
                (`r') (`c') ///
                (100*M[1,1]) ///
                (100*M[2,1]) ///
                (100*M[5,1]) ///
                (100*M[6,1])
        }
    }
}


postclose `nnm_handle'
postclose `facility_handle'


*------------------------------------------------------------
* Combine results
*------------------------------------------------------------

use `nnm_results', clear

merge 1:1 round caste using `facility_results'

tab _merge
drop _merge

sort round caste

list round caste mortality mortality_lb mortality_ub ///
    facility facility_lb facility_ub, sepby(round) noobs


*------------------------------------------------------------
* Horizontal positions
*------------------------------------------------------------

* Equally spaced survey rounds
* Mortality estimates aligned directly above facility bars

gen double xpos = round

replace xpos = round-.27 if caste==1
replace xpos = round-.09 if caste==2
replace xpos = round+.09 if caste==3
replace xpos = round+.27 if caste==4

local barwidth = .16


*------------------------------------------------------------
* Colors
*------------------------------------------------------------

local sc  "maroon"
local st  "navy"
local obc "forest_green"
local gc  "orange_red"


*------------------------------------------------------------
* Vertical layout
*------------------------------------------------------------

* Height of facility birth region in primary-axis units

local histheight = 25

* Gap between the mortality and facility birth regions

local gap = 5

* Bottom of facility birth bars

local base = -(`histheight'+`gap')


* Rescale facility percentages into the lower region

gen double bar_top = `base' + ///
    facility*`histheight'/100


*------------------------------------------------------------
* Primary axis limits
*------------------------------------------------------------

quietly summarize mortality_ub

local ymax = ceil(r(max)/10)*10

quietly summarize mortality_lb

local ymin = min(`base'-1, floor(r(min)/10)*10)


*------------------------------------------------------------
* Secondary axis limits
*------------------------------------------------------------

* Align 0% with the bar baseline
* Align 100% with the top of the facility birth region

local y2min = 100*(`ymin'-`base')/`histheight'
local y2max = 100*(`ymax'-`base')/`histheight'


* Invisible observations to activate the secondary axis

gen double axis2_x = .
gen double axis2_y = .

replace axis2_x = 1 in 1/2
replace axis2_y = 0 in 1
replace axis2_y = 100 in 2


*------------------------------------------------------------
* Integrated figure
*------------------------------------------------------------

#delimit ;

twoway

    /* Facility birth bars */

    (bar bar_top xpos if caste==1,
        base(`base')
        barwidth(`barwidth')
        fcolor(`sc'%25)
        lcolor(`sc'%65)
        lwidth(vthin))

    (bar bar_top xpos if caste==2,
        base(`base')
        barwidth(`barwidth')
        fcolor(`st'%25)
        lcolor(`st'%65)
        lwidth(vthin))

    (bar bar_top xpos if caste==3,
        base(`base')
        barwidth(`barwidth')
        fcolor(`obc'%25)
        lcolor(`obc'%65)
        lwidth(vthin))

    (bar bar_top xpos if caste==4,
        base(`base')
        barwidth(`barwidth')
        fcolor(`gc'%25)
        lcolor(`gc'%65)
        lwidth(vthin))


    /* Neonatal mortality confidence intervals */

    (rcap mortality_lb mortality_ub xpos if caste==1,
        lcolor(`sc')
        lwidth(thin)
        msize(small))

    (rcap mortality_lb mortality_ub xpos if caste==2,
        lcolor(`st')
        lwidth(thin)
        msize(small))

    (rcap mortality_lb mortality_ub xpos if caste==3,
        lcolor(`obc')
        lwidth(thin)
        msize(small))

    (rcap mortality_lb mortality_ub xpos if caste==4,
        lcolor(`gc')
        lwidth(thin)
        msize(small))


    /* Neonatal mortality point estimates */

    (scatter mortality xpos if caste==1,
        msymbol(O)
        mcolor(`sc')
        msize(medium))

    (scatter mortality xpos if caste==2,
        msymbol(O)
        mcolor(`st')
        msize(medium))

    (scatter mortality xpos if caste==3,
        msymbol(O)
        mcolor(`obc')
        msize(medium))

    (scatter mortality xpos if caste==4,
        msymbol(O)
        mcolor(`gc')
        msize(medium))


    /* Secondary axis */

    (scatter axis2_y axis2_x,
        yaxis(2)
        msymbol(none)),


    /* Horizontal axis */

    xlabel(
        1 "1992-93"
        2 "1998-99"
        3 "2005-06"
        4 "2015-16"
        5 "2019-21",
        labsize(small)
        nogrid
    )

    xscale(range(.5 5.5) noextend)

    xline(1.5 2.5 3.5 4.5,
        lcolor(gs14)
        lpattern(dash)
        lwidth(vthin))

    xtitle("NFHS survey round", size(small))


    /* Primary vertical axis: neonatal mortality */

    ylabel(0(10)`ymax',
        axis(1)
        angle(horizontal)
        labsize(small)
        nogrid)

    yscale(range(`ymin' `ymax')
        axis(1)
        noextend)

    ytitle("Neonatal deaths per 1,000 live births",
        axis(1)
        size(small)
        justification(center)
        alignment(top)
        margin(b=20))


    /* Secondary vertical axis: facility births */

    ylabel(0(25)100,
        axis(2)
        angle(horizontal)
        labsize(small)
        nogrid)

    yscale(range(`y2min' `y2max')
        axis(2)
        noextend)

    ytitle("Percent of births" "in facilities",
        axis(2)
        size(small)
        justification(center)
        alignment(bottom)
        margin(t=55))


    /* Legend */

    legend(
        order(
            9  "Scheduled Caste"
            10 "Scheduled Tribe"
            11 "Other Backward Classes"
            12 "General Caste"
        )
        rows(2)
        position(6)
        size(small)
        region(lcolor(none))
    )


    /* Overall appearance */

    graphregion(color(white))
    plotregion(color(white))

    xsize(7.5)
    ysize(5.5)

    name(g_nnm_facility_trends, replace)
;

#delimit cr


*------------------------------------------------------------
* Export
*------------------------------------------------------------

graph save ///
    "figures/nnm and facility birth trends integrated.gph", ///
    replace

graph export ///
    "figures/nnm and facility birth trends integrated.png", ///
    as(png) replace width(2400)

graph export ///
    "figures/nnm and facility birth trends integrated.pdf", ///
    replace
