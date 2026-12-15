/********************************************************************
PRIVATE FACILITY BIRTHS BY SOCIAL GROUP AND PRIOR NEONATAL DEATH

Rural Uttar Pradesh and Bihar
SC, OBC, and General caste
********************************************************************/

clear all
set more off

do "$paths"
use "$dataset", clear


*------------------------------------------------------------*
* SAMPLE
*------------------------------------------------------------*

keep if up_bihar==1
keep if rural==1

keep if inlist(s116,1,3,4)
keep if private==1 | public==1


svyset psu [pw=v005], ///
    strata(strata) ///
    vce(linearized) ///
    singleunit(centered)


svy: mean private, over(s116 prior)


coefplot, ///
    coeflabels( ///
        c.private@1.s116#0.prior = "SC, no prior" ///
        c.private@1.s116#1.prior = "SC, prior" ///
        c.private@3.s116#0.prior = "OBC, no prior" ///
        c.private@3.s116#1.prior = "OBC, prior" ///
        c.private@4.s116#0.prior = "General, no prior" ///
        c.private@4.s116#1.prior = "General, prior" ///
    ) ///
    vertical ///
    msymbol(O) ///
    msize(medium) ///
    ytitle("Proportion of births in private facilities") ///
    xtitle("") ///
    ylabel(.10(.10).40, angle(horizontal) nogrid format(%4.2f)) ///
    yscale(range(.09 .41)) ///
    legend(off) ///
    addplot( ///
        scatter @b @at, ///
        mlabel(@b) ///
        mlabformat(%4.2f) ///
        mlabposition(3) ///
        mlabcolor(blue) ///
        msymbol(none) ///
    )
