
/********************************************************************
FIGURE 4:
DISTRIBUTION OF OUT-OF-POCKET DELIVERY EXPENDITURE
AMONG PRIVATE FACILITY BIRTHS BY CASTE

India, NFHS-4 and NFHS-5 pooled

Expenditure categories:
    1. Rs. 10,000 or less
    2. Rs. 10,001-21,500
    3. More than Rs. 21,500

Cutoffs based on weighted expenditure terciles among
Scheduled Caste and General Caste private facility births.

Bar segments show weighted percentages.
Sample sizes are unweighted.
********************************************************************/

clear all
set more off

do "$paths"
use "$dataset", clear


/********************************************************************
SAMPLE
********************************************************************/

keep if inlist(round,4,5)

keep if private==1

keep if inlist(s116,1,2,3,4)

keep if !missing(deliv_oop_cost)

keep if !missing(v005) & v005>0


/********************************************************************
EXPENDITURE CATEGORIES
********************************************************************/

capture drop cost_tercile

gen byte cost_tercile = .

replace cost_tercile = 1 if ///
    deliv_oop_cost <= 10000

replace cost_tercile = 2 if ///
    deliv_oop_cost > 10000 & deliv_oop_cost <= 21500

replace cost_tercile = 3 if ///
    deliv_oop_cost > 21500 & !missing(deliv_oop_cost)

label define cost_tercile ///
    1 "10,000 or less" ///
    2 "10,001-21,500" ///
    3 "More than 21,500", replace

label values cost_tercile cost_tercile


/********************************************************************
INDICATORS FOR EACH EXPENDITURE CATEGORY
********************************************************************/

forvalues q = 1/3 {

    gen double cost`q' = 100*(cost_tercile==`q')

}


/********************************************************************
UNWEIGHTED SAMPLE SIZES
********************************************************************/

foreach c in 1 2 3 4 {

    quietly count if s116==`c'

    local N`c' = strtrim(string(r(N), "%12.0fc"))

}


/********************************************************************
WEIGHTED PERCENTAGES BY CASTE
********************************************************************/

collapse (mean) cost1 cost2 cost3 ///
    [aw=v005], by(s116)


/********************************************************************
ORDER CASTE GROUPS

Scheduled Caste
Scheduled Tribe
OBC
General Caste
********************************************************************/

gen order = s116

sort order


/********************************************************************
CONSTRUCT STACKED BAR BOUNDARIES
********************************************************************/

gen zero = 0

gen upper1 = cost1

gen upper2 = cost1 + cost2

gen upper3 = cost1 + cost2 + cost3


/********************************************************************
MIDPOINTS FOR PERCENTAGE LABELS
********************************************************************/

gen mid1 = cost1/2

gen mid2 = upper1 + cost2/2

gen mid3 = upper2 + cost3/2


/********************************************************************
FORMAT PERCENTAGE LABELS
********************************************************************/

forvalues q = 1/3 {

    gen str8 lab`q' = ///
        strtrim(string(cost`q', "%5.1f")) + "%"

}


/********************************************************************
COLORS

Sequential blue-gray shades:
    Low expenditure    = light
    Middle expenditure = medium
    High expenditure   = dark
********************************************************************/

local lowcolor  "220 228 235"
local midcolor  "140 164 184"
local highcolor "64 92 115"


/********************************************************************
GRAPH
********************************************************************/

#delimit ;

twoway

    /* Low expenditure */
    (rbar zero upper1 order,
        barwidth(.65)
        fcolor("`lowcolor'")
        lcolor(white)
        lwidth(thin)
    )

    /* Middle expenditure */
    (rbar upper1 upper2 order,
        barwidth(.65)
        fcolor("`midcolor'")
        lcolor(white)
        lwidth(thin)
    )

    /* High expenditure */
    (rbar upper2 upper3 order,
        barwidth(.65)
        fcolor("`highcolor'")
        lcolor(white)
        lwidth(thin)
    )

    /* Low expenditure labels */
    (scatter mid1 order,
        msymbol(none)
        mlabel(lab1)
        mlabposition(0)
        mlabcolor(black)
        mlabsize(small)
    )

    /* Middle expenditure labels */
    (scatter mid2 order,
        msymbol(none)
        mlabel(lab2)
        mlabposition(0)
        mlabcolor(black)
        mlabsize(small)
    )

    /* High expenditure labels */
    (scatter mid3 order,
        msymbol(none)
        mlabel(lab3)
        mlabposition(0)
        mlabcolor(white)
        mlabsize(small)
    ),

    xlabel(
        1 `" "Scheduled Caste" "N = `N1'" "'
        2 `" "Scheduled Tribe" "N = `N2'" "'
        3 `" "OBC" "N = `N3'" "'
        4 `" "General Caste" "N = `N4'" "',
        labsize(small)
        noticks
        nogrid
    )

    xscale(range(.5 4.5))

    ylabel(
        0(20)100,
        angle(horizontal)
        labsize(small)
        nogrid
    )

    yscale(range(0 100))

    ytitle(
        "Percent of private facility births",
        size(small)
    )

    xtitle("")

    legend(
        order(
            1 "10,000 or less"
            2 "10,001-21,500"
            3 "More than 21,500"
        )
        title(
            "Out-of-pocket delivery expenditure (Rs.)",
            size(small)
        )
        rows(1)
        position(6)
        size(small)
        region(lcolor(none))
    )

    graphregion(color(white))
    plotregion(color(white))

    xsize(6.5)
    ysize(4.8)

    name(g_cost_distribution, replace);

#delimit cr


/********************************************************************
SAVE / EXPORT
********************************************************************/

graph save ///
    "figures/private delivery expenditure distribution by caste.gph", ///
    replace

graph export ///
    "figures/private delivery expenditure distribution by caste.png", ///
    as(png) replace width(1800)
