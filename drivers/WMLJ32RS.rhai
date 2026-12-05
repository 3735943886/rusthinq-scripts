// LG combi oven WMLJ32RS: device -> IL driver.
//
// State frames are AA <len> 40 EB|EC ...: EB carries one 95-byte state record, EC the
// previous record followed by the current one (aabb_common::common_status_offset).
// The unit sends EC on every change while it is used and EB only now and then, so a
// driver that reads EB alone sees almost nothing of a cooking session.
//
// Record layout, decoded from a capture of 2026-11-06 lined up second by second with the
// LG cloud's own state for the same unit (preference -> preheating -> paused ->
// cooking -> paused -> initial; air fry at 180 then 185 C, 1:20 timer), and from a second
// unit (KR, firmware 20250115) captured 2026-12-04 through rusthinq's LG bridge while the
// ThinQ web app drove it:
//   [0]  oven state: 0 initial, 1 preheating, 2 cooking, 4 paused, 5 done, 7 preference
//        (setting up a cook), 10 ready to start (a cook sent from the app, waiting for the
//        start button). Other codes publish as unknown_<n> rather than a guessed name.
//   [3]  flags: 0x01 idle, 0x04 remote control on. The unit arms remote control from its
//        own panel; opening the door, pausing on the panel or switching it off there clears
//        it (2026-12-04: 05 idle and armed, 04 cooking armed, 00 paused, 01 idle unarmed).
//        A cancel sent from the app leaves it armed.
//   [5]  cook mode: RANGE 1, RANGE_STEAM 2, GRILL 3, OVEN 4, OVEN_STEAM 5, STEAM 6, DRY 7,
//        FERMENTATION 9, FERMENTATION_STEAM 10, AIRFRY 11, AIRSOUSVIDE 13, defrost 0x15
//        (each mode's start frame from the app read back here on 2026-12-04).
//   [8..9] big-endian set temperature.
//   [15..17] remaining h/m/s, [18..20] set cook time h/m/s. A microwave cook sent to the
//        unit leaves both at 0 until it is started at the panel.
//   [30] bit 0x20 set during the preheat phase (also while paused in it)
//   [37] high nibble display brightness / 10 %, low nibble alarm volume (0 mute, 1 low,
//        3 high); both followed each app write within a second.
//
// Commands, all captured from the ThinQ web app on 2026-12-04 with the unit's answer
// 40 00 <command> <status> (status 0 accepted, nonzero refused):
//   cook  F0 43 <op> 18 + 24 bytes: [0] mode, [3..4] big-endian temperature, [6] microwave
//         power / 100 W, [8] defrost weight / 10 g, [10..12] cook time h/m/s. op 0x20 sends
//         the cook to the unit, which waits for its start button (the app's "send to oven",
//         offered for microwave, steam microwave and defrost); op 0x25 starts it at once
//         (every other mode). On this unit remote control was armed for every accepted start;
//         the first unit's cloud cook reached ready_to_start with [3] 00, so the driver does
//         not require the bit and reports the unit's own refusal instead. Status 0x41 came back four
//         times for fermentation, steam fermentation and air sous vide (20:29-20:56); the same
//         frames were accepted a minute or two later, from the app and from this driver, so
//         what the unit refused them for is not known.
//   cancel F0 44 00 (refused with 0x40 once the cook was already done)
//   alarm volume F0 43 51 01 <0|1|3>, display brightness F0 43 52 01 <% / 10>
// The app's pause and resume exist only on the unit's panel. Sent from this driver through
// Home Assistant on 2026-12-04, matching the app byte for byte and followed by the unit:
// brightness 90/100, alarm volume low/high, a microwave cook sent and cancelled, a 10 s oven
// cook at 180 C started and cancelled; fermentation, steam fermentation and air sous vide
// (60 C) started and cancelled. The other modes' starts are the app's frames only.
//
// The staged cook (target_*) lives in driver state: a reload keeps it, a reconnect resets it
// to the defaults below, which `start` publishes so Home Assistant shows what a start sends.
// Each staged value `requires` a mode that takes it (no temperature for fermentation, no
// time for defrost, ...), so Home Assistant offers only the ones the chosen mode uses, and
// a mode change replaces a staged temperature or time the new mode cannot take with its app
// default.
//
// 40 3E <a16> <b16> comes at the end or cancel of a cook; b is the cook's energy in Wh (a
// 10 s oven cook: 5, an 18 s one: 9; a and b were equal in every capture; the frame ends with
// one more byte, 00: AA 0B 40 3E 00 05 00 05 00 68 BB). It comes once per cook, so the driver
// adds each cook's b into `energy`, a counter that covers this session only: it starts at 0
// after a reconnect, which Home Assistant counts as a reset.
//
// Not decoded: 40 72 (sent once at the end of a cook, 00 04 0A ...), 40 B2 (about once a
// second while idle), [26]/[27] (change while heating, meaning unknown), [62..81] (the app's
// recipe suggestions, written by the LG cloud with F0 43 32).
//
// The ranges are the app's pickers: microwave modes 300-1000 W in 100 W steps and up to 90
// minutes in 10 s steps; oven, air fry and steam oven 100-230 C in 5 C steps and up to 90
// minutes; grill and steam up to 90 minutes; dehydrate 40-90 C in 10 C steps, air sous vide 40-90 C, those two
// and both fermentations up to 9 h in 5-minute steps (no temperature for fermentation);
// defrost 0.2-1.2 kg in 0.1 kg steps (the unit works out the time).

import "aabb_common" as c;
import "table_common" as t;
import "il_common" as il;

fn rec_len() { 95 }

fn state_names() {
    #{ "0": "initial", "1": "preheating", "2": "cooking", "4": "paused", "5": "done",
       "7": "preference", "10": "ready_to_start" }
}

fn mode_names() {
    #{ "0": "none", "1": "microwave", "2": "steam_microwave", "3": "grill", "4": "oven",
       "5": "steam_oven", "6": "steam", "7": "dehydrate", "9": "ferment", "10": "steam_ferment",
       "11": "air_fry", "13": "air_sous_vide", "21": "defrost" }
}

fn volume_names() { #{ "0": "mute", "1": "low", "3": "high" } }

fn standby_names() { #{ "0": "in_use", "1": "standby" } }

// What each startable mode takes. temp: [min, max, step, app default] or (); time: [max s,
// step s, app default s] or (). The defaults are what the app's pickers open at (the oven
// family's 10 s is raised to 10 minutes).
fn modes() {
    let microwave = #{ op: 0x20, power: true, time: [5400, 10, 60] };
    let hot = #{ op: 0x25, temp: [100, 230, 5, 180], time: [5400, 10, 600] };
    let long = #{ op: 0x25, time: [32400, 300, 1800] };
    #{
        "1": microwave, "2": microwave, "21": #{ op: 0x20, weight: true },
        "3": #{ op: 0x25, time: [5400, 10, 1200] }, "6": #{ op: 0x25, time: [5400, 10, 600] },
        "4": hot, "5": hot, "11": hot,
        "7": #{ op: 0x25, temp: [40, 90, 10, 40], time: [32400, 300, 21600] },
        "13": #{ op: 0x25, temp: [40, 90, 1, 60], time: [32400, 300, 7200] },
        "9": long, "10": long
    }
}

// The startable modes (names, in code order) that take `key`: a staged value of that kind is
// offered in Home Assistant only while one of them is the mode to start.
fn modes_with(key) {
    let m = mode_names();
    startable().filter(|n| modes()[t::code(m, n).to_string()][key] != ())
}

fn in_range(v, lim) { v >= lim[0] && v <= lim[1] && (v - lim[0]) % lim[2] == 0 }

fn time_ok(s, lim) { s >= lim[1] && s <= lim[0] && s % lim[1] == 0 }

// A text property: a code the table lacks reads unknown_<n> rather than a guessed name.
fn name(table, v) { t::name(table, v) ?? ("unknown_" + v.to_string()) }

fn startable() {
    let m = mode_names();
    t::options(m).filter(|n| modes()[t::code(m, n).to_string()] != ())
}

fn labels() {
    #{ oven: "Oven", oven_state: "Oven state", cook_mode: "Cook mode",
       target_temperature: "Target temperature", remaining_time: "Remaining time",
       target_time: "Target time", preheat_phase: "Preheat phase", standby: "Standby",
       remote_control: "Remote control", energy: "Cook energy (this session)",
       brightness: "Display brightness", alarm_volume: "Alarm volume",
       target_cook_mode: "Cook mode to start", target_cook_temperature: "Temperature to start",
       target_cook_time: "Cook time to start", target_microwave_power: "Microwave power",
       target_defrost_weight: "Defrost weight", start_cook: "Start cook", cancel: "Cancel" }
}

// The ThinQ app's Korean names and labels (its language pack as the web app showed them on
// 2026-12-04), published by il_common; the driver keeps the canonical names.
fn shown_names(prop) {
    switch prop {
        "oven_state" => #{
            "initial": "대기", "preheating": "예열 중", "cooking": "요리 중", "paused": "일시 정지",
            "done": "요리 완료", "preference": "설정 중", "ready_to_start": "시작 대기"
        },
        "cook_mode" | "target_cook_mode" => #{
            "none": "없음", "microwave": "전자레인지", "steam_microwave": "스팀 전자레인지", "grill": "구이",
            "oven": "오븐", "steam_oven": "스팀 오븐", "steam": "스팀(찜)", "dehydrate": "식품건조",
            "ferment": "발효", "steam_ferment": "스팀 발효", "air_fry": "에어프라이", "air_sous_vide": "에어수비드",
            "defrost": "해동"
        },
        "alarm_volume" => #{
            "mute": "무음", "low": "작게", "high": "크게"
        },
        "standby" => #{
            "in_use": "사용 중", "standby": "대기"
        },
        _ => ()
    }
}

fn shown_labels() {
    #{
        "oven": "광파오븐", "oven_state": "상태", "cook_mode": "요리 모드", "target_temperature": "설정 온도",
        "remaining_time": "남은 시간", "target_time": "요리시간", "preheat_phase": "예열",
        "standby": "대기 상태", "remote_control": "원격제어", "energy": "전력 사용량",
        "brightness": "제품 화면 밝기", "alarm_volume": "제품 알림음 볼륨", "target_cook_mode": "시작할 요리 모드",
        "target_cook_temperature": "시작할 온도", "target_cook_time": "시작할 요리시간",
        "target_microwave_power": "출력", "target_defrost_weight": "해동 무게", "start_cook": "요리 시작",
        "cancel": "취소"
    }
}

fn descriptor(ctx) {
    let l = labels();
    let props = #{
        available: #{ type: "binary", role: "available" },
        oven_state: #{ type: "text", label: l.oven_state },
        cook_mode: #{ type: "text", label: l.cook_mode },
        target_temperature: #{ type: "number", class: "temperature", unit: "°C", label: l.target_temperature },
        remaining_time: #{ type: "number", class: "duration", unit: "s", label: l.remaining_time },
        target_time: #{ type: "number", class: "duration", unit: "s", label: l.target_time },
        preheat_phase: #{ type: "binary", label: l.preheat_phase },
        standby: #{ type: "text", category: "diagnostic", label: l.standby },
        remote_control: #{ type: "binary", label: l.remote_control },
        energy: #{ type: "number", class: "energy", series: "counter", unit: "Wh", label: l.energy },
        brightness: #{ type: "number", rw: true, min: 10, max: 100, step: 10, unit: "%",
                       category: "config", label: l.brightness },
        alarm_volume: #{ type: "select", rw: true, options: t::options(volume_names()),
                         category: "config", label: l.alarm_volume },
        target_cook_mode: #{ type: "select", rw: true, options: startable(), label: l.target_cook_mode },
        target_cook_temperature: #{ type: "number", rw: true, min: 40, max: 230, step: 1,
                                    unit: "°C", label: l.target_cook_temperature,
                                    requires: #{ prop: "target_cook_mode", "in": modes_with("temp") } },
        target_cook_time: #{ type: "number", rw: true, min: 10, max: 32400, step: 10,
                             unit: "s", label: l.target_cook_time,
                             requires: #{ prop: "target_cook_mode", "in": modes_with("time") } },
        target_microwave_power: #{ type: "number", rw: true, min: 300, max: 1000, step: 100,
                                   unit: "W", label: l.target_microwave_power,
                                   requires: #{ prop: "target_cook_mode", "in": modes_with("power") } },
        target_defrost_weight: #{ type: "number", rw: true, min: 0.2, max: 1.2, step: 0.1,
                                  unit: "kg", label: l.target_defrost_weight,
                                  requires: #{ prop: "target_cook_mode", "in": modes_with("weight") } },
        start_cook: #{ type: "trigger", label: l.start_cook },
        cancel: #{ type: "trigger", label: l.cancel }
    };
    json_stringify(#{ il: 0, kind: "oven", label: l.oven, vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn target_defaults() {
    #{ target_cook_mode: "oven", target_cook_temperature: "180", target_cook_time: "600",
       target_microwave_power: "1000", target_defrost_weight: "0.2" }
}

fn target(ctx, prop) {
    let v = ctx.state_get(prop);
    if v == () { target_defaults()[prop] } else { v }
}

// The unit sends a state record only when something changes (and once on connect), so a
// hot reload would leave every entity empty until the oven is next used. Each published
// value is kept in driver state and republished on start; nothing is sent.
fn start(ctx) {
    let keys = ctx.state_get("kept_keys");
    if keys != () {
        for k in keys.split(",") {
            if k == "" { continue; }
            let v = ctx.state_get("kept_" + k);
            if v != () { il::publish_property(ctx, k, v); }
        }
    }
    for k in target_defaults().keys() { il::publish_property(ctx, k, target(ctx, k)); }
}

fn pubp(ctx, prop, value) {
    il::publish_property(ctx, prop, value);
    ctx.state_set("kept_" + prop, value);
    let keys = ctx.state_get("kept_keys");
    if keys == () { keys = ""; }
    if !("," + keys + ",").contains("," + prop + ",") {
        ctx.state_set("kept_keys", if keys == "" { prop } else { keys + "," + prop });
    }
}

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn be16(r, i) { r[i] * 256 + r[i + 1] }

fn hms(r, i) { r[i] * 3600 + r[i + 1] * 60 + r[i + 2] }

fn publish_settings(ctx, v) {
    pubp(ctx, "brightness", ((v >> 4) * 10).to_string());
    let vol = t::name(volume_names(), v & 0x0f);
    if vol != () { pubp(ctx, "alarm_volume", vol); }
}

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let body = c::inner(data, 0x40);
    if body == () || body.len() < 2 { return; }
    if body[1] == 0x00 && body.len() == 4 && (body[2] == 0x43 || body[2] == 0x44) {
        if body[3] != 0 {
            let prop = ctx.state_get("last_command");
            if prop == () { prop = if body[2] == 0x44 { "cancel" } else { "start_cook" }; }
            il::publish_event(ctx, "reject", json_stringify(#{ prop: prop, code: "device_refused",
                reason: "the oven refused the command (status 0x" + hex_encode(blob(1, body[3])) + ")" }));
        }
        return;
    }
    // The body ends with one more byte, 00 (40 3E 00 05 00 05 00).
    if body[1] == 0x3e && body.len() >= 6 {
        let total = ctx.state_get("energy_total") ?? 0;
        total += be16(body, 4);
        ctx.state_set("energy_total", total);
        pubp(ctx, "energy", total.to_string());
        return;
    }
    let off = c::common_status_offset(body, rec_len());
    if off == () { return; }
    let r = body.extract(off, rec_len());
    ctx.state_set("settings", r[37]);
    il::publish_property(ctx, "available", "true");
    pubp(ctx, "oven_state", name(state_names(), r[0]));
    pubp(ctx, "standby", name(standby_names(), r[3] & 0x01));
    pubp(ctx, "remote_control", c::bit(r[3], 0x04));
    pubp(ctx, "cook_mode", name(mode_names(), r[5]));
    pubp(ctx, "target_temperature", be16(r, 8).to_string());
    pubp(ctx, "remaining_time", hms(r, 15).to_string());
    pubp(ctx, "target_time", hms(r, 18).to_string());
    pubp(ctx, "preheat_phase", if (r[30] & 0x20) != 0 { "true" } else { "false" });
    publish_settings(ctx, r[37]);
}

fn send(ctx, prop, bytes) {
    ctx.state_set("last_command", prop);
    let msg = [0xf0];
    msg += bytes;
    ctx.send_raw(aabb_wrap(msg));
}

fn write_setting(ctx, prop, sub, value) {
    let v = ctx.state_get("settings");
    if v == () { return c::reject(ctx, prop, "settings not reported yet"); }
    send(ctx, prop, [0x43, sub, 0x01, value]);
    // Keep the stored byte in step for a second write before the next record; nothing is
    // published until the unit's own record reports the change.
    v = if sub == 0x52 { (v & 0x0f) | (value << 4) } else { (v & 0xf0) | value };
    ctx.state_set("settings", v);
}

fn start_cook(ctx) {
    let mode_name = target(ctx, "target_cook_mode");
    let mode = t::code(mode_names(), mode_name);
    let spec = if mode == () { () } else { modes()[mode.to_string()] };
    if spec == () { return c::reject(ctx, "start_cook", "unknown cook mode " + mode_name); }
    let cmd = [];
    cmd.pad(24, 0);
    cmd[0] = mode;
    if spec.temp != () {
        let t = target(ctx, "target_cook_temperature").parse_float().to_int();
        let lim = spec.temp;
        if !in_range(t, lim) {
            return c::reject(ctx, "start_cook", mode_name + " takes " + lim[0] + "-" + lim[1]
                             + " C in steps of " + lim[2]);
        }
        cmd[3] = t / 256;
        cmd[4] = t % 256;
    }
    if spec.power == true {
        cmd[6] = target(ctx, "target_microwave_power").parse_float().to_int() / 100;
    }
    if spec.weight == true {
        cmd[8] = (target(ctx, "target_defrost_weight").parse_float() * 100.0 + 0.5).to_int();
    }
    if spec.time != () {
        let s = target(ctx, "target_cook_time").parse_float().to_int();
        let lim = spec.time;
        if !time_ok(s, lim) {
            return c::reject(ctx, "start_cook", mode_name + " takes up to " + lim[0]
                             + " s in steps of " + lim[1]);
        }
        cmd[10] = s / 3600;
        cmd[11] = (s / 60) % 60;
        cmd[12] = s % 60;
    }
    let msg = [0x43, spec.op, 0x18];
    msg += cmd;
    send(ctx, "start_cook", msg);
}

fn stage(ctx, prop, v) {
    ctx.state_set(prop, v);
    il::publish_property(ctx, prop, v);
}

// A staged temperature or time the new mode cannot take is set to that mode's app default,
// so a start after a mode change does not fail on a value Home Assistant no longer offers.
fn fit_to_mode(ctx, mode_name) {
    let spec = modes()[t::code(mode_names(), mode_name).to_string()];
    if spec == () { return; }
    if spec.temp != () && !in_range(target(ctx, "target_cook_temperature").parse_float().to_int(), spec.temp) {
        stage(ctx, "target_cook_temperature", spec.temp[3].to_string());
    }
    if spec.time != () && !time_ok(target(ctx, "target_cook_time").parse_float().to_int(), spec.time) {
        stage(ctx, "target_cook_time", spec.time[2].to_string());
    }
}

fn set_property(ctx, prop, value) {
    switch prop {
        "start_cook" => start_cook(ctx),
        "cancel" => send(ctx, "cancel", [0x44, 0x00]),
        "brightness" => write_setting(ctx, prop, 0x52, value.parse_float().to_int() / 10),
        "alarm_volume" => write_setting(ctx, prop, 0x51, t::code(volume_names(), value)),
        "target_cook_mode" | "target_cook_temperature" | "target_cook_time"
        | "target_microwave_power" | "target_defrost_weight" => {
            // il_common gives numbers as floats ("180.0"); keep whole ones whole.
            let n = c::to_number(value);
            let v = if n != () && n == n.floor() { n.to_int().to_string() } else { value };
            stage(ctx, prop, v);
            if prop == "target_cook_mode" { fit_to_mode(ctx, v); }
        }
        _ => c::reject(ctx, prop, "unknown or read-only property")
    }
}

// il_common validates against the descriptor and rejects invalid commands.
fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
