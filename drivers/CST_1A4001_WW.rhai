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

// The ThinQ app's Korean names (il_common's shown names). The wind modes are the app's
// @AC_MAIN_WIND_MODE_*_1WAY_W names, which its AC module shows for manner / longPower / study /
// autoTemperature, and "바람모드" its @AC_MAIN_WIND_MODE_TITLE_W (Korean AC language pack 140.0,
// 2026-12-05). The other labels are the app's names captured with each tag above. Auto dry keeps
// its names: this unit's app shows it as "AI 건조", and which of its choices 0x20e's values are
// has not been captured.
fn shown_names(prop) {
    switch prop {
        "wind_mode" => #{ manner: "매너 바람", long_power: "롱파워 바람", study: "스터디 바람", auto_temp: "자동온도 바람" },
        "vane_position" => #{ standard: "표준" },
        _ => ()
    }
}

fn shown_labels() {
    #{ air_purify: "공기청정", auto_air_purify: "공기청정 ON", display_light: "디스플레이 밝기",
       standby_display: "대기 화면", vane_position: "바람 방향", fan_speed: "바람 세기",
       air_quality_light: "공기청정도 조명", wind_mode: "바람모드" }
}

fn extra_props(ctx) {
    let props = cst_extra_props(ctx);
    props.remove("display");
    props.remove("filter_used");
    props.pm1 = #{ type: "number", class: "pm1", series: "gauge", src: #{ tlv_tag: "0x333" }, unit: "μg/m³" };
    props["pm2.5"] = #{ type: "number", class: "pm25", series: "gauge", src: #{ tlv_tag: "0x334" }, unit: "μg/m³" };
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
    props
}

fn apply_extra(ctx, tag, v) {
    switch tag {
        0x333 => { il::publish_property(ctx, "pm1", v.to_string()); }
        0x334 => { il::publish_property(ctx, "pm2.5", v.to_string()); }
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
        _ => { cst_apply_extra(ctx, tag, v); }
    }
}

// The filter tags are taken out before cst_common sees them, as it reads 0x355 as hours left.
fn after_values(ctx, tlvs, before) {
    let filter = tlvs.filter(|e| e.t == 0x355 || e.t == 0x356);
    cst_after_values(ctx, tlvs.filter(|e| e.t != 0x355 && e.t != 0x356), before);
    for e in filter {
        if e.t == 0x355 { il::publish_property(ctx, "filter_remaining", e.v.to_string()); }
        else { il::publish_property(ctx, "filter_life", e.v.to_string()); }
    }
}

fn set_extra(ctx, prop, value) {
    switch prop {
        "air_purify" => {
            c::write(ctx, 0x20f, if c::to_bool(value) { 1 } else { 0 }, []);
            // it can power the unit on or off: read the result back rather than wait for the refresh
            c::query(ctx, 2);
        }
        "auto_air_purify" => { c::write(ctx, 0x0df, if c::to_bool(value) { 1 } else { 0 }, []); }
        "display_light" => { c::write(ctx, 0x21f, if c::to_bool(value) { display_on() } else { display_off() }, []); }
        "air_quality_light" => { c::write(ctx, 0x24e, if c::to_bool(value) { 1 } else { 0 }, []); }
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
