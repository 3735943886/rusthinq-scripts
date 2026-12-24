// Tests of D2201 (XD3A15MB, dishwasher_d0211_common), ported from upstream rethink's test suite
// (commit 124f19e). Every command was captured from the LG app, and every status record is the
// change that followed it.

fn tx_rinse_4() { "AA09F02604000098BB" }
fn rx_rinse_4() { "AA3A32EC00180100000123040001230000020400000100000000000000010018010000012304000123000002040400010000000000000001B5BB" }
fn tx_softening_1() { "AA09F0260001009FBB" }
fn rx_softening_1() { "AA3A32EC0018010000012304000123000002040000010000000000000001001801000001230400012300000A040001010000000000000001B0BB" }
fn tx_chime_on() { "AA09F0260200049ABB" }
fn rx_chime_on() { "AA3A32EC00180100000123040001230000020402000100000000000000010018010000012304000123000012040200010000000000000001A5BB" }
fn tx_chime_off() { "AA09F0260200009EBB" }
fn rx_chime_off() { "AA3A32EC00180100000123040001230000120402000100000000000000010018010000012304000123000002040200010000000000000001A5BB" }
fn tx_reminder_on() { "AA09F02602000199BB" }
fn rx_reminder_on() { "AA3A32EC0018010000012304000123000002040200010000000000000001001801000001230400012300002204020001000000000000000155BB" }
fn tx_light_on() { "AA09F0260200108EBB" }
fn rx_light_on() { "AA3A32EC0018010000012304000123000002040200010000000000000001001801000001230400012300004204020001000000000000000175BB" }

// downloaded course, the app's command, the status change that followed
fn loads() {
    [
        ["pots_and_pans", "AA0EF02503060201000000058BBB",
         "AA3A32EC00180100000130030101300000120402000100000000040000040018010000022A0201022A00001204020001000000000100000164BB"],
        ["casseroles", "AA0EF02503060202000000018EBB",
         "AA3A32EC0018010000020A0500020A0000120002000100000000000000040018010000021702010217000012000200010000000002000002EDBB"],
        ["glassware", "AA0EF025030603030000000188BB",
         "AA3A32EC00180100000217020102170000120002000100000000020000020018010000011E0301011E0000120002000100000000030000038ABB"],
        ["night_care", "AA0EF0250306030400000005B7BB",
         "AA3A32EC0018010000011E0301011E00001200020001000000000300000300180100000130030101300000120402000100000000040000044DBB"],
    ]
}

fn last(d) { let s = d.sent(); hex_encode_upper(s[s.len() - 1]) }

fn fed(frame) { let d = device(); d.start(); d.feed(frame); d }

// the settings are read back from the status record
fn test_the_settings_are_read_back() {
    let d = fed(rx_rinse_4());
    expect_props(d, #{ status: "ready", rinse_level: "4", softening_level: "0" });
    d.feed(rx_softening_1()); expect_props(d, #{ softening_level: "1", salt_refill: "true" });
    d.feed(rx_chime_on()); expect_props(d, #{ chime_sound: "true" });
    d.feed(rx_chime_off()); expect_props(d, #{ chime_sound: "false" });
    d.feed(rx_reminder_on()); expect_props(d, #{ tub_clean_reminder: "true", clean_indicator_light: "false" });
    d.feed(rx_light_on()); expect_props(d, #{ clean_indicator_light: "true", tub_clean_reminder: "false" });
}

// writing each setting reproduces the command the LG app sent
fn test_writes_match_the_app() {
    for w in [
        [rx_chime_off(), "rinse_level", "4", tx_rinse_4()],
        [rx_chime_off(), "chime_sound", "true", tx_chime_on()],
        [rx_chime_off(), "tub_clean_reminder", "true", tx_reminder_on()],
        [rx_chime_off(), "clean_indicator_light", "true", tx_light_on()],
        [rx_chime_on(), "chime_sound", "false", tx_chime_off()],
    ] {
        let d = fed(w[0]);
        d.set(w[1], w[2]);
        expect_eq(last(d), w[3]);
    }
}

// softening level 1, sent by the app with the rinse level at 0: a second write carries the first
fn test_a_second_write_carries_the_first() {
    let d = fed(rx_rinse_4());
    d.set("rinse_level", "0");
    d.set("softening_level", "1");
    expect_eq(last(d), tx_softening_1());
}

// a write carries the settings the appliance already has
fn test_a_write_keeps_the_other_settings() {
    let d = fed(rx_chime_on());
    d.set("softening_level", "1");
    expect_eq(last(d).sub_string(4, 10), "F026020104");
}

// loading a downloaded course reproduces the command the LG app sent, and reads back
fn test_downloaded_courses() {
    for l in loads() {
        let d = device();
        d.start();
        d.set("downloaded_course", l[0]);
        expect_eq(last(d), l[1]);
        d.feed(l[2]);
        expect_props(d, #{ downloaded_course: l[0] });
    }
}

// the stored downloaded cycle is reported while another course is selected
fn test_the_stored_course_is_reported() { expect_props(fed(rx_chime_off()), #{ downloaded_course: "pots_and_pans" }); }

// a settings write is refused until a status record has been read; out-of-range levels are not sent
fn test_refused_writes() {
    let d = device();
    d.start();
    let n = d.sent().len();
    d.set("chime_sound", "true");
    expect_eq(d.sent().len(), n);
    d.feed(rx_chime_off());
    d.set("rinse_level", "5");
    d.set("softening_level", "-1");
    expect_eq(d.sent().len(), n);
}
