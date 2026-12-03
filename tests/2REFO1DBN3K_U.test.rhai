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

// Captured: four reports 15 minutes apart. The first field is always the total's step.
fn test_the_average_power_is_the_last_15_minutes_times_4() {
    let d = device();
    let reports = [["aa0b103e000e024131d0bb", "56", "577"], ["aa0b103e000f025032c3bb", "60", "592"],
                   ["aa0b103e000a025a33c9bb", "40", "602"], ["aa0b103e0013026d34ecbb", "76", "621"]];
    for r in reports {
        d.feed(r[0]);
        expect_eq(d.property("average_power"), r[1]);
        expect_eq(d.property("energy"), r[2]);
    }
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

// Captured: the unit's records after the app turned 스마트케어+ off, then on again.
fn test_smart_care_is_read_as_the_app_set_it() {
    let d = device();
    d.feed(eb());
    expect_eq(d.property("smart_care"), "true");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040102ffff00010001ffffffffffff00ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007861bb");
    expect_eq(d.property("smart_care"), "false");
    d.feed("aa8810ec0205040102ffff00010001ffffffffffff00ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007861bb");
    expect_eq(d.property("smart_care"), "true");
}

// The app keeps its own copy of 스마트케어+, so a write from here would leave it out of step.
// Captured: lg_thinq's 청정 공기 필터 went auto and back to Smart safe storage with these records.
fn test_the_fresh_air_filter_is_read_as_lg_thinq_showed_it() {
    let d = device();
    d.feed(eb());
    expect_eq(d.property("fresh_air_filter"), "smart_on");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040102ffff00010001ffffffffffff00ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007861bb");
    expect_eq(d.property("fresh_air_filter"), "auto");
    d.feed("aa8810ec0205040102ffff00010001ffffffffffff00ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007861bb");
    expect_eq(d.property("fresh_air_filter"), "smart_on");
}

fn test_the_fresh_air_filter_is_read_only() {
    let d = device();
    d.start();
    d.feed(eb());
    let n = d.sent().len();
    d.set("fresh_air_filter", "auto");
    expect_eq(d.sent().len(), n);
}

fn test_smart_care_is_read_only() {
    let d = device();
    d.start();
    d.feed(eb());
    let n = d.sent().len();
    d.set("smart_care", "false");
    expect_eq(d.sent().len(), n);
}

// Captured: the app's 야간 눈부심 방지 set to 사용 안 함, 시간 설정 and back to 일몰에서 일출까지.
fn test_the_night_glare_guard_is_read_as_the_app_showed_it() {
    let d = device();
    d.feed(eb());
    expect_eq(d.property("night_glare_guard"), "sunset_to_sunrise");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff220101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff230101ff00ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00786cbb");
    expect_eq(d.property("night_glare_guard"), "off");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff240101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff250101ff03ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007815bb");
    expect_eq(d.property("night_glare_guard"), "scheduled");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff250101ff03ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007817bb");
    expect_eq(d.property("night_glare_guard"), "sunset_to_sunrise");
}

fn test_the_night_glare_guard_is_read_only() {
    let d = device();
    d.start();
    d.feed(eb());
    let n = d.sent().len();
    d.set("night_glare_guard", "off");
    expect_eq(d.sent().len(), n);
}

// Captured: the app's 제품 버튼음 off then on, and the unit's record after each.
fn test_button_sound_writes_and_reads_as_the_app() {
    let d = device();
    d.start();
    d.feed(eb());
    expect_eq(d.property("button_sound"), "true");
    let n = d.sent().len();
    d.set("button_sound", "false");
    expect_eq(hex_encode(d.sent()[n]).to_upper(), "AA7EF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFF0000FFFFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFBCBB");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff00ff00ffffffffffffffffffffffffffffffffffffffff007814bb");
    expect_eq(d.property("button_sound"), "false");
    let n = d.sent().len();
    d.set("button_sound", "true");
    expect_eq(hex_encode(d.sent()[n]).to_upper(), "AA7EF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFF0100FFFFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFBFBB");
    d.feed("aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff00ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007814bb");
    expect_eq(d.property("button_sound"), "true");
}

// Captured: the app's 제품 알림음 set to 알림음1, 알림음4 and back to 기본음.
fn test_alarm_sound_writes_and_reads_as_the_app() {
    let d = device();
    d.start();
    d.feed(eb());
    expect_eq(d.property("alarm_sound"), "default");
    let cases = [
        ["sound_1", "AA7EF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF0001FFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFBFBB", "aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff01ffffffffffffffffffffffffffffffffffffffff007816bb"],
        ["sound_4", "AA7EF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF0004FFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFB8BB", "aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff01ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff04ffffffffffffffffffffffffffffffffffffffff007812bb"],
        ["default", "AA7EF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF0000FFFF1EFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF0AFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFBCBB", "aa8810ec0205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff04ffffffffffffffffffffffffffffffffffffffff00780205040107ffff00010001ffffffffffff01ffffffffffffffff260101ff02ffffffffffffffffff01ff00ffffffffffffffffffffffffffffffffffffffff007813bb"],
    ];
    for c in cases {
        let n = d.sent().len();
        d.set("alarm_sound", c[0]);
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode(d.sent()[n]).to_upper(), c[1]);
        d.feed(c[2]);
        expect_eq(d.property("alarm_sound"), c[0]);
    }
    let n = d.sent().len();
    d.set("alarm_sound", "sound_5");
    expect_eq(d.sent().len(), n);
}
