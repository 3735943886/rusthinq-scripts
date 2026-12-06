import "runtime_test" as runtime;
import "aabb_test" as a;

// Tests of WBEI3_WHOLE.rhai (induction cooktop, read-only). Every frame is from one unit's
// capture (2026-12-05, KST times) while its owner used each burner and said which.

// Connected, every burner off.
fn idle() { "aaaa42ec010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000050000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000005fbb" }
// 19:57:12 left front (좌측 아래) set to 7, not lit yet: the 1-hour timer shows.
fn left_front_set_7() { "aaaa42ec000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000000070000000100000100000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000058bb" }
// 19:57:18 lit: 2 s cooked, 59:58 left on the timer.
fn left_front_lit_7() { "aaaa42ec000000070000000100000100000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000000000107020000013a3b0000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d8bb" }
// 20:02:26 turned up to 9: 5 min 10 s cooked.
fn left_front_9() { "aaaa42ec00000107010500013b360000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000001090a0500013236000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000010100000009ff00ff00000000003c00000045bb" }
// 20:07:25 back to 7.
fn left_front_back_7() { "aaaa42ec00000109070a0001353100000000000000000000000000000000000000000000000000000000000000000000000000000600000000000000000000000000000001010000000aff00ff00000000003c00000000000107090a000133310000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000044bb" }
// 20:09:19 turned off.
fn left_front_off() { "aaaa42ec00000107010b00013b300000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d1bb" }
// 20:30:26 left rear (좌측 위) lit at 1.
fn left_rear_lit_1() { "aaaa42ec000000000000000000000000000000000000000000010000000100000100000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000000000000000000000000000000000000000000000101010000013b3b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d4bb" }
// 20:32:28 right (우측) set to 2; turned off before it lit.
fn right_set_2() { "aaaa42ec000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000000000000000000000000020000000100000100000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000005dbb" }

// Second capture (20:58), the left rear burner at 3: 20:58:30 the owner pressed 원격제어 on the
// panel ([0] 0 -> 2; the LG cloud reported cooktopRemoteStart ENABLE).
fn left_rear_remote_start() { "aaaa42ec00000000000000000000000000000000000000000103010000013b3b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000000200000000000000000000000000000000000000010303000001393b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000abbb" }
// 20:58:40, after the app's power off (sent 20:58:38): every burner 0, remote start withdrawn.
fn app_power_off() { "aaaa42ec020000000000000000000000000000000000000001030c000001303b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d6bb" }

// Third capture (21:21 to 21:29, --cloud): remote start granted, the owner lowered power levels
// and timers in the ThinQ app. Each is the record just before the app's command.
// 21:21:24 left rear at 7, 59:42 left: the app sent level 6 with 59 minutes.
fn left_rear_at_7() { "aaaa42ec02000000000000000000000000000000000000000107110000012b3b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000002000000000000000000000000000000000000000107120000012a3b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000005dbb" }
// 21:21:29 at 6, 58:56 left: the app sent level 5 with 58 minutes.
fn left_rear_at_6() { "aaaa42ec0200000000000000000000000000000000000000010616000001393a0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000000200000000000000000000000000000000000000010617000001383a0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000007fbb" }
// 21:21:58 at 1, 53:54 left: the app sent level 0 with 0:00 and the burner went off.
fn left_rear_at_1() { "aaaa42ec020000000000000000000000000000000000000001013400000137350000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000020000000000000000000000000000000000000001013500000136350000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000001bbb" }
// 21:23:15 at 4, 59:40 left: the app sent level 4 with 30 minutes.
fn left_rear_timer_59() { "aaaa42ec0200000000000000000000000000000000000000010413000001293b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000000200000000000000000000000000000000000000010414000001283b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000057bb" }
// 21:23:39 at 4, 19:46 left: the app sent level 4 with 1 minute (the burner went off at 21:24:43).
fn left_rear_timer_19() { "aaaa42ec020000000000000000000000000000000000000001042b0000012f130000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000020000000000000000000000000000000000000001042c0000012e130000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000bbbb" }
// 21:29:04 left front and right both at 2, 59:22 and 59:29 left; only the right one has the
// display flag. The app sent the left front level 1 with 59 minutes.
fn left_front_rf_at_2() { "aaaa42ec0200010225000000173b0001021e0000011e3b0000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000000200010226000000163b0001021f0000011d3b0000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000a7bb" }
// 21:29:12 left front at 1, right at 2 (59:20 left): the app sent the right one level 1 with 59.
fn right_at_2() { "aaaa42ec020001012c000001383a00010225000000173b0000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000020001012f000001353a00010228000000143b0000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000006bbb" }
// 21:29:41 left front off, right at 1: the app sent the right one level 0 with 0:00.
fn right_at_1() { "aaaa42ec0200000000000000000000010108010001213a0000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000000200000000000000000000010109010001203a0000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000083bb" }

fn sent_after(record, prop, value) {
    let d = device();
    d.start();
    d.feed(record);
    d.set(prop, value);
    expect_eq(d.script_error(), ());
    if d.sent().len() == 0 { return "rejected: " + d.event("reject"); }
    expect_eq(d.sent().len(), 1);
    hex_encode_upper(d.sent()[0])
}

fn test_lowering_the_power_level_is_the_app_frame() {
    expect_eq(sent_after(left_rear_at_7(), "left_rear_set_power_level", "6"), "AA10F04320080006003B0000000003BB");
    expect_eq(sent_after(left_rear_at_6(), "left_rear_set_power_level", "5"), "AA10F04320080005003A0000000001BB");
    expect_eq(sent_after(left_front_rf_at_2(), "left_front_set_power_level", "1"), "AA10F04320080101003B0000000007BB");
    expect_eq(sent_after(right_at_2(), "right_set_power_level", "1"), "AA10F04320080501003B0000000003BB");
}

fn test_power_level_0_switches_one_burner_off_as_the_app_does() {
    expect_eq(sent_after(left_rear_at_1(), "left_rear_set_power_level", "0"), "AA10F0432008000000000000000040BB");
    expect_eq(sent_after(right_at_1(), "right_set_power_level", "0"), "AA10F043200805000000000000004FBB");
}

fn test_lowering_the_timer_is_the_app_frame() {
    expect_eq(sent_after(left_rear_timer_59(), "left_rear_set_timer", "30"), "AA10F04320080004001E0000000062BB");
    expect_eq(sent_after(left_rear_timer_19(), "left_rear_set_timer", "1"), "AA10F043200800040001000000004FBB");
}

fn test_only_lowering_a_lit_burner_is_sent() {
    expect(sent_after(left_rear_at_7(), "left_rear_set_power_level", "7").starts_with("rejected"), "same level");
    expect(sent_after(left_rear_at_7(), "left_rear_set_power_level", "8").starts_with("rejected"), "higher level");
    expect(sent_after(left_rear_timer_59(), "left_rear_set_timer", "60").starts_with("rejected"), "longer timer");
    expect(sent_after(left_rear_at_7(), "left_front_set_power_level", "0").starts_with("rejected"), "left front is off");
    expect(sent_after(left_rear_at_7(), "left_front_set_timer", "5").starts_with("rejected"), "left front is off");
    expect(sent_after(left_rear_lit_1(), "left_rear_set_timer", "5").starts_with("rejected"), "no remote start");
}

fn inner(d, i) { hex_encode_upper(a::inner_of(d, i)) }

fn test_a_second_write_waits_for_the_record_that_shows_the_first() {
    let d = device();
    d.start();
    d.feed(left_rear_at_7());
    d.set("left_rear_set_power_level", "6");
    expect_eq(inner(d, 0), "F04320080006003B00000000");
    // Still level 7 in the kept record: restating it would undo the lowering.
    d.set("left_rear_set_timer", "30");
    d.feed(left_rear_at_7());
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 1);
    expect(d.event("reject").contains("not reported yet"), "held");
    d.feed(left_rear_at_6());
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 2);
    expect_eq(inner(d, 1), "F04320080006001E00000000");
}

fn test_nothing_relights_a_burner_switched_off_by_level_0() {
    let d = device();
    d.start();
    d.feed(left_rear_at_1());
    d.set("left_rear_set_power_level", "0");
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 1);
    expect_eq(inner(d, 0), "F04320080000000000000000");
}

fn test_an_unconfirmed_write_needs_a_new_record_after_its_timeout() {
    let d = device();
    d.start();
    d.feed(left_rear_at_7());
    d.set("left_rear_set_power_level", "6");
    d.fire("pending_left_rear");
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 1);
    d.feed(left_rear_at_7()); // the unit kept 7: lowering from 7 is right again
    d.set("left_rear_set_power_level", "5");
    expect_eq(d.sent().len(), 2);
    expect_eq(inner(d, 1), "F04320080005003B00000000");
}

fn test_a_record_whose_minute_has_run_on_restates_no_time() {
    let d = device();
    d.start();
    d.feed(left_rear_at_7()); // 59:42 left: good for 41 s
    d.fire("fresh_left_rear");
    d.set("left_rear_set_timer", "59");
    d.set("left_rear_set_power_level", "6");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject").contains("current status"), "stale");
    d.set("left_rear_set_power_level", "0"); // switching off restates no time
    expect_eq(inner(d, 0), "F04320080000000000000000");
}

fn test_a_reload_needs_a_new_record_and_rearms_holds() {
    let d = device();
    d.start();
    d.feed(left_rear_at_7());
    d.start();
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject").contains("current status"), "not current after a reload");
    d.feed(left_rear_at_7());
    d.set("left_rear_set_power_level", "6");
    d.start();
    expect(d.timers().len() > 0, "the hold's timeout is armed again");
    d.fire("pending_left_rear");
    d.feed(left_rear_at_7());
    d.set("left_rear_set_power_level", "5");
    expect_eq(d.sent().len(), 2);
}

fn test_power_off_can_be_sent_again() {
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.set("power_off", "");
    d.set("power_off", "");
    expect_eq(d.sent().len(), 2);
}

fn test_a_reload_keeps_a_write_in_flight() {
    let d = device();
    d.start();
    d.feed(left_rear_at_7());
    d.set("left_rear_set_power_level", "6");
    d.start();
    d.feed(left_rear_at_7());
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 1);
}

fn test_the_first_start_over_the_previous_drivers_state_holds_writes() {
    // A record fed before the first start stands for one kept by the previous driver, which
    // sent power_off without a hold: a power_off may be in flight, so an unchanged record does
    // not make the burner current until the hold has timed out and a newer record arrives.
    let d = device();
    d.feed(left_rear_at_7());
    d.start();
    d.feed(left_rear_at_7());
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject").contains("switching off"), "held after the upgrade");
    d.fire("pending_all");
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject").contains("current status"), "a newer record is needed");
    d.feed(left_rear_at_7());
    d.set("left_rear_set_timer", "30");
    expect_eq(inner(d, 0), "F04320080007001E00000000");
}

fn test_later_reloads_hold_nothing_new() {
    let d = device();
    d.feed(left_rear_at_7());
    d.start();
    d.feed(app_power_off()); // every burner off clears the hold
    d.feed(left_rear_at_7());
    d.start();
    d.feed(left_rear_at_7());
    d.set("left_rear_set_power_level", "6");
    expect_eq(inner(d, 0), "F04320080006003B00000000");
}

fn test_a_timer_write_is_not_confirmed_by_a_record_seconds_short_of_it() {
    // 59:42 left; 59 minutes is 59:00. The next second's 59:41 does not show it.
    let f = left_rear_at_7();
    let at = 8 + (82 + 20 + 6) * 2;
    expect_eq(f.sub_string(at, 2), "2a");
    let d = device();
    d.start();
    d.feed(f);
    d.set("left_rear_set_timer", "59");
    expect_eq(inner(d, 0), "F04320080007003B00000000");
    d.feed(f.sub_string(0, at) + "29" + f.sub_string(at + 2));
    d.set("left_rear_set_power_level", "6");
    expect_eq(d.sent().len(), 1);
}

fn test_off_is_confirmed_only_by_no_level_selected() {
    // left_front_set_7 is not lit but has level 7 selected; left_front_lit_7 lights it again.
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.set("left_rear_set_power_level", "0");
    expect_eq(d.sent().len(), 1);
    let at = 8 + (82 + 20) * 2; // lr state, current record
    let f = left_rear_remote_start();
    d.feed(f.sub_string(0, at) + "00" + f.sub_string(at + 2)); // state 0, level 3 still selected
    d.feed(f);                                                   // lit again at 3
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 1);
    d.feed(f.sub_string(0, at) + "03" + f.sub_string(at + 2)); // a state never seen
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 1);
    expect(d.event("reject").contains("not reported yet"), "still held");
}

fn test_power_off_is_confirmed_only_when_no_burner_has_a_level() {
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.set("power_off", "");
    let at = 8 + (82 + 20) * 2;
    let f = left_rear_remote_start();
    d.feed(f.sub_string(0, at) + "00" + f.sub_string(at + 2)); // not lit, level 3 selected
    d.feed(f);
    d.set("left_rear_set_power_level", "1");
    expect_eq(d.sent().len(), 1);
    expect(d.event("reject").contains("switching off"), "held");
}

fn test_a_level_above_the_control_range_is_not_restated() {
    // left_rear_timer_59 with the left rear level byte (current record, offset 21) changed to 11, the
    // highest level the model file lets the unit report; ControlPowerLevel stops at 10.
    let f = left_rear_timer_59();
    let at = 8 + (82 + 21) * 2;
    expect_eq(f.sub_string(at, 2), "04");
    let d = device();
    d.start();
    d.feed(f.sub_string(0, at) + "0b" + f.sub_string(at + 2));
    d.set("left_rear_set_timer", "30");
    expect_eq(d.sent().len(), 0);
}

fn test_power_off_holds_every_other_write_until_the_burners_are_off() {
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.set("power_off", "");
    d.set("left_rear_set_power_level", "1");
    expect_eq(d.sent().len(), 1);
    expect(d.event("reject").contains("switching off"), "held");
}

fn test_every_lit_burner_shows_its_timer_whatever_the_display_flag() {
    let d = device();
    d.start();
    d.feed(left_front_rf_at_2());
    expect_props(d, #{ left_front: "true", right: "true", left_front_timer_remaining: "60", right_timer_remaining: "60",
                       left_rear_timer_remaining: "", left_front_set_timer: "60", left_front_set_power_level: "2", left_rear_set_timer: "" });
}

fn test_the_idle_cooktop() {
    let d = device();
    d.start();
    d.feed(idle());
    expect_props(d, #{
        available: "true", cooking: "false",
        left_front: "false", left_front_power_level: "0", left_front_cooking_time: "0", left_front_timer_remaining: "",
        right: "false", right_power_level: "0", left_rear: "false", left_rear_power_level: "0", remote_start: "false"
    });
    expect_eq(d.sent().len(), 0);
    expect_eq(d.script_error(), ());
}

fn test_the_left_front_session() {
    let d = device();
    d.start();
    d.feed(left_front_set_7());
    expect_props(d, #{ cooking: "false", left_front: "false", left_front_power_level: "7", left_front_timer_remaining: "60" });
    d.feed(left_front_lit_7());
    expect_props(d, #{ cooking: "true", left_front: "true", left_front_power_level: "7", left_front_cooking_time: "0",
                       left_front_timer_remaining: "60", right: "false", left_rear: "false" });
    d.feed(left_front_9());
    expect_props(d, #{ left_front: "true", left_front_power_level: "9", left_front_cooking_time: "5" });
    d.feed(left_front_back_7());
    expect_props(d, #{ left_front_power_level: "7", left_front_cooking_time: "10" });
    d.feed(left_front_off());
    expect_props(d, #{ cooking: "false", left_front: "false", left_front_power_level: "0", left_front_cooking_time: "0", left_front_timer_remaining: "" });
    expect_eq(d.sent().len(), 0);
}

fn test_the_other_burners_are_where_the_owner_said() {
    let d = device();
    d.start();
    d.feed(left_rear_lit_1());
    expect_props(d, #{ cooking: "true", left_rear: "true", left_rear_power_level: "1", left_rear_cooking_time: "0", left_rear_timer_remaining: "60",
                       left_front: "false", right: "false" });
    d.feed(right_set_2());
    expect_props(d, #{ cooking: "false", right: "false", right_power_level: "2", right_timer_remaining: "60", left_rear: "false" });
}

// left_front_lit_7 with the left front state byte (current record, offset 2) changed to 3, the model
// file's LOCK (the checksum is not validated), which was never captured: the burner and cooking are unknown, not off.
fn test_an_unseen_burner_state_leaves_cooking_unknown() {
    let f = left_front_lit_7();
    let at = 8 + (82 + 2) * 2;
    expect_eq(f.sub_string(at, 2), "01");
    let locked = f.sub_string(0, at) + "03" + f.sub_string(at + 2);
    let d = device();
    d.start();
    d.feed(f);
    d.feed(locked);
    expect_eq(d.script_error(), ());
    expect_props(d, #{ left_front: "", cooking: "", left_front_power_level: "7", left_front_cooking_time: "0", right: "false", left_rear: "false" });
}

fn test_a_reload_republishes_the_kept_record() {
    let d = device();
    d.start();
    d.feed(left_front_lit_7());
    d.start();
    expect_props(d, #{ left_front: "true", left_front_power_level: "7" });
    expect_eq(d.sent().len(), 0);
}

fn test_the_other_burner_properties_are_read_only() {
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.set("left_rear_cooking_time", "1");
    d.set("left_rear_power_level", "1");
    d.set("left_rear_timer_remaining", "1");
    d.set("left_rear", "false");
    expect(d.event("reject") != (), "read-only");
    expect_eq(d.sent().len(), 0);
}

fn test_remote_start_granted_at_the_panel() {
    let d = device();
    d.start();
    d.feed(left_rear_lit_1());
    expect_props(d, #{ remote_start: "false" });
    d.feed(left_rear_remote_start());
    expect_props(d, #{ remote_start: "true", left_rear: "true", left_rear_power_level: "3", cooking: "true" });
}

fn test_power_off_is_the_app_frame() {
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.set("power_off", "");
    expect_eq(d.sent().len(), 1);
    expect_eq(hex_encode_upper(d.sent()[0]), "AA07F04400B0BB");
    expect_eq(hex_encode_upper(a::inner_of(d, 0)), "F04400");
    d.feed(app_power_off());
    expect_props(d, #{ remote_start: "false", left_rear: "false", left_rear_power_level: "0", cooking: "false" });
}

fn test_power_off_is_not_sent_without_remote_start() {
    let d = device();
    d.start();
    d.feed(left_rear_lit_1());
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject") != (), "refused");
}

fn test_a_fresh_session_clears_remote_start() {
    let d = device();
    d.start();
    expect_props(d, #{ remote_start: "" });
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
}

fn test_a_drop_clears_remote_start_and_a_reload_keeps_it() {
    let d = device();
    d.start();
    d.feed(left_rear_remote_start());
    d.start();
    expect_props(d, #{ remote_start: "true" });
    d.drop_device();
    expect_props(d, #{ available: "false", remote_start: "" });
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
    // Reconnected: the kept record is not trusted for remote start until the cooktop reports.
    d.start();
    expect_props(d, #{ remote_start: "", left_rear: "true" });
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
    d.feed(left_rear_remote_start());
    expect_props(d, #{ remote_start: "true" });
}

fn test_power_off_is_not_sent_before_any_status() {
    let d = device();
    d.start();
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
}

fn test_the_descriptor() {
    let d = device();
    d.start();
    let p = runtime::descriptor(d).props;
    expect_eq(p.left_front.label, "Left front burner");
    expect_eq(p.right.label, "Right burner");
    expect_eq(p.left_rear.label, "Left rear burner");
    expect_eq(p.left_front_timer_remaining.unit, "min");
    expect_eq(p.power_off.requires, "remote_start");
    expect_eq(p.left_rear_power_level.rw, ());
    expect_eq(p.left_rear_timer_remaining.rw, ());
    expect_eq(p.left_rear_set_power_level.max, 10);
    expect_eq(p.left_rear_set_power_level.requires, "remote_start");
    expect_eq(p.left_rear_set_timer.max, 719);
    expect_eq(p.left_rear_set_timer.requires, "remote_start");
    expect_eq(p.left_front_timer_remaining.label, "Left front burner timer remaining");
}
