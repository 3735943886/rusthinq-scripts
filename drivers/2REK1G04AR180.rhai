// LG kimchi refrigerator 2REK1G04AR180 (4 compartments, ThinQ2, deviceType 102): device -> IL driver.
// Based on the upstream 3REK2G04VK230D_2 driver; mode tables unchanged (they match the
// official lg_thinq integration on this unit). Verified on a live unit, 2026-11-21.
//
// READ-ONLY: on_set_property rejects everything. A write trial with the upstream frame
// (f0 e5 00 02 01 ff 01 00 04 00 03, lower drawer -> vegetables) got no ack and no state
// change; the panel needs unlocking to change modes, and r[7]=1 might be that lock (untested).
// set_property is kept for reference.
//
// Differences found on this unit vs 3REK2G04VK230D_2:
//   - 9-byte EB/EC record (11 eb 02 06 02 00 09 ff 00 01 01), not 39 bytes; the head layout matches.
//   - r[8] is 1 when ALL doors are closed, 0 while any is open (inverted), checked door by door.
//   - Per-door events: 11 a8 <door> <1 open | 0 closed>, door 1 left, 2 right, 3 upper drawer, 4 lower drawer.
//   - 11 af 00 00 00 01 01 is a periodic frame (~every 15 min), not the door buzzer.
//   - 11 cf every 5 min: after the marker aa aa aa ee 5d come signed 16-bit LE values in 0.1 °C.
//     The 6th (20.3-21.1 °C) looks like ambient temperature -> published as an estimate (UNVERIFIED).
//     The 4th (-22..-26 °C) is colder than a thermometer in a freezer-mode compartment (-16.4 °C),
//     so it is probably the evaporator, not compartment air; the 5th looks like a defrost sensor.
//   - No 11 3e energy report in a 2-hour capture, so the energy props are left out.
//
// Record layout (head only):
//   [0] 0x02 constant and [5] 0xff - alignment guards
//   [1] left, [2] right mode (shared table), [3] middle (upper drawer), [4] bottom (lower drawer),
//   [6] one-touch deodorize (1 on), [8] all doors closed (1)

import "aabb_common" as c;
import "fridge_common" as f;
import "table_common" as t;
import "il_common" as il;

fn left_modes() { #{ "0": "kimchi_keep_medium", "1": "kimchi_keep_high", "2": "kimchi_keep_low", "3": "fridge_medium", "4": "fridge_high", "5": "fridge_low", "6": "freezer", "7": "probiotic_kimchi_plus", "8": "probiotic_kimchi_plus_1", "9": "probiotic_kimchi_plus_2", "10": "probiotic_kimchi_plus_3", "11": "ripen", "12": "kimchi_keep_medium_ripened", "21": "kimchi_keep_low", "22": "kimchi_keep_high", "45": "multi_mode_45", "46": "multi_mode_46", "47": "multi_mode_47", "48": "multi_mode_48", "59": "multi_mode_59", "60": "multi_mode_60", "61": "multi_mode_61", "101": "cloud_storage" } }
fn middle_modes() { #{ "0": "kimchi_keep_medium", "1": "kimchi_keep_high", "2": "kimchi_keep_low", "3": "vegetable_fruit_medium", "4": "vegetable_fruit_high", "5": "vegetable_fruit_low", "6": "store_bought_kimchi", "7": "probiotic_kimchi_plus", "8": "probiotic_kimchi_plus_1", "9": "probiotic_kimchi_plus_2", "10": "probiotic_kimchi_plus_3", "11": "ripen", "12": "kimchi_keep_medium_ripened", "13": "off", "21": "kimchi_keep_low", "22": "kimchi_keep_high", "31": "multi_mode_31", "32": "multi_mode_32", "33": "multi_mode_33", "34": "multi_mode_34", "35": "multi_mode_35", "37": "multi_mode_37", "38": "multi_mode_38", "39": "multi_mode_39", "40": "multi_mode_40", "42": "multi_mode_42", "43": "multi_mode_43", "44": "multi_mode_44", "49": "multi_mode_49", "55": "multi_mode_55", "56": "multi_mode_56", "58": "multi_mode_58", "59": "multi_mode_59", "60": "multi_mode_60", "61": "multi_mode_61", "101": "cloud_storage", "102": "cloud_ripen", "103": "cloud_ripen_1", "104": "cloud_ripen_2", "105": "cloud_ripen_3" } }
fn bottom_modes() { #{ "0": "kimchi_keep_medium", "1": "kimchi_keep_high", "2": "kimchi_keep_low", "3": "vegetable_fruit_medium", "4": "vegetable_fruit_high", "5": "vegetable_fruit_low", "6": "rice_grain", "7": "meat_fish", "8": "long_term_storage", "9": "off", "21": "kimchi_keep_low", "22": "kimchi_keep_high", "31": "multi_mode_31", "32": "multi_mode_32", "33": "multi_mode_33", "34": "multi_mode_34", "35": "multi_mode_35", "36": "multi_mode_36", "37": "multi_mode_37", "38": "multi_mode_38", "39": "multi_mode_39", "40": "multi_mode_40", "41": "multi_mode_41", "42": "multi_mode_42", "43": "multi_mode_43", "44": "multi_mode_44", "49": "multi_mode_49", "50": "multi_mode_50", "51": "multi_mode_51", "52": "multi_mode_52", "53": "multi_mode_53", "54": "multi_mode_54", "55": "multi_mode_55", "56": "multi_mode_56", "57": "multi_mode_57", "58": "multi_mode_58", "59": "multi_mode_59", "60": "multi_mode_60", "61": "multi_mode_61", "101": "cloud_storage" } }

fn descriptor(ctx) {
    let props = #{
        available: #{ type: "binary", role: "available" },
        left_compartment: #{ type: "select", options: t::options(left_modes()), label: "Left compartment mode" },
        right_compartment: #{ type: "select", options: t::options(left_modes()), label: "Right compartment mode" },
        middle_compartment: #{ type: "select", options: t::options(middle_modes()), label: "Upper drawer mode" },
        bottom_compartment: #{ type: "select", options: t::options(bottom_modes()), label: "Lower drawer mode" },
        room_temperature: #{ type: "number", class: "temperature", series: "gauge", unit: "°C", label: "Room temperature (estimated)" },
        one_touch_deodorize: #{ type: "binary", label: "One-touch deodorize" },
        door: #{ type: "binary", class: "door", label: "Any door open" },
        door_left: #{ type: "binary", class: "door", label: "Left door" },
        door_right: #{ type: "binary", class: "door", label: "Right door" },
        door_drawer_upper: #{ type: "binary", class: "door", label: "Upper drawer" },
        door_drawer_lower: #{ type: "binary", class: "door", label: "Lower drawer" }
    };
    json_stringify(#{ il: 0, kind: "fridge", label: "Kimchi refrigerator", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn start(ctx) {
    f::query(ctx); // f0 ed 12 11 01 00 00 01 04 00
}

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn on_timer(ctx, name) {}

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let inner = c::inner(data, 0x11);
    if inner == () { return; }
    if inner[1] == 0x3e { return; } // energy report: never seen on this unit
    // Per-door event: 11 a8 <door> <1 open / 0 closed>
    if inner[1] == 0xa8 {
        if inner.len() >= 4 { door_event(ctx, inner[2], inner[3]); }
        return;
    }
    // 5-minute diagnostic frame 11 cf (see header). 6th value = ambient estimate.
    if inner[1] == 0xcf {
        let n = inner.len();
        for i in 2..(n - 17) {
            if inner[i] == 0xaa && inner[i + 1] == 0xaa && inner[i + 2] == 0xaa && inner[i + 3] == 0xee && inner[i + 4] == 0x5d {
                let raw = inner[i + 15] + inner[i + 16] * 256;
                if raw >= 32768 { raw -= 65536; }
                if raw > -400 && raw < 600 {
                    il::publish_property(ctx, "room_temperature", (raw / 10.0).to_string());
                }
                break;
            }
        }
        return;
    }
    let o = c::common_status_offset(inner, 9);
    if o == () { return; }
    record(ctx, inner.extract(o, 9));
}

fn record(ctx, r) {
    if r[0] != 0x02 || r[5] != 0xff { return; }
    il::publish_property(ctx, "available", "true");
    mode(ctx, "left_compartment", left_modes(), r[1]);
    mode(ctx, "right_compartment", left_modes(), r[2]);
    mode(ctx, "middle_compartment", middle_modes(), r[3]);
    mode(ctx, "bottom_compartment", bottom_modes(), r[4]);
    il::publish_property(ctx, "one_touch_deodorize", c::on_off(r[6]));
    // r[8] = 1 when all doors are closed (inverse of 3REK2G04VK230D_2)
    il::publish_property(ctx, "door", if r[8] == 0 { "true" } else { "false" });
    if r[8] == 1 {
        for p in ["door_left", "door_right", "door_drawer_upper", "door_drawer_lower"] {
            il::publish_property(ctx, p, "false");
        }
    }
}

fn door_event(ctx, door, state) {
    let prop = switch door {
        1 => "door_left",
        2 => "door_right",
        3 => "door_drawer_upper",
        4 => "door_drawer_lower",
        _ => ()
    };
    if prop == () { return; }
    il::publish_property(ctx, prop, if state == 1 { "true" } else { "false" });
}

fn mode(ctx, prop, table, raw) {
    let name = t::name(table, raw);
    if name == () { il::publish_absent(ctx, prop); return; }
    il::publish_property(ctx, prop, name);
}

// The single-field write from 3REK2G04VK230D_2: constant header, then <record index> 00 <value>.
fn write_field(ctx, index, value) {
    let msg = hex_decode("f0e5000201ff0100");
    msg.push(index);
    msg.push(0);
    msg.push(value);
    ctx.send_raw(aabb_wrap(msg));
}

fn set_compartment(ctx, prop, table, index, value) {
    let code = t::code(table, value);
    if code == () { c::reject(ctx, prop, "unknown compartment mode"); return; }
    write_field(ctx, index, code);
}

fn set_property(ctx, prop, value) {
    switch prop {
        "left_compartment" => set_compartment(ctx, prop, left_modes(), 1, value),
        "right_compartment" => set_compartment(ctx, prop, left_modes(), 2, value),
        "middle_compartment" => set_compartment(ctx, prop, middle_modes(), 3, value),
        "bottom_compartment" => set_compartment(ctx, prop, bottom_modes(), 4, value),
        "one_touch_deodorize" => write_field(ctx, 6, if c::to_bool(value) { 1 } else { 0 }),
        _ => { c::reject(ctx, prop, "unknown or read-only property"); }
    }
}

// READ-ONLY: see header.
fn on_set_property(ctx, prop, value) {
    c::reject(ctx, prop, "read-only driver");
}

