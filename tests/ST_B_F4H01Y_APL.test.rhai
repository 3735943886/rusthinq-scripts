import "runtime_test" as runtime;

// Tests of ST_B_F4H01Y_APL from one unit (2026-12-03, rusthinqctl capture): its frames carry
// 46-byte records. standby() is its first state frame, read against the LG cloud's report;
// keep_on() and keep_off() are its answers to 마지막 코스 기억 set on in the ThinQ app and then
// off from this driver (previous and current record).

fn standby() { "aaff310a0040000056000100eb002e000001000100010000000000000000002800000000000000000165420000040701000016000600320000000000007f9dbb" }
fn keep_on() { "aaff310a006e00008d000100ec005c000001000100010000000000000000002800000000000000000165420000040701000016000600320000000000000000010001000100000000000000000028000000000000000001654200000407010001160006003200000000000022adbb" }
fn keep_off() { "aaff310a006e000091000100ec005c00000100010001000000000000000000280000000000000000016542000004070100011600060032000000000000000001000100010000000000000000002800000000000000000165420000040701000016000600320000000000007cefbb" }

fn test_the_standby_frame_reads_as_the_lg_cloud_reported() {
    let d = device();
    d.start();
    d.feed(standby());
    expect_props(d, #{ status: "대기 중", power: "true", previous_status: "꺼짐", course: "없음",
        error: "false", remaining_time: "1", initial_time: "1", remote_start: "true",
        remote_maintain: "true", child_lock: "false", night_dry: "false", buzzer: "매우 크게",
        end_melody: "비발디 겨울", keep_last_course: "false", smart_care_finedust: "false",
        smart_care_humidity: "false", smart_care_nightcare: "false", night_care_start: "22:00",
        night_care_end: "06:00", tcl_count: "50", download_course: "두꺼운 패딩 건조" });
    expect_eq(d.script_error(), ());
}

fn test_keep_last_course_is_written_and_read_back_as_the_app_did() {
    let d = device();
    d.start();
    d.feed(standby());
    d.feed(keep_on());
    expect_eq(d.property("keep_last_course"), "true");
    let n = d.sent().len();
    d.set("keep_last_course", "false");
    expect_eq(hex_encode(d.sent()[n]).to_upper(), "AA0AF02413010900B0BB");
    d.feed(keep_off());
    expect_eq(d.property("keep_last_course"), "false");
    d.set("keep_last_course", "true");
    expect_eq(hex_encode(d.sent()[n + 1]).to_upper(), "AA0AF02413010901B3BB");
    expect_eq(d.script_error(), ());
}

// A frame whose length disagrees with its header is ignored.
fn test_a_frame_whose_length_disagrees_with_its_header_is_ignored() {
    let d = device();
    d.start();
    let f = hex_decode(standby());
    f.remove(20);
    d.feed(f);
    expect_eq(d.property("status"), "");   // still absent, as the new session left it
}

// 스타일링 표준 started from the ThinQ app (its frame is the driver's), then paused and resumed
// from this driver; each answer as the unit sent it (2026-12-03), the app showing the same.
fn started() { "aaff310a006e0000fa000100ec005c0000010001000100000000000000000028000000000000000001654200000407010000160006003200000000000000003200230023010001000000000000280000000000000000016542000004070100001600060032000000000000181dbb" }
fn paused() { "aaff310a006e000113000100ec005c0000320023002301000100000000000028000000000000000001654200000407010000160006003200000000000000000300230023010032000000000000280000000c00000000016542000004070100001600060032000000000000ca38bb" }
fn resumed() { "aaff310a006e00011c000100ec005c00000300230023010032000000000000280000000c0000000001654200000407010000160006003200000000000000003200230023010003000000000000280000000c00000000016542000004070100001600060032000000000000162fbb" }

fn test_a_course_starts_pauses_and_resumes_as_the_app_and_unit_did() {
    let d = device();
    d.start();
    d.feed(standby());
    let n = d.sent().len();
    d.set("course_select", "표준(스타일링)");
    d.set("start_course", "true");
    expect_eq(hex_encode(d.sent()[d.sent().len() - 1]).to_upper(),
        "AA34F02601010004000000000002645A00000005005A05B45A01B4001AB40000000000000000000000000000000000000000FABB");
    d.feed(started());
    expect_props(d, #{ status: "스팀 준비 중", course: "표준(스타일링)", remaining_time: "35",
        initial_time: "35", previous_status: "대기 중" });
    n = d.sent().len();
    d.set("pause_course", "true");
    expect_eq(hex_encode(d.sent()[n]).to_upper(), "AA09F02404010099BB");
    d.feed(paused());
    expect_props(d, #{ status: "일시정지", previous_status: "스팀 준비 중", remaining_time: "35" });
    n = d.sent().len();
    d.set("resume_course", "true");
    expect_eq(hex_encode(d.sent()[n]).to_upper(),
        "AA33F026010000000000000000000000000000000000000000000000000000000000000000000000000000000000000000A1BB");
    d.feed(resumed());
    expect_props(d, #{ status: "스팀 준비 중", previous_status: "일시정지" });
    expect_eq(d.script_error(), ());
}

// 31 3E, 15 and 30 minutes into 스타일링 표준 (2026-12-03): Wh of the last 15 minutes and of the
// course so far, the same pairs the LG cloud reported (211/211, then 71/282). Acked, so the unit
// stops repeating it.
fn test_the_power_report_gives_course_energy_and_average_power() {
    let d = device();
    d.start();
    d.feed(standby());
    let n = d.clips().len();
    d.feed("aa0b313e00d300d3019ebb");
    expect_eq(d.property("energy"), "211");
    expect_eq(d.property("average_power"), "844");
    expect_eq(d.clips().len(), n + 1);
    expect_eq(d.clips()[n].cmd, "ack");
    expect_eq(d.clips()[n].data.sub_string(0, 12), "AA08F0003E04");
    d.feed("aa0b313e0047011a02ddbb");
    expect_eq(d.property("energy"), "282");
    expect_eq(d.property("average_power"), "284");
    expect_eq(d.script_error(), ());
}

// The end of 스타일링 표준 (2026-12-03): the unit reports course_complete, then sends block 0A E2,
// which holds the course's start (state 50, 35 minutes); it is not the current state.
fn test_the_course_log_block_after_a_course_is_not_read_as_its_state() {
    let d = device();
    d.start();
    d.feed("aaff310a006e00045d000100ec005c00000400010023010038000000000000280000015b0000000001654200000407010000160006003300000000000000003b00010023010004000000000000280000015b000000000165420000040701000016000600330000000000006accbb");
    expect_eq(d.property("status"), "코스 완료");
    d.feed("aaff310a004000046800010ae2002e00003200230023010001000000000000280000015b000000000165420000040701000016000600320000000000004d41bb");
    expect_eq(d.property("status"), "코스 완료");
    expect_eq(d.property("remaining_time"), "1");
    expect_eq(d.script_error(), ());
}

// 스타일링 표준 started from the ThinQ app with 보관 on (2026-12-03): the start frame differs only
// in [5] (06 instead of 04), and the unit's record has [16] bit 0x02 set.
fn test_night_dry_on_start_sends_the_apps_start_frame_with_storage() {
    let d = device();
    d.start();
    d.feed(standby());
    expect_eq(d.property("night_dry_on_start"), "false");
    d.set("night_dry_on_start", "true");
    expect_eq(d.property("night_dry_on_start"), "true");
    d.set("course_select", "표준(스타일링)");
    let n = d.sent().len();
    d.set("start_course", "");
    expect_eq(hex_encode(d.sent()[n]).to_upper(),
        "AA34F02601010006000000000002645A00000005005A05B45A01B4001AB40000000000000000000000000000000000000000E4BB");
    d.feed("aaff310a006e000490000100ec005c00003b00010023010004000000000000280000015b000000000165420000040701000016000600330000000000000000320023002301003b0000000000002a0000015c00000000016542000004070100001600060033000000000000d415bb");
    expect_eq(d.property("night_dry"), "true");
    expect_eq(d.property("status"), "스팀 준비 중");
    d.set("night_dry_on_start", "false");
    d.set("start_course", "");
    expect_eq(hex_encode(d.sent()[n + 1]).to_upper(),
        "AA34F02601010004000000000002645A00000005005A05B45A01B4001AB40000000000000000000000000000000000000000FABB");
    expect_eq(d.script_error(), ());
}

// 스팀건조 is course 40 in this model's LG model file; its start frame is built from that file's
// defaults, as every captured course's is. The E4 does not offer it.
fn test_steam_dry_is_course_40_on_the_f4() {
    let d = device();
    d.start();
    d.feed(standby());
    expect_eq(runtime::descriptor(d).props.course_select.options.contains("스팀건조"), true);
    d.set("course_select", "스팀건조");
    let n = d.sent().len();
    d.set("start_course", "");
    expect_eq(hex_encode(d.sent()[n]).sub_string(0, 32).to_upper(), "AA34F02628010004000000000082" + "0000");
    expect_eq(d.script_error(), ());
}

// 31 72 pushes as the unit sent them (2026-12-03): course end, course end with 보관 (the app said
// the course had ended and storage was running), the door opened mid-course (error, then remote
// start off), switched on at the unit. Each is acked; an unknown code is not published.
fn test_pushes_are_notification_events() {
    let d = device();
    d.start();
    d.feed(standby());
    expect_eq(runtime::descriptor(d).props.notification.type, "event");
    d.feed("aa09317200000003bb");
    expect_eq(d.event("notification"), "코스 완료");
    d.feed("aa09317200010002bb");
    expect_eq(d.event("notification"), "코스 완료, 보관 실행 중");
    d.feed("aa0c317200640300000095bb");
    expect_eq(d.event("notification"), "오류");
    d.feed("aa09317200c8004bbb");
    expect_eq(d.event("notification"), "원격 시작 꺼짐");
    let n = d.clips().len();
    d.feed("aa09317200c9004abb");
    expect_eq(d.event("notification"), "원격 시작 켜짐");
    expect_eq(d.clips()[n].data, "AA08F00072044DBB");
    expect_eq(d.property("status"), "대기 중");
    expect_eq(d.script_error(), ());
}

// The option is local, so what is shown is what start_course sends, also when it is set while the
// unit is off or before its first state frame.
fn test_night_dry_on_start_is_shown_as_it_will_be_sent() {
    for off in [true, false] {
        let d = device();
        d.start();
        if off { d.feed(standby()); d.set("power", "false"); }
        d.set("night_dry_on_start", "true");
        expect_eq(d.property("night_dry_on_start"), "true");
        d.feed(standby());
        expect_eq(d.property("night_dry_on_start"), "true");
        let n = d.sent().len();
        d.set("start_course", "");
        expect_eq(hex_encode(d.sent()[n]).sub_string(0, 16), "aa34f02601010006");
    }
}

fn test_average_power_is_cleared_when_idle_or_switched_off() {
    let d = device();
    d.start();
    d.feed("aa0b313e00d300d3019ebb");
    expect_eq(d.property("average_power"), "844");
    d.feed(standby());
    expect_props(d, #{ average_power: "", energy: "211" });
    d.feed("aa0b313e00d300d3019ebb");
    d.set("power", "false");
    expect_props(d, #{ average_power: "", energy: "211" });
}

// The broker may still hold values an earlier driver version published under their canonical
// names. A new session clears every property with shown names (the styler asks for no record on
// start); the idle record restores what it reports, and does not name a course to start, so
// course_select stays absent until chosen.
fn test_a_new_session_clears_the_values_it_does_not_hold() {
    let d = device();
    d.start();
    for prop in ["course_select", "status", "previous_status", "course", "smart_course", "error_message", "buzzer"] {
        expect_eq(d.published("rusthinq/test-device/" + prop), "");
    }
    d.feed(standby());
    expect_eq(d.property("course_select"), "");
}

// A reload keeps the session's state, and with it the choice.
fn test_a_reload_keeps_the_chosen_course() {
    let d = device();
    d.start();
    d.feed(standby());
    d.set("course_select", "급속");
    d.start();
    expect_eq(d.property("course_select"), "급속");
}
