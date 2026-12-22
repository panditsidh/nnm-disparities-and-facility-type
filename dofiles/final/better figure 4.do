clear all
set more off

do "$paths"
use "$dataset", clear


*------------------------------------------------------------
* Sample
*------------------------------------------------------------

keep if inlist(round,4,5)
keep if private==1
keep if inlist(s116,1,2,3,4)
keep if !missing(deliv_oop_cost,nnm,v005)
keep if v005>0

capture drop psu_id
egen psu_id = group(round state psu)

drop if missing(psu_id)


*------------------------------------------------------------
* Weighted expenditure quartiles
*
* Construct using all four social groups
*------------------------------------------------------------

quietly _pctile deliv_oop_cost [aw=v005], p(25 50 75)

local q1 = r(r1)
local q2 = r(r2)
local q3 = r(r3)

di as text "25th percentile: " as result `q1'
di as text "50th percentile: " as result `q2'
di as text "75th percentile: " as result `q3'

assert `q1'<`q2' & `q2'<`q3'

capture drop oop_quartile

gen byte oop_quartile = 1 ///
    if deliv_oop_cost<=`q1'

replace oop_quartile = 2 ///
    if deliv_oop_cost>`q1' & deliv_oop_cost<=`q2'

replace oop_quartile = 3 ///
    if deliv_oop_cost>`q2' & deliv_oop_cost<=`q3'

replace oop_quartile = 4 ///
    if deliv_oop_cost>`q3' & !missing(deliv_oop_cost)


*------------------------------------------------------------
* Inspect expenditure distribution
*------------------------------------------------------------

tab oop_quartile

tab s116 oop_quartile [aw=v005], row


*------------------------------------------------------------
* Restrict to Scheduled Caste and General Caste
*------------------------------------------------------------

keep if inlist(s116,1,4)


*------------------------------------------------------------
* Diagnostics: births and neonatal deaths
*------------------------------------------------------------

di as text "Unweighted number of births"

tab s116 oop_quartile

di as text "Unweighted number of neonatal deaths"

tab s116 oop_quartile if nnm==1000


*------------------------------------------------------------
* Set up postfile
*------------------------------------------------------------

tempfile results
tempname handle

postfile `handle' ///
    byte caste quartile ///
    double mortality se lb ub pct ///
    long N deaths ///
    using `results', replace


*------------------------------------------------------------
* Estimate mortality and expenditure distribution
*------------------------------------------------------------

foreach c in 1 4 {

    quietly summarize wt if s116==`c', meanonly

    local totalwt = r(sum)


    forvalues q = 1/4 {

        * Number of births

        quietly count if s116==`c' ///
            & oop_quartile==`q'

        local N = r(N)


        * Number of neonatal deaths

        quietly count if s116==`c' ///
            & oop_quartile==`q' & nnm==1000

        local deaths = r(N)


        * Percentage of caste-specific births
        * in this expenditure quartile

        quietly summarize wt if s116==`c' ///
            & oop_quartile==`q', meanonly

        local pct = 100*r(sum)/`totalwt'


        * Neonatal mortality and confidence intervals

        quietly regress nnm ///
            [aw=v005] ///
            if s116==`c' & oop_quartile==`q', ///
            vce(cluster psu_id)

        matrix T = r(table)


        post `handle' ///
            (`c') (`q') ///
            (T[1,1]) ///
            (T[2,1]) ///
            (T[5,1]) ///
            (T[6,1]) ///
            (`pct') ///
            (`N') ///
            (`deaths')

    }
}

postclose `handle'


*------------------------------------------------------------
* Load estimates
*------------------------------------------------------------

use `results', clear

sort caste quartile

gen double ci_width = ub-lb

format mortality se lb ub pct ci_width %9.2f

list caste quartile mortality lb ub pct N deaths, ///
    sepby(caste) noobs


*------------------------------------------------------------
* Verify distribution percentages
*------------------------------------------------------------

bysort caste: egen double total_pct = total(pct)

assert abs(total_pct-100)<.001

drop total_pct


*------------------------------------------------------------
* Horizontal positions
*------------------------------------------------------------

gen double xpos = quartile

replace xpos = quartile-.17 if caste==1
replace xpos = quartile+.17 if caste==4

local barwidth = .30


*------------------------------------------------------------
* Colors
*------------------------------------------------------------

local sc "maroon"
local gc "orange_red"


*------------------------------------------------------------
* Format expenditure thresholds
*------------------------------------------------------------

local cut1 = strtrim(string(`q1',"%12.0fc"))
local cut2 = strtrim(string(`q2',"%12.0fc"))
local cut3 = strtrim(string(`q3',"%12.0fc"))


*------------------------------------------------------------
* Vertical layout
*------------------------------------------------------------

local histheight = 25
local gap = 5

local base = -(`histheight'+`gap')

quietly summarize pct

local pctmax = ceil(r(max)/10)*10

gen double bar_top = `base' + ///
    pct*`histheight'/`pctmax'


*------------------------------------------------------------
* Primary axis limits
*------------------------------------------------------------

quietly summarize ub

local ymax = ceil(r(max)/10)*10

quietly summarize lb

local ymin = min(`base'-1, floor(r(min)/10)*10)


*------------------------------------------------------------
* Secondary axis limits
*------------------------------------------------------------

local y2min = ///
    `pctmax'*(`ymin'-`base')/`histheight'

local y2max = ///
    `pctmax'*(`ymax'-`base')/`histheight'


* Invisible observations to activate secondary axis

gen double axis2_x = .
gen double axis2_y = .

replace axis2_x = 1 in 1/2
replace axis2_y = 0 in 1
replace axis2_y = `pctmax' in 2


*------------------------------------------------------------
* Integrated graph
*------------------------------------------------------------

#delimit ;

twoway

    /* Expenditure distribution bars */

    (bar bar_top xpos if caste==1,
        base(`base')
        barwidth(`barwidth')
        fcolor(`sc'%25)
        lcolor(`sc'%65)
        lwidth(vthin))

    (bar bar_top xpos if caste==4,
        base(`base')
        barwidth(`barwidth')
        fcolor(`gc'%25)
        lcolor(`gc'%65)
        lwidth(vthin))


    /* Neonatal mortality confidence intervals */

    (rcap lb ub xpos if caste==1,
        lcolor(`sc')
        lwidth(thin)
        msize(small))

    (rcap lb ub xpos if caste==4,
        lcolor(`gc')
        lwidth(thin)
        msize(small))


    /* Neonatal mortality point estimates */

    (scatter mortality xpos if caste==1,
        msymbol(O)
        mcolor(`sc')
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
        1 "<= `cut1'"
        2 "> `cut1' to `cut2'"
        3 "> `cut2' to `cut3'"
        4 "> `cut3'",
        labsize(small)
        nogrid
    )

    xscale(range(.5 4.5) noextend)

    xline(1.5 2.5 3.5,
        lcolor(gs14)
        lpattern(dash)
        lwidth(vthin))

    xtitle(
        "Out-of-pocket delivery expenditure (Rs.)",
        size(small)
    )


    /* Primary axis: neonatal mortality */

    ylabel(0(10)`ymax',
        axis(1)
        angle(horizontal)
        labsize(small)
        nogrid)

    yscale(range(`ymin' `ymax')
        axis(1)
        noextend)

    ytitle(
        "Neonatal deaths per 1,000 live births",
        axis(1)
        size(small)
        justification(center)
        alignment(top)
        margin(b=20)
    )


    /* Secondary axis: expenditure distribution */

    ylabel(0(10)`pctmax',
        axis(2)
        angle(horizontal)
        labsize(small)
        nogrid)

    yscale(range(`y2min' `y2max')
        axis(2)
        noextend)

    ytitle(
        "Percent of private" "facility births",
        axis(2)
        size(small)
        justification(center)
        alignment(bottom)
        margin(t=60)
    )


    /* Legend */

    legend(
        order(
            5 "Scheduled Caste"
            6 "General Caste"
        )
        rows(1)
        position(6)
        size(small)
        region(lcolor(none))
    )


    /* Overall appearance */

    graphregion(color(white))
    plotregion(color(white))

    xsize(7.5)
    ysize(5.5)

    name(g_private_oop_quartiles, replace)
;

#delimit cr


*------------------------------------------------------------
* Export
*------------------------------------------------------------

graph save ///
    "figures/private nnm and oop quartiles.gph", ///
    replace

graph export ///
    "figures/private nnm and oop quartiles.png", ///
    as(png) replace width(2400)

graph export ///
    "figures/private nnm and oop quartiles.pdf", ///
    replace
