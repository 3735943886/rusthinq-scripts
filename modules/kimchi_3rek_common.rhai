// The LG kimchi refrigerators 3REK2G04VK230D_2 and 3ROK2G03VI240SL2 (a Korean three-compartment
// unit with the same 39-byte class 0x11 records): a whole driver. Each model's driver is
// `import "kimchi_3rek_common";`. For 3ROK2G03VI240SL2 (three_compartment) the right compartment
// is left out, and the [1] room and the filter take the names of the three-compartment sibling
// 3REK2G03VI200S_2: top_compartment and one_touch_deodorize.
// 3ROK2G03VI240SL2 numbers strong and medium the other way round: on one unit (2026-12-03, the
// ThinQ app's own choices captured with `rusthinqctl capture`) 상칸, 중칸 and 하칸 sent
// 맛지킴 김치 (강) as 0, (중) as 1 and (약) as 2, and 하칸 sent 야채/과일 (강) as 3, (중) as 4,
// (약) as 5; the unit echoed each in its 11 EC record and the app showed (중) for 1 and 4.
// Its other codes differ from these tables too (냉동 10, 유산균 김치+ 11, 익힘 13, (강▲) 22,
// (약▼) 21), so it has its own tables (rok_*_modes), in the app's order, named as the other tables (the app's Korean names are the integration's translations); each code
// was chosen in the app on 2026-12-03 and echoed by the unit (유산균 김치+ and 익힘 on 상칸 only,
// 중칸 assumed the same). Its compartment writes are this family's frame (index 1 top, 3 middle,
// 4 bottom), byte for byte the app's, except that each 다목적 보관 mode (codes 31-48) carries its
// own byte (3-6, rok_flags) where the others carry 00. The user picks up to five of those per
// compartment in the app; their codes and bytes came from the app's F0 0B save of the lists
// (AA FF F0 0B ... 01 n (byte code)... 02 00 03 n ... 04 n ...: 상칸, 중칸, 하칸), and 과일 (사과)
// was then chosen on 중칸 and echoed. The app lists only some modes at a time (in a 냉장 mode
// just 냉장 and the 다목적 보관 list); the driver offers every mode the compartment can take.
// The unit takes a 다목적 보관 mode that is not in the compartment's list: 잎 채소 and 과일 (바나나)
// written to an empty 하칸 list were echoed, and the app showed them. Also captured on that unit from
// the ThinQ app, for this model only:
//   [6] 원터치 탈취 (one_touch_deodorize): written with the same frame, index 6, 1 on / 0 off.
//   [38] 제품 버튼음 (button_sound, 1 on): written with the same frame, index 38.
//   [11] 야간 눈부심 방지 (night_glare, read-only): 0 off, 2 sunset to sunrise, 3 a set
//        time; [10] counts its writes. The app writes it as F0 10 02, mode 0 / 1 / 2, start and
//        end as Y M D h m s in UTC, a preview flag, the light %, then FF x6; for sunset to sunrise
//        the LG cloud fills in the day's times, and the light % is not in the record.
//   11 3E [2..3] is the Wh of the last 15 minutes (three reports 15 min apart: 1, 4, 1 against
//        a running total of 49, 53, 54), so x4 is average_power in W, as for 2REFO1DBN3K_U.
//
// LG kimchi refrigerator 3REK2G04VK230D_2: device -> IL driver. Port of the owner's
// rethink TypeScript driver (kimchi_3rek2g04vk230d.ts), whose record layout, mode
// tables and write frames were measured on the owner's own unit (2026-11-03; the mode
// tables come from this model's own modelJSON valueMapping). An AABB appliance.
// Inner frames (class 0x11, then):
//   0xEB  one 39-byte status record (the answer to the start query)
//   0xEC  the previous record then the current one, stacked
//   0x3E  energy report - same layout and handling as the 2ROFL2DBN3K_U fridge driver:
//         its running total is `energy`; the TS driver's KST hour/day/month buckets are
//         not kept (period totals are the consumer's utility meter)
//   0x00 0xE5 write ack, 0xE6 write echo, 0x0A/0x31/0xC5 family traffic: ignored
//
// Record layout (only the head is decoded, as in the TS driver):
//   [0] 0x02 constant and [5] 0xff - both are alignment guards; a record failing
//       either is dropped
//   [1] left, [2] right mode (shared table), [3] middle mode, [4] bottom mode,
//   [6] one-touch deodorize filter (1 on), [8] any door open (exactly 1 is open)
// The labels 21/22 in the room tables duplicate 2/1 on purpose (the panel's alternate
// codes); encoding takes the lowest code, which is table_common::code's rule too.
// Writes are the family's single-field frame captured on this unit: the constant
// header f0 e5 00 02 01 ff 01 00, then <record index> 00 <value>. Nothing is published
// optimistically - the 11 EC push with the new value followed every captured write
// within a second. An unknown wire mode publishes the TS driver's fallback string
// `알 수 없음 (<code>)`, which is deliberately outside the select's options.
// The start query is the family-standard frame, byte-identical to fridge_common's.

import "aabb_common" as c;
import "fridge_common" as f;
import "table_common" as t;
import "il_common" as il;

fn left_modes() { #{ "0": "kimchi_keep_medium", "1": "kimchi_keep_high", "2": "kimchi_keep_low", "3": "fridge_medium", "4": "fridge_high", "5": "fridge_low", "6": "freezer", "7": "probiotic_kimchi_plus", "8": "probiotic_kimchi_plus_1", "9": "probiotic_kimchi_plus_2", "10": "probiotic_kimchi_plus_3", "11": "ripen", "12": "kimchi_keep_medium_ripened", "21": "kimchi_keep_low", "22": "kimchi_keep_high", "45": "multi_mode_45", "46": "multi_mode_46", "47": "multi_mode_47", "48": "multi_mode_48", "59": "multi_mode_59", "60": "multi_mode_60", "61": "multi_mode_61", "101": "cloud_storage" } }
fn middle_modes() { #{ "0": "kimchi_keep_medium", "1": "kimchi_keep_high", "2": "kimchi_keep_low", "3": "vegetable_fruit_medium", "4": "vegetable_fruit_high", "5": "vegetable_fruit_low", "6": "store_bought_kimchi", "7": "probiotic_kimchi_plus", "8": "probiotic_kimchi_plus_1", "9": "probiotic_kimchi_plus_2", "10": "probiotic_kimchi_plus_3", "11": "ripen", "12": "kimchi_keep_medium_ripened", "13": "off", "21": "kimchi_keep_low", "22": "kimchi_keep_high", "31": "multi_mode_31", "32": "multi_mode_32", "33": "multi_mode_33", "34": "multi_mode_34", "35": "multi_mode_35", "37": "multi_mode_37", "38": "multi_mode_38", "39": "multi_mode_39", "40": "multi_mode_40", "42": "multi_mode_42", "43": "multi_mode_43", "44": "multi_mode_44", "49": "multi_mode_49", "55": "multi_mode_55", "56": "multi_mode_56", "58": "multi_mode_58", "59": "multi_mode_59", "60": "multi_mode_60", "61": "multi_mode_61", "101": "cloud_storage", "102": "cloud_ripen", "103": "cloud_ripen_1", "104": "cloud_ripen_2", "105": "cloud_ripen_3" } }
fn bottom_modes() { #{ "0": "kimchi_keep_medium", "1": "kimchi_keep_high", "2": "kimchi_keep_low", "3": "vegetable_fruit_medium", "4": "vegetable_fruit_high", "5": "vegetable_fruit_low", "6": "rice_grain", "7": "meat_fish", "8": "long_term_storage", "9": "off", "21": "kimchi_keep_low", "22": "kimchi_keep_high", "31": "multi_mode_31", "32": "multi_mode_32", "33": "multi_mode_33", "34": "multi_mode_34", "35": "multi_mode_35", "36": "multi_mode_36", "37": "multi_mode_37", "38": "multi_mode_38", "39": "multi_mode_39", "40": "multi_mode_40", "41": "multi_mode_41", "42": "multi_mode_42", "43": "multi_mode_43", "44": "multi_mode_44", "49": "multi_mode_49", "50": "multi_mode_50", "51": "multi_mode_51", "52": "multi_mode_52", "53": "multi_mode_53", "54": "multi_mode_54", "55": "multi_mode_55", "56": "multi_mode_56", "57": "multi_mode_57", "58": "multi_mode_58", "59": "multi_mode_59", "60": "multi_mode_60", "61": "multi_mode_61", "101": "cloud_storage" } }

// 3ROK2G03VI240SL2 has three compartments (no right one).
fn three_compartment(ctx) { ctx.model_id() == "3ROK2G03VI240SL2" }

fn night_glare_modes() { #{ "0": "off", "2": "sunset_to_sunrise", "3": "custom_schedule" } }

// 3ROK2G03VI240SL2's own wire codes, as [code, name] in the ThinQ app's order and with its names
// (each chosen in the app on one unit, 2026-12-03, and echoed in the 11 EC record).
fn rok_kimchi() {
    [[22, "kimchi_keep_high_plus"], [0, "kimchi_keep_high"], [1, "kimchi_keep_medium"], [2, "kimchi_keep_low"],
     [21, "kimchi_keep_low_minus"]]
}
// 다목적 보관 modes (each compartment's list in the app is the user's pick of these, at most five;
// all were added in the app's editor and saved on one unit, 2026-12-03). The app shows the fruit
// ones as 과일 (<fruit>) and writes each with its own byte before the code (rok_flags).
fn rok_drinks() { [[46, "beer_soju"], [47, "milk_yogurt"], [48, "juice_soda_sauce"], [45, "makgeolli"]] }
fn rok_produce(bottom) {
    let fruit = [[32, "fruit_apple"], [33, "fruit_pear"], [34, "fruit_peach"], [35, "fruit_melon"]];
    if bottom { fruit += [[36, "fruit_banana"]]; }
    fruit += [[37, "fruit_grape_plum"], [38, "fruit_kiwi"], [39, "fruit_watermelon"], [40, "fruit_strawberry_orange"]];
    let veg = if bottom { [[41, "squash_eggplant"]] } else { [] };
    [[31, "vegetable_salad"]] + fruit + veg + [[42, "leafy_vegetables"], [43, "stem_vegetables"], [44, "root_vegetables"]]
}
fn rok_top_modes() {
    rok_kimchi() + [[3, "fridge_high"], [4, "fridge_medium"], [5, "fridge_low"], [10, "freezer"], [11, "probiotic_kimchi_plus"],
                    [13, "ripen"]] + rok_drinks()
}
fn rok_middle_modes() {
    rok_kimchi() + [[3, "vegetable_fruit_high"], [4, "vegetable_fruit_medium"], [5, "vegetable_fruit_low"], [6, "store_bought_kimchi"],
                    [11, "probiotic_kimchi_plus"], [13, "ripen"]] + rok_produce(false)
}
fn rok_bottom_modes() { [[3, "vegetable_fruit_high"], [4, "vegetable_fruit_medium"], [5, "vegetable_fruit_low"]] + rok_produce(true) }
// The byte the app writes before each 다목적 보관 code (00 for the other modes), as listed in
// the app's F0 0B save of the lists: the same for a mode in every compartment.
fn rok_flags() {
    #{ "31": 4, "32": 3, "33": 3, "34": 3, "35": 5, "36": 6, "37": 4, "38": 3, "39": 5, "40": 4,
       "41": 6, "42": 4, "43": 4, "44": 3, "45": 5, "46": 4, "47": 4, "48": 4 }
}

fn pairs_table(pairs) {
    let m = #{};
    for e in pairs { m[e[0].to_string()] = e[1]; }
    m
}

// The code table of compartment `which` ("left"/"top", "middle", "bottom") for this model.
fn modes(ctx, which) {
    if three_compartment(ctx) {
        return pairs_table(switch which { "middle" => rok_middle_modes(), "bottom" => rok_bottom_modes(), _ => rok_top_modes() });
    }
    switch which { "middle" => middle_modes(), "bottom" => bottom_modes(), _ => left_modes() }
}

// The published name of a property: the three-compartment unit uses 3REK2G03VI200S_2's names.
fn name_of(ctx, prop) {
    if !three_compartment(ctx) { return prop; }
    switch prop {
        "left_compartment" => "top_compartment",
        _ => prop
    }
}

fn descriptor(ctx) {
    let props = #{
        available: #{ type: "binary", role: "available" },
        left_compartment: #{ type: "select", rw: true, options: t::options(left_modes()), label: "Left compartment mode" },
        right_compartment: #{ type: "select", rw: true, options: t::options(left_modes()), label: "Right compartment mode" },
        middle_compartment: #{ type: "select", rw: true, options: t::options(middle_modes()), label: "Middle compartment mode" },
        bottom_compartment: #{ type: "select", rw: true, options: t::options(bottom_modes()), label: "Bottom compartment mode" },
        one_touch_deodorize: #{ type: "binary", rw: true, label: "One-touch deodorize" },
        door: #{ type: "binary", class: "door", label: "Any door open" },
        energy: #{ type: "number", class: "energy", series: "counter", unit: "Wh", label: "Energy" }
    };
    if three_compartment(ctx) {
        props.remove("right_compartment");
        let renamed = #{};
        for k in props.keys() {
            let p = props[k];
            renamed[name_of(ctx, k)] = p;
        }
        renamed.top_compartment.label = "Top compartment mode";
        renamed.top_compartment.options = rok_top_modes().map(|e| e[1]);
        renamed.middle_compartment.options = rok_middle_modes().map(|e| e[1]);
        renamed.bottom_compartment.options = rok_bottom_modes().map(|e| e[1]);
        renamed.average_power = #{ type: "number", class: "power", series: "gauge", unit: "W",
                                   label: "Average power, last 15 min" };
        renamed.button_sound = #{ type: "binary", rw: true, category: "config", label: "Button sound" };
        renamed.night_glare = #{ type: "select", options: ["off", "sunset_to_sunrise", "custom_schedule"],
                                       category: "diagnostic", label: "Night glare guard" };
        props = renamed;
    }
    json_stringify(#{ il: 0, kind: "fridge", label: "Kimchi refrigerator", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn start(ctx) {
    f::query(ctx); // f0 ed 12 11 01 00 00 01 04 00, the frame this unit's traffic shows
}

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let inner = c::inner(data, 0x11);
    if inner == () { return; }
    if inner[1] == 0x3e {
        if inner.len() == 7 {
            if three_compartment(ctx) {
                il::publish_property(ctx, "average_power", ((inner[2] * 256 + inner[3]) * 4).to_string());
            }
            il::publish_property(ctx, "energy", (inner[4] * 256 + inner[5]).to_string());
        }
        return;
    }
    let o = c::common_status_offset(inner, 39);
    if o == () { return; }
    record(ctx, inner.extract(o, 39));
}

fn record(ctx, r) {
    // Alignment guard: the family constants must hold (the TS driver's rule).
    if r[0] != 0x02 || r[5] != 0xff { return; }
    il::publish_property(ctx, "available", "true");
    mode(ctx, name_of(ctx, "left_compartment"), modes(ctx, "left"), r[1]);
    if !three_compartment(ctx) { mode(ctx, "right_compartment", left_modes(), r[2]); }
    mode(ctx, "middle_compartment", modes(ctx, "middle"), r[3]);
    mode(ctx, "bottom_compartment", modes(ctx, "bottom"), r[4]);
    il::publish_property(ctx, name_of(ctx, "one_touch_deodorize"), c::on_off(r[6]));
    il::publish_property(ctx, "door", c::on_off(r[8]));
    if three_compartment(ctx) {
        if r[38] <= 1 { il::publish_property(ctx, "button_sound", c::on_off(r[38])); }
        let glare = night_glare_modes()[r[11].to_string()];
        if glare != () { il::publish_property(ctx, "night_glare", glare); }
    }
}

fn mode(ctx, prop, table, raw) {
    // Selects may only publish listed options (il V-3): an undecoded code
    // clears the value instead of publishing a fallback string.
    let name = t::name(table, raw);
    if name == () { il::publish_absent(ctx, prop); return; }
    il::publish_property(ctx, prop, name);
}

// The single-field write: constant header, then <record index> 00 <value>.
fn write_field(ctx, index, value) { write_field_flag(ctx, index, 0, value); }

// The same frame with `flag` in place of the 00 (3ROK2G03VI240SL2's 다목적 보관 modes, rok_flags).
fn write_field_flag(ctx, index, flag, value) {
    let msg = hex_decode("f0e5000201ff0100");
    msg.push(index);
    msg.push(flag);
    msg.push(value);
    ctx.send_raw(aabb_wrap(msg));
}

fn set_compartment(ctx, prop, table, index, value) {
    let code = t::code(table, value);
    if code == () { c::reject(ctx, prop, "unknown compartment mode"); return; }
    let flag = if three_compartment(ctx) { rok_flags()[code.to_string()] ?? 0 } else { 0 };
    write_field_flag(ctx, index, flag, code);
}

fn set_property(ctx, prop, value) {
    if three_compartment(ctx) {
        switch prop {
            "top_compartment" => set_compartment(ctx, prop, modes(ctx, "top"), 1, value),
            "middle_compartment" => set_compartment(ctx, prop, modes(ctx, "middle"), 3, value),
            "bottom_compartment" => set_compartment(ctx, prop, modes(ctx, "bottom"), 4, value),
            "one_touch_deodorize" => write_field(ctx, 6, if c::to_bool(value) { 1 } else { 0 }),
            "button_sound" => write_field(ctx, 38, if c::to_bool(value) { 1 } else { 0 }),
            _ => { c::reject(ctx, prop, "unknown or read-only property"); }
        }
        return;
    }
    switch prop {
        "left_compartment" => set_compartment(ctx, prop, left_modes(), 1, value),
        "right_compartment" => set_compartment(ctx, prop, left_modes(), 2, value),
        "middle_compartment" => set_compartment(ctx, prop, middle_modes(), 3, value),
        "bottom_compartment" => set_compartment(ctx, prop, bottom_modes(), 4, value),
        "one_touch_deodorize" => write_field(ctx, 6, if c::to_bool(value) { 1 } else { 0 }),
        _ => { c::reject(ctx, prop, "unknown or read-only property"); }
    }
}

fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
