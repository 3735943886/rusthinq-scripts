// LG dishwasher H04 (KR, deviceType 204): device -> IL driver. Its 32 EC records carry the
// 0x18-byte status of H11 / H05 (dishwasher_common's shared offsets and H11's course table), but
// its settings differ from H11's. Everything below was found on one unit (2026-12-02) by changing
// each setting in the LG ThinQ app through rusthinq's LG bridge and capturing the app's write and
// the unit's next record with `rusthinqctl capture`.
//
// Record (payload offsets, as dishwasher_common):
//   1 phase: 7 after a cycle with storage dry ("보관 중" in the app; the LG cloud's night_dry,
//     where H11 reads cancelled)
//   11 0x40 wash complete light, 0x10 auto dry (H11's clean_reminder / auto_dry bits)
//   13 rinse aid level, 14 water hardness level
//   15 0x08 time display, (>> 6) carried into the write (H11's buzzer level)
//   16 (>> 6) remote control mode (1 one time, 2 permanent), 0x10 filter reminder, 0x04 and 0x02
//     carried into the write (0x04 is H11's end-of-cycle tone)
//   17 air filter life, 0..100 % (the app's "에어 필터" under 필터 잔여량, 64 on this unit; the
//     ThinQ model names FilterRemainPercent next to AirFilter, the filter reminder bit above)
//   19 0x80 sound, 0x40 time display brightness (1 high, 0 low), (>> 3) & 7 storage dry time
//     (0 off, 1..4 hours), 0x02 always set here
//   21 & 3 interior light (0 off, 1 dim, 2 bright), (>> 4) extra rinses
//
// Settings are one write of all of them, F0 26 <rinse> <hardness> <o1> <o2> <o3> 00 00 00:
//   o1 = p16 0x04 -> 0x40 | auto dry 0x20 | time display 0x10 | wash complete light 0x08 |
//        (p15 >> 6) << 1
//   o2 = remote mode << 6 | p16 0x02 -> 0x20 | interior light << 2 | filter reminder 0x02
//   o3 = record byte 19 with the settings replaced
// Captured: each switch both ways, interior light all three, time display brightness both ways,
// storage time off / C1 / C3 / C4, remote mode off (3) / one time / permanent, rinse aid and water
// hardness 0 / 2 / 4. A write is refused until a record has arrived, so the carried bits are
// never guessed, and unless the unit is on and idle (state 1), as the app greys them out
// otherwise: while off the unit reports p16 0x02 clear, so a write built then would clear it.
//
// Power is F0 26 16 (on) / F0 26 12 (off), as on H11; both captured from the app. Off, the unit
// reports state 4, then state 0 about five minutes later; the app shows both as off. Power on
// worked from state 4; from state 0 the unit did not answer F0 26 16 (whether the app can wake
// it then was not tried).
//
// Remote control is armed on the unit itself (record byte 15 0x02); until then the app shows the
// cycle options read-only. Captured from the app with it armed: start of 1시간 with steam,
// F0 26 10 12 00 00 80 00 00 (H11's start, steam in opt3 0x80, read back in record byte 12 0x80),
// then pause F0 26 13 (state 3), resume F0 26 14 and cancel F0 26 11 (phase 99 while it drains),
// H11's commands. The other cycle options (sanitize, extra rinse, hot air) were not captured, so
// the H11 bits for high temp / extra dry / extra rinse are kept unverified.
import "aabb_common" as c;
import "dishwasher_common" as w;
import "dishwasher_h11_common" as h;
import "table_common" as t;
import "il_common" as il;

// H11's courses plus 건조단독 (dry only, 15): chosen in the ThinQ app on 2026-12-04, started with
// F0 26 10 0F 00 00 00 02 00 (opt4 02, where the other captured starts carry 00) and read back
// as course 15 with phase 4 (drying) and a 1:00 time. This unit's app lists 자동, 강력, 일반,
// 건조단독, 조용 and 1시간; H11's express (8) and machine clean (9) are kept from its table.
fn courses() {
    let m = h::courses();
    m["15"] = "dry_only";
    m
}

// H11's downloaded courses plus 상단 급속 (upper express, 1), 스팀 리프레시 (steam refresh, 9),
// 플라스틱 (plastic, 12; H11's plastic wash is 15), 취향 맞춤 (personalized, 14) and 젖병 케어
// (baby bottle, 16), each read back with that code after the app put it into a slot and started
// it (2026-12-04). 상단 급속 was started with F0 26 10 0B 00 00 00 20 00 (course byte 8, 0:30):
// opt4 0x20, where H11's download cycle start sends 0x40; see download_starts().
fn downloads() {
    let m = h::downloads();
    m["1"] = "upper_express";
    m["9"] = "steam_refresh";
    m["12"] = "plastic";
    m["14"] = "personalized";
    m["16"] = "baby_bottle";
    m
}

// The app starts a downloaded course with course 0x0B and an opt3/opt4 pair, and the unit runs
// the installed downloaded course whose options are that pair; nothing else is sent before the
// start. Each course below was put into a slot from the ThinQ app (F0 25 03 00 <course byte>
// <code> 00 00 <opt3> <opt4> ...), started, stopped and its drain stopped (2026-12-04); every start
// carried the pair of its install and was read back with its code:
//   code  course                course byte  pair    the app's default options
//    1    상단 급속                  8         00 20
//    2    냄비와 프라이팬            14         80 01
//    3    유리 및 와인잔             18         80 58   스팀 on, 헹굼 3회
//    4    고기류 구이                 2         08 41   살균 on, 열풍 40
//    5    기름기 많은 식기           18         08 41
//    6    단단하게 눌어붙은 식기     14         08 41   살균 on, 열풍 40
//    7    생선 요리                   2         80 41   스팀 on, 열풍 40
//    8    섬세                       18         00 40   all off
//    9    스팀 리프레시               7         80 20
//   10    헹굼전용                    6         00 40   열풍 off
//   12    플라스틱                   11         00 42   열풍 60
//   13    통살균                      9         80 02
//   14    취향 맞춤                  11         00 40
//   16    젖병 케어                  11         00 02
// The pair is the course's options (opt3 0x80 스팀, 0x08 살균; opt4 bits 3-5 the extra rinses,
// bits 0-1 열풍 1 = 40, 2 = 60; 0x40 and 0x20 not decoded), not an identifier: 고기류 구이, 기름기
// 많은 식기 and 단단하게 눌어붙은 식기 share one, as do 섬세, 헹굼전용 and 취향 맞춤. A start therefore
// means the course only while it is installed and no other installed course has the same pair;
// with two such courses installed, which one the unit runs is not known. Each course is sent with
// the app's default pair; the staged options are not applied. H11's generic download cycle start
// (opt4 0x40) is kept as it was and is not verified on this unit.
fn download_starts() {
    #{ "1": [0x00, 0x20], "2": [0x80, 0x01], "3": [0x80, 0x58], "4": [0x08, 0x41], "5": [0x08, 0x41],
       "6": [0x08, 0x41], "7": [0x80, 0x41], "8": [0x00, 0x40], "9": [0x80, 0x20], "10": [0x00, 0x40],
       "12": [0x00, 0x42], "13": [0x80, 0x02], "14": [0x00, 0x40], "16": [0x00, 0x02] }
}

// The courses offered to start: the course table's, then the captured downloaded ones. 통살균 has
// the same name as H11's machine clean course (9), which this unit's app does not list; that name
// now starts the downloaded 통살균 as the app does.
fn startable_courses() {
    let o = t::options(courses()).filter(|n| n != "off");
    for k in download_starts().keys() {
        let n = t::name(downloads(), k.parse_int());
        if !o.contains(n) { o.push(n); }
    }
    o
}

fn remote_modes() { #{ "1": "one_time", "2": "permanent", "3": "off" } }
fn storage_times() { #{ "0": "off", "1": "1h", "2": "2h", "3": "3h", "4": "4h" } }
fn interior_lights() { #{ "0": "off", "1": "dim", "2": "bright" } }
fn brightness() { #{ "0": "low", "1": "high" } }

fn switches() {
    #{
        sound: "Sound",
        filter_reminder: "Filter reminder",
        wash_complete_light: "Wash complete light",
        time_display: "Time display",
        auto_dry: "Auto dry option"
    }
}

// The ThinQ app's Korean names and labels (the web app's language pack and settings screen,
// 2026-12-04), published by il_common; the driver and its modules keep the canonical names.
// The course table also names courses this unit reports once its dry-only and downloaded
// courses are read (12 is the app's 플라스틱; H11's plastic wash, 15, is not in this app).
fn shown_names(prop) {
    switch prop {
        "status" => #{
            "off": "전원 OFF", "ready": "대기 중", "running": "세척 중", "paused": "일시정지 중",
            "standby": "전원 OFF (꺼지는 중)", "finished": "코스 완료", "power_failed": "정전"
        },
        "process" => #{
            "none": "없음", "reserved": "예약 중", "washing": "세척 중", "rinsing": "헹굼 중", "drying": "건조 중",
            "finished": "코스 완료", "night_dry": "건조 보관 중", "cancelled": "취소 중"
        },
        "course" | "target_course" => #{
            "off": "꺼짐", "auto": "자동", "heavy_intensive": "강력", "normal_eco": "일반", "express": "급속",
            "machine_clean": "통살균", "download_cycle": "다운로드 코스", "silent_night": "조용",
            "one_hour": "1시간", "pots_and_pans": "냄비와 프라이팬", "glassware_and_wine_glasses": "유리 및 와인잔",
            "grilled_meat": "고기류 구이", "greasy_tableware": "기름기 많은 식기",
            "dishes_with_baked_on_food": "단단하게 눌어붙은 식기", "fish_dishes": "생선 요리", "delicate": "섬세",
            "rinse_only": "헹굼전용", "plastic_wash": "플라스틱 세척", "dry_only": "건조단독",
            "upper_express": "상단 급속", "steam_refresh": "스팀 리프레시", "plastic": "플라스틱",
            "personalized": "취향 맞춤", "baby_bottle": "젖병 케어"
        },
        "remote_start_mode" => #{
            "one_time": "1회 사용", "permanent": "계속 사용", "off": "사용 안 함"
        },
        "storage_time" => #{
            "off": "Off(꺼짐)", "1h": "C1(1시간)", "2h": "C2(2시간)", "3h": "C3(3시간)", "4h": "C4(4시간)"
        },
        "interior_light" => #{
            "off": "꺼짐", "dim": "어둡게", "bright": "밝게"
        },
        "brightness" => #{
            "low": "어둡게", "high": "밝게"
        },
        _ => ()
    }
}

fn shown_labels() {
    #{
        "status": "상태", "process": "진행 상태", "course": "코스", "remaining_time": "남은 시간",
        "door": "문 열림", "power": "전원", "initial_time": "코스 시간", "delay_start_time": "예약 시간",
        "extra_dry": "추가 건조", "high_temp": "고온", "extra_rinse": "추가 헹굼", "steam": "스팀",
        "fresh_air_filter": "에어 필터 잔여량", "remote_start": "원격제어", "pause": "일시정지",
        "resume": "다시 시작", "cancel": "취소", "start_course": "코스 시작", "target_course": "시작할 코스",
        "target_delay": "예약 (시간 뒤 시작)", "target_high_temp": "시작할 때 고온",
        "target_extra_dry": "시작할 때 추가 건조", "target_extra_rinse": "시작할 때 추가 헹굼",
        "target_steam": "시작할 때 스팀", "energy": "전력 사용량", "rinse_level": "린스 투입량",
        "salt_level": "제품 물 경도 레벨", "remote_start_mode": "원격제어 모드", "storage_time": "보관 시간",
        "interior_light": "제품 내부 밝기", "brightness": "제품 시간 표시창 밝기", "sound": "제품 소리",
        "filter_reminder": "필터 교체 알림", "wash_complete_light": "세척 완료 알림등",
        "time_display": "전면 시간 표시", "auto_dry": "건조 옵션 자동 설정"
    }
}

fn descriptor(ctx) {
    let course_options = t::options(courses());
    for n in t::options(downloads()) { if !course_options.contains(n) { course_options.push(n); } }
    let props = w::props(course_options);
    props += w::control_props(startable_courses());
    let level = #{ type: "number", rw: true, min: 0, max: 4, step: 1, category: "config" };
    let config = #{ type: "select", rw: true, category: "config" };
    props += #{
        power: #{ type: "binary", rw: true },
        initial_time: #{ type: "number", class: "duration", unit: "min", label: "Cycle time" },
        delay_start_time: #{ type: "number", class: "duration", unit: "min", label: "Delayed start" },
        extra_dry: #{ type: "binary" },
        fresh_air_filter: #{ type: "number", unit: "%", category: "diagnostic", label: "Air filter life" },
        steam: #{ type: "binary", label: "Steam" },
        target_steam: #{ type: "binary", rw: true, label: "Start with steam" },
        high_temp: #{ type: "binary" },
        extra_rinse: #{ type: "number", label: "Extra rinses" },
        rinse_level: level + #{ label: "Rinse aid level" },
        salt_level: level + #{ label: "Water hardness level" },
        remote_start_mode: config + #{ options: t::options(remote_modes()), label: "Remote control mode" },
        storage_time: config + #{ options: t::options(storage_times()), label: "Storage dry time" },
        interior_light: config + #{ options: t::options(interior_lights()), label: "Interior light" },
        brightness: config + #{ options: t::options(brightness()), label: "Time display brightness" },
        target_extra_rinse: #{ type: "number", rw: true, min: 0, max: 3, step: 1, label: "Start with extra rinses" }
    };
    let sw = switches();
    for k in sw.keys() { props[k] = #{ type: "binary", rw: true, category: "config", label: sw[k] }; }
    json_stringify(#{ il: 0, kind: "washer", class: "dishwasher", label: "Dishwasher", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

// The status query LG's cloud sends on connect: settings writes wait for a record, and an idle
// unit sends none of its own, so without it they would be refused after every reload.
fn start(ctx) {
    w::query(ctx);
    for pair in [["target_course", "auto"], ["target_delay", "0"], ["target_high_temp", "false"],
              ["target_extra_dry", "false"], ["target_extra_rinse", "0"],
              ["target_steam", "false"]] {
        il::publish_property(ctx, pair[0], w::target(ctx, pair[0], pair[1]));
    }
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

// The settings as codes, from the record bytes they are read from (`r`, keyed by offset).
fn settings(r) {
    #{
        rinse_level: r.p13, salt_level: r.p14,
        remote_start_mode: r.p16 >> 6,
        storage_time: (r.p19 >> 3) & 7,
        interior_light: r.p21 & 3,
        brightness: (r.p19 >> 6) & 1,
        sound: (r.p19 >> 7) & 1,
        filter_reminder: (r.p16 >> 4) & 1,
        wash_complete_light: (r.p11 >> 6) & 1,
        time_display: (r.p15 >> 3) & 1,
        auto_dry: (r.p11 >> 4) & 1
    }
}

fn on_data(ctx, data) {
    if w::energy(ctx, data) { return; }
    let p = w::payload(data, 46, 0x18);
    if p == () { return; }
    // Phase 7 is storage dry here, where the shared table reads cancelled: read it as the shared
    // night_dry (6) before publishing, so cancelled is never published for it.
    if p[1] == 7 { p[1] = 6; }
    // w::publish's lines, but the times only while they mean something: off, the record still
    // carries the last course's times (2:02 after 1시간 with steam), which the app does not show.
    let on = p[0] != 0 && p[0] != 4;
    il::publish_property(ctx, "available", "true");
    c::pub_name(ctx, "status", t::name(w::states(), p[0]));
    c::pub_name(ctx, "process", t::name(w::processes(), p[1]));
    if p[0] == 2 || p[0] == 3 {
        il::publish_property(ctx, "remaining_time", w::minutes(p, 7).to_string());
    } else {
        il::publish_absent(ctx, "remaining_time");
    }
    il::publish_property(ctx, "door", c::bit(p[11], 0x02));
    il::publish_property(ctx, "power", if on { "true" } else { "false" });
    let course = if p[20] != 0 { t::name(downloads(), p[20]) } else { t::name(courses(), p[5]) };
    c::pub_name(ctx, "course", course);
    if on { il::publish_property(ctx, "initial_time", w::minutes(p, 3).to_string()); }
    else { il::publish_absent(ctx, "initial_time"); }
    if on { il::publish_property(ctx, "delay_start_time", w::minutes(p, 9).to_string()); }
    else { il::publish_absent(ctx, "delay_start_time"); }
    il::publish_property(ctx, "extra_dry", c::bit(p[12], 0x04));
    il::publish_property(ctx, "high_temp", c::bit(p[12], 0x08));
    il::publish_property(ctx, "steam", c::bit(p[12], 0x80));
    if p[17] <= 100 { il::publish_property(ctx, "fresh_air_filter", p[17].to_string()); }
    il::publish_property(ctx, "remote_start", c::bit(p[15], 0x02));
    if p[21] >> 4 <= 3 { il::publish_property(ctx, "extra_rinse", (p[21] >> 4).to_string()); }

    // The bytes a settings write is built from, kept whole so the bits not decoded go back as read.
    let r = #{ p0: p[0], p11: p[11], p13: p[13], p14: p[14], p15: p[15], p16: p[16], p19: p[19], p21: p[21] };
    ctx.state_set("record", r);
    let s = settings(r);
    for k in ["rinse_level", "salt_level"] { if s[k] <= 4 { il::publish_property(ctx, k, s[k].to_string()); } }
    c::pub_name(ctx, "remote_start_mode", t::name(remote_modes(), s.remote_start_mode));
    c::pub_name(ctx, "storage_time", t::name(storage_times(), s.storage_time));
    c::pub_name(ctx, "interior_light", t::name(interior_lights(), s.interior_light));
    c::pub_name(ctx, "brightness", t::name(brightness(), s.brightness));
    for k in switches().keys() { il::publish_property(ctx, k, c::on_off(s[k])); }
}

fn write_settings(ctx, prop, code) {
    let r = ctx.state_get("record");
    if r == () { return c::reject(ctx, prop, "settings not reported yet"); }
    if r.p0 != 1 { return c::reject(ctx, prop, "settings change only while on and idle"); }
    let s = settings(r);
    // As H11: a code outside what the app offers is not sent back to the unit.
    if s.rinse_level > 4 || s.salt_level > 4 || s.remote_start_mode == 0 || s.storage_time > 4
       || s.interior_light > 2 {
        return c::reject(ctx, prop, "settings not reported yet");
    }
    s[prop] = code;
    let o1 = (if (r.p16 & 0x04) != 0 { 0x40 } else { 0 }) | (s.auto_dry << 5) | (s.time_display << 4)
           | (s.wash_complete_light << 3) | (((r.p15 >> 6) & 3) << 1);
    let o2 = (s.remote_start_mode << 6) | (if (r.p16 & 0x02) != 0 { 0x20 } else { 0 })
           | (s.interior_light << 2) | (s.filter_reminder << 1);
    let o3 = (r.p19 & 0x07) | (s.sound << 7) | (s.brightness << 6) | (s.storage_time << 3);
    w::command(ctx, [s.rinse_level, s.salt_level, o1, o2, o3, 0, 0, 0]);
    // Keep the record in step with what was sent, so a second write before the unit's next record
    // (an automation setting several at once) does not undo the first.
    r.p11 = (r.p11 & 0xaf) | (s.wash_complete_light << 6) | (s.auto_dry << 4);
    r.p13 = s.rinse_level;
    r.p14 = s.salt_level;
    r.p15 = (r.p15 & 0xf7) | (s.time_display << 3);
    r.p16 = (r.p16 & 0x2f) | (s.remote_start_mode << 6) | (s.filter_reminder << 4);
    r.p19 = o3;
    r.p21 = (r.p21 & 0xfc) | s.interior_light;
    ctx.state_set("record", r);
}

fn set_property(ctx, prop, value) {
    if w::control(ctx, prop) { return; }
    switch prop {
        "power" => w::command(ctx, [if c::to_bool(value) { 0x16 } else { 0x12 }]),
        "rinse_level" | "salt_level" => write_settings(ctx, prop, c::to_number(value).to_int()),
        "remote_start_mode" => write_settings(ctx, prop, t::code(remote_modes(), value)),
        "storage_time" => write_settings(ctx, prop, t::code(storage_times(), value)),
        "interior_light" => write_settings(ctx, prop, t::code(interior_lights(), value)),
        "brightness" => write_settings(ctx, prop, t::code(brightness(), value)),
        "sound" | "filter_reminder" | "wash_complete_light" | "time_display" | "auto_dry" =>
            write_settings(ctx, prop, if c::to_bool(value) { 1 } else { 0 }),
        "target_course" | "target_high_temp" | "target_extra_dry" | "target_steam" => w::set_target(ctx, prop, value),
        "target_delay" | "target_extra_rinse" => w::set_target(ctx, prop, c::to_number(value).to_int().to_string()),
        "start_course" => {
            let name = w::target(ctx, "target_course", "auto");
            for k in download_starts().keys() {
                if t::name(downloads(), k.parse_int()) == name {
                    let b = download_starts()[k];
                    return w::start_course(ctx, 0x0b, b[0], b[1]);
                }
            }
            let course = t::code(courses(), name);
            let opt3 = w::opt(ctx, "target_steam", 0x80) | w::opt(ctx, "target_high_temp", 0x08)
                     | w::opt(ctx, "target_extra_dry", 0x04);
            let opt4 = w::target(ctx, "target_extra_rinse", "0").parse_int() << 3;
            // Download cycle carries 0x40 (H11), dry only 0x02 (the app's start of it).
            let extra = switch course { 0x0b => 0x40, 0x0f => 0x02, _ => 0 };
            w::start_course(ctx, course, opt3, opt4 | extra);
        }
        _ => c::reject(ctx, prop, "unknown or read-only property")
    }
}

// il_common validates against the descriptor and rejects invalid commands.
fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
