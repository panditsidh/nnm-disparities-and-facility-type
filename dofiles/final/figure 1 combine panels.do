/********************************************************************
COMBINE NNM AND FACILITY-BIRTH FIGURES
ONE SHARED LEGEND

grc1leg ignores xsize()/ysize() in some versions,
so redraw the combined graph afterward using graph display.
********************************************************************/

clear all
set more off

do "$paths"


/********************************************************************
LOAD SAVED GRAPHS
********************************************************************/

graph use ///
    "figures/nnm by social group across NFHS 1-5.gph", ///
    name(g_nnm, replace)

graph use ///
    "figures/facility birth by social group across NFHS 1-5.gph", ///
    name(g_facility, replace)


/********************************************************************
COMBINE WITH ONE LEGEND
********************************************************************/

grc1leg ///
    g_nnm g_facility, ///
    cols(1) ///
    legendfrom(g_facility) ///
    position(6) ///
    imargin(small) ///
    graphregion(color(white) margin(medium)) ///
    iscale(.72) ///
    name(g_combined, replace)


/********************************************************************
REDRAW AT DESIRED SIZE

THIS is the part that actually changes the aspect ratio.
********************************************************************/

graph display g_combined, ///
    xsize(9) ///
    ysize(12)


/********************************************************************
SAVE / EXPORT
********************************************************************/

graph save ///
    "figures/nnm and facility birth by social group NFHS 1-5.gph", ///
    replace

graph export ///
    "figures/nnm and facility birth by social group NFHS 1-5.png", ///
    as(png) ///
    replace ///
    width(1400)
