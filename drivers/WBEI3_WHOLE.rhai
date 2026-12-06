// LG induction cooktop WBEI3_WHOLE (KR, "Aries Hybrid2_VER9" in its model file, three
// burners): device -> IL driver. It reads every burner; once remote start is granted at the panel
// it can, as the ThinQ app can, lower a lit burner's power level or timer, or switch the whole
// cooktop off. Written from one unit's captures (2026-12-05, rusthinqctl capture, LG bridge on,
// the later ones with --cloud) while its owner used each burner and said which.
//
// Class 0x42 status: 42 EC carries the previous record and then the current one, 82 bytes
// each. The model file lists 66 Monitoring fields, so its order does not give the offsets;
// these were read from the capture. Burner blocks are 9 bytes, as on WBEI3ANHL:
//   offset 2 left front (the owner's 좌측 아래: power 7, then 9, then 7, off at 20:09),
//   offset 11 right (우측 화구: power 2, turned off before it lit),
//   offset 20 left rear (좌측 위: power 1).
// Within a block:
//   +0 state: 1 while the burner cooked, 0 before it lit and after it was turned off; the model
//      file's cooktopState enum is INIT, COOKING_IN_PROGRESS, PAUSED, LOCK, so 0 / 1 are the
//      first two (2 and 3 were never seen and are not published);
//   +1 power level, set on the panel before the burner lit (the model file: 0-10);
//   +2/+3/+4 cooking time, seconds / minutes / hours (counted up while lit);
//   +5 timer on the panel's display: with two burners lit only one has 1 (21:29), so it is not
//      read;
//   +6/+7/+8 the burner timer's remaining seconds / minutes / hours, zero while the burner is
//      off: every burner started a 1-hour countdown (from 1:00:00) although the owner set no
//      timer, matching the model file's cooktopTimerDefault (60 in the unit's cloud snapshot;
//      the app's 타이머 기본값). When it runs out the burner goes off: lowered to 1 minute at
//      21:23:39, the left rear burner went to state 0 at 21:24:43.
// While nobody watches in the app the unit reports about once a minute (at :00 and :01 of each
// counted minute), so both times are published in whole minutes: cooking time rounded down, timer
// remaining rounded up (as a countdown display shows it).
// [0] is the model file's WiFiAccess bitset. The LG cloud's reports beside the second capture
// (20:58) name its bits: 0x02 cooktopRemoteStart (0 -> 2 when the owner pressed 원격제어 on the
// panel with the left rear burner lit, back to 0 when the cooktop went off), 0x01
// cooktopFotaEnable, 0x04 cooktopRecipeDownEnable (5 while idle, cleared while cooking). Only
// 0x02 is published, as remote_start.
// Not published: [69], which alternated 9 / 10 only while the left front burner was at power 9
// (meaning unknown).
//
// Commands (the ThinQ app's, byte for byte, sent only after remote start was granted):
//   F0 44 00   switch the whole cooktop off (20:58:38): every burner went to state 0, acked
//              42 00 44 00.
//   F0 43 20 08 <burner> <level> <hours> <minutes> 00 00 00 00   the model file's setCookStart
//              (controlSelectedBurner, controlPowerLevel, controlTimerHour / Min): burner 00 left
//              rear (21:21), 01 left front, 05 right (21:29), the ids WBEY3GT uses for the same
//              layout. Acked 42 00 43 00. The app sent it to lower the power level one step at a
//              time (7 -> 6 ... -> 1) with the timer's whole minutes left (59, 58, ...), and to
//              lower the timer (30, 20, 1 minutes) with the current level; level 0 with 0:00
//              switched that burner off. The app only lowers ("화력과 타이머는 제품에 설정된 값보다
//              낮게 조절이 가능합니다") and cannot light a burner ("화구 전원은 제품에서만 켤 수
//              있어요"), so neither does this driver.

import "aabb_common" as c;
import "il_common" as il;

fn record_len() { 82 }
fn max_power_level() { 10 }
// How long a write waits for a record that shows it (the unit acked and reported within 2 s).
fn pending_ms() { 10000 }
// Marks state written by a driver that holds power_off until it shows (see start).
fn writes_version() { 1 }
fn max_timer_minutes() { 11 * 60 + 59 }
fn cooking_state() { 1 }

fn burners() {
    [
        #{ key: "left_front", offset: 2, id: 0x01, label: "Left front burner" },
        #{ key: "right", offset: 11, id: 0x05, label: "Right burner" },
        #{ key: "left_rear", offset: 20, id: 0x00, label: "Left rear burner" }
    ]
}

fn descriptor(ctx) {
    let props = #{
        available: #{ type: "binary", role: "available" },
        cooking: #{ type: "binary", class: "heat" },
        remote_start: #{ type: "binary", category: "diagnostic", label: "Remote start granted at the panel" },
        power_off: #{ type: "trigger", label: "Switch the cooktop off", requires: "remote_start" }
    };
    for b in burners() {
        props[b.key] = #{ type: "binary", group: b.key, label: b.label };
        props[b.key + "_power_level"] = #{ type: "number", series: "gauge", group: b.key, label: b.label + " power level" };
        props[b.key + "_cooking_time"] = #{ type: "number", class: "duration", unit: "min", group: b.key,
                                            label: b.label + " cooking time" };
        props[b.key + "_timer_remaining"] = #{ type: "number", class: "duration", unit: "min", group: b.key,
                                               label: b.label + " timer remaining" };
        // The readings above stay readable without remote start; these two write, and carry the
        // same values.
        props[b.key + "_set_power_level"] = #{ type: "number", group: b.key, rw: true, min: 0,
                                               max: max_power_level(), step: 1, requires: "remote_start",
                                               label: b.label + " set power level" };
        props[b.key + "_set_timer"] = #{ type: "number", class: "duration", unit: "min", group: b.key, rw: true,
                                         min: 1, max: max_timer_minutes(), step: 1, requires: "remote_start",
                                         label: b.label + " set timer" };
    }
    json_stringify(#{ il: 0, kind: "cooktop", label: "Cooktop", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

// The host calls this before start. Without a record from this session (none kept, or kept from
// before a drop) remote_start is cleared first, so a retained true from before never shows next
// to available=true.
// Holds are armed before anything is published: the host applies a callback's outputs in order
// and stops at the first that fails, and a hold without its timeout would never lift while a
// burner stays lit.
fn publish_config(ctx) {
    arm_holds(ctx);
    if !remote_trusted(ctx) { forget_remote_start(ctx); }
    il::publish_il(ctx, descriptor(ctx));
}

fn remote_trusted(ctx) { ctx.state_get("last_record") != () && ctx.state_get("dropped") != true }

// The cooktop reports on change; a reload re-decodes the kept record and sends nothing. A
// remote_start from before a drop could enable power_off in HA although the panel may have
// withdrawn it meanwhile, so a record kept from before a drop is replayed without it; it stays
// absent until the cooktop reports.
// A reload keeps state but may drop the timers an interrupted callback set (rusthinq
// docs/0.2-operations.md), so writes in flight stay held with their timeout armed again, and
// no record counts as current until the next one arrives.
fn start(ctx) {
    arm_holds(ctx);
    for b in burners() {
        ctx.state_set("fresh_" + b.key, false);
        ctx.cancel_timer("fresh_" + b.key);
    }
    let kept = ctx.state_get("last_record");
    if kept != () { publish_record(ctx, hex_decode(kept)); }
}

// The driver before writes_version() 1 sent power_off without a hold. A record it kept may sit
// right after such a power_off, so the first start over its state holds burner writes as if a
// power_off were in flight; ordinary reloads keep only the holds they recorded. Arming again
// (publish_config, then start) only restarts the timeouts.
fn arm_holds(ctx) {
    if ctx.state_get("writes_version") != writes_version() {
        if ctx.state_get("last_record") != () { ctx.state_set("pending_all", true); }
        ctx.state_set("writes_version", writes_version());
    }
    if ctx.state_get("pending_all") != () { ctx.set_timer("pending_all", pending_ms()); }
    for b in burners() {
        if ctx.state_get("pending_" + b.key) != () { ctx.set_timer("pending_" + b.key, pending_ms()); }
    }
}

fn on_drop(ctx) {
    il::publish_property(ctx, "available", "false");
    ctx.state_set("dropped", true);
    forget_remote_start(ctx);
}

fn forget_remote_start(ctx) {
    ctx.state_set("remote", false);
    il::publish_absent(ctx, "remote_start");
}

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let inner = c::inner(data, 0x42);
    let o = c::common_status_offset(inner, record_len());
    if o == () { return; }
    let r = inner.extract(o, record_len());
    ctx.state_set("last_record", hex_encode_upper(r));
    ctx.state_set("dropped", false);
    track_writes(ctx, r);
    publish_record(ctx, r);
}

// Writes restate the burner's level and timer from the last record, so they are only sent from
// a record that is still current:
// - after a write, nothing more is sent for that burner (for power_off, for any burner) until a
//   record shows it applied, or pending_ms() passes, after which only a newer record counts;
// - the timer's whole minutes are only as current as the record's seconds: a record at m:ss
//   stays good for ss seconds (one is kept as margin), then the whole minutes would be one too
//   many, so writes wait for the next record. Lowering to level 0 restates no time and is not
//   held back by this.
fn track_writes(ctx, r) {
    if ctx.state_get("pending_all") != () {
        for b in burners() { if !is_off(r, b.offset) { return; } }
        ctx.state_remove("pending_all");
        ctx.cancel_timer("pending_all");
    }
    for b in burners() {
        let o = b.offset;
        let pending = ctx.state_get("pending_" + b.key);
        if pending != () {
            let applied = if pending.level == 0 { is_off(r, o) }
                          else { r[o + 1] == pending.level && seconds_left(r, o) <= pending.minutes * 60 };
            if !applied { continue; }
            ctx.state_remove("pending_" + b.key);
            ctx.cancel_timer("pending_" + b.key);
        }
        let secs = r[o + 6];
        if r[o] == cooking_state() && secs >= 2 {
            ctx.state_set("fresh_" + b.key, true);
            ctx.set_timer("fresh_" + b.key, (secs - 1) * 1000);
        } else {
            ctx.state_set("fresh_" + b.key, false);
            ctx.cancel_timer("fresh_" + b.key);
        }
    }
}

// Off as requested: not lit and no level selected (a level is selected before a burner lights,
// lf_set_7), not merely not lit or in a state never seen.
fn is_off(r, o) { r[o] == 0 && r[o + 1] == 0 }

fn seconds_left(r, o) { r[o + 8] * 3600 + r[o + 7] * 60 + r[o + 6] }

fn on_timer(ctx, name) {
    // A write the unit never showed, or a record whose whole minutes have run on: either way,
    // wait for the next record.
    if name == "pending_all" { ctx.state_remove("pending_all"); }
    for b in burners() {
        if name == "pending_" + b.key {
            ctx.state_remove("pending_" + b.key);
            ctx.state_set("fresh_" + b.key, false);
        }
        if name == "fresh_" + b.key { ctx.state_set("fresh_" + b.key, false); }
    }
}

// Whole minutes of the seconds / minutes / hours bytes at `at`, rounded down or up.
fn minutes_down(r, at) { r[at + 2] * 60 + r[at + 1] }
fn minutes_up(r, at) { minutes_down(r, at) + if r[at] > 0 { 1 } else { 0 } }

fn publish_record(ctx, r) {
    il::publish_property(ctx, "available", "true");
    if ctx.state_get("dropped") != true {
        let remote = (r[0] & 0x02) != 0;
        ctx.state_set("remote", remote);
        il::publish_property(ctx, "remote_start", if remote { "true" } else { "false" });
    }
    let any_on = false;
    let any_unknown = false;
    for b in burners() {
        let o = b.offset;
        let state = r[o];
        if state == cooking_state() { any_on = true; }
        if state == 0 || state == cooking_state() {
            il::publish_property(ctx, b.key, if state == cooking_state() { "true" } else { "false" });
        } else {
            any_unknown = true;
            il::publish_absent(ctx, b.key);
        }
        il::publish_property(ctx, b.key + "_power_level", r[o + 1].to_string());
        il::publish_property(ctx, b.key + "_set_power_level", r[o + 1].to_string());
        il::publish_property(ctx, b.key + "_cooking_time", minutes_down(r, o + 2).to_string());
        if r[o + 6] + r[o + 7] + r[o + 8] > 0 {
            il::publish_property(ctx, b.key + "_timer_remaining", minutes_up(r, o + 6).to_string());
            il::publish_property(ctx, b.key + "_set_timer", minutes_up(r, o + 6).to_string());
        } else {
            il::publish_absent(ctx, b.key + "_timer_remaining");
            il::publish_absent(ctx, b.key + "_set_timer");
        }
    }
    // A burner in a state never seen (the model file's PAUSED or LOCK) may still be heating.
    if any_on {
        il::publish_property(ctx, "cooking", "true");
    } else if any_unknown {
        il::publish_absent(ctx, "cooking");
    } else {
        il::publish_property(ctx, "cooking", "false");
    }
}

fn on_set_property(ctx, prop, value) {
    // il::validate rejects read-only properties, values out of range, and every write while
    // remote_start is not true.
    let value = il::validate(ctx, prop, value);
    if value == () { return; }
    // The unit refuses these anyway without remote start; say so rather than send them.
    if ctx.state_get("remote") != true {
        c::reject(ctx, prop, "remote start is not granted at the panel");
        return;
    }
    // Switching off is always allowed, also again; the hold and its timeout come before the send,
    // so a send that fails leaves a hold that still times out.
    if prop == "power_off" {
        ctx.state_set("pending_all", true);
        ctx.set_timer("pending_all", pending_ms());
        for b in burners() { ctx.state_set("fresh_" + b.key, false); }
        ctx.send_raw(aabb_wrap([0xf0, 0x44, 0x00]));
        return;
    }
    if ctx.state_get("pending_all") != () { c::reject(ctx, prop, "the cooktop is switching off"); return; }
    let kept = ctx.state_get("last_record");
    if kept == () { c::reject(ctx, prop, "no status from the cooktop yet"); return; }
    let r = hex_decode(kept);
    for b in burners() {
        if prop != b.key + "_set_power_level" && prop != b.key + "_set_timer" { continue; }
        let o = b.offset;
        if ctx.state_get("pending_" + b.key) != () {
            c::reject(ctx, prop, "the last change to that burner is not reported yet");
            return;
        }
        if r[o] != cooking_state() { c::reject(ctx, prop, "that burner is not lit"); return; }
        let level = r[o + 1];
        let left = minutes_down(r, o + 6);
        let n = c::to_number(value).round().to_int();
        let is_level = prop == b.key + "_set_power_level";
        if is_level && n >= level { c::reject(ctx, prop, "the power level can only be lowered, as in the app"); return; }
        // Level 0 switches the burner off, sent with no time, as the app does.
        if is_level && n == 0 { send_cook(ctx, b, 0, 0); return; }
        if ctx.state_get("fresh_" + b.key) != true {
            c::reject(ctx, prop, "waiting for a current status of that burner's timer");
            return;
        }
        if left == 0 { c::reject(ctx, prop, "no timer left to restate"); return; }
        if is_level {
            send_cook(ctx, b, n, left);
        } else {
            if n > left { c::reject(ctx, prop, "the timer can only be lowered, as in the app"); return; }
            // The level is restated; the model file's ControlPowerLevel stops at 10.
            if level > max_power_level() { c::reject(ctx, prop, "power level " + level + " cannot be restated"); return; }
            send_cook(ctx, b, level, n);
        }
        return;
    }
    c::reject(ctx, prop, "read-only on this model");
}

fn send_cook(ctx, b, level, minutes) {
    ctx.state_set("pending_" + b.key, #{ level: level, minutes: minutes });
    ctx.set_timer("pending_" + b.key, pending_ms());
    ctx.state_set("fresh_" + b.key, false);
    ctx.send_raw(aabb_wrap([0xf0, 0x43, 0x20, 0x08, b.id, level, minutes / 60, minutes % 60, 0, 0, 0, 0]));
}
