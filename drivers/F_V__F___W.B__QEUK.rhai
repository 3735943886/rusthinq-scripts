// LG washer-dryer F_V__F___W.B__QEUK (CV9011EC4): F_V__F___W.B_1QEUK's record, which also arrives in
// the 0x20 envelope, and Cotton+ at the dial's 0x04 (Eco 40-60 on its relatives). Port of upstream
// rethink's driver (commit 9db6988). washer_v__f_common.
import "washer_v__f_common";
import "aabb_common" as c;
import "washer_common" as w;

fn courses() {
    let t = w::courses();
    t["4"] = "cotton_plus";
    t
}

fn status_record(data) { c::enveloped_status(data, 0x20, 39) ?? w::status_record(data) }
