
/********************************************************************
FIGURE 4B:
NEONATAL MORTALITY BY PRIVATE FACILITY DELIVERY EXPENDITURE
AND CASTE

India, NFHS-4 and NFHS-5 pooled

Scheduled Caste = maroon
General Caste   = orange_red

Expenditure categories based on weighted terciles of private
facility delivery expenditure among SC and General Caste births.

Whiskers show survey-adjusted 95% confidence intervals.
********************************************************************/

clear all
set more off

do "$paths"
use "$dataset", clear


/********************************************************************
SAMPLE AND SURVEY DESIGN
********************************************************************/

keep if inlist(round,4,5)

svyset psu [pw=v005], ///
    strata(strata) ///
    vce(linearized) ///
    singleunit(centered)


/********************************************************************
EXPENDITURE TERCILES
********************************************************************/

capture drop cost_tercile

gen byte cost_tercile = .

replace cost_tercile = 1 if ///
    deliv_oop_cost <= 10000

replace cost_tercile = 2 if ///
    deliv_oop_cost > 10000 & deliv_oop_cost <= 25000

replace cost_tercile = 3 if ///
    deliv_oop_cost > 25000 & !missing(deliv_oop_cost)

label define cost_tercile ///
    1 "10,000 or less" ///
    2 "10,001-25,000" ///
    3 "More than 25,000", replace

label values cost_tercile cost_tercile


/********************************************************************
STORE RESULTS
********************************************************************/

tempname results_handle
tempfile results

postfile `results_handle' ///
    byte caste ///
    byte tercile ///
    double mean ///
    double ll ///
    double ul ///
    using `results', replace


/********************************************************************
ESTIMATE NNM BY CASTE AND EXPENDITURE TERCILE
********************************************************************/

capture drop subpop

gen byte subpop = 0

foreach c in 1 4 {

    forvalues q = 1/3 {

        quietly replace subpop = ///
            private==1 & ///
            s116==`c' & ///
            cost_tercile==`q' & ///
            !missing(nnm)

        quietly svy, subpop(subpop): mean nnm

        matrix T = r(table)

        post `results_handle' ///
            (`c') ///
            (`q') ///
            (T[1,1]) ///
            (T[5,1]) ///
            (T[6,1])
    }
}

postclose `results_handle'

use `results', clear


/********************************************************************
STAGGER POINTS
********************************************************************/

gen x = tercile

replace x = tercile - .10 if caste==1
replace x = tercile + .10 if caste==4


/********************************************************************
POINT ESTIMATE LABELS
********************************************************************/

format mean %4.1f


/********************************************************************
GRAPH
********************************************************************/

#delimit ;

twoway ///

    /* Scheduled Caste CI */
    (rcap ll ul x if caste==1,
        lcolor(maroon)
        lwidth(thin)
    )

    /* Scheduled Caste point */
    (scatter mean x if caste==1,
        msymbol(O)
        mcolor(maroon)
        mfcolor(maroon)
        msize(medium)
        mlabel(mean)
        mlabformat(%4.1f)
        mlabposition(3)
        mlabcolor(maroon)
        mlabsize(small)
    )

    /* General Caste CI */
    (rcap ll ul x if caste==4,
        lcolor(orange_red)
        lwidth(thin)
    )

    /* General Caste point */
    (scatter mean x if caste==4,
        msymbol(O)
        mcolor(orange_red)
        mfcolor(orange_red)
        msize(medium)
        mlabel(mean)
        mlabformat(%4.1f)
        mlabposition(3)
        mlabcolor(orange_red)
        mlabsize(small)
    ),

    xlabel(
        1 "10,000 or less"
        2 "10,001-25,000"
        3 "More than 25,000",
        labsize(small)
        noticks
        nogrid
    )

    xscale(range(.6 3.4))

    ylabel(
        0(10)50,
        angle(horizontal)
        labsize(small)
        nogrid
    )

    yscale(range(0 50))

    ytitle(
        "Neonatal mortality per 1,000 live births",
        size(small)
    )

    xtitle(
        "Out-of-pocket delivery expenditure (Rs.)",
        size(small)
    )

    legend(
        order(
            2 "Scheduled Caste"
            4 "General Caste"
        )
        rows(1)
        position(6)
        size(small)
        region(lcolor(none))
    )

    graphregion(color(white))
    plotregion(color(white))

    xsize(6.5)
    ysize(4.5)

    name(g_fig4b, replace);

#delimit cr


/********************************************************************
SAVE / EXPORT
********************************************************************/

graph save ///
    "figures/nnm by private delivery expenditure and caste.gph", ///
    replace

graph export ///
    "figures/nnm by private delivery expenditure and caste.png", ///
    as(png) replace width(1800)
