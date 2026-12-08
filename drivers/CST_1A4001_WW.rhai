// LG ceiling-cassette indoor unit CST_1A4001_WW (Korea, deviceType 401): device -> IL driver.
// The body is cst_common. Added or changed from a Korean user's live unit (2026-12-02), each found
// by capturing the LG ThinQ app's writes and the unit's replies:
//
//   - air_purify from TLV 0x20f ("공기청정" in the app), as on CST_570004_WW. Writing 1 to a unit
//     that is off powers it on in fan mode (0x1f9 = 2) with purify on; writing 0 while it runs
//     purify-only powers it off. Written from Home Assistant and the unit followed.
//   - auto_air_purify from TLV 0x0df ("공기청정 ON" in the app): the unit watches air quality and
//     starts purifying by itself when the air is bad. The app writes 0 / 1 and the unit echoes it
//     in the next state; nothing else changes. 0x0df comes in the unit's second state frame.
//   - display_light from TLV 0x21f ("디스플레이 밝기"): this model offers only on and off, 12 and
//     11 on the wire, so cst_common's display select (100 / 150 / 200) is replaced by a switch.
//     The app offers it only while the unit is on, so a write requires power.
//   - standby_display from TLV 0x1b5 ("대기 화면"): shows the room temperature on the panel while
//     the unit is off. The app wrote 0 then 1 with the unit off and the unit echoed each.
//   - vane_position from TLV 0x321 ("바람 방향"): 0 the app's standard position ("표준"), 1 (top)
//     to 6 (bottom) fixed, and the app's focused vertical sweep ("상하 집중 회전") as 14 top,
//     25 middle, 36 bottom (the two ends of each sweep). The app writes the absolute position on
//     each of its up / down steps, so a select stands in for them. Written from Home Assistant
//     and the vane followed. The app hides it while the unit is off, so a write requires power. The full vertical and the horizontal sweeps are cst_common's 0x205 /
//     0x206, which the app also writes.
//   - fan_speed from TLV 0x212 ("바람 세기"): the app's 1-100 slider, 1 and then 5 to 100 in
//     steps of 5. The unit follows with its own 0x1fa step: 1-10 very low (1), 15-30 low (2),
//     35-55 medium (4), 60-95 high (6), 100 power (7). The app's auto writes 0x1fa = 8 and leaves
//     0x212 as it was. A write is snapped to the values the app offers (the descriptor's step stays
//     1, so 23 picked on a Home Assistant slider comes back as 25) and needs power. Only cool goes
//     to 100: in dry, fan and auto the app stops at 95, and 100 (power fan) takes the unit to cool,
//     so a write is capped at 95 there, and also while the mode has not been reported yet.
//   - ai_dry and ai_dry_time ("AI 건조" in the app, under 청정 관리), captured 2026-12-05 on the
//     서재 unit: the app's AI 건조 switch writes 0x20e = 0 / 255, so cst_common's auto dry select
//     (0 off, 1-3 10 / 30 / 60 min, 255 smart) is replaced by a switch, as the app offers no
//     other value. Its time picker offers 건조 시간 자동 설정 (0x0f4 = 2, written as such) or 30 to 100
//     minutes in steps of 10: the app writes 0x0e7 = 30 and the unit replies 0x0e7 = 30 with
//     0x0f4 = 0. Before any time was set the unit reported 0x0e7 = 0 with 0x0f4 = 2. The 취미방
//     unit, never set either, reported 0x0e7 = 0 with 0x0f4 = 0, and the app showed it as 30분
//     (its shortest time), so 0 is shown as 30 minutes.
//   - dnd_mode, dnd_start and dnd_end ("방해 금지" under 공기청정 ON), captured 2026-12-07 on the
//     서재 unit: while it is on, auto air purify does not start the unit between the two times.
//     The unit keeps them in TLV 0x0e1 (0 / 1) and 0x0e2 / 0x0e3, seconds of the day; the app
//     wrote 오전 12:00 as 86400, not 0. Every save, and the switch, writes the three tags
//     together in that order, and the unit echoes what changed. The times are 24-hour "HH:MM"
//     text; a write also takes "H:M" and "H:MM".
//   - auto_air_purify_start_notification from TLV 0x0e0 ("시작 알림" under 공기청정 ON, LG's
//     AIR_PURIFICATION_ON_START_NOTI), captured 2026-12-08 on the 서재 unit: whether LG's app is told
//     when auto air purify starts the unit. 0 off, 1 on; the unit keeps it, reports it with the
//     state and echoes a write. The notification itself goes through LG's cloud, not here.
//   - air_quality_light from TLV 0x24e ("공기청정도 조명", the air-quality indicator): 0 off, 1 on.
//   - filter_remaining is TLV 0x355 as a percentage: the unit reported 9 while the app and the
//     official lg_thinq integration both showed 9 %. cst_common reads 0x355 as hours left of
//     0x356 (2400 here), which would make it 0 %, so filter_used is left out.
//   - pm1 / pm2.5 / pm10 from TLV 0x333 / 0x334 / 0x335, the tags CST_570004_WW reads. Not
//     compared against another sensor on this unit.
//
// Unverified: everything else is cst_common as is. Wind mode, energy saving, auto dry and
// the sleep timer were never exercised on this unit; it reports 0 for the wind and auto dry tags
// while off.
import "cst_common";
import "tlv_common" as c;
import "table_common" as t;
import "il_common" as il;

fn display_on() { 12 }
fn display_off() { 11 }
fn vane_positions() { #{ "0": "standard", "1": "1", "2": "2", "3": "3", "4": "4", "5": "5", "6": "6",
                         "14": "focus_top", "25": "focus_middle", "36": "focus_bottom" } }
fn cool() { 0 }
fn ai_dry_on() { 255 }
fn ai_dry_auto() { 2 }
fn ai_dry_times() { ["auto", "30", "40", "50", "60", "70", "80", "90", "100"] }
fn day_seconds() { 86400 }
fn dnd_tags() { [0x0e1, 0x0e2, 0x0e3] }
// How long a do-not-disturb write may wait for the unit's echo (it came within 0.3 s).
fn dnd_pending_ms() { 10000 }

// cst_common properties this model drops (il-mqtt M-13): their retained values, published by
// earlier versions of this driver, are cleared before the descriptor that no longer lists them.
fn removed_props() { ["auto_dry", "display", "filter_used"] }

fn publish_config(ctx) {
    for prop in removed_props() { il::publish_absent(ctx, prop); }
    il::publish_il(ctx, descriptor(ctx));
}

fn extra_props(ctx) {
    let props = cst_extra_props(ctx);
    for prop in removed_props() { props.remove(prop); }
    props.ai_dry = #{ type: "binary", rw: true, category: "config", src: #{ tlv_tag: "0x20e" } };
    props.ai_dry_time = #{ type: "select", rw: true, category: "config", src: #{ tlv_tag: "0x0e7" },
                           options: ai_dry_times() };
    props.pm1 = #{ type: "number", class: "pm1", series: "gauge", src: #{ tlv_tag: "0x333" }, unit: "μg/m³" };
    props.pm25 = #{ type: "number", class: "pm25", series: "gauge", src: #{ tlv_tag: "0x334" }, unit: "μg/m³" };
    props.pm10 = #{ type: "number", class: "pm10", series: "gauge", src: #{ tlv_tag: "0x335" }, unit: "μg/m³" };
    props.air_purify = #{ type: "binary", rw: true, src: #{ tlv_tag: "0x20f" } };
    props.auto_air_purify = #{ type: "binary", rw: true, src: #{ tlv_tag: "0x0df" }, label: "Auto air purify" };
    props.display_light = #{ type: "binary", rw: true, category: "config", src: #{ tlv_tag: "0x21f" }, label: "Display light", requires: "power" };
    props.standby_display = #{ type: "binary", rw: true, category: "config", src: #{ tlv_tag: "0x1b5" }, label: "Standby display" };
    props.vane_position = #{ type: "select", rw: true, src: #{ tlv_tag: "0x321" },
                             options: t::options(vane_positions()), requires: "power" };
    props.fan_speed = #{ type: "number", rw: true, src: #{ tlv_tag: "0x212" }, min: 1, max: 100, step: 1,
                         unit: "%", requires: "power" };
    props.air_quality_light = #{ type: "binary", rw: true, category: "config", src: #{ tlv_tag: "0x24e" }, label: "Air quality light" };
    props.auto_air_purify_start_notification = #{ type: "binary", rw: true, category: "config",
                                                  src: #{ tlv_tag: "0x0e0" }, label: "Auto air purify start notification" };
    props.dnd_mode = #{ type: "binary", rw: true, category: "config", src: #{ tlv_tag: "0x0e1" },
                        label: "Auto air purify do not disturb" };
    props.dnd_start = #{ type: "text", class: "time", rw: true, category: "config", src: #{ tlv_tag: "0x0e2" },
                         label: "Auto air purify do not disturb start" };
    props.dnd_end = #{ type: "text", class: "time", rw: true, category: "config", src: #{ tlv_tag: "0x0e3" },
                       label: "Auto air purify do not disturb end" };
    props
}

fn apply_extra(ctx, tag, v) {
    switch tag {
        0x333 => { il::publish_property(ctx, "pm1", v.to_string()); }
        0x334 => { il::publish_property(ctx, "pm25", v.to_string()); }
        0x335 => { il::publish_property(ctx, "pm10", v.to_string()); }
        0x20f => { il::publish_property(ctx, "air_purify", c::flag(v)); }
        0x0df => { il::publish_property(ctx, "auto_air_purify", c::flag(v)); }
        0x21f => {
            if v == display_on() { il::publish_property(ctx, "display_light", "true"); }
            else if v == display_off() { il::publish_property(ctx, "display_light", "false"); }
        }
        0x24e => { il::publish_property(ctx, "air_quality_light", c::flag(v)); }
        0x1b5 => { il::publish_property(ctx, "standby_display", c::flag(v)); }
        0x321 => {
            let name = t::name(vane_positions(), v);
            if name != () { il::publish_property(ctx, "vane_position", name); }
        }
        0x212 => { il::publish_property(ctx, "fan_speed", v.to_string()); }
        0x0e0 => { il::publish_property(ctx, "auto_air_purify_start_notification", c::flag(v)); }
        0x0e1 => { dnd_reported(ctx, tag, v); il::publish_property(ctx, "dnd_mode", c::flag(v)); }
        0x0e2 => { dnd_reported(ctx, tag, v); publish_clock(ctx, "dnd_start", v); }
        0x0e3 => { dnd_reported(ctx, tag, v); publish_clock(ctx, "dnd_end", v); }
        0x20e => {
            if v == ai_dry_on() { il::publish_property(ctx, "ai_dry", "true"); }
            else if v == 0 { il::publish_property(ctx, "ai_dry", "false"); }
        }
        _ => { cst_apply_extra(ctx, tag, v); }
    }
}

// The filter tags are taken out before cst_common sees them, as it reads 0x355 as hours left.
fn after_values(ctx, tlvs, before) {
    let filter = tlvs.filter(|e| e.t == 0x355 || e.t == 0x356);
    cst_after_values(ctx, tlvs.filter(|e| e.t != 0x355 && e.t != 0x356), before);
    if tlvs.some(|e| e.t == 0x0e7 || e.t == 0x0f4) { publish_ai_dry_time(ctx); }
    if tlvs.some(|e| dnd_tags().contains(e.t)) { dnd_settle(ctx); }
    for e in filter {
        if e.t == 0x355 { il::publish_property(ctx, "filter_remaining", e.v.to_string()); }
        else { il::publish_property(ctx, "filter_life", e.v.to_string()); }
    }
}

// 건조 시간 자동 설정, or the minutes the user set: 0 is the app's 30분 (see above), and a value the
// app does not offer is absent.
fn publish_ai_dry_time(ctx) {
    let auto = ctx.state_get("t" + 0x0f4);
    if auto == () { return; }
    let minutes = ctx.state_get("t" + 0x0e7);
    let minutes = if minutes == () { "" } else if minutes == 0 { "30" } else { minutes.to_string() };
    if auto == ai_dry_auto() { il::publish_property(ctx, "ai_dry_time", "auto"); }
    else if minutes != "auto" && ai_dry_times().contains(minutes) { il::publish_property(ctx, "ai_dry_time", minutes); }
    else { il::publish_absent(ctx, "ai_dry_time"); }
}

fn pad2(n) { if n < 10 { "0" + n } else { n.to_string() } }

// Seconds of the day as "HH:MM" (86400, the app's midnight, is 00:00); an out-of-range value is absent.
fn publish_clock(ctx, prop, secs) {
    if secs < 0 || secs > day_seconds() { il::publish_absent(ctx, prop); return; }
    let minutes = (secs / 60) % 1440;
    il::publish_property(ctx, prop, pad2(minutes / 60) + ":" + pad2(minutes % 60));
}

// "H:M", "H:MM" or "HH:MM", 24-hour, as seconds of the day the way the app writes them
// (midnight as 86400); () for anything else.
fn parse_clock(text) {
    let s = text;
    s.trim();
    let colon = s.index_of(":");
    if colon < 1 || colon > 2 { return (); }
    let hh = s.sub_string(0, colon);
    let mm = s.sub_string(colon + 1);
    if mm.len() < 1 || mm.len() > 2 || (colon == 2 && mm.len() != 2) { return (); }
    for ch in (hh + mm).chars() { if ch < '0' || ch > '9' { return (); } }
    let h = hh.parse_int();
    let m = mm.parse_int();
    if h > 23 || m > 59 { return (); }
    let secs = h * 3600 + m * 60;
    if secs == 0 { day_seconds() } else { secs }
}

// The app sends the switch and both times in one write, so each write carries the other two,
// and the unit echoes only the tags it changed. Writes therefore go one at a time: an edit made
// while one is out is kept ("dnd_w<tag>") and sent, merged with any later edits, once the unit
// has reported every value the write changed ("dnd_f<tag>"). A write that changes nothing waits
// for nothing. If the unit does not confirm in time, the edits are dropped with a reject and the
// unit's report stands. The unit must have reported all three tags before the first write.
fn want_key(tag) { "dnd_w" + tag }
fn dnd_prop(tag) { if tag == 0x0e1 { "dnd_mode" } else if tag == 0x0e2 { "dnd_start" } else { "dnd_end" } }
fn flight_key(tag) { "dnd_f" + tag }

fn write_dnd(ctx, prop, tag, value) {
    for each in dnd_tags() {
        if ctx.state_get("t" + each) == () { c::reject(ctx, prop, "do not disturb not reported yet"); return; }
    }
    ctx.state_set(want_key(tag), value);
    if ctx.state_get("dnd_busy") != true { send_dnd(ctx); }
}

fn send_dnd(ctx) {
    let tlvs = [];
    let changes = false;
    for each in dnd_tags() {
        let reported = ctx.state_get("t" + each);
        let v = ctx.state_get(want_key(each)) ?? reported;
        tlvs.push(#{ t: each, v: v });
        ctx.state_set(want_key(each), ());
        if v != reported { ctx.state_set(flight_key(each), v); changes = true; }
        else { ctx.state_set(flight_key(each), ()); }
    }
    ctx.send_raw(tlv_frame_build(c::write_header(), tlvs));
    ctx.state_set("dnd_busy", changes);
    if changes { ctx.set_timer("dnd_pending", dnd_pending_ms()); }
}

// A reported value confirms the write out when it is the value that write sent.
fn dnd_reported(ctx, tag, v) {
    if ctx.state_get(flight_key(tag)) == v { ctx.state_set(flight_key(tag), ()); }
}

// After a frame with any of the tags: once the write out is confirmed, send the edits made meanwhile.
fn dnd_settle(ctx) {
    if ctx.state_get("dnd_busy") != true { return; }
    for each in dnd_tags() { if ctx.state_get(flight_key(each)) != () { return; } }
    ctx.state_set("dnd_busy", false);
    ctx.cancel_timer("dnd_pending");
    for each in dnd_tags() {
        if ctx.state_get(want_key(each)) != () { send_dnd(ctx); return; }
    }
}

fn timer_extra(ctx, name) {
    if name != "dnd_pending" { return false; }
    for each in dnd_tags() {
        if ctx.state_get(want_key(each)) != () || ctx.state_get(flight_key(each)) != () {
            c::reject(ctx, dnd_prop(each), "the unit did not confirm the do not disturb write");
        }
        ctx.state_set(want_key(each), ());
        ctx.state_set(flight_key(each), ());
    }
    ctx.state_set("dnd_busy", false);
    true
}

fn set_extra(ctx, prop, value) {
    switch prop {
        "air_purify" => {
            c::write(ctx, 0x20f, if c::to_bool(value) { 1 } else { 0 }, []);
            // it can power the unit on or off: read the result back rather than wait for the refresh
            c::query(ctx, 2);
        }
        "ai_dry" => { c::write(ctx, 0x20e, if c::to_bool(value) { ai_dry_on() } else { 0 }, []); }
        "ai_dry_time" => {
            if !ai_dry_times().contains(value) { c::reject(ctx, prop, "unknown AI dry time"); return true; }
            if value == "auto" { c::write(ctx, 0x0f4, ai_dry_auto(), []); }
            else { c::write(ctx, 0x0e7, value.parse_int(), []); }
        }
        "auto_air_purify" => { c::write(ctx, 0x0df, if c::to_bool(value) { 1 } else { 0 }, []); }
        "auto_air_purify_start_notification" => { c::write(ctx, 0x0e0, if c::to_bool(value) { 1 } else { 0 }, []); }
        "display_light" => { c::write(ctx, 0x21f, if c::to_bool(value) { display_on() } else { display_off() }, []); }
        "air_quality_light" => { c::write(ctx, 0x24e, if c::to_bool(value) { 1 } else { 0 }, []); }
        "dnd_mode" => { write_dnd(ctx, prop, 0x0e1, if c::to_bool(value) { 1 } else { 0 }); }
        "dnd_start" | "dnd_end" => {
            let secs = parse_clock(value);
            if secs == () { c::reject(ctx, prop, "not H:M, H:MM or HH:MM (24-hour)"); return true; }
            write_dnd(ctx, prop, if prop == "dnd_start" { 0x0e2 } else { 0x0e3 }, secs);
        }
        "standby_display" => { c::write(ctx, 0x1b5, if c::to_bool(value) { 1 } else { 0 }, []); }
        "vane_position" => {
            let wire = t::code(vane_positions(), value);
            if wire == () { c::reject(ctx, prop, "unknown vane position"); return true; }
            c::write(ctx, 0x321, wire, []);
        }
        "fan_speed" => {
            let n = c::to_number(value);
            if n == () { c::reject(ctx, prop, "not a number"); return true; }
            let n = n.round().to_int();
            // the app offers 1 and then multiples of 5, and 100 only in cool
            let wire = if n < 3 { 1 } else { ((n + 2) / 5) * 5 };
            let top = if ctx.state_get("t" + 0x1f9) == cool() { 100 } else { 95 };
            c::write(ctx, 0x212, if wire > top { top } else { wire }, []);
        }
        _ => { return cst_set_extra(ctx, prop, value); }
    }
    true
}
