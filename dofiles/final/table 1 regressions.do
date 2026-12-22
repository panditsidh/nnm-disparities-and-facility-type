clear all
set more off

do "$paths"
use "$dataset", clear


*------------------------------------------------------------
* Estimation sample
*------------------------------------------------------------

keep if inlist(round,4,5)
keep if public==1 | private==1
keep if inlist(s116,1,4)
keep if inlist(up_bihar,0,1)
keep if v005>0 & !missing(v005)

capture drop sc psu_id

gen byte sc = (s116==1)
egen psu_id = group(round state psu)

capture drop firstbirth highbord

gen firstbirth = (birth_order==1) if !missing(birth_order)
gen highbord = (birth_order>=4) if !missing(birth_order)


*------------------------------------------------------------
* Controls
*------------------------------------------------------------

local risk illiterate momunder20 prior firstbirth highbord ///
    multiples male breech prolonged excessivebleed

local wealth wealth_pca


*------------------------------------------------------------
* Common estimation sample
*------------------------------------------------------------

misstable summarize nnm sc private psu_id v005 `risk' `wealth'

tab prior firstbirth, missing

egen nmissing = rowmiss(nnm sc private psu_id v005 `risk' `wealth')

drop if nmissing>0
drop nmissing

bysort psu_id: drop if _N==1


*------------------------------------------------------------
* Set up postfile
*------------------------------------------------------------

tempname results
tempfile resultsfile

capture postclose `results'

postfile `results' ///
    region model contrast ///
    double b se p lb ub N ///
    using `resultsfile', replace


*------------------------------------------------------------
* Regressions
*------------------------------------------------------------

forvalues r = 1/3 {

    preserve

    if `r'==1 {
        di "All India"
    }

    if `r'==2 {
        keep if up_bihar==1
        di "UP and Bihar"
    }

    if `r'==3 {
        keep if up_bihar==0
        di "Rest of India"
    }


    forvalues m = 1/4 {

        local controls ""
        local fe "noabsorb"

        if `m'==2 {
            local controls "`risk'"
        }

        if `m'==3 {
            local controls "`risk' `wealth'"
        }

        if `m'==4 {
            local controls "`risk' `wealth'"
            local fe "absorb(psu_id)"
        }


        *----------------------------------------------------
        * Public facility reference category
        *----------------------------------------------------

        reghdfe nnm ib0.sc##ib0.private ///
            `controls' ///
            [aw=v005], ///
            `fe' vce(cluster psu_id)

        matrix T = r(table)

        local N = e(N)


        * SC-GC gap in public facilities

        post `results' ///
            (`r') (`m') (1) ///
            (T[1,2]) ///
            (T[2,2]) ///
            (T[4,2]) ///
            (T[5,2]) ///
            (T[6,2]) ///
            (`N')


        * Difference in caste gaps: private - public

        post `results' ///
            (`r') (`m') (3) ///
            (T[1,8]) ///
            (T[2,8]) ///
            (T[4,8]) ///
            (T[5,8]) ///
            (T[6,8]) ///
            (`N')


        *----------------------------------------------------
        * Private facility reference category
        *----------------------------------------------------

        reghdfe nnm ib0.sc##ib1.private ///
            `controls' ///
            [aw=v005], ///
            `fe' vce(cluster psu_id)

        matrix T = r(table)

        local N = e(N)


        * SC-GC gap in private facilities

        post `results' ///
            (`r') (`m') (2) ///
            (T[1,2]) ///
            (T[2,2]) ///
            (T[4,2]) ///
            (T[5,2]) ///
            (T[6,2]) ///
            (`N')

    }

    restore
}

postclose `results'

use `resultsfile', clear


*------------------------------------------------------------
* Inspect regression results
*------------------------------------------------------------

sort region contrast model

list region contrast model b se p lb ub N, ///
    sepby(region contrast) noobs

assert !missing(b,se,p,lb,ub,N)


*------------------------------------------------------------
* Format regression results for LaTeX table
*------------------------------------------------------------

* Significance stars

gen str3 stars = ""

replace stars = "*"   if p<0.10
replace stars = "**"  if p<0.05
replace stars = "***" if p<0.01


* Format coefficients

gen str80 value = strtrim(string(b,"%9.2f"))

replace value = value + "\textsuperscript{" + stars + "}" ///
    if stars!=""


*------------------------------------------------------------
* Add observation rows
*------------------------------------------------------------

expand 2 if contrast==3, gen(obsrow)

replace contrast = 4 if obsrow

replace value = strtrim(string(N,"%12.0fc")) if obsrow


*------------------------------------------------------------
* Add separate standard error rows
*------------------------------------------------------------

expand 2 if contrast<=3, gen(serow)

replace value = "(" + strtrim(string(se,"%9.2f")) + ")" ///
    if serow


*------------------------------------------------------------
* Reshape so regression specifications are columns
*------------------------------------------------------------

keep region model contrast serow value

reshape wide value, i(region contrast serow) j(model)


*------------------------------------------------------------
* Create row order and labels
*------------------------------------------------------------

gen double order = region*10 + contrast + .1*serow

gen str120 rowlabel = ""

replace rowlabel = "\hspace{1em}SC--GC gap in public" ///
    if contrast==1 & serow==0

replace rowlabel = "\hspace{1em}SC--GC gap in private" ///
    if contrast==2 & serow==0

replace rowlabel = "\hspace{1em}Excess disparity in private facilities" ///
    if contrast==3 & serow==0

replace rowlabel = "\hspace{1em}Observations" ///
    if contrast==4

replace rowlabel = "" if serow==1


*------------------------------------------------------------
* Add panel header rows
*------------------------------------------------------------

local oldN = _N

set obs `=`oldN'+3'

replace order = 10 in `=`oldN'+1'
replace order = 20 in `=`oldN'+2'
replace order = 30 in `=`oldN'+3'

replace rowlabel = "\textbf{Panel A: All India}" ///
    if order==10

replace rowlabel = "\textbf{Panel B: UP and Bihar}" ///
    if order==20

replace rowlabel = "\textbf{Panel C: Rest of India}" ///
    if order==30

gen panelheader = inlist(order,10,20,30)

foreach v of varlist value1-value4 {

    replace `v' = "" if panelheader

}


*------------------------------------------------------------
* Add spacing rows after coefficient-SE pairs
*------------------------------------------------------------

expand 2 if serow==1, gen(spacerow)

replace order = order+.1 if spacerow

replace rowlabel = "" if spacerow

foreach v of varlist value1-value4 {

    replace `v' = "" if spacerow

}


*------------------------------------------------------------
* Add spacing between panels
*
* No full blank row before Panel A
*------------------------------------------------------------

expand 2 if inlist(order,20,30), gen(panelspace)

replace order = order-.5 if panelspace

replace rowlabel = "" if panelspace

foreach v of varlist value1-value4 {

    replace `v' = "" if panelspace

}


*------------------------------------------------------------
* Sort final table
*------------------------------------------------------------

sort order


*------------------------------------------------------------
* Customize LaTeX row endings
*------------------------------------------------------------

* Default row ending

gen str80 rowend = "\\"


* Tighten spacing between coefficient and standard error

replace rowend = "\\[-2pt]" ///
    if serow==0 & inrange(contrast,1,3) ///
    & spacerow==0 & panelspace==0


* Convert spacer rows into controlled vertical gaps
*
* multicolumn occupies all five columns.
* Negative adjustment removes the normal row height,
* leaving a small gap between coefficient-SE pairs.

replace rowlabel = "\multicolumn{5}{c}{}" ///
    if spacerow==1 | panelspace==1


*------------------------------------------------------------
* Prepare spacing commands
*------------------------------------------------------------

* Spacing after coefficient-SE pairs

replace rowend = "\\ \addlinespace[4pt]" ///
    if serow==1 & spacerow==0 & panelspace==0


* Larger spacing after observations in Panels A and B

replace rowend = "\\ \addlinespace[8pt]" ///
    if contrast==4 & inlist(region,1,2) ///
    & spacerow==0 & panelspace==0


* Remove temporary spacing rows:
* spacing is handled directly by LaTeX row endings

drop if spacerow==1 | panelspace==1


* Append customized row ending to final column

replace value4 = value4 + " " + rowend


*------------------------------------------------------------
* Final table
*------------------------------------------------------------

keep rowlabel value1-value4

list, noobs clean


*------------------------------------------------------------
* Export with listtex
*------------------------------------------------------------

do "$paths"

#delimit ;

listtex rowlabel value1 value2 value3 value4
    using "tables/nnm sc gc disparities by region.tex",
    replace
    delimiter(" & ")
    end("")
    head(
		"\begin{tabular}{lcccc}"
		"\toprule"
		" & (1) & (2) & (3) & (4) \\"
		" & Unadjusted & + Risk factor & + Wealth & + PSU fixed \\"
		" &            & controls      & controls & effects \\"
		"\midrule"
		"\addlinespace[3pt]"
	)
	foot(
		"\bottomrule"
		"\end{tabular}"
	)
;

#delimit cr
