use "$dataset", clear



svyset psu [pw = v005], strata(strata) vce(linearized) singleunit(centered)




keep if up_bihar==1
keep if inlist(s116, 1,3,4)


keep if private==1 | public==1

svy,over(s116 private): mean nnm if rural==1

coefplot ///
    (., keep(c.nnm@1.s116#0.private c.nnm@3.s116#0.private c.nnm@4.s116#0.private) ///
        rename(c.nnm@1.s116#0.private=SC ///
               c.nnm@3.s116#0.private=OBC ///
               c.nnm@4.s116#0.private=General) ///
        label("Public") mcolor(blue) ciopts(lcolor(blue)) offset(-.08)) ///
    (., keep(c.nnm@1.s116#1.private c.nnm@3.s116#1.private c.nnm@4.s116#1.private) ///
        rename(c.nnm@1.s116#1.private=SC ///
               c.nnm@3.s116#1.private=OBC ///
               c.nnm@4.s116#1.private=General) ///
        label("Private") mcolor(red) ciopts(lcolor(red)) offset(.08)), ///
    vertical ///
    ytitle("Neonatal mortality per 1,000 live births") ///
    xtitle("") ///
    ylabel(, angle(horizontal) nogrid) ///
    legend(order(1 "Public" 3 "Private") rows(1) position(6)) ///
    msymbol(O) ///
    msize(medium)
