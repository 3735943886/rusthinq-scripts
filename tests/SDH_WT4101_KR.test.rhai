import "runtime_test" as runtime;

// Tests of SDH_WT4101_KR.rhai (KR WashTower dryer). Every frame is a real capture from one unit
// on 2026-12-05 (rusthinqctl capture), driven from the unit's panel and the ThinQ web app.

// 14:04:31: on and idle, remote control armed on the unit, no course chosen yet.
fn armed_idle() { "AAFF340A00760077A7000100EC006400000000020000000000000000010000000000040000009420004080070000000000000000000000000000000000000000000000000002000000000000000001000000000004000000942000418007000000000000000000000000000000000000000000BD85BB" }
// 14:05:42: 표준 started from the web with 에너지, 강력 and 구김방지; detecting weight.
fn running() { "AAFF340A00760077B9000100EC00640000000002000000000000000001000000000004000000942000418007000000000000000000000000000000000000000000000501000207000000006400640E0100000000040700009408004580070000000000000000000000000000000000000000002E01BB" }
// 14:05:50: the same cycle paused from the web.
fn paused() { "AAFF340A00760077C1000100EC0064000501000207000000006400640E01000000000407000094080045820700000000000000000000000000000000000000000000050100020700000000640064030E00000000040700009428004582070000000000000000000000000000000000000000001668BB" }
// 14:06:04: switched off from the web.
fn switched_off() { "AAFF340A00760077C9000100EC006400050100020700000000640064030E000000000407000094280045820700000000000000000000000000000000000000000000000000020000000000000000000300000000040000009400000180070000000000000000000000000000000000000000007519BB" }
// 13:56:21 .. 13:57:14: each course chosen on the panel (current record), defaults as the model file.
fn standard() { "AAFF340A00760076E0000100EC006400000000000000000000000000010000000000040000009400004182070000000000000000000000000000000000000000000003020000070000000064000001000000000004070000940000458207000000000000000000000000000000000000000000A2C2BB" }
fn bedding() { "AAFF340A00760076E2000100EC0064000302000007000000006400000100000000000407000094000045820700000000000000000000000000000000000000000000000300000400000000BE00000100000200000404000094000041820700000000000000000000000000000000000000000070DCBB" }
fn wool() { "AAFF340A00760076E4000100EC006400000300000400000000BE00000100000200000404000094000041820700000000000000000000000000000000000000000000000200000B000000001D0000010000020000040B0000940000418207000000000000000000000000000000000000000000E50CBB" }
fn bedding_shake() { "AAFF340A00760076E6000100EC006400000200000B000000001D0000010000020000040B000094000041820700000000000000000000000000000000000000000000000300000F00000000320000010000010000040F0000940000418207000000000000000000000000000000000000000000452EBB" }
fn small_quick() { "AAFF340A00760076E8000100EC006400000300000F00000000320000010000010000040F00009400004182070000000000000000000000000000000000000000000000030000090000000064000001000000000004090000940000458207000000000000000000000000000000000000000000F3EBBB" }
fn download() { "AAFF340A00760076E9000100EC006400000300000900000000640000010000000000040900009400004582070000000000000000000000000000000000000000000000020000FF0000000064000001000000000004110000940000458207000000000000000000000000000000000000000000CDB3BB" }
fn timed_dry() { "AAFF340A00760076F7000100EC00640001020000070000000064000001000000000004070000940000458207000000000000000000000000000000000000000000000002000215000000001E001E01000002000004150000940000418207000000000000000000000000000000000000000000F4E9BB" }
fn padding() { "AAFF340A0076007700000100EC0064000002000215000000001E001E010000020000041500009400004182070000000000000000000000000000000000000000000000030002140000000019001E010000010000041400009400004182070000000000000000000000000000000000000000005C32BB" }
fn condenser() { "AAFF340A0076007703000100EC00640003020002070000000064001E010000000000040700009400004582070000000000000000000000000000000000000000000000030002120000000041001E01000003000004120000940000418207000000000000000000000000000000000000000000E8F6BB" }
fn tub() { "AAFF340A0076007705000100EC00640003020002070000000064001E0100000000000407000094000045820700000000000000000000000000000000000000000000000300021300000000B4001E010000020000041300009400004182070000000000000000000000000000000000000000005DEBBB" }

fn test_a_cycle_reads_as_the_web_showed_it() {
    let d = device();
    d.feed(running());
    expect_props(d, #{ status: "detecting_weight", course: "standard", power: "true", remote_start: "true" });
    d.feed(paused());
    expect_props(d, #{ status: "paused" });
    d.feed(switched_off());
    expect_props(d, #{ status: "power_off", power: "false", course: "", remaining_time: "",
                       initial_time: "", reserve_time: "" });
    expect_eq(d.script_error(), ());
}

fn test_each_panel_course_reads_with_its_code() {
    for c in [[standard(), "standard"], [bedding(), "bedding"], [wool(), "wool_delicate"],
              [bedding_shake(), "bedding_shake"], [small_quick(), "small_quick"], [download(), "downloaded_course"],
              [timed_dry(), "timed_dry"], [padding(), "padding_refresh"], [condenser(), "condenser_care"],
              [tub(), "tub_sterilize"]] {
        let d = device();
        d.feed(c[0]);
        expect_props(d, #{ course: c[1] });
    }
}

// A panel course is staged with this model's defaults (the model file's, read back on the panel).
fn test_a_course_stages_its_defaults() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    expect_props(d, #{ setting_course: "standard", setting_eco_hybrid: "auto", setting_dry_level: "standard",
                       setting_wrinkle_care: "off" });
    d.set("setting_course", "bedding");
    expect_props(d, #{ setting_course: "bedding", setting_eco_hybrid: "speed", setting_dry_level: "off" });
}

// The web's own start, 14:05:38: 표준 with 에너지, 강력 and 구김방지.
fn test_the_start_matches_the_web() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("setting_course", "standard");
    d.set("setting_eco_hybrid", "energy");
    d.set("setting_dry_level", "intensive");
    d.set("setting_wrinkle_care", "on");
    let n = d.sent().len();
    d.set("start", "");
    expect_eq(d.sent().len(), n + 1);
    expect_eq(hex_encode_upper(d.sent()[n]), "AA1FF0E5000201FF090A071F011E0534003F000F017000007F0000030126BB");
}

// The web's pause (14:05:47), resume (13:59:45) and power off (14:06:01).
fn test_pause_resume_and_power_off_match_the_web() {
    let d = device();
    d.start();
    d.feed(running());
    d.set("pause", "");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010302C1BB");
    d.feed(paused());
    d.set("resume", "");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010303C0BB");
    d.set("power", "false");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA0DF0E5000201FF010200C4BB");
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
    d.set("setting_course", "bedding");
    d.set("setting_eco_hybrid", "energy");
    let n = d.sent().len();
    d.set("start", "");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject") != (), "이불 has no 절약모드 choice");
    let d = device();
    d.start();
    d.feed(armed_idle());
    d.set("setting_dry_level", "low");
    expect(d.event("reject") != (), "약 is not a 건조정도 of this model");
    expect_props(d, #{ setting_dry_level: "standard" });
}

fn test_resume_needs_a_pause() {
    let d = device();
    d.start();
    d.feed(running());
    let n = d.sent().len();
    d.set("resume", "");
    expect_eq(d.sent().len(), n);
}

fn test_the_descriptor() {
    let d = device();
    d.start();
    let p = runtime::descriptor(d).props;
    expect_eq(p.resume.type, "trigger");
    expect_eq(p.setting_dry_level.options, ["off", "delicate", "standard", "intensive"]);
    expect_eq(p.setting_eco_hybrid.options, ["energy", "auto", "speed"]);
    // The model file's Course list, none and download.
    expect_eq(p.course.options, ["none", "bedding", "standard", "small_quick", "wool_delicate", "bedding_shake",
                                 "condenser_care", "tub_sterilize", "padding_refresh", "timed_dry", "downloaded_course"]);
    expect(!p.contains("setting_steam"), "no steam on this model");
    // The model file's error codes only; 18 is ERROR_NOFILTER, a missing filter.
    expect(p.error.options.contains("filter_missing"), "18 is a missing filter");
    expect(!p.error.options.contains("filter_installed"), "not an installed one");
    expect_eq(p.error.options.len(), 12);   // 16 and 38 are both door_not_closed
}
