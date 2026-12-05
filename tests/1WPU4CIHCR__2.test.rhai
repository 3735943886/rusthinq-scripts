// Tests of 1WPU4CIHCR__2.rhai (water_purifier_u4_common), against frames captured from a Korean
// user's unit with `rusthinqctl capture` (2026-12-05) while the ThinQ app changed its default
// amount from 250 mL to 120 mL and back, and while the user poured cold and purified water.

// The unit's answer to the app's 120 mL write (previous record 250 mL, current 120 mL).
fn amount_120() { "AA3A12EC020003020101FFFF00FF030201FFFF0C0A1200FF01FF00000001020003010101FFFF00FF030101FFFF0C0A1200FF01FF0000000111BB" }
// And to the 250 mL write that followed.
fn amount_250() { "AA3A12EC020003010101FFFF00FF030101FFFF0C0A1200FF01FF00000001020003020101FFFF00FF030201FFFF0C0A1200FF01FF0000000111BB" }

// The app showed, at the same moment: UV nano 대기 중, 기본 출수 냉수 250 mL, 고온살균 예약
// 12. 11. 오전 3:00 (KST, so 12-10 18:00 UTC on the wire).
fn test_the_captured_status_is_what_the_app_showed() {
    let d = device();
    d.start();
    d.feed(amount_250());
    expect_props(d, #{
        available: "true", status: "normal", tap_uv: "standby", water_selection: "cold",
        default_water: "cold", default_amount: "250ml", auto_care: "true", button_sound: "true",
        not_use_notice: "false", self_clean_next: "12-10 18:00", sterilize_state: "standby",
        filter_flushing: "off"
    });
    d.feed(amount_120());
    expect_eq(d.property("default_amount"), "120ml");
}

// The app's writes, captured: AA20F017 + 0xff except 0x01 / 0x02 at offset 11 + checksum BB.
fn test_the_default_amount_writes_are_the_apps_frames() {
    let d = device();
    d.start();
    d.feed(amount_250());
    d.set("default_amount", "120ml");
    d.set("default_amount", "250ml");
    let sent = d.sent();
    expect_eq(hex_encode(sent[sent.len() - 2]), "aa20f017ffffffffffffffffffffff01ffffffffffffffffffffffffffffecbb");
    expect_eq(hex_encode(sent[sent.len() - 1]), "aa20f017ffffffffffffffffffffff02ffffffffffffffffffffffffffffefbb");
}

// Two cold-water pours at the 250 mL default, each stopped part-way by the user (18:31:04 and
// 18:31:53 KST, the same capture): the unit reports cold (slot 2) 126 mL, then 100 mL.
fn test_the_captured_cold_pours_replace_the_last_dispensed_value() {
    let d = device();
    d.start();
    d.feed(amount_250());
    d.feed("aa12121f00000000007e0000000000003ebb");
    expect_props(d, #{ cold_water_last_dispensed: "126", normal_water_last_dispensed: "0", hot_water_last_dispensed: "0", clean_water_last_dispensed: "0" });
    let clips = d.clips();
    expect_eq(clips[clips.len() - 1].data, "AA08F0001F0490BB");
    d.feed("aa12121f00000000006400000000000004bb");
    expect_eq(d.property("cold_water_last_dispensed"), "100");
    expect_eq(d.script_error(), ());
}

// Then a full 250 mL cold pour (18:34:56 KST) and a full purified pour (18:35:20): both reported
// as 252 mL, cold in slot 2 and purified in slot 0. Pressing 정수 moved the selection to 정수 and,
// after the pour, the unit went back to its 냉수 default. The unit's first 0xAF came at 18:34:31.
fn test_the_captured_full_pours_selection_and_energy() {
    let d = device();
    d.start();
    d.feed(amount_250());
    d.feed("aa0912af0d0003d1bb");
    expect_eq(d.property("energy"), "3");
    d.feed("aa12121f0000000000fc000000000000bcbb");
    expect_props(d, #{ cold_water_last_dispensed: "252", normal_water_last_dispensed: "0" });
    d.feed("aa3a12ec020003020101ffff00ff030201ffff0c0a1200ff01ff00000001020002020101ffff00ff030201ffff0c0a1200ff01ff0000000110bb");
    expect_eq(d.property("water_selection"), "normal");
    d.feed("aa12121f00fc00000000000000000000bcbb");
    expect_props(d, #{ cold_water_last_dispensed: "0", normal_water_last_dispensed: "252" });
    d.feed("aa3a12ec020002020101ffff00ff030201ffff0c0a1200ff01ff00000001020003020101ffff00ff030201ffff0c0a1200ff01ff0000000110bb");
    expect_eq(d.property("water_selection"), "cold");
    expect_eq(d.property("energy"), "3");
    expect_eq(d.script_error(), ());
}

// A hot pour (18:45:01 KST): selecting 온수 put 1 at offset 2 and the temperature code 3 (85 ℃)
// at offset 6, the unit reported hot (slot 1) 95 mL, then went back to 냉수. Pressing 온수 again
// stepped the temperature 85 -> 75 (18:45:49) and, on a later selection, 85 -> 40 (18:46:13);
// the model file's hotWaterTemp_C maps 1/2/3 to 40/75/85. Leaving 온수 keeps the last setting.
fn test_the_captured_hot_pour_and_temperature_steps() {
    let d = device();
    d.start();
    d.feed(amount_250());
    d.feed("aa3a12ec020003020101ffff00ff030201ffff0c0a1200ff01ff0000000102000102010103ff00ff030201ffff0c0a1200ff01ff000000011dbb");
    expect_props(d, #{ water_selection: "hot", hot_water_last_temperature: "85" });
    d.feed("aa3a12ec02000102010103ff00ff030201ffff0c0a1200ff01ff00000001020003020101ffff00ff030201ffff0c0a1200ff01ff000000011dbb");
    d.feed("aa12121f0000005f000000000000000019bb");
    expect_props(d, #{ water_selection: "cold", hot_water_last_dispensed: "95", cold_water_last_dispensed: "0", hot_water_last_temperature: "85" });
    d.feed("aa3a12ec02000102010103ff00ff030201ffff0c0a1200ff01ff0000000102000102010102ff00ff030201ffff0c0a1200ff01ff000000011cbb");
    expect_eq(d.property("hot_water_last_temperature"), "75");
    d.feed("aa3a12ec02000102010103ff00ff030201ffff0c0a1200ff01ff0000000102000102010101ff00ff030201ffff0c0a1200ff01ff000000011dbb");
    expect_eq(d.property("hot_water_last_temperature"), "40");
    d.feed("aa3a12ec02000102010101ff00ff030201ffff0c0a1200ff01ff00000001020003020101ffff00ff030201ffff0c0a1200ff01ff0000000113bb");
    expect_props(d, #{ water_selection: "cold", hot_water_last_temperature: "40" });
    expect_eq(d.script_error(), ());
}

// UVnano and the 직수관 살균 the user scheduled in the ThinQ app (same capture). 18:51:39 UVnano
// started (offset 1 = 1). 18:57:25 the app moved 고온살균 예약 to 오후 7:00 with
// AA20F017 + 0xff except 0C 0A 0A 00 at offsets 15-18 (12-10 10:00 UTC, the old Friday's date);
// the unit answered with 12-05 10:00 UTC, today, a Saturday. 19:00:02 the sterilisation started
// (offset 23 = 2, the app showed 직수관 살균 중), UVnano stopped and the next run became
// 12-12 10:00 UTC (the app: 오후 7:00 매주 토요일). 19:11:44 it ended (offset 23 = 0). The heater's
// 0xAF 0x0E reports of 100 and 75 Wh came at 19:04:31 and 19:19:31.
fn test_the_captured_scheduled_sterilisation() {
    let d = device();
    d.start();
    d.feed(amount_250());
    d.feed("aa3a12ec020003020101ffff00ff030201ffff0c0a1200ff01ff00000001020103020101ffff00ff030201ffff0c0a1200ff01ff0000000112bb");
    expect_props(d, #{ tap_uv: "cleaning", sterilize_state: "standby", self_clean_next: "12-10 18:00" });
    d.feed("aa3a12ec020103020101ffff00ff030201ffff0c0a1200ff01ff00000001020103020101ffff00ff030201ffff0c050a00ff01ff000000016ebb");
    expect_eq(d.property("self_clean_next"), "12-05 10:00");
    d.feed("aa0a12e22e0101fb86bb");
    d.feed("aa3a12ec020103020101ffff00ff030201ffff0c050a00ff01ff00000001020003020101ffff00ff030201ffff0c0c0a00ff01ff0002000163bb");
    expect_props(d, #{ tap_uv: "standby", sterilize_state: "water_line_sterilizing", self_clean_next: "12-12 10:00" });
    d.feed("aa0912af0e0064b3bb");
    d.feed("aa0a12e22f04000189bb");
    d.feed("aa3a12ec020003020101ffff00ff030201ffff0c0c0a00ff01ff00020001020003020101ffff00ff030201ffff0c0c0a00ff01ff0000000169bb");
    expect_eq(d.property("sterilize_state"), "standby");
    d.feed("aa0912af0e004b98bb");
    expect_eq(d.property("energy"), "175");
    expect_eq(d.script_error(), ());
}
