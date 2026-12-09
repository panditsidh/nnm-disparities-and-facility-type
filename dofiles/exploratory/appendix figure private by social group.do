/********************************************************************
APPENDIX FIGURE:
PRIVATE FACILITY USE OVER WEALTH, BY SOCIAL GROUP

PANELS:
    1. Adivasi vs General Hindu
    2. Dalit vs General Hindu
    3. OBC vs General Hindu
    4. Muslim vs General Hindu

OUTCOME:
    private = 1 if private facility birth
              0 if public facility birth

X-AXIS:
    wealth_pca

Each panel uses lpolyci with Stata default styling.

One common legend below the combined graph.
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


* EAG states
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


* Public/private facility births only
keep if public==1 | private==1

* Main five social groups only
keep if inlist(group,1,2,3,4,5)

drop if missing(wealth_pca)
drop if missing(private)
drop if missing(v005)


*------------------------------------------------------------*
* SOCIAL GROUP CODING
*
* 1 = Adivasi
* 2 = Dalit
* 3 = OBC
* 4 = General Hindu
* 5 = Muslim
*------------------------------------------------------------*

local general 4


*------------------------------------------------------------*
* PANEL 1:
* ADIVASI VS GENERAL HINDU
*------------------------------------------------------------*

twoway ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==1) ///
    ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==`general'), ///
    ///
    title("Adivasi vs High-caste Hindu") ///
    xtitle("Wealth index") ///
    ytitle( ///
        "Share of facility births" "in private facilities", ///
        size(small) ///
    ) ///
    ylabel(0(.2)1, angle(0)) ///
    xlabel(, grid) ///
    legend(off) ///
    name(g1, replace)


*------------------------------------------------------------*
* PANEL 2:
* DALIT VS GENERAL HINDU
*------------------------------------------------------------*

twoway ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==2) ///
    ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==`general'), ///
    ///
    title("Dalit vs High-caste Hindu", size(medsmall)) ///
    xtitle("Wealth index") ///
    ytitle( ///
        "Share of facility births" "in private facilities", ///
        size(small) ///
    ) ///
    ylabel(0(.2)1, angle(0)) ///
    xlabel(, grid) ///
    legend(off) ///
    name(g2, replace)


*------------------------------------------------------------*
* PANEL 3:
* OBC VS GENERAL HINDU
*------------------------------------------------------------*

twoway ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==3) ///
    ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==`general'), ///
    ///
    title("OBC vs High-caste Hindu") ///
    xtitle("Wealth index") ///
    ytitle( ///
        "Share of facility births in private facilities", ///
        size(small) ///
    ) ///
    ylabel(0(.2)1, angle(0)) ///
    xlabel(, grid) ///
    legend(off) ///
    name(g3, replace)


*------------------------------------------------------------*
* PANEL 4:
* MUSLIM VS GENERAL HINDU
*
* Keep legend on this graph so grc1leg can extract it.
*
* lpolyci produces two legend elements per plot:
*   CI + fitted line
*
* Usually the fitted lines are elements 2 and 4.
*------------------------------------------------------------*

twoway ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==5) ///
    ///
    (lpolyci private wealth_pca ///
        [aw=v005] ///
        if group==`general'), ///
    ///
    title("Muslim vs High-caste Hindu") ///
    xtitle("Wealth index") ///
    ytitle( ///
        "Share of facility births" "in private facilities",  size(small)  ///
    ) ///
    ylabel(0(.2)1, angle(0)) ///
    xlabel(, grid) ///
    legend( ///
        order( ///
            2 "Comparison group" ///
            3 "High-caste Hindu" ///
        ) ///
        rows(1) ///
        position(6) ///
        size(small) ///
    ) ///
    name(g4, replace)


*------------------------------------------------------------*
* COMBINE WITH ONE SHARED LEGEND
*------------------------------------------------------------*

capture which grc1leg

if _rc {
    ssc install grc1leg
}


grc1leg ///
    g1 g2 ///
    g3 g4, ///
    cols(2) ///
    imargin(small) ///
    legendfrom(g4) ///
    position(6) ///
    name(private_use_social_wealth, replace)


*------------------------------------------------------------*
* EXPORT
*------------------------------------------------------------*

graph export ///
    "figures/appendix_private_use_by_wealth_social_group.pdf", ///
    as(pdf) replace
