// LG PuriCare bath air system BAS_0A0001_WW (KR "바스에어"), deviceType 413, ThinQ2 TLV.
// Written from live captures of one unit (KR, December 2026) taken with rusthinqctl. Each read tag
// was identified by changing one function in the ThinQ app and diffing the status frame; each write
// below was sent to the unit and its next status frame showed the change. The test file cites the
// captured frames.
//
// Read tags (captured):
//   0x1f7 power        1 on / 0 off
//   0x1f9 mode         100 ventilation / 2 fan_only / 103 body_care
//   0x1fa fan          2 low / 4 medium / 6 high
//   0x205 swing        1 / 0 (the app's wind direction toggle)
//   0x21e mood_light   1 / 0
//   0x21b off_timer    minutes left, 0 = none; counts down once a minute and the unit turns off at 0
//   0x3a0 button_sound 0 = button sounds on / 1 = off (a mute flag, so it is inverted)
//   0x1fd temperature  raw / 2 °C
//   0x336 humidity     raw / 10 %
//
// Mode codes observed live but not in the captures (their test frames are constructed):
//   101 heating (KR app "온풍") and 102 space_care (KR app "공간케어") are greyed out in the KR
//   ThinQ app for this unit, but the unit accepts them over the local connection. With 101 it blew
//   warm air and the app showed 온풍 with a 30-minute auto-off; with 102 the app showed 공간케어 with
//   a 1-hour auto-off. 104, which the unit lists, ran fan_only at a stronger fan and read back as
//   mode 2, so it is not offered. The app's "body care (warm air)" item was not found as a mode
//   code and is not implemented.
//
// Off: in the status frame of a unit that is off, mode reads 100, fan 2 and swing 0, so those read
// back as ventilation / low / false. Powering on carries that mode and fan, which is why the unit
// always starts in ventilation, as it does from its own panel. While off the unit sends few frames
// (gaps of 50 minutes and more were seen), so temperature and humidity can be stale.
//
// Left out: 0x13f, 0x221, 0x2a6, 0x2a7, 0x323 and 0x3c2 (always 0 in the captures) and 0x355
// (always 98). Their meaning is unknown.
//
// Writes (each matches a captured frame the unit accepted, except where noted):
//   power on   = [0x1f7=1, 0x1f9=mode, 0x1fa=fan]
//   power off  = [0x1f7=0]
//   mode, fan  = [0x1f9=mode, 0x1fa=fan], without the power tag
//   swing, mood_light, button_sound, off_timer = that one tag alone. A captured frame that carried mode
//     and fan with 0x21e was acknowledged, but the mood light did not change; the lone tag works.
//   While the unit was off, mood_light and button_sound writes took effect (captured). Mode and swing
//   writes sent while it was off were ignored by the unit (observed live, not captured); the
//   driver still sends them.
// Nothing is published from a write; the unit's next status frame moves every property.
import "tlv_common" as c;
import "table_common" as t;
import "il_common" as il;

fn modes() { #{ "100": "ventilation", "2": "fan_only", "103": "body_care", "101": "heating", "102": "space_care" } }
fn fans() { #{ "2": "low", "4": "medium", "6": "high" } }

fn descriptor(ctx) {
    json_stringify(#{
        il: 0,
        kind: "fan",
        label: "Bath air system",
        vendor: "LG",
        model: ctx.model_id(),
        props: #{
            available: #{ type: "binary", role: "available" },
            power: #{ type: "binary", rw: true, role: "on", src: #{ tlv_tag: "0x1f7" } },
            mode: #{ type: "select", rw: true, role: "mode", src: #{ tlv_tag: "0x1f9" },
                     options: t::options(modes()) },
            fan: #{ type: "select", rw: true, role: "fan_speed", src: #{ tlv_tag: "0x1fa" },
                    options: t::options(fans()) },
            swing: #{ type: "binary", rw: true, label: "Wind direction", src: #{ tlv_tag: "0x205" } },
            mood_light: #{ type: "binary", rw: true, label: "Mood light", category: "config",
                           src: #{ tlv_tag: "0x21e" } },
            button_sound: #{ type: "binary", rw: true, label: "Button sound", category: "config",
                             src: #{ tlv_tag: "0x3a0" } },
            off_timer: #{ type: "number", rw: true, unit: "min", category: "config",
                          min: 0, max: 540, step: 10, label: "Off timer", src: #{ tlv_tag: "0x21b" } },
            temperature: #{ type: "number", class: "temperature", series: "gauge", unit: "°C",
                            label: "Temperature", src: #{ tlv_tag: "0x1fd" } },
            humidity: #{ type: "number", class: "humidity", series: "gauge", unit: "%",
                         label: "Humidity", src: #{ tlv_tag: "0x336" } }
        }
    })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn start(ctx) { c::start(ctx); }

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn on_timer(ctx, name) { c::on_timer(ctx, name); }

fn on_data(ctx, data) {
    let tlvs = tlv_frame_parse(data);
    if tlvs == () { return; }
    if !c::is_set(ctx, "caps") {
        ctx.state_set("caps", true);
        ctx.state_set("values", true);
        ctx.cancel_timer("caps_retry");
        c::query(ctx, 2);
        ctx.set_timer("refresh", c::refresh_ms());
    }
    for e in tlvs { apply(ctx, e.t, e.v); }
}

fn apply(ctx, tag, v) {
    switch tag {
        0x1f7 => { c::put(ctx, tag, v); il::publish_property(ctx, "power", c::flag(v)); }
        0x1f9 => { c::put(ctx, tag, v); choose(ctx, "mode", modes(), v); }
        0x1fa => { c::put(ctx, tag, v); choose(ctx, "fan", fans(), v); }
        0x205 => { c::put(ctx, tag, v); il::publish_property(ctx, "swing", c::flag(v)); }
        0x21e => { c::put(ctx, tag, v); il::publish_property(ctx, "mood_light", c::flag(v)); }
        0x21b => { c::put(ctx, tag, v); il::publish_property(ctx, "off_timer", v.to_string()); }
        0x3a0 => { c::put(ctx, tag, v); il::publish_property(ctx, "button_sound", if v == 0 { "true" } else { "false" }); }
        0x1fd => il::publish_property(ctx, "temperature", (v / 2.0).to_string()),
        0x336 => il::publish_property(ctx, "humidity", (v / 10.0).to_string()),
        _ => {}
    }
}

fn choose(ctx, prop, table, v) {
    let name = t::name(table, v);
    if name == () { il::publish_absent(ctx, prop); } else { il::publish_property(ctx, prop, name); }
}

// ---- writes ---------------------------------------------------------------------------

fn seen_tag(ctx, tag) { ctx.state_get("t" + tag) != () }
fn last(ctx, tag, fallback) { if seen_tag(ctx, tag) { c::get(ctx, tag) } else { fallback } }

fn send(ctx, pairs) {
    let tlvs = [];
    for p in pairs { c::put(ctx, p[0], p[1]); tlvs.push(#{ t: p[0], v: p[1] }); }
    ctx.send_raw(tlv_frame_build(c::write_header(), tlvs));
}

// swing, mood_light, button_sound and off_timer go alone; carrying mode and fan makes the unit ignore them.
fn send_extra(ctx, tag, v) {
    send(ctx, [[tag, v]]);
}

fn set_property(ctx, prop, value) {
    switch prop {
        "power" => {
            if c::to_bool(value) {
                send(ctx, [[0x1f7, 1], [0x1f9, last(ctx, 0x1f9, 100)], [0x1fa, last(ctx, 0x1fa, 2)]]);
            } else {
                send(ctx, [[0x1f7, 0]]);
            }
        }
        "mode" => {
            let wire = t::code(modes(), value);
            if wire == () { c::reject(ctx, prop, "unknown mode"); return; }
            send(ctx, [[0x1f9, wire], [0x1fa, last(ctx, 0x1fa, 2)]]);
        }
        "fan" => {
            let wire = t::code(fans(), value);
            if wire == () { c::reject(ctx, prop, "unknown fan speed"); return; }
            send(ctx, [[0x1f9, last(ctx, 0x1f9, 100)], [0x1fa, wire]]);
        }
        "swing" => send_extra(ctx, 0x205, if c::to_bool(value) { 1 } else { 0 }),
        "mood_light" => send_extra(ctx, 0x21e, if c::to_bool(value) { 1 } else { 0 }),
        "button_sound" => send_extra(ctx, 0x3a0, if c::to_bool(value) { 0 } else { 1 }),
        "off_timer" => send_extra(ctx, 0x21b, c::to_number(value).to_int()),
        _ => c::reject(ctx, prop, "unknown or read-only property")
    }
}

fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
