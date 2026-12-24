import "runtime_test" as runtime;

// Tests of WMHES1738 (MHES1738F, microwave_vem_common), ported from upstream rethink's test suite
// (commit d8c0c62; captures matched to actions on the front panel).

fn sample_initial_off() { "AA3441EB003000015500000000000000FF030C000000000000000000000000000000C3000000005300008080808001000000E0BB" }
fn sample_fan_1_to_3() { "AA6241EC003000015500000000000000FF030C000000000000000000000000000000C3000000005301008080808001000000003000015500000000000000FF030C000000000000000000000000000000C3000000005303008080808001000000C6BB" }
fn sample_fan_3_to_5() { "AA6241EC003000015500000000000000FF030C000000000000000000000000000000C3000000005303008080808001000000003000015500000000000000FF030C000000000000000000000000000000C3000000005305008080808001000000C2BB" }
fn sample_light_high() { "AA6241EC003000015500000000000000FF030C000000000000000000000000000000C3000000005300008080808001000000003000015500000000000000FF030C000000000000000000000000000000C3000000005320008080808001000000FABB" }
fn sample_ready_to_start() { "AA6241EC003000015500000000000000FF030C000000000000000000000000000000C3000000005300008080808001000000073000004001000000000000FF030C000000000000000000000000000000C3000100005300008080808001000000D7BB" }
fn sample_cooking_20_seconds_power_5() { "AA6241EC073000004001000000000000FF030C000000000000000000000000000000C3000100005300008080808001000000023000004401000000000500FF030C000014000014000000000000000000C7000100005300018080808001000000F3BB" }
fn sample_done() { "AA6241EC023000004401000000000500FF030C000001000014000000000000000000C7000100005300018080808001000000053000015500000000000000FF030C000000000000000000000000000000C3000000005300008080808001000000F0BB" }
fn sample_paused_at_48_seconds() { "AA6241EC023000004401000000000A00FF030C000031000100000000000000000000C7000100005300018080808001000000043000004401000000000A00FF030C000030000100000000000000000000C7000100005300018080808001000000A3BB" }
fn sample_door_open() { "AA0041B2000F070A01030000000197BB" }
fn sample_door_closed() { "AA0041B2000F070A01030000000094BB" }

fn last(d) { let s = d.sent(); hex_encode_upper(s[s.len() - 1]) }

// initial status reports idle with both hood controls off
fn test_the_initial_status() {
    let d = device();
    d.feed(sample_initial_off());
    expect_props(d, #{ status: "idle", remaining_time: "0", fan_power: "false", light_power: "false" });
}

// vent fan reports speeds above two
fn test_fan_speeds_above_two() {
    let d = device();
    d.start();
    expect_eq(runtime::descriptor(d).props.fan_speed.max, 5);
    d.feed(sample_fan_1_to_3()); expect_props(d, #{ fan_power: "true", fan_speed: "3" });
    d.feed(sample_fan_3_to_5()); expect_props(d, #{ fan_speed: "5" });
}

// light high decodes as level 2
fn test_light_high() {
    let d = device();
    d.feed(sample_light_high());
    expect_props(d, #{ light_power: "true", light_level: "2", fan_power: "false" });
}

// a panel cook goes through ready, cooking and done
fn test_a_panel_cook() {
    let d = device();
    d.feed(sample_ready_to_start()); expect_props(d, #{ status: "ready_to_start" });
    d.feed(sample_cooking_20_seconds_power_5());
    expect_props(d, #{ status: "cooking", remaining_time: "20", power_level: "50" });
    d.feed(sample_done()); expect_props(d, #{ status: "done", remaining_time: "0" });
}

// opening the door mid-cook reports paused with the remaining time
fn test_paused_by_the_door() {
    let d = device();
    d.feed(sample_paused_at_48_seconds());
    expect_props(d, #{ status: "paused", remaining_time: "48", power_level: "100" });
}

// door events publish open and closed states
fn test_door_events() {
    let d = device();
    d.feed(sample_door_open()); expect_props(d, #{ door: "true" });
    d.feed(sample_door_closed()); expect_props(d, #{ door: "false" });
}

// fan speed commands accept all five speeds and keep the light state; upstream clamps a higher
// speed, here it is rejected
fn test_fan_speed_commands() {
    let d = device();
    d.start();
    d.feed(sample_light_high());
    d.set("fan_speed", "5");
    expect_eq(last(d), "AA0EF04322040105010280804FBB");
    let n = d.sent().len();
    d.set("fan_speed", "9");
    expect_eq(d.sent().len(), n);
}
