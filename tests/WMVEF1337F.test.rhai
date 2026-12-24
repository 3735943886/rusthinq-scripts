import "runtime_test" as runtime;

// Tests of WMVEF1337F (microwave_vel_common), ported from upstream rethink's test suite (commit
// 1d61fac; captures and commands the appliance acknowledged).

fn initial_status() { "AA3B41EB003100015500000000000000FF030C000000000000000000000000000000C300000000530000808080800100000000000000000000E8BB" }
fn lamp_low() { "AA7041EC003100015500000000000000FF030C000000000000000000000000000000C300000000530000808080800100000000000000000000003000015500000000000000FF030C000000000000000000000000000000C300000000531000808080800100000000000000000000FBBB" }
fn lamp_high() { "AA7041EC003000015500000000000000FF030C000000000000000000000000000000C300000000530000808080800100000000000000000000003000015500000000000000FF030C000000000000000000000000000000C300000000532000808080800100000000000000000000E8BB" }
fn vent_4_lamp_low() { "AA7041EC003000015500000000000000FF030C000000000000000000000000000000C300000000531300808080800100000000000000000000003000015500000000000000FF030C000000000000000000000000000000C30000000053140080808080010000000000000000000091BB" }
fn all_off() { "AA7041EC003000015500000000000000FF030C000000000000000000000000000000C300000000531300808080800100000000000000000000003000015500000000000000FF030C000000000000000000000000000000C300000000530000808080800100000000000000000000E5BB" }
fn cook_start() { "AA7041EC003000015500000000000000FF030D000000000000000000000000000000C300000000530000808080800100000000000000000000023000004401000000000A00FF030D000100000100000000000000000000C700010000530001808080800100000000000000000000F7BB" }
fn cook_tick() { "AA7041EC023000004401000000000A00FF030D000100000100000000000000000000C700010000530001808080800100000000000000000000023000004401000000000A00FF030D00003B000100000000000000000000C7000100005300018080808001000000000000000000008ABB" }
fn cook_paused() { "AA7041EC023000004401000000000A00FF030D00003B000100000000000000000000C700010000530001808080800100000000000000000000043000004401000000000A00FF030D00001A000100000000000000000000C700010000530001808080800100000000000000000000AFBB" }
fn cook_cancelled() { "AA7041EC043000004401000000000A00FF030D00001A000100000000000000000000C700010000530001808080800100000000000000000000003000015500000000000000FF030D000000000000000000000000000000C300000000530000808080800100000000000000000000E8BB" }
fn content_sync() { "AAFF410A003000000100010A85001E0004053330322D3100053330322D3200053330322D3300053330322D340088EABB" }

fn last(d) { let s = d.sent(); hex_encode_upper(s[s.len() - 1]) }

// config matches WMVEL2137; start() sends the same status query
fn test_the_descriptor_and_the_query() {
    let d = device();
    d.start();
    let props = runtime::descriptor(d).props;
    expect_eq(props.fan_speed.max, 4);
    expect_eq(props.light_level.max, 2);
    expect_eq(last(d), "AA1CF0ED114101000000180E111718191A1A1B0000000000000091BB");
}

// the 53-byte EB reply decodes as idle with vent and lamp off
fn test_the_eb_reply() {
    let d = device();
    d.feed(initial_status());
    expect_props(d, #{ status: "idle", fan_speed: "0", fan_power: "false", light_level: "0", light_power: "false" });
}

// EC reports carry the vent and lamp levels in the same nibbles as WMVEL2137
fn test_vent_and_lamp_levels() {
    let d = device();
    d.feed(lamp_low()); expect_props(d, #{ light_level: "1", light_power: "true", fan_speed: "0" });
    d.feed(lamp_high()); expect_props(d, #{ light_level: "2" });
    d.feed(vent_4_lamp_low()); expect_props(d, #{ fan_speed: "4", fan_power: "true", light_level: "1" });
    d.feed(all_off()); expect_props(d, #{ fan_speed: "0", fan_power: "false", light_level: "0", light_power: "false" });
}

// a manual cook decodes at the WMVEL2137 offsets: start, countdown, pause, cancel
fn test_a_manual_cook() {
    let d = device();
    d.feed(cook_start());
    expect_props(d, #{ status: "cooking", cook_mode: "microwave", power_level: "100", cook_time: "60", remaining_time: "60" });
    d.feed(cook_tick()); expect_props(d, #{ remaining_time: "59", cook_time: "60" });
    d.feed(cook_paused()); expect_props(d, #{ status: "paused", remaining_time: "26" });
    d.feed(cook_cancelled());
    expect_props(d, #{ status: "idle", cook_mode: "off", power_level: "0", cook_time: "0", remaining_time: "0" });
}

// vent and lamp commands are the ones the appliance accepted; upstream clamps speed 5, here it is
// rejected
fn test_commands() {
    let d = device();
    d.start();
    d.set("light_level", "1"); expect_eq(last(d), "AA0EF043220480800101808046BB");
    d.set("fan_speed", "4"); expect_eq(last(d), "AA0EF043220401048080808043BB");
    let n = d.sent().len();
    d.set("fan_speed", "5");
    expect_eq(d.sent().len(), n);
}

// the content-sync envelope is acked by sequence; status records are not
fn test_acks() {
    let d = device();
    let n = d.clips().len();
    d.feed(content_sync());
    expect_eq(d.clips().len(), n + 1);
    expect_eq(d.clips()[n].data, "AA0AF0000A040001E6BB");
    d.feed(initial_status());
    d.feed(lamp_low());
    expect_eq(d.clips().len(), n + 1);
}
