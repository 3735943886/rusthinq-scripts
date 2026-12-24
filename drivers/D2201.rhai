// LG dishwasher D2201 (XD3A15MB): D0211's records plus the app's settings and downloaded courses. Port
// of upstream rethink's driver (commit 124f19e), whose commands were captured from the LG app. Payload
// offsets beyond dishwasher_d0211_common's:
//   11 flags: 0x10 chime sound, 0x20 machine clean reminder, 0x40 clean indicator light
//   13 rinse aid level, 14 softening level (0-4; above 0 also raises the salt refill flag)
//   23 the stored downloaded course (20 holds it only while it is selected at the panel)
// A settings write is the whole snapshot, F0 26 <rinse> <softening> <flags: 0x01 reminder, 0x04
// chime, 0x10 light>, so it is refused until a status record has been read. The appliance ignores
// writes while asleep, so nothing is published until it reports the change.
// F0 25 03 06 <base course> <downloaded course> 00 00 00 <0x01 auto door, 0x04 extra dry> stores a
// downloaded course; it is still selected and started at the panel.
import "dishwasher_d0211_common";
import "aabb_common" as c;
import "table_common" as t;
import "il_common" as il;

fn downloads() { #{ "1": "pots_and_pans", "2": "casseroles", "3": "glassware", "4": "night_care" } }

// Downloaded course -> its base course and options.
fn presets() { #{ "1": [0x02, 0x05], "2": [0x02, 0x01], "3": [0x03, 0x01], "4": [0x03, 0x05] } }

// The on/off settings: [status bit of byte 11, command bit].
fn switches() {
    #{ chime_sound: [0x10, 0x04], tub_clean_reminder: [0x20, 0x01], clean_indicator_light: [0x40, 0x10] }
}

fn extra_props() {
    let level = #{ type: "number", rw: true, min: 0, max: 4, step: 1, category: "config" };
    let setting = #{ type: "binary", rw: true, category: "config" };
    #{
        rinse_level: level + #{ label: "Rinse aid level" },
        softening_level: level + #{ label: "Softening level" },
        chime_sound: setting,
        tub_clean_reminder: setting + #{ label: "Machine clean reminder" },
        clean_indicator_light: setting,
        downloaded_course: #{ type: "select", rw: true, options: t::options(downloads()), label: "Downloaded course" }
    }
}

fn publish_extra(ctx, p) {
    let s = #{ rinse_level: p[13], softening_level: p[14] };
    il::publish_property(ctx, "rinse_level", p[13].to_string());
    il::publish_property(ctx, "softening_level", p[14].to_string());
    let bits = switches();
    for k in bits.keys() {
        s[k] = (p[11] & bits[k][0]) != 0;
        il::publish_property(ctx, k, s[k].to_string());
    }
    ctx.state_set("settings", s);
    let stored = t::name(downloads(), p[23]);
    if stored == () { il::publish_absent(ctx, "downloaded_course"); }
    else { il::publish_property(ctx, "downloaded_course", stored); }
}

fn set_property(ctx, prop, value) {
    if prop == "downloaded_course" {
        let code = t::code(downloads(), value);
        let preset = presets()[code.to_string()];
        ctx.send_raw(aabb_wrap([0xf0, 0x25, 0x03, 0x06, preset[0], code, 0, 0, 0, preset[1]]));
        return;
    }
    let s = ctx.state_get("settings");
    if s == () { c::reject(ctx, prop, "no status received yet"); return; }
    let bits = switches();
    if bits.contains(prop) { s[prop] = c::to_bool(value); }
    else if prop == "rinse_level" || prop == "softening_level" { s[prop] = c::to_number(value).to_int(); }
    else { c::reject(ctx, prop, "unknown or read-only property"); return; }
    // Kept, so that a second write before the next status record carries this one.
    ctx.state_set("settings", s);
    let flags = 0;
    for k in bits.keys() { if s[k] { flags |= bits[k][1]; } }
    ctx.send_raw(aabb_wrap([0xf0, 0x26, s.rinse_level, s.softening_level, flags]));
}
