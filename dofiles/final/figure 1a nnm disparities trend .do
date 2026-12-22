/********************************************************************
FIGURE 1A:
NEONATAL MORTALITY BY SOCIAL GROUP ACROSS NFHS-1 TO NFHS-5
********************************************************************/

clear all
set more off

do "$paths"


tempfile out
tempname post

postfile `post' ///
    int round ///
    byte caste ///
    double mean se ll ul ///
    using `out', replace


foreach r in 1 2 3 4 5 {

    local data "nfhs`r'br"
    use "$`data'", clear


    egen strata = group(v000 v024 v025)
    egen psu    = group(v000 v001 v024 v025)

    svyset psu [pweight=v005], ///
        strata(strata) ///
        vce(linearized) ///
        singleunit(centered)


    * Neonatal mortality
    gen child_age_mo = v008-b3

    gen nnm = 0 if child_age_mo>0
    replace nnm = 1000 if nnm==0 & b7==0

    replace nnm = . if child_age_mo==0
    replace nnm = . if child_age_mo>60

    drop if missing(nnm)


    * Harmonized social group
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


    foreach c in 1 2 3 4 {

        quietly count if caste==`c'

        if r(N)>0 {

            svy, subpop(if caste==`c'): mean nnm

            matrix M = r(table)

            local b  = M[1,1]
            local se = M[2,1]
            local ll = M[5,1]
            local ul = M[6,1]

            post `post' ///
                (`r') (`c') ///
                (`b') (`se') (`ll') (`ul')
        }
    }
}


postclose `post'
use `out', clear


gen year = .
replace year = 1992 if round==1
replace year = 1998 if round==2
replace year = 2005 if round==3
replace year = 2015 if round==4
replace year = 2020 if round==5


gen x = year

replace x = year - 1.05 if caste==1
replace x = year - .35  if caste==2
replace x = year + .35  if caste==3
replace x = year + 1.05 if caste==4


gen nnm_label = string(round(mean,.1), "%4.1f")


#delimit ;

twoway ///

    /* Scheduled Caste */
    (rcap ll ul x if caste==1,
        lcolor(maroon)
        lwidth(thin)
    )
    (scatter mean x if caste==1,
        msymbol(O)
        mcolor(maroon)
        mfcolor(maroon)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(maroon)
    )

    /* Scheduled Tribe */
    (rcap ll ul x if caste==2,
        lcolor(navy)
        lwidth(thin)
    )
    (scatter mean x if caste==2,
        msymbol(O)
        mcolor(navy)
        mfcolor(navy)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(navy)
    )

    /* OBC */
    (rcap ll ul x if caste==3,
        lcolor(forest_green)
        lwidth(thin)
    )
    (scatter mean x if caste==3,
        msymbol(O)
        mcolor(forest_green)
        mfcolor(forest_green)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(forest_green)
    )

    /* General Caste */
    (rcap ll ul x if caste==4,
        lcolor(orange_red)
        lwidth(thin)
    )
    (scatter mean x if caste==4,
        msymbol(O)
        mcolor(orange_red)
        mfcolor(orange_red)
        msize(medium)
        mlabel(nnm_label)
        mlabpos(12)
        mlabsize(tiny)
        mlabcolor(orange_red)
    ),

    xlabel(
        1992 "1992-1993"
        1998 "1998-1999"
        2005 "2005-2006"
        2015 "2015-2016"
        2020 "2019-2021",
        labsize(small)
    )

    ytitle(
        "Neonatal mortality per 1,000 live births",
        size(small)
    )

    xtitle("")

    ylabel(, nogrid angle(horizontal))

    legend(
        order(
            2 "Scheduled Caste"
            4 "Scheduled Tribe"
            6 "OBC"
            8 "General Caste"
        )
        row(1)
        position(6)
        size(small)
    )

    graphregion(color(white))
    plotregion(color(white))
    xscale(range(1990 2022))

    name(g_nnm, replace);

#delimit cr


graph save ///
    "figures/nnm by social group across NFHS 1-5.gph", ///
    replace
