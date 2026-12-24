// LG front-load washer Y_V8_Y___W.B_2QEUK (F2WR709S2W): Y_V8_Y___W.B32QEUK's record and commands.
// Port of upstream rethink's driver (commit 44020e0). On the appliance there, power and a programme
// (course, soil, spin, temperature, rinse) worked, pause only while remote start was armed, and
// every resume was rejected; so resume, pause and the untried programme options are not offered.
// washer_y8_common.
import "washer_y8_common";

fn withheld() {
    ["start", "pause", "target_delay_end", "target_steam", "target_pre_wash", "target_turbo_wash",
     "target_crease_care", "target_steam_softener", "target_medic_rinse"]
}
