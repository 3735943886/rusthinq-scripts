import "runtime_test" as runtime;
import "aabb_test" as a;

// Tests of WBEI3_WHOLE.rhai (induction cooktop, read-only). Every frame is from one unit's
// capture (2026-12-05, KST times) while its owner used each burner and said which.

// Connected, every burner off.
fn idle() { "aaaa42ec010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000050000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000005fbb" }
// 19:57:12 left front (좌측 아래) set to 7, not lit yet: the 1-hour timer shows.
fn lf_set_7() { "aaaa42ec000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000000070000000100000100000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000058bb" }
// 19:57:18 lit: 2 s cooked, 59:58 left on the timer.
fn lf_lit_7() { "aaaa42ec000000070000000100000100000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000000000107020000013a3b0000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d8bb" }
// 20:02:26 turned up to 9: 5 min 10 s cooked.
fn lf_9() { "aaaa42ec00000107010500013b360000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000001090a0500013236000000000000000000000000000000000000000000000000000000000000000000000000000006000000000000000000000000000000010100000009ff00ff00000000003c00000045bb" }
// 20:07:25 back to 7.
fn lf_back_7() { "aaaa42ec00000109070a0001353100000000000000000000000000000000000000000000000000000000000000000000000000000600000000000000000000000000000001010000000aff00ff00000000003c00000000000107090a000133310000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000044bb" }
// 20:09:19 turned off.
fn lf_off() { "aaaa42ec00000107010b00013b300000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d1bb" }
// 20:30:26 left rear (좌측 위) lit at 1.
fn lr_lit_1() { "aaaa42ec000000000000000000000000000000000000000000010000000100000100000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c00000000000000000000000000000000000000000000000101010000013b3b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d4bb" }
// 20:32:28 right (우측) set to 2; turned off before it lit.
fn rf_set_2() { "aaaa42ec000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000000000000000000000000000020000000100000100000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000005dbb" }

// Second capture (20:58), the left rear burner at 3: 20:58:30 the owner pressed 원격제어 on the
// panel ([0] 0 -> 2; the LG cloud reported cooktopRemoteStart ENABLE).
fn lr_remote_start() { "aaaa42ec00000000000000000000000000000000000000000103010000013b3b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c0000000200000000000000000000000000000000000000010303000001393b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000abbb" }
// 20:58:40, after the app's power off (sent 20:58:38): every burner 0, remote start withdrawn.
fn app_power_off() { "aaaa42ec020000000000000000000000000000000000000001030c000001303b0000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000060000000000000000000000000000000101000000ffff00ff00000000003c000000d6bb" }

fn test_the_idle_cooktop() {
    let d = device();
    d.start();
    d.feed(idle());
    expect_props(d, #{
        available: "true", cooking: "false",
        lf: "false", lf_power_level: "0", lf_cooking_time: "0", lf_timer_remaining: "",
        rf: "false", rf_power_level: "0", lr: "false", lr_power_level: "0", remote_start: "false"
    });
    expect_eq(d.sent().len(), 0);
    expect_eq(d.script_error(), ());
}

fn test_the_left_front_session() {
    let d = device();
    d.start();
    d.feed(lf_set_7());
    expect_props(d, #{ cooking: "false", lf: "false", lf_power_level: "7", lf_timer_remaining: "60" });
    d.feed(lf_lit_7());
    expect_props(d, #{ cooking: "true", lf: "true", lf_power_level: "7", lf_cooking_time: "0",
                       lf_timer_remaining: "60", rf: "false", lr: "false" });
    d.feed(lf_9());
    expect_props(d, #{ lf: "true", lf_power_level: "9", lf_cooking_time: "5" });
    d.feed(lf_back_7());
    expect_props(d, #{ lf_power_level: "7", lf_cooking_time: "10" });
    d.feed(lf_off());
    expect_props(d, #{ cooking: "false", lf: "false", lf_power_level: "0", lf_cooking_time: "0", lf_timer_remaining: "" });
    expect_eq(d.sent().len(), 0);
}

fn test_the_other_burners_are_where_the_owner_said() {
    let d = device();
    d.start();
    d.feed(lr_lit_1());
    expect_props(d, #{ cooking: "true", lr: "true", lr_power_level: "1", lr_cooking_time: "0", lr_timer_remaining: "60",
                       lf: "false", rf: "false" });
    d.feed(rf_set_2());
    expect_props(d, #{ cooking: "false", rf: "false", rf_power_level: "2", rf_timer_remaining: "60", lr: "false" });
}

// lf_lit_7 with the left front state byte (current record, offset 2) changed to 3, the model
// file's LOCK (the checksum is not validated), which was never captured: the burner and cooking are unknown, not off.
fn test_an_unseen_burner_state_leaves_cooking_unknown() {
    let f = lf_lit_7();
    let at = 8 + (82 + 2) * 2;
    expect_eq(f.sub_string(at, 2), "01");
    let locked = f.sub_string(0, at) + "03" + f.sub_string(at + 2);
    let d = device();
    d.start();
    d.feed(f);
    d.feed(locked);
    expect_eq(d.script_error(), ());
    expect_props(d, #{ lf: "", cooking: "", lf_power_level: "7", lf_cooking_time: "0", rf: "false", lr: "false" });
}

fn test_a_reload_republishes_the_kept_record() {
    let d = device();
    d.start();
    d.feed(lf_lit_7());
    d.start();
    expect_props(d, #{ lf: "true", lf_power_level: "7" });
    expect_eq(d.sent().len(), 0);
}

fn test_every_burner_property_is_read_only() {
    let d = device();
    d.start();
    d.feed(lr_remote_start());
    d.set("lr_power_level", "1");
    expect(d.event("reject") != (), "read-only");
    expect_eq(d.sent().len(), 0);
}

fn test_remote_start_granted_at_the_panel() {
    let d = device();
    d.start();
    d.feed(lr_lit_1());
    expect_props(d, #{ remote_start: "false" });
    d.feed(lr_remote_start());
    expect_props(d, #{ remote_start: "true", lr: "true", lr_power_level: "3", cooking: "true" });
}

fn test_power_off_is_the_app_frame() {
    let d = device();
    d.start();
    d.feed(lr_remote_start());
    d.set("power_off", "");
    expect_eq(d.sent().len(), 1);
    expect_eq(hex_encode_upper(d.sent()[0]), "AA07F04400B0BB");
    expect_eq(hex_encode_upper(a::inner_of(d, 0)), "F04400");
    d.feed(app_power_off());
    expect_props(d, #{ remote_start: "false", lr: "false", lr_power_level: "0", cooking: "false" });
}

fn test_power_off_is_not_sent_without_remote_start() {
    let d = device();
    d.start();
    d.feed(lr_lit_1());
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
    d.feed(lr_remote_start());
    d.start();
    expect_props(d, #{ remote_start: "true" });
    d.drop_device();
    expect_props(d, #{ available: "false", remote_start: "" });
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
    // Reconnected: the kept record is not trusted for remote start until the cooktop reports.
    d.start();
    expect_props(d, #{ remote_start: "", lr: "true" });
    d.set("power_off", "");
    expect_eq(d.sent().len(), 0);
    d.feed(lr_remote_start());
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
    expect_eq(p.lf.label, "Left front burner");
    expect_eq(p.rf.label, "Right burner");
    expect_eq(p.lr.label, "Left rear burner");
    expect_eq(p.lf_timer_remaining.unit, "min");
    expect_eq(p.power_off.requires, "remote_start");
    expect_eq(p.lf_timer_remaining.label, "Left front burner timer remaining");
}
