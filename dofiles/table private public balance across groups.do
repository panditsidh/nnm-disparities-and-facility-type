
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
    prior ///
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
        "prior", ///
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
        if "`v'" != "deliv_oop_cost" & "`v'" != "prior" {

            local m  = 100*`m'
            local lo = 100*`lo'
            local hi = 100*`hi'

            local cell`j' : display ///
                %5.2f `m' " [" ///
                %5.2f `lo' ", " ///
                %5.2f `hi' "]"
        }


        * Prior neonatal death -> leave on original scale
        else if "`v'" == "prior" {

            local cell`j' : display ///
                %5.3f `m' " [" ///
                %5.3f `lo' ", " ///
                %5.3f `hi' "]"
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
