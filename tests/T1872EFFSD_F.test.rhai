// Tests of T1872EFFSD_F (WT7800HVA), an alias of T1789EFH_F (washer_t1789_common), ported from
// upstream rethink's PR #398 (47616a6; captures of two cycles). door_lock is true while locked
// (upstream publishes it inverted, for Home Assistant's lock class).

fn washing() { "AA3C20EC0019050035003401000303020000000044040000000300000064000019050034003401000303020000000044000000000300000064003EBB" }
fn rinsing() { "AA3C20EC00190500230034010003030200000000440000000003000000640000190600230034010000030200000000440000000005000000640011BB" }
fn spinning() { "AA3C20EC001907000B00340100000300000000004400000000060000006400001907000A0034010000030000000000440000000006000000640046BB" }
fn pre_end() { "AA09207200000010BB" }
fn end() { "AA3C20EC001907000100340100000300000000004400000000060000006400001908000000340100000300000000004000000002070000006400AABB" }
fn heartbeat() { "AA0720D8219FBB" }
fn settings_echo() { "AA2120E20319030101003A01000303020000000040000000020100000064008DBB" }
fn powered_off() { "AA3C20EC001908000000340100000300000000004000000002070000006400001900000000340000000000000000004000000002080000006400A6BB" }
fn power_on() { "AA3C20EC001900000000340000000000000000004000000002080000006400001901000000000000000000000000000080000000000000006400BEBB" }
fn turbo_off_extra_rinse() { "AA3C20EC0019010101003A0100030302000000004000000000000000006400001901011200391900030204020000000011000000000000006400A1BB" }
fn started() { "AA3C20EC001901011300391900030202020000000011000000000000006400001903011300391900030202020000000011000000010000006400A4BB" }
fn lid_locked() { "AA3C20EC001903011300391900030202020000000011000000010000006400001903011300391900030202020000000411000000010000006400ADBB" }
fn paused() { "AA3C20EC001903011300391900030202020000000411000000010000006400001902011300391900030202020000000411000000030000006400A8BB" }
fn paused_lid_unlocked() { "AA3C20EC001902011300391900030202020000000411000000030000006400001902011300391900030202020000000011000000030000006400AFBB" }
fn resumed() { "AA3C20EC001902011300391900030202020000000011000000030000006400001903011300391900030202020000000011000000020000006400A3BB" }

// decodes a wash cycle from start to power-off
fn test_a_cycle() {
    let d = device();
    d.feed(washing());
    expect_props(d, #{ power: "true", status: "washing", remaining_time: "52", initial_time: "52", course: "normal",
                       soil: "normal", spin: "high", temp: "cold", turbo_wash: "true", door_lock: "true" });
    d.feed(rinsing()); expect_props(d, #{ status: "rinsing", remaining_time: "35", soil: "none" });
    d.feed(spinning()); expect_props(d, #{ status: "spinning", remaining_time: "10", temp: "none" });
    d.feed(pre_end());
    d.feed(end()); expect_props(d, #{ status: "end", remaining_time: "0", door_lock: "false" });
    d.feed(heartbeat());
    d.feed(settings_echo()); expect_props(d, #{ status: "end", remaining_time: "0" });
    d.feed(powered_off());
    expect_props(d, #{ power: "false", status: "off", initial_time: "0", turbo_wash: "false" });
}

// decodes cycle options, pause and resume
fn test_options_pause_and_resume() {
    let d = device();
    d.feed(power_on()); expect_props(d, #{ power: "true", status: "standby" });
    d.feed(turbo_off_extra_rinse());
    expect_props(d, #{ turbo_wash: "false", extra_rinse: "true", course: "deep_wash", remaining_time: "78" });
    d.feed(started()); expect_props(d, #{ status: "detecting", door_lock: "false" });
    d.feed(lid_locked()); expect_props(d, #{ door_lock: "true" });
    d.feed(paused()); expect_props(d, #{ status: "paused" });
    d.feed(paused_lid_unlocked()); expect_props(d, #{ door_lock: "false", remaining_time: "79" });
    d.feed(resumed()); expect_props(d, #{ status: "detecting", extra_rinse: "true" });
}
