import "runtime_test" as runtime;

// Tests of 2REFO1DBN3K_U.rhai (fridge). Frames and the write are real captures from one unit
// (2026-12-03, rusthinqctl capture) while the LG ThinQ app was used through rusthinq's LG bridge.

// The answer to the LG cloud's status query on connect: fridge 3 C, freezer -18 C, as in the app.
fn eb() { "aa4710eb0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007827bb" }
// After the app set the fridge to 4 C: the previous record, then the current one.
fn ec() { "aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780204040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00786cbb" }

fn test_start_is_silent() {
    let d = device();
    d.start();
    expect_eq(d.sent().len(), 0);
    expect_eq(d.script_error(), ());
}

fn test_the_eb_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(eb());
    expect_props(d, #{
        available: "true", fridge_setpoint: "3", freezer_setpoint: "-18",
        express_freeze: "false", door: "false"
    });
    expect_eq(d.script_error(), ());
}

fn test_the_ec_publishes_the_current_record() {
    let d = device();
    d.feed(eb());
    d.feed(ec());
    expect_props(d, #{ fridge_setpoint: "4", freezer_setpoint: "-18" });
}

// Captured: the frame the app sent for 4 C.
fn test_the_fridge_setpoint_writes_what_the_app_writes() {
    let d = device();
    d.feed(eb());
    let n = d.sent().len();
    d.set("fridge_setpoint", "4");
    expect_eq(d.sent().len(), n + 1);
    expect_eq(hex_encode(d.sent()[n]).to_upper(),
        "AA7EF017FF04FFFFFFFFFFFF01FFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF00FFFFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFBABB");
}

fn test_out_of_range_setpoints_are_refused() {
    let d = device();
    d.start();
    d.feed(eb());
    let n = d.sent().len();
    d.set("fridge_setpoint", "9");
    d.set("freezer_setpoint", "-30");
    d.set("door", "true");
    expect_eq(d.sent().len(), n);
}

fn test_energy_is_read_from_the_report() {
    let d = device();
    d.feed("aa0b103e000e024131d0bb");
    expect_eq(d.property("energy"), "577");
}

// Captured: the app's express freeze on, the template with [3] = 2 and no zone selector, and the
// unit's record after it.
fn test_express_freeze_writes_and_reads_as_the_app() {
    let d = device();
    d.feed(eb());
    let n = d.sent().len();
    d.set("express_freeze", "true");
    expect_eq(hex_encode(d.sent()[n]).to_upper(), "AA7EF017FFFFFF02FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF00FFFFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFBEBB");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040207ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00786ebb");
    expect_eq(d.property("express_freeze"), "true");
}

// Captured: the app's freezer -19 C ([2] = 5, zone selector set) and the unit's record after it.
fn test_the_freezer_setpoint_writes_and_reads_as_the_app() {
    let d = device();
    d.feed(eb());
    let n = d.sent().len();
    d.set("freezer_setpoint", "-19");
    expect_eq(hex_encode(d.sent()[n]).to_upper(), "AA7EF017FFFF05FFFFFFFFFF01FFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF00FFFFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFA5BB");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205050107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00786ebb");
    expect_eq(d.property("freezer_setpoint"), "-19");
}
