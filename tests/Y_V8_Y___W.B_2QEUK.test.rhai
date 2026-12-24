import "runtime_test" as runtime;

// Tests of Y_V8_Y___W.B_2QEUK (F2WR709S2W, washer_y8_common), ported from upstream rethink's test
// suite (commit 44020e0; captures over a complete Cotton cycle). door_lock and child_lock are true
// while locked (upstream publishes them inverted, for Home Assistant's lock class).

fn sample_idle() { "AAFF200A0039009D73000100EB0027000001000000000000000000000000000000000000000002006400000000000000000000000000EF0FBB" }
fn sample_measuring() { "AAFF200A006000D4FA000100EC004E0000010112011200000000000000000000000000010000030064000000000000000000000000000000040112011201000301010100000000002000010100030064000000000000000000000000004B97BB" }
fn sample_washing() { "AAFF200A006000D50B000100EC004E000004011201120100030101010000000040200001010003006400000000000000000000000000000006002700270100030101010000000040200001040003006400000000000000000000000000C3C0BB" }
fn sample_physical_pause() { "AAFF200A006000DFA7000100EC004E000006011201120100030101010000000040200001040003006400000000000000000000000000000002011201120100030101010000000040000001060003006400000400000000000000000000BB64BB" }
fn sample_physical_resume() { "AAFF200A006000DFBE000100EC004E000002011201120100030101010000000040000001060003006400000400000000000000000000000006011201120100030101010000000002200001020003006400000400000000000000000000DA3BBB" }
fn sample_resume_door_lock() { "AAFF200A006000DFC0000100EC004E00000601120112010003010101000000000220000102000300640000040000000000000000000000000601120112010003010101000000004220000102000300640000040000000000000000000009BABB" }
fn sample_remote_pause_armed() { "AAFF200A006000DFC8000100EC004E000006011101120100030101010000000042200001020003006400000400000000000000000000000002011101120100030101010000000042000001060003006400000400000000000000000000C90CBB" }
fn event_marker_c8() { "AA09207200C80058BB" }
fn physical_resume_marker() { "AA09207200C9005BBB" }
fn command_accepted() { "AA0820002400A3BB" }
fn command_rejected() { "AA08200024FFA0BB" }

fn last(d) { let s = d.sent(); hex_encode_upper(s[s.len() - 1]) }

fn withheld() {
    ["start", "pause", "target_delay_end", "target_steam", "target_pre_wash", "target_turbo_wash",
     "target_crease_care", "target_steam_softener", "target_medic_rinse"]
}

// exposes validated core controls and withholds unconfirmed controls
fn test_unconfirmed_controls_are_withheld() {
    let d = device();
    d.start();
    let props = runtime::descriptor(d).props;
    for p in ["power", "target_course", "target_temp", "target_spin", "target_rinse", "target_soil"] {
        expect(props[p].rw == true, p);
    }
    expect_eq(props.start_course.type, "trigger");
    d.feed(sample_remote_pause_armed());
    let n = d.sent().len();
    for p in withheld() {
        expect(!props.contains(p), p);
        expect_eq(d.property(p), ());
        d.set(p, "true");
    }
    expect_eq(d.sent().len(), n);
}

// real powered-on idle frame matches the physical panel
fn test_idle() {
    let d = device();
    d.feed(sample_idle());
    expect_props(d, #{ power: "true", status: "standby", course: "none", temp: "none", spin: "none", cycles: "2",
                       remaining_time: "0", error: "false", error_message: "OK", door_lock: "false",
                       child_lock: "false", remote_start: "false" });
}

// real empty-cycle frames decode Detecting then Washing with the selected programme
fn test_detecting_then_washing() {
    let d = device();
    d.feed(sample_measuring());
    expect_props(d, #{ power: "true", status: "detecting", course: "cotton", temp: "cold", spin: "no_spin",
                       rinse: "normal", soil: "normal" });
    d.feed(sample_washing());
    expect_props(d, #{ status: "washing", initial_time: "39", remaining_time: "39", error_message: "OK" });
}

// real physical pause and resume frames preserve the arming and lock transitions
fn test_a_physical_pause_and_resume() {
    let d = device();
    d.feed(sample_physical_pause()); expect_props(d, #{ status: "paused", remaining_time: "78", remote_start: "false" });
    d.feed(sample_physical_resume()); expect_props(d, #{ status: "washing", remote_start: "true", door_lock: "false" });
    d.feed(sample_resume_door_lock()); expect_props(d, #{ status: "washing", remote_start: "true", door_lock: "true" });
}

// real armed remote Pause transitions to Paused while Remote Start remains armed
fn test_an_armed_remote_pause() {
    let d = device();
    d.feed(sample_remote_pause_armed());
    expect_props(d, #{ status: "paused", remaining_time: "77", remote_start: "true", door_lock: "true" });
}

// physical action markers are acknowledged but do not change decoded state; command responses
// change nothing either
fn test_markers_and_responses_change_nothing() {
    let d = device();
    d.feed(sample_washing());
    let n = d.clips().len();
    d.feed(event_marker_c8());
    d.feed(physical_resume_marker());
    expect_eq(d.clips().len(), n + 2);
    expect_eq(d.clips()[n].data, "AA08F00072044DBB");
    expect_eq(d.clips()[n + 1].data, "AA08F00072044DBB");
    d.feed(command_accepted());
    d.feed(command_rejected());
    expect_props(d, #{ status: "washing", remaining_time: "39", course: "cotton" });
}

// encodes the commands accepted by the real appliance; the programme needs remote start armed
fn test_the_accepted_commands() {
    let d = device();
    d.start();
    d.feed(sample_remote_pause_armed());
    d.set("power", "true");
    expect_eq(last(d), "AA08F02A010098BB");
    for s in [["course", "cotton"], ["soil", "normal"], ["spin", "no_spin"], ["temp", "cold"], ["rinse", "normal"]] {
        d.set("target_" + s[0], s[1]);
    }
    d.set("start_course", "");
    expect_eq(last(d), "AA16F02601030101010000000000030000000000B5BB");
    d.set("power", "false");
    expect_eq(last(d), "AA09F0240101009CBB");
}
