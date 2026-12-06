import "runtime_test" as runtime;

// Tests of T_VA_Y___W.B__GKOR.rhai (KR WashTower washer). Every frame is a real capture from one
// unit on 2026-12-05 (rusthinqctl capture), driven from the ThinQ web app and the unit's panel.

// 13:01:51: on and idle, remote control armed on the unit.
fn armed_idle() { "AAFF330A009800746B000100EC008600000000000000000000000000009900990000000001009D0000000023040000000000000051012035000000000000040000000000000000000000000000000000000000000000000000000000000000009900990000000001009D00000000230400000000000000110120350000000000000400000000000000000000000000000000000000ABE0BB" }
// 13:02:07: 표준 started from the app with 강력, 30 C, 4 rinses, 강 spin, turbo wash off; detecting weight.
fn intensive_running() { "AAFF330A0098007473000100EC008600000000000000000000000000009900990000000001009D00000000230400000000000000110120350000000000000400000000000000000000000000000000000000000A0204062E0000000000000000BC00BC0000002E03019D000004042304000000000800009101403500000000000004000000000000000000000000000000000000004DFBBB" }
// 13:02:12: the same cycle paused from the app.
fn intensive_paused() { "AAFF330A0098007479000100EC0086000A0204062E0000000000000000BC00BC0000002E03019D00000404230400000000080000910140350000000000000400000000000000000000000000000000000000000A0204062E0000000000000000BC00BC0000002E02039D00000504230400000000080000510140350000000000000400000000000000000000000000000000000000CA8DBB" }
// 13:03:01: switched off from the app.
fn switched_off() { "AAFF330A0098007489000100EC008600000000002E0000000000000000BC00BC0000002E00029D0000050023040000000000000041010035000000000000040000000000000000000000000000000000000000000000002E0000000000000000BC00BC0000002E00029D000005002304000000000000004100003500000000000004000000000000000000000000000000000000008BCCBB" }
// 13:16:09 .. 13:16:40: each course chosen on the panel (current record), defaults as the model file.
fn duvet() { "AAFF330A0098007532000100EC008600030302042E00000000000000009900990000002E01009D0000040223040000000020000041000035000000000000040000000000000000000000000000000000000000030203041B00000000000000006E006E0000001B01009D09000303230400000000000000410000340000000000000400000000000000000000000000000000000000EF2CBB" }
fn wool() { "AAFF330A0098007533000100EC008600030203041B00000000000000006E006E0000001B01009D0900030323040000000000000041000034000000000000040000000000000000000000000000000000000000030802045E00000000000000002900290000005E01009D090003022304000000000000004100003400000000000004000000000000000000000000000000000000007FCCBB" }
fn boil() { "AAFF330A0098007535000100EC008600030802045E00000000000000002900290000005E01009D0900030223040000000000000041000034000000000000040000000000000000000000000000000000000000030603040A0000000000000000A100A10000000A01009D00000403230400000000000000410000340000000000000400000000000000000000000000000000000000F744BB" }
fn speed14() { "AAFF330A0098007537000100EC008600030603040A0000000000000000A100A10000000A01009D0000040323040000000000000041000034000000000000040000000000000000000000000000000000000000030801044B00000000000000001000100000004B01009D000001012304000000002000004100003400000000000004000000000000000000000000000000000000000EA4BB" }
fn download() { "AAFF330A0098007538000100EC008600030801044B00000000000000001000100000004B01009D000001012304000000002000004100003400000000000004000000000000000000000000000000000000000003080304FF00000000000000006F006F000000FF01009D00000403230400000000000000410000340000000000000400000000000000000000000000000000000000F2D2BB" }
fn tub_clean() { "AAFF330A009800753F000100EC0086000303020B2E00000000000000009900990000002E01009D00000402230400000000200000410000B50000000000000400000000000000000000000000000000000000000305020C5500000000000000004A004A0000005501009D0000020223040000000000000041000034000000000000040000000000000000000000000000000000000046DEBB" }
// 13:16:53: 표준 with 건조준비 pressed on the panel: [40] bit 7 and spin 11.
fn dry_ready() { "AAFF330A009800754B000100EC008600030502042E00000000000000009F009F0000002E01009D00000402230400000000200000410000350000000000000400000000000000000000000000000000000000000305020B2E00000000000000009F009F0000002E01009D00000402230400000000200000410000B500000000000004000000000000000000000000000000000000001FE9BB" }

fn test_a_running_cycle_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(intensive_running());
    expect_props(d, #{ status: "detecting_weight", course: "standard", power: "true" });
    d.feed(intensive_paused());
    expect_props(d, #{ status: "paused" });
    d.feed(switched_off());
    // The record still holds 표준 and 188 min after power off; neither means anything then.
    expect_props(d, #{ status: "power_off", power: "false", course: "", remaining_time: "",
                       initial_time: "", reserve_time: "" });
    d.feed(armed_idle());
    expect_props(d, #{ course: "none", remaining_time: "153" });
    expect_eq(d.script_error(), ());
}

fn test_each_panel_course_reads_with_its_code() {
    for c in [[duvet(), "bedding"], [wool(), "wool"], [boil(), "boil"], [speed14(), "quick_14min"],
              [download(), "downloaded_course"], [tub_clean(), "tub_sterilize"]] {
        let d = device();
        d.feed(c[0]);
        expect_props(d, #{ course: c[1] });
        expect_eq(d.script_error(), ());
    }
}

fn test_dry_ready_is_read() {
    let d = device();
    d.feed(dry_ready());
    expect_props(d, #{ dry_ready_state: "true" });
    d.feed(armed_idle());
    expect_props(d, #{ dry_ready_state: "false" });
}

// A panel course is staged with this model's defaults (the model file's, read back on the panel).
fn test_a_course_stages_its_defaults() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("setting_course", "bedding");
    expect_props(d, #{ setting_course: "bedding", setting_temp: "30", setting_rinse: "3x", setting_spin: "mid",
                        setting_soil_wash: "standard", setting_turbo_wash: "off" });
    d.set("setting_course", "standard");
    expect_props(d, #{ setting_temp: "40", setting_rinse: "2x", setting_spin: "mid", setting_turbo_wash: "on" });
}

// The app's own start, 13:02:03: 표준 with 강력, 30 C, 4 rinses, 강 spin, turbo wash off.
fn test_the_start_matches_the_app() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("setting_course", "standard");
    d.set("setting_soil_wash", "intensive");
    d.set("setting_temp", "30");
    d.set("setting_spin", "high");
    d.set("setting_rinse", "4x");
    d.set("setting_turbo_wash", "off");
    let n = d.sent().len();
    d.set("start", "");
    expect_eq(d.sent().len(), n + 1);
    expect_eq(hex_encode_upper(d.sent()[n]), "AA30F0E5000201FF120A2E1E0A1F022106200422003400420035003E003B003D00430026000F0052007F000003010ABB");
}

// The app's pause (13:02:10) and resume (12:56:50) of a running cycle.
fn test_pause_and_resume_match_the_app() {
    let d = device();
    d.start();
    d.feed(intensive_running());
    d.set("pause", "");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010302C1BB");
    d.feed(intensive_paused());
    d.set("resume", "");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010303C0BB");
}

// The app's power off (13:02:50) and on (12:57:51).
fn test_power_matches_the_app() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("power", "false");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010200C4BB");
    d.feed(switched_off());
    d.set("power", "true");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010201C7BB");
}

fn test_a_start_needs_remote_control_and_a_valid_choice() {
    let d = device();
    d.start();
    d.feed(switched_off());
    let n = d.sent().len();
    d.set("start", "");
    expect_eq(d.sent().len(), n);
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("setting_course", "wool");
    d.set("setting_temp", "95");
    let n = d.sent().len();
    d.set("start", "");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject") != (), "95 C is not offered for 울/섬세");
}

// No wash step (soilWash 0) is not offered: no start without one was captured. It is not an
// option, staging it is refused and the staged choice stays as it was.
fn test_no_wash_step_is_not_offered() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("setting_course", "standard");
    d.set("setting_soil_wash", "off");
    expect(d.event("reject") != (), "soilWash off is refused");
    expect_props(d, #{ setting_soil_wash: "standard" });
    expect(!runtime::descriptor(d).props.setting_soil_wash.options.contains("off"), "off is not an option");
}

fn test_resume_needs_a_pause() {
    let d = device();
    d.start();
    d.feed(intensive_running());
    let n = d.sent().len();
    d.set("resume", "");
    expect_eq(d.sent().len(), n);
}

fn test_the_descriptor() {
    let d = device();
    d.start();
    let p = runtime::descriptor(d).props;
    expect_eq(p.setting_course.options, ["boil", "bedding", "standard", "quick_14min", "tub_sterilize", "wool"]);
    expect_eq(p.resume.type, "trigger");
    expect_eq(p.setting_spin.options, ["off", "delicate", "low", "mid", "high", "max", "drain_only"]);
    // The model file's Course list, none and download, and its error codes.
    expect_eq(p.course.options, ["none", "boil", "bedding", "standard", "quick_14min", "tub_sterilize", "wool",
                                 "downloaded_course"]);
    expect_eq(p.error.options.len(), 19);
    expect(p.error.options.contains("abnormal_voltage"), "19 is PS");
}
