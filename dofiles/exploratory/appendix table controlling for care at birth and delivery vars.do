/********************************************************************
PAIRED-SAMPLE ATTENUATION TABLE

OUTCOME:
    Neonatal mortality

CANDIDATE EXPLANATIONS:
    1. Prolonged labor
    2. C-section
    3. Skin-to-skin contact
    4. Early initiation of breastfeeding
    5. Prelacteal feeding
    6. Postnatal check within 24 hours

DESIGN:
    For EACH candidate variable:

        Column (1) = candidate control NOT included
        Column (2) = candidate control included

    Within each pair, the exact same estimation sample is used.

BASELINE SPECIFICATION:
    Private
    Wealth-quintile main effects
    Social-group main effects
    Private x wealth quintile
    Private x social group
    Maternal/birth controls
    NFHS round FE
    PSU FE

REFERENCE CATEGORIES:
    Public facility
    Wealth quintile 5
    General Hindu

SAMPLE:
    Rural EAG states
    NFHS-4 and NFHS-5
    Public/private facility births
    Main five social groups

STANDARD ERRORS:
    Clustered by PSU
********************************************************************/


*------------------------------------------------------------*
* LOAD DATA
*------------------------------------------------------------*

clear all
set more off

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
* CREATE POSTNATAL CHECK WITHIN 24 HOURS
*------------------------------------------------------------*

capture drop pnc_24h

gen byte pnc_24h = 0 if inlist(m70,0,1)

replace pnc_24h = 1 ///
    if inrange(m71,100,123)

replace pnc_24h = . if m70==8

replace pnc_24h = . ///
    if m70==1 & inlist(m71,199,998)

replace pnc_24h = . ///
    if m70==1 & missing(m71)

label variable pnc_24h ///
    "Postnatal check within 24 hours"


*------------------------------------------------------------*
* CREATE PRELACTEAL FEEDING
*------------------------------------------------------------*

capture drop prelac
gen byte prelac = .

capture confirm variable m55a

if !_rc {

    foreach v in ///
        m55a m55b m55c m55d m55e ///
        m55f m55g m55h m55i m55j m55x {

        capture replace `v' = . if `v' >= 8
    }

    capture drop prelac_any

    egen prelac_any = rowmax( ///
        m55a m55b m55c m55d m55e ///
        m55f m55g m55h m55i m55j m55x ///
    )

    replace prelac = 1 if prelac_any==1
    replace prelac = 0 if prelac_any==0

    drop prelac_any
}

label variable prelac "Prelacteal feeding"


*------------------------------------------------------------*
* CREATE C-SECTION IF NEEDED
*------------------------------------------------------------*

capture confirm variable csection

if _rc {

    capture confirm variable m17

    if !_rc {

        gen byte csection = .

        replace csection = 1 if m17==1
        replace csection = 0 if m17==0

        label variable csection "C-section birth"
    }
}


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
* UNIQUE PSU
*------------------------------------------------------------*

capture drop psu_id
egen psu_id = group(round state psu)


*------------------------------------------------------------*
* CHECK REQUIRED VARIABLES
*------------------------------------------------------------*

foreach y in ///
    nnm ///
    prolongedlabour ///
    csection ///
    skin ///
    eibf ///
    prelac ///
    pnc_24h {

    capture confirm variable `y'

    if _rc {
        di as error "Variable `y' not found."
        exit 111
    }
}


*------------------------------------------------------------*
* BASE REGRESSION SAMPLE
*------------------------------------------------------------*

capture drop miss_base base_sample

egen miss_base = rowmiss( ///
    nnm ///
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

gen byte base_sample = (miss_base==0)


*------------------------------------------------------------*
* CANDIDATE-SPECIFIC SAMPLES
*
* Within each pair, columns (1) and (2) use exactly
* the same observations.
*------------------------------------------------------------*

capture drop sample_labor
capture drop sample_csection
capture drop sample_skin
capture drop sample_eibf
capture drop sample_prelac
capture drop sample_pnc

gen byte sample_labor = ///
    base_sample==1 & !missing(prolongedlabour)

gen byte sample_csection = ///
    base_sample==1 & !missing(csection)

gen byte sample_skin = ///
    base_sample==1 & !missing(skin)

gen byte sample_eibf = ///
    base_sample==1 & !missing(eibf)

gen byte sample_prelac = ///
    base_sample==1 & !missing(prelac)

gen byte sample_pnc = ///
    base_sample==1 & !missing(pnc_24h)


*------------------------------------------------------------*
* CHECK SAMPLE SIZES
*------------------------------------------------------------*

di ""
di "================ SAMPLE SIZES ================"

count if sample_labor==1
di "Prolonged labor sample: " r(N)

count if sample_csection==1
di "C-section sample: " r(N)

count if sample_skin==1
di "Skin-to-skin sample: " r(N)

count if sample_eibf==1
di "EIBF sample: " r(N)

count if sample_prelac==1
di "Prelacteal feeding sample: " r(N)

count if sample_pnc==1
di "PNC <=24h sample: " r(N)


*------------------------------------------------------------*
* WEALTH / SOCIAL-GROUP TERMS
*------------------------------------------------------------*

local wealth_group_terms ///
    i.private ///
    ib5.v190 ///
    ib4.group ///
    i.private#ib5.v190 ///
    i.private#ib4.group


*------------------------------------------------------------*
* MATERNAL / BIRTH CONTROLS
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
PAIR 1: PROLONGED LABOR
********************************************************************/

* (1) Candidate control not included
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if sample_labor==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "No"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m1


* (2) Candidate control included
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.prolongedlabour ///
    i.round ///
    [aw=v005] ///
    if sample_labor==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "Yes"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m2


/********************************************************************
PAIR 2: C-SECTION
********************************************************************/

* (1)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if sample_csection==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "No"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m3


* (2)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.csection ///
    i.round ///
    [aw=v005] ///
    if sample_csection==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "Yes"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m4


/********************************************************************
PAIR 3: SKIN-TO-SKIN
********************************************************************/

* (1)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if sample_skin==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "No"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m5


* (2)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.skin ///
    i.round ///
    [aw=v005] ///
    if sample_skin==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "Yes"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m6


/********************************************************************
PAIR 4: EARLY INITIATION OF BREASTFEEDING
********************************************************************/

* (1)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if sample_eibf==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "No"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m7


* (2)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.eibf ///
    i.round ///
    [aw=v005] ///
    if sample_eibf==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "Yes"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m8


/********************************************************************
PAIR 5: PRELACTEAL FEEDING
********************************************************************/

* (1)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if sample_prelac==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "No"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m9


* (2)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.prelac ///
    i.round ///
    [aw=v005] ///
    if sample_prelac==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "Yes"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m10


/********************************************************************
PAIR 6: POSTNATAL CHECK WITHIN 24 HOURS
********************************************************************/

* (1)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.round ///
    [aw=v005] ///
    if sample_pnc==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "No"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m11


* (2)
reghdfe nnm ///
    `wealth_group_terms' ///
    `risk_controls' ///
    i.pnc_24h ///
    i.round ///
    [aw=v005] ///
    if sample_pnc==1, ///
    absorb(psu_id) ///
    vce(cluster psu_id)

estadd local candidate "Yes"
estadd local controls "Yes"
estadd local psu_fe "Yes"

estimates store m12


/********************************************************************
DISPLAY TABLE
********************************************************************/

esttab ///
    m1 m2 ///
    m3 m4 ///
    m5 m6 ///
    m7 m8 ///
    m9 m10 ///
    m11 m12, ///
    ///
    b(1) se(1) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    ///
    keep( ///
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
        1.private "Private" ///
        1.private#1.v190 "Private x poorest quintile" ///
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
        1.private#1.v190 "WEALTH" ///
        1.private#2.group "SOCIAL GROUP", ///
        nolabel ///
    ) ///
    ///
    mtitles( ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
    ) ///
    ///
    nonumbers ///
    ///
    mgroups( ///
        "Prolonged labor" ///
        "C-section" ///
        "Skin-to-skin" ///
        "EIBF" ///
        "Prelacteal feeding" ///
        "PNC <=24h", ///
        pattern(1 0 1 0 1 0 1 0 1 0 1 0) ///
        span ///
    ) ///
    ///
    stats( ///
        candidate ///
        controls ///
        psu_fe ///
        N, ///
        labels( ///
            "Candidate control added" ///
            "Maternal and birth controls" ///
            "PSU fixed effects" ///
            "Observations" ///
        ) ///
        fmt(0 0 0 %9.0fc) ///
    )


/********************************************************************
EXPORT LATEX TABLE
********************************************************************/

esttab ///
    m1 m2 ///
    m3 m4 ///
    m5 m6 ///
    m7 m8 ///
    m9 m10 ///
    m11 m12 ///
    using "tables/paired sample attenuation.tex", ///
    replace ///
    booktabs ///
    b(1) se(1) ///
    star(* 0.10 ** 0.05 *** 0.01) ///
    ///
    keep( ///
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
        1.private "Private" ///
        1.private#1.v190 "Private $\times$ poorest quintile" ///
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
        1.private#1.v190 "\textit{Wealth}" ///
        1.private#2.group "\textit{Social group}", ///
        nolabel ///
    ) ///
    ///
    mtitles( ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
        "(1)" "(2)" ///
    ) ///
    ///
    nonumbers ///
    collabels(none) ///
    ///
    mgroups( ///
        "Prolonged labor" ///
        "C-section" ///
        "Skin-to-skin" ///
        "\shortstack{Early initiation\\of breastfeeding}" ///
        "Prelacteal feeding" ///
        "\shortstack{Postnatal check\\within 24 hours}", ///
        pattern(1 0 1 0 1 0 1 0 1 0 1 0) ///
        span ///
        prefix(\multicolumn{@span}{c}{) ///
        suffix(}) ///
        erepeat(\cmidrule(lr){@span}) ///
    ) ///
    ///
    stats( ///
        candidate ///
        controls ///
        psu_fe ///
        N, ///
        labels( ///
            "Candidate control added" ///
            "Maternal and birth controls" ///
            "PSU fixed effects" ///
            "Observations" ///
        ) ///
        fmt(0 0 0 %9.0fc) ///
    ) ///
    ///
    nonotes ///
    ///
    addnotes( ///
        "Within each pair of columns, specifications (1) and (2) use exactly the same estimation sample." ///
        "Specification (2) additionally controls for the characteristic named in the corresponding column-group heading." ///
        "All specifications include wealth-quintile and social-group main effects, maternal and birth controls, NFHS round fixed effects, and PSU fixed effects." ///
        "Public facility birth, wealth quintile 5, and General Hindu are the omitted categories." ///
        "Maternal and birth controls include prior neonatal death, projected maternal prepregnancy underweight, child sex, maternal age under 20, multiple birth, birth order, and maternal illiteracy." ///
        "Standard errors clustered by PSU appear in parentheses." ///
        "$^{*}p<0.10$, $^{**}p<0.05$, $^{***}p<0.01$." ///
    )


/********************************************************************
END
********************************************************************/
