/********************************************************************
DESCRIPTIVE TABLE:
RISK FACTORS, QUALITY OF CARE, AND DELIVERY COST

Rural Uttar Pradesh and Bihar
NFHS-4 and NFHS-5 pooled

Columns:
    SC Public
    SC Private
    OBC Public
    OBC Private
    General Public
    General Private

Cells:
    Survey-weighted mean
    [95% confidence interval]
********************************************************************/

clear all
set more off

do "$paths"
use "$dataset", clear



keep if inlist(round,4,5)
keep if up_bihar==1
keep if rural==1

keep if public==1 | private==1

keep if inlist(s116,1,3,4)


/********************************************************************
VARIABLES
********************************************************************/

gen mounder18 = moagebirth<=18


svyset psu [pw=v005], ///
    strata(strata) ///
    vce(linearized) ///
    singleunit(centered)


label define caste3 ///
    1 "Scheduled Caste" ///
    3 "Other Backwards Caste" ///
    4 "General Caste", replace

label values s116 caste3


gen skin_live = skin if nnm==0
gen eibf_live = eibf if nnm==0


label var mounder18      "Mother under 18"
label var illiterate     "Mother illiterate"
label var multiple       "Multiple birth"
label var breech         "Breech presentation"
label var prolonged      "Prolonged labor"
label var excessivebleed "Excessive bleeding"
label var csection       "C-section"

label var skin_live      "Skin-to-skin contact"
label var eibf_live      "Breastfed within 1 hour"

label var deliv_oop_cost "Delivery OOP cost"



tempfile tableout
tempname H

postfile `H' ///
    str18 section ///
    str28 variable ///
    str32 sc_public ///
	str32 sc_private ///
	str32 obc_public ///
	str32 obc_private ///
	str32 gen_public ///
	str32 gen_private ///
    using `tableout', replace


local vars ///
    mounder18 ///
    illiterate ///
    multiple ///
    breech ///
    prolonged ///
    excessivebleed ///
    csection ///
    skin_live ///
    eibf_live ///
    deliv_oop_cost


foreach v of local vars {




    if inlist("`v'", ///
        "mounder18", ///
        "illiterate", ///
        "multiple", ///
        "breech", ///
        "prolonged", ///
        "excessivebleed", ///
        "csection") {

        local section "Risk factors"
    }

    else if inlist("`v'", ///
        "skin_live", ///
        "eibf_live") {

        local section "Quality of care"
    }

    else {

        local section "Cost"
    }


    
    svy: mean `v', over(s116 private)

    matrix T = r(table)



    forvalues j = 1/6 {

        local m  = T[1,`j']
        local lo = T[5,`j']
        local hi = T[6,`j']


        * Binary outcomes -> percentages
        if "`v'" != "deliv_oop_cost" {

            local m  = 100*`m'
            local lo = 100*`lo'
            local hi = 100*`hi'

            local cell`j' : display ///
                %5.2f `m' " [" ///
                %5.2f `lo' ", " ///
                %5.2f `hi' "]"
        }


        * Cost -> rupees
        else {

            local cell`j' : display ///
                %9.0fc `m' " [" ///
                %9.0fc `lo' ", " ///
                %9.0fc `hi' "]"
        }
    }


    local lab : variable label `v'

    post `H' ///
        ("`section'") ///
        ("`lab'") ///
        ("`cell1'") ///
        ("`cell2'") ///
        ("`cell3'") ///
        ("`cell4'") ///
        ("`cell5'") ///
        ("`cell6'")
}


postclose `H'


use `tableout', clear


* Only show section label on first row of each section
gen section_show = section
replace section_show = "" if section == section[_n-1]


drop section





format section_show %-16s
format variable     %-26s

format sc_public   %-30s
format sc_private  %-30s
format obc_public  %-30s
format obc_private %-30s
format gen_public  %-30s
format gen_private %-30s
set linesize 255


list ///
    section_show ///
    variable ///
    sc_public ///
    sc_private ///
    obc_public ///
    obc_private ///
    gen_public ///
    gen_private, ///
    noobs clean abbreviate(28)
