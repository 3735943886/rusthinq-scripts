import "aabb_test" as a;
import "runtime_test" as runtime;

// Owner captures, 2026-11-12..16, LG 2REW2KRNV1__2. Status and app command
// fixtures come from winecellar-first.jsonl-2 and wine-temperature-20261112-
// 195651.jsonl. EB and 3E reset fixtures come from wine-long-20261113-215725-
// 885436.jsonl. Packet bytes contain no account or device identifiers.
// Constructed cases below mutate only the named field in a captured record
// and recompute framing/checksum with aabb_test.

fn door_open() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff0100ff01000078ffff00000207ff070101ffff01ffffffffffffffffffffff01ff0100ff01000078ffff0000bfbb" }
fn door_closed() { "aa4815ec0207ff070101ffff01ffffffffffffffffffffff01ff0100ff01000078ffff00010207ff070001ffff01ffffffffffffffffffffff01ff0100ff01000078ffff0001b9bb" }
fn lighting_disabled() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff0146ff01000078ffff06010207ff070001ffff01ffffffffffffffffffffff01ff0100ff01000078ffff070068bb" }
fn lighting_scheduled() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff0100ff01000078ffff08020207ff070001ffff01ffffffffffffffffffffff01ff0132ff01000078ffff090265bb" }
fn lighting_70() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff0132ff01000078ffff09020207ff070001ffff01ffffffffffffffffffffff01ff0146ff01000078ffff0a0122bb" }
fn lighting_100() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff0146ff01000078ffff0a010207ff070001ffff01ffffffffffffffffffffff01ff0164ff01000078ffff0b01ffbb" }
fn lighting_30() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff0164ff01000078ffff0b010207ff070001ffff01ffffffffffffffffffffff01ff011eff01000078ffff0c01d1bb" }
fn temperature_1() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff010aff01000078ffff37010206ff070001ffff01ffffffffffffffffffffff01ff010aff01000078ffff370139bb" }
fn temperature_2() { "aa4815ec0206ff070001ffff01ffffffffffffffffffffff01ff010aff01000078ffff37010207ff070001ffff01ffffffffffffffffffffff01ff010aff01000078ffff370139bb" }
fn temperature_3() { "aa4815ec0207ff070001ffff01ffffffffffffffffffffff01ff010aff01000078ffff37010207ff080001ffff01ffffffffffffffffffffff01ff010aff01000078ffff37013bbb" }
fn temperature_4() { "aa4815ec0207ff080001ffff01ffffffffffffffffffffff01ff010aff01000078ffff37010207ff070001ffff01ffffffffffffffffffffff01ff010aff01000078ffff37013bbb" }

// Captured query/response, 2026-11-15 KST, wine-long-20261113-215725-
// 885436.jsonl: TX 03:00:41.063 AA0EF0ED1211010000010400EBBB,
// RX 03:00:41.409 below (one 33-byte current record, class 0x15 EB).
fn single_status() { "aa2715eb0207ff070001ffff01ffffffffffffffffffffff01ff0100ff01000078ffff790090bb" }

fn ready() {
    let d = device();
    d.start();
    d.feed(lighting_70());
    d
}

fn last_frame(d) { let frames = d.sent(); hex_encode(frames[frames.len() - 1]) }

// Before a captured temperature change, the EC's first record is the prior
// appliance state. Reframe that real record as EB for the write precondition.
fn before_temperature(frame) {
    let inner = a::bytes([0x15, 0xeb]);
    inner += hex_decode(frame).extract(4, 33);
    a::framed(inner)
}

// Constructed EC using the captured 70% current record with a single mutation.
fn changed_field(position, value) {
    let record = hex_decode(lighting_70()).extract(37, 33);
    record[position] = value;
    let inner = a::bytes([0x15, 0xec]);
    inner += record;
    inner += record;
    a::framed(inner)
}

fn test_descriptor() {
    let d = device();
    d.start();
    let desc = runtime::descriptor(d);
    expect_eq(desc.kind, "fridge");
    expect_eq(desc.props.upper_setpoint.class, "temperature");
    expect_eq(desc.props.upper_setpoint.unit, "°C");
    expect_eq(desc.props.upper_setpoint.min, 12);
    expect_eq(desc.props.upper_setpoint.max, 18);
    expect_eq(desc.props.upper_setpoint.step, 1);
    expect_eq(desc.props.lower_setpoint.min, 5);
    expect_eq(desc.props.lower_setpoint.max, 12);
    expect_eq(desc.props.door.class, "door");
    expect_eq(desc.props.light_enabled.type, "binary");
    expect_eq(desc.props.light_enabled.rw, true);
    expect_eq(desc.props.light_brightness.min, 10);
    expect_eq(desc.props.light_brightness.max, 100);
    expect_eq(desc.props.light_brightness.step, 10);
    expect_eq(desc.props.light_brightness.requires, #{ prop: "light_mode", "in": ["always"] });
    expect_eq(desc.props.light_mode.options, ["disabled", "always", "scheduled"]);
    expect_eq(desc.props.energy.class, "energy");
    expect_eq(desc.props.energy.series, "counter");
    expect_eq(desc.props.energy.unit, "Wh");
    expect_eq(desc.props.len(), 9);
    expect_eq(desc["x-wine-energy"], ());
}

fn test_start_queries_state_and_disconnect_tracks_availability() {
    let d = device();
    d.start();
    expect_eq(d.sent().len(), 1);
    expect_eq(last_frame(d), "aa0ef0ed1211010000010400ebbb");
    expect_props(d, #{ available: "true" });
    for prop in ["upper_setpoint", "lower_setpoint", "door", "light_enabled", "energy"] {
        expect_eq(d.property(prop), ());
    }
    d.drop_device();
    expect_props(d, #{ available: "false" });
    d.start();
    expect_eq(d.sent().len(), 2);
    expect_eq(last_frame(d), "aa0ef0ed1211010000010400ebbb");
    expect_props(d, #{ available: "true" });
}

fn test_ec_current_state_and_readonly_door() {
    let d = ready();
    expect_props(d, #{ upper_setpoint: "12", lower_setpoint: "12", door: "false",
                       light_mode: "always", light_enabled: "true",
                       light_brightness_reported: "70", light_brightness: "70" });
    d.feed(door_open());
    expect_eq(d.property("door"), "true");
    d.feed(door_closed());
    expect_eq(d.property("door"), "false");
}

fn test_eb_single_current_state_uses_the_same_layout() {
    let d = device();
    d.start();
    d.feed(single_status());
    expect_props(d, #{ upper_setpoint: "12", lower_setpoint: "12", door: "false",
                       light_mode: "disabled", light_enabled: "false",
                       light_brightness_reported: "0", light_brightness: "" });
}

fn test_captured_temperature_writes_and_readback() {
    for row in [
        ["upper_setpoint", "13", temperature_1(), "aa27f017ff06ffffffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff91bb", "13", "12"],
        ["upper_setpoint", "12", temperature_2(), "aa27f017ff07ffffffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff90bb", "12", "12"],
        ["lower_setpoint", "11", temperature_3(), "aa27f017ffffff08ffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff93bb", "12", "11"],
        ["lower_setpoint", "12", temperature_4(), "aa27f017ffffff07ffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff90bb", "12", "12"],
    ] {
        let d = device();
        d.start();
        d.feed(before_temperature(row[2]));
        let previous = d.property(row[0]);
        d.set(row[0], row[1]);
        expect_eq(last_frame(d), row[3]);
        expect_eq(d.property(row[0]), previous); // wait for the appliance
        d.feed(row[2]);
        expect_props(d, #{ upper_setpoint: row[4], lower_setpoint: row[5] });
    }
}

fn test_captured_lighting_writes_and_readback() {
    for row in [
        ["70", "aa19f01008110001010d4600000000000000000000000064bb", lighting_70()],
        ["100", "aa19f01008110001010d640000000000000000000000001abb", lighting_100()],
        ["30", "aa19f01008110001010d1e0000000000000000000000005cbb", lighting_30()],
    ] {
        let d = ready();
        d.set("light_brightness", row[0]);
        expect_eq(last_frame(d), row[1]);
        expect_eq(d.property("light_brightness"), "70");
        d.feed(row[2]);
        expect_eq(d.property("light_brightness"), row[0]);
    }
}

fn test_explicit_off_is_idempotent_and_does_not_publish_optimistically() {
    let d = ready();
    for i in 0..2 {
        d.set("light_enabled", "false");
        expect_eq(last_frame(d), "aa0bf010080300000095bb");
        expect_eq(d.property("light_enabled"), "true");
    }
    d.feed(lighting_disabled());
    expect_props(d, #{ light_mode: "disabled", light_enabled: "false",
                       light_brightness_reported: "0", light_brightness: "" });
}

fn test_on_before_any_status_uses_the_captured_70_percent_default() {
    let d = device();
    d.start();
    for i in 0..2 {
        d.set("light_enabled", "true");
        expect_eq(last_frame(d), "aa19f01008110001010d4600000000000000000000000064bb");
        expect_eq(d.property("light_enabled"), ());
    }
    d.feed(lighting_70());
    expect_eq(d.property("light_enabled"), "true");
}

fn test_off_then_on_restores_the_last_confirmed_always_brightness() {
    let d = ready();
    d.feed(lighting_30());
    d.set("light_enabled", "false");
    d.feed(lighting_disabled());
    d.set("light_enabled", "true");
    expect_eq(last_frame(d), "aa19f01008110001010d1e0000000000000000000000005cbb");
    expect_eq(d.property("light_enabled"), "false");
}

fn test_scheduled_mode_is_read_and_does_not_allow_slider_writes() {
    let d = ready();
    d.feed(lighting_scheduled());
    expect_props(d, #{ light_mode: "scheduled", light_enabled: "",
                       light_brightness_reported: "50" });
    let n = d.sent().len();
    d.set("light_brightness", "30");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject") != (), "scheduled brightness write rejected");
    d.set("light_enabled", "false");
    expect_eq(last_frame(d), "aa0bf010080300000095bb");
}

fn test_pending_mode_response_blocks_brightness_writes() {
    let d = ready();
    d.set("light_enabled", "false");
    let n = d.sent().len();
    d.set("light_brightness", "30");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject") != (), "wait for a fresh always-mode response");
}

fn test_bad_ranges_steps_types_and_readonly_writes_are_rejected() {
    for row in [
        ["upper_setpoint", "11"], ["upper_setpoint", "19"], ["upper_setpoint", "12.5"],
        ["lower_setpoint", "4"], ["lower_setpoint", "13"], ["lower_setpoint", "5.5"],
        ["upper_setpoint", "NaN"], ["lower_setpoint", "inf"], ["upper_setpoint", "wrong"],
        ["light_brightness", "0"], ["light_brightness", "15"], ["light_brightness", "110"],
        ["light_enabled", "toggle"], ["light_enabled", "50"],
        ["door", "true"], ["light_mode", "always"], ["light_brightness_reported", "30"],
        ["energy", "10"], ["unknown_property", "1"],
    ] {
        let d = ready();
        let n = d.sent().len();
        d.set(row[0], row[1]);
        expect_eq(d.sent().len(), n, row[0] + "=" + row[1]);
        expect(d.event("reject") != (), row[0] + " rejection");
    }
}

fn test_temperature_writes_wait_for_fresh_status() {
    for row in [
        ["upper_setpoint", "aa27f017ff07ffffffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff90bb"],
        ["lower_setpoint", "aa27f017ffffff07ffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff90bb"],
    ] {
        let prop = row[0];
        let d = device();
        d.start();
        d.set(prop, "12");
        expect_eq(d.sent().len(), 1); // only the status query
        expect(d.event("reject") != (), "fresh status required");
        d.feed(single_status());
        d.set(prop, "12");
        expect_eq(d.sent().len(), 2);
        expect_eq(last_frame(d), row[1]);
        d.drop_device();
        d.start();
        let n = d.sent().len();
        expect_eq(n, 3);
        expect_eq(last_frame(d), "aa0ef0ed1211010000010400ebbb");
        d.set(prop, "12");
        expect_eq(d.sent().len(), n);
        d.feed(single_status());
        d.set(prop, "12");
        expect_eq(d.sent().len(), n + 1);
        expect_eq(last_frame(d), row[1]);
    }
}

fn test_unknown_door_and_mode_codes_are_absent_independently() {
    let d = ready();
    d.feed(changed_field(4, 255));
    expect_props(d, #{ door: "", upper_setpoint: "12", lower_setpoint: "12", light_mode: "always" });
    d.feed(changed_field(32, 255));
    expect_props(d, #{ door: "false", light_mode: "", light_enabled: "", upper_setpoint: "12" });
    let n = d.sent().len();
    d.set("light_brightness", "30");
    expect_eq(d.sent().len(), n);
}

fn test_out_of_range_report_blocks_only_its_own_temperature_control() {
    for row in [[1, 8, "upper_setpoint", "lower_setpoint"], [3, 6, "lower_setpoint", "upper_setpoint"]] {
        let d = ready();
        d.feed(changed_field(row[0], row[1]));
        expect_eq(d.property(row[2]), "");
        let n = d.sent().len();
        d.set(row[2], "12");
        expect_eq(d.sent().len(), n);
        d.set(row[3], "12");
        expect_eq(d.sent().len(), n + 1);
    }
}

fn test_bad_brightness_does_not_hide_temperature_or_door() {
    let d = ready();
    d.feed(changed_field(23, 15));
    expect_props(d, #{ light_brightness: "", light_brightness_reported: "",
                       upper_setpoint: "12", lower_setpoint: "12", door: "false" });
    d.set("upper_setpoint", "13");
    expect_eq(last_frame(d), "aa27f017ff06ffffffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff91bb");
}

fn test_reconnect_retains_values_without_assumed_defaults() {
    let d = ready();
    d.feed(door_open());
    d.feed("aa0b153e0000014260febb");
    d.drop_device();
    expect_eq(d.property("available"), "false");
    d.start();
    expect_props(d, #{ available: "true", door: "true", energy: "322", upper_setpoint: "12" });
    let n = d.sent().len();
    expect_eq(last_frame(d), "aa0ef0ed1211010000010400ebbb");
    d.set("light_brightness", "30");
    expect_eq(d.sent().len(), n);
    d.feed(single_status());
    d.set("light_brightness", "30");
    expect_eq(d.sent().len(), n); // disabled mode still blocks the slider
    d.feed(lighting_70());
    d.set("light_brightness", "30");
    expect_eq(d.sent().len(), n + 1);
    expect_eq(last_frame(d), "aa19f01008110001010d1e0000000000000000000000005cbb");
}

fn test_energy_reports_the_appliance_total_and_follows_96_to_1_reset() {
    let d = device();
    d.start();
    expect_eq(d.property("energy"), ());
    for frame in ["aa0b153e0001013d60f2bb", "aa0b153e0001013d60f2bb"] {
        d.feed(frame);
        expect_eq(d.property("energy"), "317");
    }
    d.feed("aa0b153e00000000015cbb");
    expect_eq(d.property("energy"), "0");
    d.feed("aa0b153e0000014260febb");
    expect_eq(d.property("energy"), "322");
    d.feed("aa0b153e00010001015ebb");
    expect_eq(d.property("energy"), "1");
    expect_eq(d.property("energy_day"), ());
    expect_eq(d.property("energy_month"), ());
}

fn test_invalid_energy_sequence_and_checksum_are_ignored() {
    let d = device();
    d.start();
    d.feed("aa0b153e0000014260febb");
    for seq in [0, 97, 255] {
        d.feed(a::framed(a::bytes([0x15, 0x3e, 0, 1, 0, 1, seq])));
        expect_eq(d.property("energy"), "322");
    }
    let corrupt = hex_decode("aa0b153e00010001015ebb");
    corrupt[9] = corrupt[9] ^ 1;
    d.feed(hex_encode(corrupt));
    expect_eq(d.property("energy"), "322");
}

fn test_truncated_other_class_and_bad_checksum_status_are_ignored() {
    let d = ready();
    for frame in ["", "aa", "aa04f0bb", "aa4815ec0207"] { d.feed(frame); }
    let bad = hex_decode(lighting_disabled());
    bad[70] = bad[70] ^ 1;
    d.feed(hex_encode(bad));
    let other_class = hex_decode(lighting_disabled());
    other_class[2] = 0x10;
    // Recompute the checksum after changing the class.
    d.feed(a::framed(other_class.extract(2, 68)));
    expect_props(d, #{ light_mode: "always", light_enabled: "true", upper_setpoint: "12" });
    expect_eq(d.script_error(), ());
}
