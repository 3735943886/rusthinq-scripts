import "runtime_test" as runtime;
import "tlv_test" as t;

// Tests of CST_1A4001_WW.rhai (cst_common), against frames captured from a Korean user's unit
// with `rusthinqctl capture` (2026-12-02) while the LG ThinQ app was used through the LG bridge.
// The app's writes quoted below are from the same captures.

fn caps() {
    "000004000000a7020100a8b2503fb7d07fb00ab04fb0a001d5b0c1b103b4f0405011b710febb81bbc0bc9088bc" +
    "c1b3703fe037b381b560100eb2e01805b76001beb85020b8903cb8d020b9103cb1c1bd70401e03b5c0b648b6103" +
    "4b5c1b648b61034b5c2b648b61034b5c3b648b603b69037b6f0170004d408bd30800000dd30203828b58464b08" +
    "0003ebc600201ea1022bc30010008d3f00a0000b2b001004042816c6010807d30842080795010fa05fb102f9442"
}
// Off in fan_only, auto fan, room 24.0, setpoint 26.0, humidity 47.7 %, pm 6 / 6 / 8, filter
// 0x355 = 9 (the app showed 9 %) of 0x356 = 2400, display 0x21f = 12 (on), air quality light on.
fn state() {
    "000004000000a70204008c7dc07e427e887f50307f90347f0086808840d4c0d500c84081408180c940a380a3c0a4" +
    "00a440f540f580f5c08340838083c08fc0cd48cd06ccc6cda001ddacc0b54ed549d5a00960bc9088d5d03cd61020" +
    "c9009c40a88087ccac40e9c06640668066c067006740678067c068008f80f740ce807c818940938154c05500ee80" +
    "84805ef03c230f4b414bc14cc189c0"
}
// The unit's second state frame, which carries 0x0df (auto air purify) = 0 and 0x1b5 (standby
// display) = 1.
fn state2() {
    "000004000000a70204004b92903c910191809801a300a3415940e8805f41d440498052c0534097808d80c8c0cdc1" +
    "7bc07c0082004600fa8039c03d005de005a06d4137c038013840388038c03730834258584036d0142bc4"
}

fn running() {
    let d = t::running(device(), caps(), state());
    d.feed(state2());
    d
}

fn test_the_captured_state_becomes_il_properties() {
    expect_props(running(), #{
        available: "true", power: "false", mode: "fan_only", fan: "auto", temperature: "24",
        target: "26", humidity: "48", pm1: "6", "pm25": "6", pm10: "8", air_purify: "false",
        auto_air_purify: "false", display_light: "true", air_quality_light: "true",
        standby_display: "true",
        filter_remaining: "9", filter_life: "2400", power_draw: "0", error: "0"
    });
}

fn test_the_descriptor_swaps_the_display_select_and_filter_hours_for_this_models_reading() {
    let d = device();
    d.start();
    let props = runtime::descriptor(d).props;
    expect_eq(props.display, ());
    expect_eq(props.filter_used, ());
    expect_eq(props.display_light.type, "binary");
    expect_eq(props.auto_air_purify.type, "binary");
    expect_eq(props.air_quality_light.type, "binary");
    expect_eq(props.filter_remaining.unit, "%");
}

fn test_the_filter_is_read_as_a_percentage() {
    let d = running();
    d.feed(t::notify([[0x355, 40], [0x356, 2400]]));
    expect_props(d, #{ filter_remaining: "40", filter_life: "2400" });
}

fn test_the_display_light_reads_12_as_on_and_11_as_off() {
    let d = running();
    d.feed(t::notify([[0x21f, 11]]));
    expect_eq(d.property("display_light"), "false");
    d.feed(t::notify([[0x21f, 12]]));
    expect_eq(d.property("display_light"), "true");
}

fn test_an_unknown_display_code_is_not_published() {
    let d = running();
    d.feed(t::notify([[0x21f, 200]]));
    expect_eq(d.property("display_light"), "true");
}

fn test_the_switches_are_read_from_their_tags() {
    let d = running();
    d.feed(t::notify([[0x0df, 1], [0x20f, 1], [0x24e, 0]]));
    expect_props(d, #{ auto_air_purify: "true", air_purify: "true", air_quality_light: "false" });
}

// The app's writes: 0x0df 1 / 0 (01..0237C181E4 / 01..0237C091C5), 0x20f 1 / 0
// (01..0283C1532D / 01..0283C0430C), 0x21f 11 / 12 (01..0287CB3EA3 / 01..0287CC4E44), 0x24e 0 / 1
// (01..02938008BB / 01..029381189A), 0x1b5 0 / 1 (01..026D40E139 / 01..026D41F118).
fn test_the_switches_write_what_the_app_writes() {
    let d = running();
    let n = d.sent().len();
    d.set("auto_air_purify", "true");
    d.set("auto_air_purify", "false");
    d.set("air_quality_light", "false");
    d.set("air_quality_light", "true");
    d.set("standby_display", "false");
    d.set("standby_display", "true");
    expect_eq(t::sent_since(d, n), [
        [[0x0df, 1]], [[0x0df, 0]], [[0x24e, 0]], [[0x24e, 1]], [[0x1b5, 0]], [[0x1b5, 1]],
    ]);
}

fn test_air_purify_writes_its_tag_and_reads_the_state_back() {
    let d = running();
    let n = d.sent().len();
    d.set("air_purify", "true");
    expect_eq(t::sent_since(d, n)[0], [[0x20f, 1]]);
    expect_eq(d.sent()[d.sent().len() - 1], t::query(2));
}

// Captured: the unit answered 0x20f = 1 from off by powering on in fan mode.
fn test_purify_from_off_reports_the_unit_running_in_fan_mode() {
    let d = running();
    d.feed("000004000000a70204000e83c17dc17e427f90347e887f50301f6f");
    expect_props(d, #{ air_purify: "true", power: "true", mode: "fan_only" });
}

fn test_a_bad_write_is_refused_and_sends_nothing() {
    let d = running();
    let n = d.sent().len();
    d.set("display", "50");    // not offered by this model
    d.set("filter_used", "1");  // not offered by this model
    d.set("pm10", "3");         // read only
    expect_eq(d.sent().len(), n);
}

fn test_reconnect_restores_availability() {
    let d = running();
    d.drop_device();
    expect_eq(d.property("available"), "false");
    d.start();
    expect_eq(d.property("available"), "true");
    expect_eq(d.script_error(), ());
}

// The app offers the display light only while the unit runs.
fn test_the_display_light_is_written_only_while_the_unit_is_on() {
    let d = running(); // off
    let n = d.sent().len();
    d.set("display_light", "false");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject").contains("requires_unmet"), "a reject event says power is required");
    d.feed(t::notify([[0x1f7, 1]]));
    d.set("display_light", "false");
    d.set("display_light", "true");
    expect_eq(t::sent_since(d, n), [[[0x21f, 11]], [[0x21f, 12]]]);
}

fn test_the_standby_display_is_read_from_its_tag() {
    let d = running();
    d.feed(t::notify([[0x1b5, 0]]));
    expect_eq(d.property("standby_display"), "false");
}

// The app's 상하 집중 회전 (top, middle, bottom), off again, the six fixed positions and 표준, as
// captured: 0x321 = 14 (01..02C84EE27C), 25, 36, 0, 1 .. 6, 0.
fn test_the_vane_position_writes_what_the_app_writes() {
    let d = running();
    d.feed(t::notify([[0x1f7, 1]]));
    let n = d.sent().len();
    for v in ["focus_top", "focus_middle", "focus_bottom", "standard", "1", "6"] { d.set("vane_position", v); }
    expect_eq(t::sent_since(d, n), [
        [[0x321, 14]], [[0x321, 25]], [[0x321, 36]], [[0x321, 0]], [[0x321, 1]], [[0x321, 6]],
    ]);
}

// Captured: the unit's reply to the app's focused top sweep.
fn test_the_vane_position_is_read_from_the_units_reply() {
    let d = running();
    d.feed("000004000000a702040016c84e81408181c940a380a3c0a400a440f540f580f5c0afb8");
    expect_eq(d.property("vane_position"), "focus_top");
    d.feed(t::notify([[0x321, 3]]));
    expect_eq(d.property("vane_position"), "3");
}

// The app hides 바람 방향 while the unit is off (only 예약 and the purify switches are shown).
fn test_the_vane_position_is_written_only_while_on() {
    let d = running(); // off
    let n = d.sent().len();
    d.set("vane_position", "3");
    expect_eq(d.sent().len(), n);
}

fn test_an_unknown_vane_position_is_refused() {
    let d = running();
    d.feed(t::notify([[0x1f7, 1]]));
    let n = d.sent().len();
    d.set("vane_position", "7");
    d.set("vane_position", "off");
    expect_eq(d.sent().len(), n);
}

// Captured in cool: 0x212 = 1 brings 0x1fa to 1, 35 to 4, 100 to 7 (power).
fn test_the_fan_speed_is_read_with_the_units_step() {
    let d = running();
    d.feed("000004000000a70204000e7dc17e407f90247e817f50308481c148");
    expect_props(d, #{ power: "true", mode: "cool", fan_speed: "1" });
    d.feed("000004000000a70204000f7dc17e407f90247e847f503084902374ad");
    expect_eq(d.property("fan_speed"), "35");
    d.feed("000004000000a7020400117dc17e407f90247e877f5030849064c8c14047");
    expect_eq(d.property("fan_speed"), "100");
}

fn test_the_fan_speed_is_written_only_while_on_and_snapped_to_the_apps_steps() {
    let d = running(); // off
    let n = d.sent().len();
    d.set("fan_speed", "50");
    expect_eq(d.sent().len(), n);
    d.feed(t::notify([[0x1f7, 1], [0x1f9, 0]])); // on, cool
    for v in ["1", "2", "5", "23", "100"] { d.set("fan_speed", v); }
    expect_eq(t::sent_since(d, n), [
        [[0x212, 1]], [[0x212, 1]], [[0x212, 5]], [[0x212, 25]], [[0x212, 100]],
    ]);
    let m = d.sent().len();
    d.set("fan_speed", "120"); // above the descriptor's max
    expect_eq(d.sent().len(), m);
}

// 100 is power fan, which takes the unit to cool; the app stops at 95 outside cool.
fn test_the_fan_speed_stops_at_95_outside_cool() {
    let d = running();
    d.feed(t::notify([[0x1f7, 1]]));
    let n = d.sent().len();
    for mode in [1, 2, 3] {
        d.feed(t::notify([[0x1f9, mode]]));
        d.set("fan_speed", "100");
    }
    expect_eq(t::sent_since(d, n), [[[0x212, 95]], [[0x212, 95]], [[0x212, 95]]]);
}

// Until the unit has reported its mode, 100 might not be cool: the write stops at 95.
fn test_the_fan_speed_stops_at_95_before_the_mode_is_known() {
    let d = t::running(device(), caps(), t::notify([[0x1f7, 1]]));
    expect_eq(d.property("power"), "true");
    let n = d.sent().len();
    d.set("fan_speed", "100");
    expect_eq(t::sent_since(d, n), [[[0x212, 95]]]);
}

// AI 건조 (청정 관리), captured on the 서재 unit (2026-12-05): the app's switch off and on again
// wrote 0x20e = 0 (010104000000650201000283800BC8) and 255 (01010400000065020100038390FF125C), and
// the unit echoed each. The app offers no other value, so cst_common's auto dry select is gone.
fn test_ai_dry_is_the_apps_switch() {
    let d = running();
    expect_eq(runtime::descriptor(d).props.auto_dry, ());
    d.feed("000004000000a70204000283803e69");
    expect_eq(d.property("ai_dry"), "false");
    d.feed("000004000000a7020400038390ffd5aa");
    expect_eq(d.property("ai_dry"), "true");
    let n = d.sent().len();
    d.set("ai_dry", "false");
    d.set("ai_dry", "true");
    expect_eq(t::sent_since(d, n), [[[0x20e, 0]], [[0x20e, 255]]]);
}

// The app's AI 건조 time, captured the same day: setting 30 minutes wrote 0x0e7 = 30
// (010104000000650201000339D01ECBA1) and the unit replied 0x0e7 = 30 with 0x0f4 = 0; turning
// 건조 시간 자동 설정 on again wrote 0x0f4 = 2 (01010400000065020100023D028700), echoed.
fn test_ai_dry_time_is_the_apps_choice() {
    let d = running();
    d.feed("000004000000a70204000539d01e3d009157");
    expect_eq(d.property("ai_dry_time"), "30");
    d.feed("000004000000a7020400023d02b2a1");
    expect_eq(d.property("ai_dry_time"), "auto");

    let n = d.sent().len();
    d.set("ai_dry_time", "30");
    d.set("ai_dry_time", "auto");
    d.set("ai_dry_time", "35"); // not one of the app's
    expect_eq(t::sent_since(d, n), [[[0x0e7, 30]], [[0x0f4, 2]]]);
}

// The unit's second state frame before any time was set: 0x0e7 = 0 with 0x0f4 = 2, the app's
// 건조 시간 자동 설정 (15:33:38 in the same capture).
fn test_the_time_before_any_was_set_is_automatic() {
    let d = running();
    d.feed(t::notify([[0x0e7, 0], [0x0f4, 2]]));
    expect_eq(d.property("ai_dry_time"), "auto");
}

// The 취미방 unit's second state frame (2026-12-05, AI 건조 off, no time ever set): 0x0e7 = 0 with
// 0x0f4 = 0, which the app showed as AI 건조 30분.
fn test_an_unset_time_is_the_apps_30_minutes() {
    let d = running();
    d.feed("000004000000a70204004d92903c910191809801a300a3415950ffe890ff5f41d440498052c0534097808d80c8c0cdc17bc07c0082004600fa8039c03d005de005a06d4137c138013840388038c03730834258584036d014f053");
    expect_eq(d.property("ai_dry_time"), "30");
    d.feed(t::notify([[0x0e7, 35]])); // not one of the app's
    expect_eq(d.property("ai_dry_time"), "");
}

// Without a reported 0x0e7 the time is unknown: 0x0f4 = 0 alone gives no minutes, while 0x0f4 = 2
// is the app's 건조 시간 자동 설정 on its own.
fn test_no_reported_time_is_absent() {
    let d = device();
    d.start();
    d.feed(caps());
    d.feed(t::notify([[0x0f4, 0]]));
    expect_eq(d.property("ai_dry_time"), "");
    d.feed(t::notify([[0x0f4, 2]]));
    expect_eq(d.property("ai_dry_time"), "auto");
}

// The cst_common properties this model drops are cleared on start, before its descriptor, so a
// value an earlier version retained (auto_dry before AI 건조) does not outlive the property.
fn test_the_dropped_properties_are_cleared() {
    let d = device();
    d.start();
    for prop in ["auto_dry", "display", "filter_used"] {
        expect_eq(d.published("rusthinq/test-device/" + prop), "");
        expect_eq(runtime::descriptor(d).props[prop], ());
    }
}

// 방해 금지 under 공기청정 ON, captured on the 서재 unit (2026-12-07, .omc capture
// seojae-dnd-20261207): its second state frame (14:05:10) carried 0x0e1 = 1, 0x0e2 = 86400 and
// 0x0e3 = 28800 while the app showed 방해 금지 on, 오전 12:00-오전 8:00.
fn dnd_state() {
    "000004000000a70204005392903c910191809801a300a3415950ffe890ff5f41d440498052c0534097808d80c8c0" +
    "cdc17bc07c0082004600fa8039d01e3d025de005a06d4137c13801384138b001518038e070803730834258584036" +
    "d0149c8a"
}

fn dnd_running() {
    let d = running();
    d.feed(dnd_state());
    d
}

fn test_do_not_disturb_is_read_from_the_second_state_frame() {
    expect_props(dnd_running(), #{ dnd_mode: "true", dnd_start: "00:00", dnd_end: "08:00" });
}

// The 2026-12-02 frame, before 방해 금지 was ever set, reports all three as 0.
fn test_an_unset_do_not_disturb_reads_off_at_midnight() {
    expect_props(running(), #{ dnd_mode: "false", dnd_start: "00:00", dnd_end: "00:00" });
}

// The unit's echoes in the same capture: 8:01 saved (14:05:59), the switch off (14:08:50) and on
// (14:09:37), and 8:00 saved again (14:10:39).
fn test_the_units_echoes_are_read() {
    let d = dnd_running();
    d.feed("000004000000a70204000438e070bc0c3b");
    expect_eq(d.property("dnd_end"), "08:01");
    d.feed("000004000000a702040002384025d2");
    expect_eq(d.property("dnd_mode"), "false");
    d.feed("000004000000a702040002384135f3");
    expect_eq(d.property("dnd_mode"), "true");
    d.feed("000004000000a70204000438e07080fbe4");
    expect_eq(d.property("dnd_end"), "08:00");
}

// The app's writes in the same capture, each the switch and both times in that order, with the
// unit's echo after each: 010104000000650201000B384138B001518038E070BCF22F (8:01 saved, echo
// 38e070bc), ...384038B0...BC9D6A (off, echo 3840), ...384138B0...BCF22F (on, echo 3841) and
// 010104000000650201000B384138B001518038E0708005F0 (8:00 saved, echo 38e07080).
fn test_do_not_disturb_writes_what_the_app_writes() {
    let d = dnd_running();
    let n = d.sent().len();
    d.set("dnd_end", "8:01");
    d.feed("000004000000a70204000438e070bc0c3b");
    d.set("dnd_mode", "false");
    d.feed("000004000000a702040002384025d2");
    d.set("dnd_mode", "true");
    d.feed("000004000000a702040002384135f3");
    d.set("dnd_end", "08:00");
    d.feed("000004000000a70204000438e07080fbe4");
    expect_eq(t::sent_since(d, n), [
        [[0x0e1, 1], [0x0e2, 86400], [0x0e3, 28860]],
        [[0x0e1, 0], [0x0e2, 86400], [0x0e3, 28860]],
        [[0x0e1, 1], [0x0e2, 86400], [0x0e3, 28860]],
        [[0x0e1, 1], [0x0e2, 86400], [0x0e3, 28800]],
    ]);
    expect(!d.timers().some(|x| x[0] == "dnd_pending"), "nothing left waiting");
}

// H:M, H:MM and HH:MM, 24-hour; midnight goes out as 86400, as the app wrote 오전 12:00.
fn test_the_times_take_h_m_h_mm_and_hh_mm() {
    for pair in [["8:5", 29100], ["8:05", 29100], ["08:05", 29100], [" 23:59 ", 86340], ["0:0", 86400],
                 ["00:00", 86400], ["12:30", 45000]] {
        let d = dnd_running();
        let n = d.sent().len();
        d.set("dnd_start", pair[0]);
        expect_eq(t::sent_since(d, n), [[[0x0e1, 1], [0x0e2, pair[1]], [0x0e3, 28800]]]);
    }
}

fn test_a_time_in_another_shape_is_refused_and_sends_nothing() {
    let d = dnd_running();
    let n = d.sent().len();
    for v in ["24:00", "8:60", "08:5", "123:00", "8", ":05", "8:", "", "8:05 PM", "오후 8:05", "8.05", "-1:00", "08:005"] {
        d.set("dnd_end", v);
    }
    expect_eq(d.sent().len(), n);
    expect(d.event("reject").contains("24-hour"), "a reject event names the accepted shapes");
    expect_eq(d.property("dnd_end"), "08:00");
}

// The write carries all three tags, so it waits until the unit has reported them.
fn test_do_not_disturb_is_not_written_before_the_unit_reports_it() {
    let d = t::running(device(), caps(), state());
    let n = d.sent().len();
    d.set("dnd_mode", "true");
    d.set("dnd_start", "23:00");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject").contains("not reported yet"), "a reject event says why");
}

// One tag missing is enough to refuse, even the one being written.
fn test_do_not_disturb_waits_for_every_tag_even_the_one_being_written() {
    let d = t::running(device(), caps(), state());
    d.feed(t::notify([[0x0e1, 1], [0x0e3, 28800]]));
    let n = d.sent().len();
    d.set("dnd_start", "23:00");
    expect_eq(d.sent().len(), n);
    d.feed(t::notify([[0x0e2, 86400]]));
    d.set("dnd_end", "07:00");
    expect_eq(t::sent_since(d, n), [[[0x0e1, 1], [0x0e2, 86400], [0x0e3, 25200]]]);
}

// Edits made while a write is out wait for its echo and then go out together, so no echo can be
// taken for a later write: 08:01, 08:02, 08:01 again and the switch off, then the first echo.
fn test_edits_during_a_write_go_out_after_its_echo() {
    let d = dnd_running();
    let n = d.sent().len();
    d.set("dnd_end", "08:01");
    d.set("dnd_end", "08:02");
    d.set("dnd_end", "08:01");
    d.set("dnd_mode", "false");
    expect_eq(t::sent_since(d, n).len(), 1);
    d.feed(t::notify([[0x0e3, 28860]])); // the echo of the first 08:01
    d.feed(t::notify([[0x0e1, 0]]));     // the echo of the merged write
    d.set("dnd_start", "23:00");
    expect_eq(t::sent_since(d, n), [
        [[0x0e1, 1], [0x0e2, 86400], [0x0e3, 28860]],
        [[0x0e1, 0], [0x0e2, 86400], [0x0e3, 28860]],
        [[0x0e1, 0], [0x0e2, 82800], [0x0e3, 28860]],
    ]);
}

// A write of the values the unit already has changes nothing, so nothing waits for an echo the
// unit will not send: a later change from the app stands for the next write.
fn test_an_unchanged_write_waits_for_nothing() {
    let d = dnd_running();
    let n = d.sent().len();
    d.set("dnd_end", "08:00");
    expect(!d.timers().some(|x| x[0] == "dnd_pending"), "no timeout armed");
    d.feed(t::notify([[0x0e3, 30600]])); // 08:30 from the app
    d.set("dnd_mode", "false");
    expect_eq(t::sent_since(d, n), [
        [[0x0e1, 1], [0x0e2, 86400], [0x0e3, 28800]],
        [[0x0e1, 0], [0x0e2, 86400], [0x0e3, 30600]],
    ]);
}

// With no echo in time the edits are dropped with a reject, and the unit's report stands.
fn test_an_unconfirmed_write_gives_way_to_the_units_report() {
    let d = dnd_running();
    let n = d.sent().len();
    d.set("dnd_end", "08:30");
    d.set("dnd_start", "23:00"); // waits behind it
    expect(d.timers().some(|x| x[0] == "dnd_pending" && x[1] == 10000), "timeout armed");
    d.fire("dnd_pending");
    expect(d.event("reject").contains("did not confirm"), "a reject event says so");
    d.set("dnd_mode", "false");
    expect_eq(t::sent_since(d, n), [
        [[0x0e1, 1], [0x0e2, 86400], [0x0e3, 30600]],
        [[0x0e1, 0], [0x0e2, 86400], [0x0e3, 28800]],
    ]);
}

// The reject names the property whose edit was lost, both the one out and one waiting behind it
// (the test runner keeps the last event, and the waiting edit is rejected after the one out).
fn test_a_timeout_rejects_the_lost_properties() {
    let d = dnd_running();
    d.set("dnd_start", "23:00");
    d.fire("dnd_pending");
    expect(d.event("reject").contains("\"dnd_start\""), "the start out is rejected");
    let d = dnd_running();
    d.set("dnd_start", "23:00");
    d.set("dnd_end", "07:00"); // waits behind it
    d.fire("dnd_pending");
    expect(d.event("reject").contains("\"dnd_end\""), "the waiting end is rejected");
    expect(!d.event("reject").contains("dnd_mode"), "the switch, never set, is not");
}

fn test_the_descriptor_lists_do_not_disturb_as_config() {
    let props = runtime::descriptor(dnd_running()).props;
    expect_eq(props.dnd_mode.type, "binary");
    expect_eq(props.dnd_start.type, "text");
    expect_eq(props.dnd_end.type, "text");
    expect_eq(props.dnd_start.class, "time");
    expect_eq(props.dnd_end.class, "time");
    for p in ["dnd_mode", "dnd_start", "dnd_end"] {
        expect_eq(props[p].rw, true);
        expect_eq(props[p].category, "config");
    }
}

// 시작 알림 (0x0e0), captured 2026-12-08 on the 서재 unit:
// both state frames carry 3801, and the app showed it on.
fn test_the_start_notification_is_read_from_the_state() {
    expect_eq(running().property("auto_air_purify_start_notification"), "true");
    expect_eq(dnd_running().property("auto_air_purify_start_notification"), "true");
}

// The app's writes, off at 09:43:39 (0101040000006502010002380058B7) and on at 09:44:30
// (010104000000650201000238014896), and the unit's echo after each (3800 / 3801).
fn test_the_start_notification_writes_what_the_app_writes_and_reads_the_echo() {
    let d = running();
    let n = d.sent().len();
    d.set("auto_air_purify_start_notification", "false");
    d.feed("000004000000a70204000238006d16");
    expect_eq(d.property("auto_air_purify_start_notification"), "false");
    d.set("auto_air_purify_start_notification", "true");
    d.feed("000004000000a70204000238017d37");
    expect_eq(d.property("auto_air_purify_start_notification"), "true");
    expect_eq(t::sent_since(d, n), [[[0x0e0, 0]], [[0x0e0, 1]]]);
}

fn test_the_start_notification_is_a_config_switch() {
    let p = runtime::descriptor(running()).props.auto_air_purify_start_notification;
    expect_eq(p.type, "binary");
    expect_eq(p.rw, true);
    expect_eq(p.category, "config");
}
