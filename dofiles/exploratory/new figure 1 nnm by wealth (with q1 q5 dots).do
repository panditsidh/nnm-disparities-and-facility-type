/********************************************************************
FIGURE 1:
NNM BY WEALTH PCA — PRIVATE VS PUBLIC

Rural India
NFHS-4 and NFHS-5

Continuous curves:
    Local polynomial NNM by wealth PCA

Markers:
    Q1 = poorest quintile, triangle
    Q5 = richest quintile, circle

Colors:
    Private = blue
    Public  = green

Marker placement:
    Q1 private/public markers share the same x-coordinate
    Q5 private/public markers share the same x-coordinate

Marker confidence intervals:
    Survey-design-based 95% CIs using svy

Wealth quintiles:
    Constructed from wealth_pca separately within NFHS round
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


keep if up_bihar==1

* Public/private facility births only
keep if public==1 | private==1



drop if missing(nnm)
drop if missing(wealth_pca)
drop if missing(v005)
drop if missing(psu)
drop if missing(state)


*------------------------------------------------------------*
* SURVEY DESIGN
*
* Create PSU unique across survey round and state.
*
* Use v022 as DHS sampling stratum if available.
* Make strata unique across survey rounds.
*------------------------------------------------------------*

capture drop psu_id
egen psu_id = group(round state psu)

capture drop strata_id

capture confirm variable v022

if !_rc {
    egen strata_id = group(round v022)

    svyset psu_id ///
        [pweight=v005], ///
        strata(strata_id) ///
        singleunit(centered)
}

else {
    * Fallback if v022 is unavailable
    egen strata_id = group(round state)

    svyset psu_id ///
        [pweight=v005], ///
        strata(strata_id) ///
        singleunit(centered)
}


*------------------------------------------------------------*
* CREATE PCA-BASED WEALTH QUINTILES WITHIN ROUND
*
* Q1 = poorest 20%
* Q5 = richest 20%
*------------------------------------------------------------*

capture drop wealth_pca_quintile
gen byte wealth_pca_quintile = .

foreach r in 4 5 {

    capture drop quintile_tmp

    xtile quintile_tmp = wealth_pca [aw=v005] ///
        if round==`r' & !missing(wealth_pca), ///
        nq(5)

    replace wealth_pca_quintile = quintile_tmp ///
        if round==`r' & !missing(quintile_tmp)

    drop quintile_tmp
}


label define wealth_pca_q ///
    1 "Poorest (Q1)" ///
    2 "Q2" ///
    3 "Q3" ///
    4 "Q4" ///
    5 "Richest (Q5)", ///
    replace

label values wealth_pca_quintile wealth_pca_q


*------------------------------------------------------------*
* SHARED X POSITIONS FOR Q1 AND Q5
*
* IMPORTANT:
*
* Private and public markers within each quintile are placed
* at exactly the same x-coordinate.
*
* x-coordinate = weighted mean wealth_pca among ALL facility
* births in that quintile.
*------------------------------------------------------------*

quietly summarize wealth_pca [aw=v005] ///
    if wealth_pca_quintile==1, meanonly

local q1_x = r(mean)


quietly summarize wealth_pca [aw=v005] ///
    if wealth_pca_quintile==5, meanonly

local q5_x = r(mean)


*------------------------------------------------------------*
* ESTIMATE Q1/Q5 NNM MEANS AND 95% CIs USING SVY
*
* We estimate:
*
*   Q1 private
*   Q1 public
*   Q5 private
*   Q5 public
*------------------------------------------------------------*

tempname marker_handle
tempfile markers

postfile `marker_handle' ///
    byte quintile ///
    byte private ///
    double x ///
    double mean ///
    double se ///
    double lb ///
    double ub ///
    using `markers', replace


foreach q in 1 5 {

    foreach p in 0 1 {

        quietly svy, subpop( ///
            if wealth_pca_quintile==`q' & private==`p' ///
        ): mean nnm

        matrix B = e(b)
        matrix V = e(V)

        scalar m = B[1,1]
        scalar s = sqrt(V[1,1])

        * Use survey-adjusted critical value
        scalar crit = invttail(e(df_r), .025)

        scalar lo = m - crit*s
        scalar hi = m + crit*s


        if `q'==1 {
            local xpos = `q1_x'
        }

        if `q'==5 {
            local xpos = `q5_x'
        }


        post `marker_handle' ///
            (`q') ///
            (`p') ///
            (`xpos') ///
            (m) ///
            (s) ///
            (lo) ///
            (hi)
    }
}

postclose `marker_handle'


*------------------------------------------------------------*
* PRESERVE ORIGINAL BIRTH DATA
*------------------------------------------------------------*

tempfile birthdata
save `birthdata', replace


*------------------------------------------------------------*
* LOAD MARKER RESULTS AND CREATE VARIABLES
*------------------------------------------------------------*

use `markers', clear


* Q1 PRIVATE
gen double private_q1_x = x ///
    if quintile==1 & private==1

gen double private_q1_y = mean ///
    if quintile==1 & private==1

gen double private_q1_lb = lb ///
    if quintile==1 & private==1

gen double private_q1_ub = ub ///
    if quintile==1 & private==1


* Q1 PUBLIC
gen double public_q1_x = x ///
    if quintile==1 & private==0

gen double public_q1_y = mean ///
    if quintile==1 & private==0

gen double public_q1_lb = lb ///
    if quintile==1 & private==0

gen double public_q1_ub = ub ///
    if quintile==1 & private==0


* Q5 PRIVATE
gen double private_q5_x = x ///
    if quintile==5 & private==1

gen double private_q5_y = mean ///
    if quintile==5 & private==1

gen double private_q5_lb = lb ///
    if quintile==5 & private==1

gen double private_q5_ub = ub ///
    if quintile==5 & private==1


* Q5 PUBLIC
gen double public_q5_x = x ///
    if quintile==5 & private==0

gen double public_q5_y = mean ///
    if quintile==5 & private==0

gen double public_q5_lb = lb ///
    if quintile==5 & private==0

gen double public_q5_ub = ub ///
    if quintile==5 & private==0


*------------------------------------------------------------*
* SAVE MARKERS
*------------------------------------------------------------*

tempfile markerdata
save `markerdata', replace


*------------------------------------------------------------*
* RETURN TO BIRTH DATA
*------------------------------------------------------------*

use `birthdata', clear


*------------------------------------------------------------*
* ADD MARKER OBSERVATIONS TO BIRTH DATA
*
* This lets the lpoly curves and survey-estimated marker
* coordinates appear in the same twoway graph.
*------------------------------------------------------------*

append using `markerdata'


*------------------------------------------------------------*
* GRAPH
*
* COLOR:
*     Blue  = Private
*     Green = Public
*
* SHAPE:
*     Triangle = Q1
*     Circle   = Q5
*
* Private and public points within each quintile have
* identical horizontal positions.
*------------------------------------------------------------*

twoway ///
    ///
    (lpolyci nnm wealth_pca [aw=v005] if private==1 ///
        & !missing(nnm) & !missing(wealth_pca), ///
        bwidth(.4) ///
        ciplot(rarea)) ///
    ///
    (lpolyci nnm wealth_pca [aw=v005] if public==1 ///
        & !missing(nnm) & !missing(wealth_pca), ///
        bwidth(.4) ///
        ciplot(rarea)) ///
    ///
    /* Q1 PRIVATE CI */ ///
    (rcap private_q1_ub private_q1_lb private_q1_x, ///
        lcolor(blue)) ///
    ///
    /* Q1 PUBLIC CI */ ///
    (rcap public_q1_ub public_q1_lb public_q1_x, ///
        lcolor(green)) ///
    ///
    /* Q1 PRIVATE */ ///
    (scatter private_q1_y private_q1_x, ///
        mcolor(blue) ///
        msymbol(T) ///
        msize(large)) ///
    ///
    /* Q1 PUBLIC */ ///
    (scatter public_q1_y public_q1_x, ///
        mcolor(green) ///
        msymbol(T) ///
        msize(large)) ///
    ///
    /* Q5 PRIVATE CI */ ///
    (rcap private_q5_ub private_q5_lb private_q5_x, ///
        lcolor(blue)) ///
    ///
    /* Q5 PUBLIC CI */ ///
    (rcap public_q5_ub public_q5_lb public_q5_x, ///
        lcolor(green)) ///
    ///
    /* Q5 PRIVATE */ ///
    (scatter private_q5_y private_q5_x, ///
        mcolor(blue) ///
        msymbol(O) ///
        msize(large)) ///
    ///
    /* Q5 PUBLIC */ ///
    (scatter public_q5_y public_q5_x, ///
        mcolor(green) ///
        msymbol(O) ///
        msize(large)), ///
    ///
    xtitle("Wealth principal component z-score") ///
    ytitle("Neonatal mortality") ///
    legend( ///
        order( ///
            2 "Private" ///
            3 "Public" ///
            6 "Private Q1" ///
            7 "Public Q1" ///
            10 "Private Q5" ///
            11 "Public Q5" ///
        ) size(small) ///
        cols(2) ///
    )


*------------------------------------------------------------*
* EXPORT
*------------------------------------------------------------*

graph export ///
    "figures/figure 1 nnm by wealth.pdf", ///
    as(pdf) replace
