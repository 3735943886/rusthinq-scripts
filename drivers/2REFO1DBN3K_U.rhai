// LG refrigerator 2REFO1DBN3K_U (KR, firmware clip_ble_v2.9.244): device -> IL driver. The record
// layout and the write of 2ROFL2DBN3K_U (fridge_common), with two lengths of its own. Found on one
// unit (2026-12-03) by capturing the LG ThinQ app through rusthinq's LG bridge
// (`rusthinqctl capture`) and comparing with the app and the official lg_thinq integration:
//   - Status records are 65 bytes (2ROFL2DBN3K_U 90, 2ROFL1DBN3K_U 96): 10 EB carries one (the
//     answer to the LG cloud's query on connect), 10 EC the previous then the current one.
//     [1] fridge setpoint 8 - raw, [2] freezer setpoint -14 - raw, [3] express freeze (2 on),
//     [7] any door open, [8] unit (1 = Celsius), as fridge_common reads them. The app's 3 C and
//     -18 C were raw 5 and 4; its change to 4 C came back as raw 4.
//   - Writes are F0 17 + a 120-byte app record: fridge_common's 118-byte one, then FF FF. The
//     app's 4 C write was exactly that with [1] = 4 and [8] = 1 (the zone selector).
//   - [17] 스마트케어+ (1 on, 0 off). The app turns it on with the app record's [17] = 1, and off
//     with [17] = 0 followed by a second record with [4] = 6; the unit then reports [4] 7 -> 2
//     (on again it restores 7 by itself). [4] seems to carry the three sub-features the app
//     shows under it (스마트 안심 보관, AI 신선 케어, 에너지 절약 모드), none of which the app can
//     switch on its own, so it is not published. Read-only here: the same two records sent from
//     Home Assistant switched the unit byte for byte as the app did, but the app shows the LG
//     cloud's own copy of the setting and kept showing 사용 while the unit reported off.
//   - [30] 야간 눈부심 방지 (night glare guard): 0 off, 2 sunset to sunrise, 3 a set time. The app
//     writes it with F0 10 (02, mode 0 / 1 / 2, start and end as Y M D h m s in UTC, 00, interior
//     light %, knock-on light %, light seconds, FF x4); for sunset to sunrise the LG cloud fills in
//     the day's times, so it is read-only here. [26] counts each such write.
//   - 10 3E is the energy report, read as on 2ROFL2DBN3K_U. 10 0A, 10 18, 10 67, 10 75 / 10 76
//     frames are acknowledged but not decoded.
import "aabb_common" as c;
import "fridge_common" as f;
import "il_common" as il;

fn descriptor(ctx) {
    let props = f::props("C");
    props += #{
        express_freeze: #{ type: "binary", rw: true, label: "Express freeze" },
        energy: #{ type: "number", class: "energy", series: "counter", unit: "Wh", label: "Energy" },
        smart_care: #{ type: "binary", category: "diagnostic", label: "Smart Care+" },
        night_glare_guard: #{ type: "select", options: ["off", "sunset_to_sunrise", "scheduled"], category: "diagnostic",
                              label: "Night glare guard" }
    };
    json_stringify(#{ il: 0, kind: "fridge", label: "Refrigerator", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

// Silent: the unit reports on change, and the LG cloud's own status query reaches it on connect.
fn start(ctx) { }

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn night_glare_modes() { #{ "0": "off", "2": "sunset_to_sunrise", "3": "scheduled" } }

fn on_data(ctx, data) {
    f::on_data_celsius(ctx, data, 65);
    let s = f::record(data, 65);
    if s == () || s[8] != 1 { return; }
    if s[17] <= 1 { il::publish_property(ctx, "smart_care", c::on_off(s[17])); }
    let mode = night_glare_modes()[s[30].to_string()];
    if mode != () { il::publish_property(ctx, "night_glare_guard", mode); }
}

// fridge_common's app record and the two bytes this model adds.
fn app() {
    let base = f::app(118);
    base.push(0xff);
    base.push(0xff);
    base
}

fn set_property(ctx, prop, value) {
    switch prop {
        "fridge_setpoint" => {
            let base = app();
            base[1] = 8 - c::to_number(value).to_int();
            base[8] = 1; // zone selector, sent alongside temperature writes
            f::send(ctx, base);
        }
        "freezer_setpoint" => {
            let base = app();
            base[2] = -14 - c::to_number(value).to_int();
            base[8] = 1;
            f::send(ctx, base);
        }
        "express_freeze" => {
            let base = app();
            base[3] = if c::to_bool(value) { 2 } else { 1 };
            f::send(ctx, base);
        }
        _ => { c::reject(ctx, prop, "unknown or read-only property"); }
    }
}

fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
