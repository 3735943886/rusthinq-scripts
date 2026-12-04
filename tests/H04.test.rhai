import "runtime_test" as runtime;

// Tests of H04 (dishwasher). Frames and writes are real captures from one unit (2026-12-02,
// rusthinqctl capture) while the LG ThinQ app was used through rusthinq's LG bridge; the app's
// state is quoted with each.

// Rinsing in 1시간 (one_hour), 60 min, 15 min left, door closed; rinse aid 2, hardness 1.
fn rinsing() { "aa6232ec001802030001001200001000001000020149564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e001802030001001200000f00001000020149564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e40bb" }
// The app's "보관 중" after the cycle, the door opened by the unit; the LG cloud's night_dry.
fn storage() { "aa6232ec0018050500010012000001000012000201495e4000e2000a000d0d010500080103ce003e0103ce003e0103ce003e0018020700010012000001000012000201495e4000e2000a000d0d010500080103ce003e0103ce003e0103ce003e40bb" }
// On and idle, with the app's settings: remote control one time, rinse 2, hardness 1, sound,
// filter reminder, time display and auto dry on, wash complete light off, storage 4 h, interior
// light and time display bright.
fn idle() { "aa6232ec001801000001001200010000001000020149964000e2000a000d0d010500080103ce003e0103ce003e0103ce003e001801000001001200010000001000020149564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e65bb" }
// On and idle with remote control armed on the unit (record byte 15 0x02).
fn armed() { "aa6232ec00180100000100120001000000120002014b564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e00180100000100120001000000100002014b564000e2000a000d0d010500080103ce003e0103ce003e0103ce003ea3bb" }
// Washing in 1시간 with steam, started from the app: 02:02 (the app's time).
fn steaming() { "aa6232ec00180100000100120001000000100002014b564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e00180202000202120002020000108002014b564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e28bb" }
// Draining after the app cancelled it.
fn cancelling() { "aa6232ec00180202000202120002020000108002014b564000e2000a000d0d010500080103ce003e0103ce003e0103ce003e00180263000202000000010000100002014b544000e2000a000d0d010500080103ce003e0103ce003e0103ce003e85bb" }
// Five minutes after that: the unit drops from state 4 to 0, still off in the app.
fn off_later() { "aa6232ec001804000002020000020200005000020149944000e2000a000d0d010500080103ce003e0103ce003e0103ce003e001800000002020000020200005000020149944000e2000a000d0d010500080103ce003e0103ce003e0103ce003e83bb" }
// Just after the app turned the unit off ("전원 꺼짐").
fn off() { "aa6232ec001804000001000000010000001000020149544000e2000a000d0d010500080103ce003e0103ce003e0103ce003e081804000001000000010000001000020149544000e2000a000d0d010500080103ce003e0103ce003e0103ce003e83bb" }

fn idle_device() {
    let d = device();
    d.start();
    d.feed(idle());
    d
}

fn test_the_captured_cycle_matches_the_app() {
    let d = device();
    d.feed(rinsing());
    expect_props(d, #{
        available: "true", status: "running", process: "rinsing", course: "one_hour",
        initial_time: "60", remaining_time: "15", door: "false", rinse_level: "2", salt_level: "1"
    });
    expect_eq(d.script_error(), ());
}

fn test_phase_7_is_storage_dry() {
    let d = device();
    d.feed(storage());
    expect_props(d, #{ status: "running", process: "night_dry", door: "true" });
}

fn test_the_settings_are_read_as_the_app_showed_them() {
    expect_props(idle_device(), #{
        status: "ready", power: "true", remote_start_mode: "one_time", rinse_level: "2",
        salt_level: "1", sound: "true", filter_reminder: "true", wash_complete_light: "false",
        time_display: "true", auto_dry: "true", storage_time: "4h", interior_light: "bright",
        brightness: "high"
    });
}

// Each write is the app's, captured as it changed that one setting from the idle state.
fn test_each_setting_writes_what_the_app_writes() {
    let cases = [
        ["wash_complete_light", "true", "aa0ef02602017a6ae2000000c2bb"],
        ["time_display", "false", "aa0ef0260201626ae20000002abb"],
        ["filter_reminder", "false", "aa0ef02602017268e2000000d8bb"],
        ["auto_dry", "false", "aa0ef0260201526ae20000003abb"],
        ["sound", "false", "aa0ef0260201726a620000005abb"],
        ["brightness", "low", "aa0ef0260201726aa20000001abb"],
        ["interior_light", "dim", "aa0ef02602017266e2000000debb"],
        ["interior_light", "off", "aa0ef02602017262e2000000d2bb"],
        ["storage_time", "off", "aa0ef0260201726ac20000003abb"],
        ["storage_time", "1h", "aa0ef0260201726aca00000022bb"],
        ["storage_time", "3h", "aa0ef0260201726ada000000d2bb"],
        ["remote_start_mode", "permanent", "aa0ef026020172aae20000009abb"],
        ["remote_start_mode", "off", "aa0ef026020172eae20000005abb"],
        ["rinse_level", "4", "aa0ef0260401726ae2000000c4bb"],
        ["rinse_level", "0", "aa0ef0260001726ae2000000d8bb"],
        ["salt_level", "4", "aa0ef0260204726ae2000000c7bb"],
        ["salt_level", "0", "aa0ef0260200726ae2000000dbbb"],
    ];
    for w in cases {
        let d = idle_device();
        let n = d.sent().len();
        d.set(w[0], w[1]);
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode(d.sent()[n]), w[2]);
    }
}

fn test_a_write_back_to_the_same_value_is_the_idle_snapshot() {
    let d = idle_device();
    let n = d.sent().len();
    d.set("time_display", "true");
    expect_eq(hex_encode(d.sent()[n]), "aa0ef0260201726ae2000000dabb");
}

// Captured: the app powered the unit on from storage with F0 26 16.
// Writes in a row (an automation setting several at once) each keep the ones before them, even
// before the unit's next record: the second write must not turn the sound back on.
fn test_writes_in_a_row_keep_the_earlier_changes() {
    let d = idle_device();
    let n = d.sent().len();
    d.set("sound", "false");
    d.set("interior_light", "off");
    d.set("brightness", "low");
    d.set("wash_complete_light", "true");
    d.set("remote_start_mode", "permanent");
    d.set("rinse_level", "3");
    expect_eq(d.sent().len(), n + 6);
    expect_eq(hex_encode(d.sent()[n]), "aa0ef0260201726a620000005abb");
    let body = |i| hex_encode(d.sent()[n + i]).sub_string(4, 18);
    expect_eq(body.call(1), "f02602017262620000");
    expect_eq(body.call(2), "f02602017262220000");
    expect_eq(body.call(3), "f02602017a62220000");
    expect_eq(body.call(4), "f02602017aa2220000");
    expect_eq(body.call(5), "f02603017aa2220000");
}

// As H11: a setting the record carries outside what the app offers (rinse aid 9, remote mode 0)
// is not written back, so no write is built from it.
fn test_settings_out_of_range_block_writes() {
    let eb = "aa3432eb001801000002021200020200005080020149964000e2000a000d0d010500080103ce003e0103ce003e0103ce003e31bb";
    for swap in [["50800201", "50800901"], ["02014996", "02014916"]] {
        let frame = eb;
        frame.replace(swap[0], swap[1]);
        let d = device();
        d.start();
        d.feed(frame);
        let n = d.sent().len();
        d.set("sound", "false");
        expect_eq(d.sent().len(), n);
    }
}

fn test_power_on_writes_what_the_app_writes() {
    let d = idle_device();
    let n = d.sent().len();
    d.set("power", "true");
    expect_eq(hex_encode(d.sent()[n]), "aa07f0261688bb");
}

// Captured: the app turned the unit off with F0 26 12, and the unit reported state 4.
fn test_power_off_writes_what_the_app_writes() {
    let d = idle_device();
    let n = d.sent().len();
    d.set("power", "false");
    expect_eq(hex_encode(d.sent()[n]), "aa07f026128cbb");
}

fn test_the_off_record_reads_as_power_off() {
    let d = idle_device();
    d.feed(off());
    expect_props(d, #{ power: "false", remote_start_mode: "one_time", rinse_level: "2" });
    expect_eq(d.script_error(), ());
}

fn test_the_started_cycle_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(steaming());
    expect_props(d, #{ status: "running", process: "washing", course: "one_hour", steam: "true",
                       initial_time: "122", remaining_time: "122", remote_start: "true" });
    d.feed(cancelling());
    expect_props(d, #{ process: "cancelled", steam: "false" });
    expect_eq(d.script_error(), ());
}

// Captured: the app started 1시간 with steam once the unit had remote control armed.
fn test_start_writes_what_the_app_writes() {
    let d = device();
    d.start();
    d.feed(armed());
    d.set("target_course", "one_hour");
    d.set("target_steam", "true");
    let n = d.sent().len();
    d.set("start_course", "");
    expect_eq(d.sent().len(), n + 1);
    expect_eq(hex_encode(d.sent()[n]), "aa0df026101200008000003abb");
}

fn test_pause_resume_cancel_write_what_the_app_writes() {
    for w in [["pause", "aa07f026138fbb"], ["resume", "aa07f026148ebb"], ["cancel", "aa07f026118dbb"]] {
        let d = device();
        d.start();
        d.feed(steaming());
        let n = d.sent().len();
        d.set(w[0], "");
        expect_eq(hex_encode(d.sent()[n]), w[1]);
    }
}

// The app showed 64 % for the air filter while every record carried 64 in byte 17.
fn test_air_filter_life_is_read_as_the_app_showed_it() {
    expect_props(idle_device(), #{ fresh_air_filter: "64" });
}

// The app greys settings out unless the unit is on and idle; off, the unit also reports p16 0x02
// clear, so a write built then would clear it.
fn test_settings_are_refused_unless_on_and_idle() {
    for frame in [off(), steaming(), storage()] {
        let d = device();
        d.start();
        d.feed(frame);
        let n = d.sent().len();
        d.set("sound", "false");
        expect_eq(d.sent().len(), n);
    }
}

// Captured: on start the driver sends LG's status query and the idle unit answers with one EB
// record (remote control permanent, wash complete light on), so settings can be written at once;
// the write is the app's for those settings.
fn test_start_queries_status_so_settings_can_be_written() {
    let d = device();
    d.start();
    expect_eq(hex_encode(d.sent()[0]), "aa0ef0ed1121010000001800b5bb");
    d.feed("aa3432eb001801000002021200020200005080020149964000e2000a000d0d010500080103ce003e0103ce003e0103ce003e31bb");
    expect_props(d, #{ status: "ready", remote_start_mode: "permanent", wash_complete_light: "true" });
    let n = d.sent().len();
    d.set("time_display", "true");
    expect_eq(hex_encode(d.sent()[n]), "aa0ef02602017aaae200000082bb");
}

// Off, the record still carries the last course's times (2:02); neither is shown then.
fn test_off_is_power_off_in_both_states_and_hides_the_times() {
    for frame in [off(), off_later()] {
        let d = idle_device();
        expect_props(d, #{ remaining_time: "", initial_time: "60", delay_start_time: "0" });
        d.feed(frame);
        expect_props(d, #{ power: "false", remaining_time: "", initial_time: "", delay_start_time: "" });
    }
    let d = device();
    d.feed(off_later());
    expect_props(d, #{ status: "off", power: "false" });
}

fn test_remaining_time_shows_while_running_and_paused() {
    let d = device();
    d.feed(steaming());
    expect_props(d, #{ status: "running", remaining_time: "122", initial_time: "122" });
}

fn test_a_settings_write_waits_for_a_record() {
    let d = device();
    d.start();
    let n = d.sent().len();
    d.set("sound", "false");
    expect_eq(d.sent().len(), n);
}

fn test_bad_values_are_refused() {
    let d = idle_device();
    let n = d.sent().len();
    d.set("storage_time", "5h");
    d.set("interior_light", "max");
    d.set("rinse_level", "9");
    d.set("status", "off");
    expect_eq(d.sent().len(), n);
}

fn test_reconnect_restores_availability() {
    let d = idle_device();
    d.drop_device();
    expect_eq(d.property("available"), "false");
    d.start();
    d.feed(idle());
    expect_eq(d.property("available"), "true");
    expect_eq(d.script_error(), ());
}

// 2026-12-04, 22:25-22:26: 건조단독 chosen and started in the ThinQ app, stopped, then the drain
// stopped (F0 26 11 twice). The unit read it back as course 15.
fn dry_only_started() { "AA6232EC00180100000219120002190000508002015B964000E2000A000D0D010500080103CE003E0103CE003E0103CE003E001802040001000F0001000000500002016B964000E2000A000D0D010500080103CE003E0103CE003E0103CE003E8FBB" }
fn dry_only_idle() { "AA6232EC00180263000100000000010000500002014B944000E2000A000D0D010500080103CE003E0103CE003E0103CE003E001801000001000F0001000000500002016B964000E2000A000D0D010500080103CE003E0103CE003E0103CE003E34BB" }

fn test_dry_only_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(dry_only_started());
    expect_props(d, #{ status: "running", process: "drying", course: "dry_only", initial_time: "60" });
    d.feed(dry_only_idle());
    expect_props(d, #{ status: "ready", course: "dry_only" });
    expect_eq(d.script_error(), ());
}

fn test_dry_only_starts_as_the_app_starts_it() {
    let d = device();
    d.start();
    d.feed(armed());
    d.set("target_course", "dry_only");
    let n = d.sent().len();
    d.set("start_course", "");
    expect_eq(d.sent().len(), n + 1);
    expect_eq(hex_encode_upper(d.sent()[n]), "AA0DF026100F0000000200BBBB");
}

// 2026-12-04, 22:28:00: 상단 급속 (a downloaded course) started from the ThinQ app; the unit's
// answer to the status query reads downloaded course 1.
fn upper_express_running() { "AA3432EB0018020200001E0801001E0000500002014B964000E2010A00010D0105000A0103CE003E0103CE003E0103CE003E5EBB" }

fn test_upper_express_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(upper_express_running());
    expect_props(d, #{ status: "running", process: "washing", course: "upper_express", remaining_time: "30" });
    expect_eq(d.script_error(), ());
}

// 2026-12-04: 상단 급속 (22:27), 통살균 and 기름기 많은 식기 (22:36) and 냄비와 프라이팬 (22:39,
// after the app put it into its first slot) 젖병 케어 (22:43) 스팀 리프레시 (22:44, second slot) and eight more
// put into the third slot from ThinQ web (22:47-22:53) started from the ThinQ
// app; each frame is the app's own.
fn test_downloaded_courses_start_as_the_app_starts_them() {
    for c in [["machine_clean", "AA0DF026100B00008002003FBB"], ["upper_express", "AA0DF026100B00000020005DBB"],
              ["greasy_tableware", "AA0DF026100B000008410064BB"], ["pots_and_pans", "AA0DF026100B00008001003CBB"],
              ["baby_bottle", "AA0DF026100B0000000200BFBB"], ["steam_refresh", "AA0DF026100B0000802000DDBB"],
              ["glassware_and_wine_glasses", "AA0DF026100B000080580095BB"], ["grilled_meat", "AA0DF026100B000008410064BB"],
              ["dishes_with_baked_on_food", "AA0DF026100B000008410064BB"], ["fish_dishes", "AA0DF026100B0000804100FCBB"],
              ["delicate", "AA0DF026100B00000040007DBB"], ["rinse_only", "AA0DF026100B00000040007DBB"],
              ["plastic", "AA0DF026100B00000042007FBB"], ["personalized", "AA0DF026100B00000040007DBB"]] {
        let d = device();
        d.start();
        d.feed(armed());
        d.set("target_course", c[0]);
        d.set("target_steam", "true");
        let n = d.sent().len();
        d.set("start_course", "");
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode_upper(d.sent()[n]), c[1]);
    }
}

fn test_the_captured_downloaded_courses_can_be_staged() {
    let d = device();
    d.start();
    d.set("target_course", "greasy_tableware");
    expect_eq(d.event("reject"), ());
    expect_props(d, #{ target_course: "greasy_tableware" });
}

// 2026-12-04, 22:43:47: 젖병 케어 (downloaded 16) running after the app started it.
fn baby_bottle_running() { "AA6232EC001801000001380B0101380000500002016B964000E2100A001010010500080103CE003E0103CE003E0103CE003E001802020001380B0101380000500002016B964000E2100A001010010500080103CE003E0103CE003E0103CE003E62BB" }

fn test_baby_bottle_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(baby_bottle_running());
    expect_props(d, #{ status: "running", process: "washing", course: "baby_bottle", initial_time: "116" });
}

// 2026-12-04, 22:44:47: 스팀 리프레시 (downloaded 9) rinsing after the app started it.
fn steam_refresh_running() { "AA6232EC0018010000012C0701012C0000508002014B964000E2090A0009100905000A0103CE003E0103CE003E0103CE003E0018020300012C0701012C0000508002014B964000E2090A0009100905000A0103CE003E0103CE003E0103CE003EEDBB" }

fn test_steam_refresh_reads_as_the_app_showed_it() {
    let d = device();
    d.feed(steam_refresh_running());
    expect_props(d, #{ status: "running", process: "rinsing", course: "steam_refresh" });
}

// 2026-12-04, 22:52:48 and 22:53:33: 플라스틱 (downloaded 12) and 취향 맞춤 (downloaded 14) running.
fn plastic_running() { "AA6232EC001801000002210B0102210000500002016B964000E20C0A000C10090C000C0103CE003E0103CE003E0103CE003E001802020002210B0102210000500002016B964000E20C0A000C10090C000C0103CE003E0103CE003E0103CE003EA0BB" }
fn personalized_running() { "AA6232EC001801000001020B0101020000500002014B964000E20E0A000E10090E000C0103CE003E0103CE003E0103CE003E001802020001020B0101020000500002014B964000E20E0A000E10090E000C0103CE003E0103CE003E0103CE003E14BB" }

fn test_plastic_and_personalized_read_as_the_app_showed_them() {
    let d = device();
    d.feed(plastic_running());
    expect_props(d, #{ status: "running", course: "plastic" });
    d.feed(personalized_running());
    expect_props(d, #{ status: "running", course: "personalized" });
}
