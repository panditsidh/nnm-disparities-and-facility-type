/********************************************************************
TABLE 2:
PRIVATE FACILITY BIRTH, WEALTH, AND SOCIAL GROUP

Rural EAG states
NFHS-4 and NFHS-5

SPECIFICATIONS:

    (1) Neonatal mortality
        Raw specification
        No maternal/birth risk controls
        No PSU FE

    (2) Neonatal mortality
        Maternal/birth risk controls
        No PSU FE

    (3) Neonatal mortality
        Maternal/birth risk controls
        PSU FE

    (4) Early neonatal mortality
        Maternal/birth risk controls
        PSU FE

    (5) Late neonatal mortality
        Maternal/birth risk controls
        PSU FE


REFERENCE CATEGORIES:
    Public facility
    Wealth quintile 5
    Forward Hindu


MATERNAL / BIRTH RISK CONTROLS:
    Prior neonatal death
    Projected maternal prepregnancy underweight
    Child sex
    Maternal age under 20
    Multiple birth
    Birth order
    Maternal illiteracy


STANDARD ERRORS:
    Clustered by PSU

IMPORTANT:
    All five columns use the same estimation sample.
********************************************************************/


*------------------------------------------------------------*
* LOAD DATA
*------------------------------------------------------------*

do "$paths"
use "$dataset", clear


*------------------------------------------------------------*
* EAG STATES
*------------------------------------------------------------*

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


*------------------------------------------------------------*
* SAMPLE
*------------------------------------------------------------*

keep if inlist(round,4,5)
keep if rural==1

* Public/private facility births only
keep if public==1 | private==1

* Main five social groups only
keep if inlist(group,1,2,3,4,5)

replace prior = 0 if missing(prior)

drop if missing(v005)
drop if missing(psu)
drop if missing(state)


*------------------------------------------------------------*
* SOCIAL GROUP LABELS
*------------------------------------------------------------*

label define group_lbl ///
    1 "Adivasi" ///
    2 "Dalit" ///
    3 "OBC" ///
    4 "Forward Hindu" ///
    5 "Muslim" ///
    6 "Christian, Sikh, Jain", replace

label values group group_lbl


*------------------------------------------------------------*
* UNIQUE PSU ACROSS SURVEY ROUNDS
*------------------------------------------------------------*

capture drop psu_id
egen psu_id = group(round state psu)


*------------------------------------------------------------*
* CHECK OUTCOMES
*------------------------------------------------------------*

foreach y in nnm early_nnm late_nnm {

    capture confirm variable `y'

    if _rc {
        di as error "Variable `y' not found."
        exit 111
    }
}


*------------------------------------------------------------*
* COMMON ESTIMATION SAMPLE
*
* Use the most restrictive sample for ALL FIVE columns.
*
* This ensures:
*     N(1) = N(2) = N(3) = N(4) = N(5)
*------------------------------------------------------------*

capture drop miss_reg reg_sample

egen miss_reg = rowmiss( ///
    nnm ///
    early_nnm ///
    late_nnm ///
    private ///
    group ///
    v190 ///
    prior ///
    underweight_projected ///
    male ///
    momunder20 ///
    multiples ///
    birth_order ///
    illiterate ///
    round ///
    v005 ///
    psu_id ///
)

gen byte reg_sample = (miss_reg==0)

tab reg_sample


*------------------------------------------------------------*
* CORE WEALTH / SOCIAL-GROUP MODEL
*
* Reference groups:
*     Public
*     Q5
*     Forward Hindu
*------------------------------------------------------------*

local wealth_group_terms ///
    i.private ///
    ib5.v190 ///
    ib4.group ///
    i.private#ib5.v190 ///
    i.private#ib4.group


*------------------------------------------------------------*
* MATERNAL / BIRTH RISK CONTROLS
*------------------------------------------------------------*

local risk_controls ///
    i.prior ///
    i.underweight_projected ///
    i.male ///
    i.momunder20 ///
    i.multiples ///
    c.birth_order ///
    i.illiterate


*------------------------------------------------------------*
* CLEAR STORED ESTIMATES
*------------------------------------------------------------*

estimates clear
eststo clear


/********************************************************************
MODEL 1
NNM

RAW:
    wealth
    social group
    Private interactions
    round FE

NO maternal/birth controls
NO PSU FE
********************************************************************/

regress nnm ///
    `wealth_group_terms' ///
    i.round ///
    [aw=v005] ///
    if reg_sample==1, ///
    vce(cluster psu_id)

estadd local controls "No"
estadd local psu_fe "No"

estimates store m1


/********************************************************************
MODEL 2
NNM

ADD MATERNAL / BIRTH RISK CONTROLS

NO PSU FE
********************************************************************/

regress nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if reg_sample==1, ///
    vce(cluster psu_id)

estadd local controls "Yes"
estadd local psu_fe "No"

estimates store m2


/********************************************************************
MODEL 3
NNM

MATERNAL / BIRTH RISK CONTROLS
+ PSU FIXED EFFECTS
********************************************************************/

reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if reg_sample==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m3


/********************************************************************
MODEL 4
EARLY NEONATAL MORTALITY

MATERNAL / BIRTH RISK CONTROLS
+ PSU FIXED EFFECTS
********************************************************************/

reghdfe early_nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if reg_sample==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m4


/********************************************************************
MODEL 5
LATE NEONATAL MORTALITY

MATERNAL / BIRTH RISK CONTROLS
+ PSU FIXED EFFECTS
********************************************************************/

reghdfe late_nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if reg_sample==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m5


/********************************************************************
DISPLAY TABLE IN STATA
********************************************************************/

esttab m1 m2 m3 m4 m5, ///
    b(1) se(1) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    ///
    keep( ///
        _cons ///
        1.private ///
        1.private#1.v190 ///
        1.private#2.v190 ///
        1.private#3.v190 ///
        1.private#4.v190 ///
        1.private#2.group ///
        1.private#5.group ///
        1.private#3.group ///
        1.private#1.group ///
    ) ///
    ///
    order( ///
        _cons ///
        1.private ///
        1.private#1.v190 ///
        1.private#2.v190 ///
        1.private#3.v190 ///
        1.private#4.v190 ///
        1.private#2.group ///
        1.private#5.group ///
        1.private#3.group ///
        1.private#1.group ///
    ) ///
    ///
    coeflabels( ///
        _cons "Intercept: Public, Q5, Forward Hindu" ///
        1.private "Private" ///
        1.private#1.v190 "Private x quintile 1" ///
        1.private#2.v190 "Private x quintile 2" ///
        1.private#3.v190 "Private x quintile 3" ///
        1.private#4.v190 "Private x quintile 4" ///
        1.private#2.group "Private x Dalit" ///
        1.private#5.group "Private x Muslim" ///
        1.private#3.group "Private x OBC" ///
        1.private#1.group "Private x Adivasi" ///
    ) ///
    ///
    refcat( ///
        _cons "BASELINE" ///
        1.private#1.v190 "WEALTH" ///
        1.private#2.group "SOCIAL GROUP", ///
        nolabel ///
    ) ///
    ///
    mtitles( ///
        "(1)" ///
        "(2)" ///
        "(3)" ///
        "(4)" ///
        "(5)" ///
    ) ///
    ///
    collabels(none) ///
    ///
    mgroups( ///
        "Neonatal mortality" ///
        "Early neonatal mortality" ///
        "Late neonatal mortality", ///
        pattern(1 0 0 1 1) ///
        span ///
    ) ///
    ///
    stats( ///
        controls ///
        psu_fe ///
        N, ///
        labels( ///
            "Maternal and birth controls" ///
            "PSU fixed effects" ///
            "Observations" ///
        ) ///
        fmt(0 0 %9.0fc) ///
    )


/********************************************************************
EXPORT LATEX TABLE
********************************************************************/

esttab m1 m2 m3 m4 m5 using ///
    "tables/table 2 main regression.tex", ///
    replace ///
    booktabs ///
    b(1) se(1) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    ///
    keep( ///
        _cons ///
        1.private ///
        1.private#1.v190 ///
        1.private#2.v190 ///
        1.private#3.v190 ///
        1.private#4.v190 ///
        1.private#2.group ///
        1.private#5.group ///
        1.private#3.group ///
        1.private#1.group ///
    ) ///
    ///
    order( ///
        _cons ///
        1.private ///
        1.private#1.v190 ///
        1.private#2.v190 ///
        1.private#3.v190 ///
        1.private#4.v190 ///
        1.private#2.group ///
        1.private#5.group ///
        1.private#3.group ///
        1.private#1.group ///
    ) ///
    ///
    coeflabels( ///
        _cons "Intercept: Public, Q5, Forward Hindu" ///
        1.private "Private" ///
        1.private#1.v190 "Private $\times$ quintile 1" ///
        1.private#2.v190 "Private $\times$ quintile 2" ///
        1.private#3.v190 "Private $\times$ quintile 3" ///
        1.private#4.v190 "Private $\times$ quintile 4" ///
        1.private#2.group "Private $\times$ Dalit" ///
        1.private#5.group "Private $\times$ Muslim" ///
        1.private#3.group "Private $\times$ OBC" ///
        1.private#1.group "Private $\times$ Adivasi" ///
    ) ///
    ///
    refcat( ///
        _cons "\textit{Baseline}" ///
        1.private#1.v190 "\textit{Wealth}" ///
        1.private#2.group "\textit{Social group}", ///
        nolabel ///
    ) ///
    ///
    mtitles( ///
        "(1)" ///
        "(2)" ///
        "(3)" ///
        "(4)" ///
        "(5)" ///
    ) ///
    ///
    collabels(none) ///
    ///
    mgroups( ///
        "Neonatal mortality" ///
        "Early neonatal mortality" ///
        "Late neonatal mortality", ///
        pattern(1 0 0 1 1) ///
        span ///
        prefix(\multicolumn{@span}{c}{) ///
        suffix(}) ///
        erepeat(\cmidrule(lr){@span}) ///
    ) ///
    ///
    stats( ///
        controls ///
        psu_fe ///
        N, ///
        labels( ///
            "Maternal and birth controls" ///
            "PSU fixed effects" ///
            "Observations" ///
        ) ///
        fmt(0 0 %9.0fc) ///
    ) ///
    ///
    nonotes ///
    ///
    addnotes( ///
        "Standard errors clustered by PSU appear in parentheses." ///
        "Public facility birth, wealth quintile 5, and Forward Hindu are the omitted categories." ///
        "Column 1 includes only wealth, social-group, Private interactions, and NFHS round fixed effects." ///
        "Columns 2--5 additionally control for prior neonatal death, projected maternal prepregnancy underweight, child sex, maternal age under 20, multiple birth, birth order, and maternal illiteracy." ///
        "Columns 3--5 include PSU fixed effects." ///
        "All five columns use the same estimation sample." ///
        "$^{*}p<0.10$, $^{**}p<0.05$, $^{***}p<0.01$." ///
    )
