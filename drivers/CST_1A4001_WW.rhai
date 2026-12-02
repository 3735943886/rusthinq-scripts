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
//   - air_quality_light from TLV 0x24e ("공기청정도 조명", the air-quality indicator): 0 off, 1 on.
//   - filter_remaining is TLV 0x355 as a percentage: the unit reported 9 while the app and the
//     official lg_thinq integration both showed 9 %. cst_common reads 0x355 as hours left of
//     0x356 (2400 here), which would make it 0 %, so filter_used is left out.
//   - pm1 / pm2.5 / pm10 from TLV 0x333 / 0x334 / 0x335, the tags CST_570004_WW reads. Not
//     compared against another sensor on this unit.
//
// Unverified: everything else is cst_common as is. Swing, wind mode, energy saving, auto dry and
// the sleep timer were never exercised on this unit; it reports 0 for the swing, wind and auto
// dry tags while off.
import "cst_common";
import "tlv_common" as c;
import "il_common" as il;

fn display_on() { 12 }
fn display_off() { 11 }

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
        _ => { return cst_set_extra(ctx, prop, value); }
    }
    true
}
