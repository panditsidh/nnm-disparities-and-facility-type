/********************************************************************
FIGURE 2:
NEONATAL MORTALITY BY SOCIAL GROUP AND FACILITY TYPE

India, NFHS-4 and NFHS-5 pooled

All markers are circles.

Color:
    SC = maroon
    ST = navy
    OBC = forest green
    General Caste = orange

Fill:
    Solid = Public
    Open  = Private
********************************************************************/

clear all
set more off

do "$paths"
use "$dataset", clear


/********************************************************************
SAMPLE
********************************************************************/

keep if inlist(round,4,5)

keep if public==1 | private==1

keep if inlist(s116,1,2,3,4)


/********************************************************************
SURVEY DESIGN
********************************************************************/

svyset psu [pw=v005], ///
    strata(strata) ///
    vce(linearized) ///
    singleunit(centered)


/********************************************************************
ESTIMATE NNM BY SOCIAL GROUP x FACILITY TYPE
********************************************************************/

svy: mean nnm, over(s116 private)

matrix T = r(table)


/********************************************************************
SAVE RESULTS
********************************************************************/

clear
set obs 8

gen caste   = .
gen private = .

* SC
replace caste   = 1 in 1
replace private = 0 in 1
replace caste   = 1 in 2
replace private = 1 in 2

* ST
replace caste   = 2 in 3
replace private = 0 in 3
replace caste   = 2 in 4
replace private = 1 in 4

* OBC
replace caste   = 3 in 5
replace private = 0 in 5
replace caste   = 3 in 6
replace private = 1 in 6

* General Caste
replace caste   = 4 in 7
replace private = 0 in 7
replace caste   = 4 in 8
replace private = 1 in 8


gen mean = .
gen ll   = .
gen ul   = .

forvalues j = 1/8 {
    replace mean = T[1,`j'] in `j'
    replace ll   = T[5,`j'] in `j'
    replace ul   = T[6,`j'] in `j'
}


/********************************************************************
X POSITIONS
********************************************************************/

gen x = .

replace x = .90 if caste==1 & private==0
replace x = 1.10 if caste==1 & private==1

replace x = 1.90 if caste==2 & private==0
replace x = 2.10 if caste==2 & private==1

replace x = 2.90 if caste==3 & private==0
replace x = 3.10 if caste==3 & private==1

replace x = 3.90 if caste==4 & private==0
replace x = 4.10 if caste==4 & private==1


gen nnm_label = string(round(mean,.1), "%4.1f")


/********************************************************************
GRAPH
********************************************************************/

#delimit ;

twoway ///

    /* SC Public */
    (rcap ll ul x if caste==1 & private==0,
        lcolor(maroon)
        lwidth(thin)
    )
    (scatter mean x if caste==1 & private==0,
        msymbol(O)
        mcolor(maroon)
        mfcolor(maroon)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(maroon)
    )

    /* SC Private */
    (rcap ll ul x if caste==1 & private==1,
        lcolor(maroon)
        lwidth(thin)
    )
    (scatter mean x if caste==1 & private==1,
        msymbol(O)
        mcolor(maroon)
        mfcolor(white)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(maroon)
    )

    /* ST Public */
    (rcap ll ul x if caste==2 & private==0,
        lcolor(navy)
        lwidth(thin)
    )
    (scatter mean x if caste==2 & private==0,
        msymbol(O)
        mcolor(navy)
        mfcolor(navy)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(navy)
    )

    /* ST Private */
    (rcap ll ul x if caste==2 & private==1,
        lcolor(navy)
        lwidth(thin)
    )
    (scatter mean x if caste==2 & private==1,
        msymbol(O)
        mcolor(navy)
        mfcolor(white)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(navy)
    )

    /* OBC Public */
    (rcap ll ul x if caste==3 & private==0,
        lcolor(forest_green)
        lwidth(thin)
    )
    (scatter mean x if caste==3 & private==0,
        msymbol(O)
        mcolor(forest_green)
        mfcolor(forest_green)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(forest_green)
    )

    /* OBC Private */
    (rcap ll ul x if caste==3 & private==1,
        lcolor(forest_green)
        lwidth(thin)
    )
    (scatter mean x if caste==3 & private==1,
        msymbol(O)
        mcolor(forest_green)
        mfcolor(white)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(forest_green)
    )

    /* General Public */
    (rcap ll ul x if caste==4 & private==0,
        lcolor(orange_red)
        lwidth(thin)
    )
    (scatter mean x if caste==4 & private==0,
        msymbol(O)
        mcolor(orange_red)
        mfcolor(orange_red)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(orange_red)
    )

    /* General Private */
    (rcap ll ul x if caste==4 & private==1,
        lcolor(orange_red)
        lwidth(thin)
    )
    (scatter mean x if caste==4 & private==1,
        msymbol(O)
        mcolor(orange_red)
        mfcolor(white)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(orange_red)
    ),

    xlabel(
        1 "Scheduled Caste"
        2 "Scheduled Tribe"
        3 "OBC"
        4 "General Caste",
        labsize(small)
    )

    xscale(range(.6 4.4))

    ytitle(
        "Neonatal mortality per 1,000 live births",
        size(small)
    )

    xtitle("")

    ylabel(,
        nogrid
        angle(horizontal)
    )

    /*
    Generic black legend:
        solid circle = Public
        open circle  = Private
    */
    legend(
        order(
            2 "Public"
            4 "Private"
        )
        rows(1)
        position(6)
        size(medium)
        region(lcolor(none))
    )

    graphregion(color(white))
    plotregion(color(white))

    name(g_fig2, replace);

#delimit cr


graph save ///
    "figures/nnm by social group and facility type NFHS 4-5.gph", ///
    replace

graph export ///
    "figures/nnm by social group and facility type NFHS 4-5.png", ///
    as(png) replace width(1800)
