// LG heat pump dryer RH90V9_WW (RC10V9AV2W): RC90U2_WW's records with two more courses, Cotton+ and
// Tub Clean (the Drum Care button). Port of upstream rethink's driver (commit 8e3db5d). Read only.
// dryer_rc90_common.
import "dryer_rc90_common";
import "dryer_rc90_common" as r;

fn courses() {
    let t = r::courses();
    t["19"] = "tub_clean";
    t["25"] = "cotton_plus";
    t
}
