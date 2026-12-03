// LG wine cellar 2REW2KRNV1__2. Captured and exercised on the owner's appliance,
// November 2026: independent upper/lower setpoints, lighting and the door.
// Class 0x15 EB/EC carry 33-byte records. Setpoints read as 19 - wire.
// Owner-confirmed Celsius ranges: upper 12..18, lower 5..12, step 1.
// Captured writes cover upper 12/13, lower 11/12, always-mode 30/70/100%
// and disabled lighting. Other supported setpoints/brightness levels use the
// same encoding and confirmed UI ranges, with no separate capture of each.
// Lighting mode: 0 disabled, 1 always, 2 scheduled. Schedule editing is pending.
// An explicit ON restores the last reported always-mode brightness, or the
// captured 70% default when this session has no remembered value.
// 3E energy is the appliance's BE uint16 Wh total over 96 reports; 96 -> 1
// starts at the next report's delta. Observed resets drift around KST 09:00.
// Temperature/lighting writes wait for the appropriate fresh status except
// explicit lighting ON/OFF, which select a target mode directly.

import "aabb_common" as c;
import "il_common" as il;
import "table_common" as t;

fn descriptor(ctx) {
    json_stringify(#{
        il: 0, kind: "fridge", label: "Wine cellar", vendor: "LG", model: ctx.model_id(),
        props: #{
            available: #{ type: "binary", role: "available", label: "Connection" },
            energy: #{ type: "number", class: "energy", series: "counter", unit: "Wh",
                       label: "Appliance cycle energy" },
            door: #{ type: "binary", class: "door", label: "Door open" },
            light_mode: #{ type: "select", options: t::options(lighting_modes()),
                           label: "Lighting mode" },
            light_enabled: #{ type: "binary", rw: true, label: "Lighting enabled" },
            light_brightness_reported: #{ type: "number", min: 0, max: 100, step: 10,
                                         unit: "%", label: "Reported lighting brightness" },
            light_brightness: #{ type: "number", rw: true, min: 10, max: 100, step: 10,
                                unit: "%", label: "Lighting brightness",
                                requires: #{ prop: "light_mode", "in": ["always"] } },
            upper_setpoint: #{ type: "number", rw: true, class: "temperature",
                               unit: "°C", min: 12, max: 18, step: 1,
                               label: "Upper compartment setpoint" },
            lower_setpoint: #{ type: "number", rw: true, class: "temperature",
                               unit: "°C", min: 5, max: 12, step: 1,
                               label: "Lower compartment setpoint" }
        }
    })
}

fn start(ctx) {
    // Reloads retain ctx state; explicitly require a new status before writing.
    ctx.state_set("lighting_ready", false);
    ctx.state_set("upper_ready", false);
    ctx.state_set("lower_ready", false);
    // Captured 2026-11-15: AA0EF0ED1211010000010400EBBB -> class 0x15 EB.
    ctx.send_raw(aabb_wrap(hex_decode("f0ed1211010000010400")));
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn on_drop(ctx) {
    ctx.state_set("lighting_ready", false);
    ctx.state_set("upper_ready", false);
    ctx.state_set("lower_ready", false);
    il::publish_property(ctx, "available", "false");
}

fn lighting_modes() { #{ "0": "disabled", "1": "always", "2": "scheduled" } }

fn publish_setpoint(ctx, prop, wire, minimum, maximum) {
    let temperature = 19 - wire.to_int();
    if temperature < minimum || temperature > maximum {
        il::publish_absent(ctx, prop);
        return false;
    }
    il::publish_property(ctx, prop, temperature.to_string());
    true
}

fn valid_frame(data) {
    let size = data.len();
    if size != 11 && size != 39 && size != 72 { return false; }
    if data[0] != 0xaa || data[1] != size || data[2] != 0x15 || data[size - 1] != 0xbb { return false; }
    let sum = 0;
    for i in 0..(size - 2) { sum += data[i]; }
    ((sum & 255) ^ 0x55) == data[size - 2]
}

fn on_data(ctx, data) {
    if !valid_frame(data) { return; }
    let body = c::inner(data, 0x15);
    if body == () { return; }
    if body.len() == 7 && body[1] == 0x3e {
        let sequence = body[6].to_int();
        if sequence < 1 || sequence > 96 { return; }
        il::publish_property(ctx, "energy", (body[4] * 256 + body[5]).to_string());
        return;
    }
    let offset = c::common_status_offset(body, 33);
    if offset == () { return; }
    let door = body[offset + 4];
    if door == 0 || door == 1 {
        il::publish_property(ctx, "door", (door == 1).to_string());
    } else {
        il::publish_absent(ctx, "door");
    }
    // Temperature and lighting are independent: a bad light field must not
    // suppress otherwise valid temperature reports, or vice versa.
    ctx.state_set("upper_ready",
        publish_setpoint(ctx, "upper_setpoint", body[offset + 1], 12, 18));
    ctx.state_set("lower_ready",
        publish_setpoint(ctx, "lower_setpoint", body[offset + 3], 5, 12));
    let mode = t::name(lighting_modes(), body[offset + 32]);
    let brightness = body[offset + 23].to_int();
    ctx.state_set("lighting_ready", false);
    if mode == () {
        il::publish_absent(ctx, "light_mode");
    } else {
        il::publish_property(ctx, "light_mode", mode);
    }
    if mode == "always" || mode == "disabled" {
        il::publish_property(ctx, "light_enabled", (mode == "always").to_string());
    } else {
        il::publish_absent(ctx, "light_enabled");
    }
    if brightness > 100 || brightness % 10 != 0 {
        il::publish_absent(ctx, "light_brightness_reported");
        il::publish_absent(ctx, "light_brightness");
        return;
    }
    il::publish_property(ctx, "light_brightness_reported", brightness.to_string());
    if brightness >= 10 {
        il::publish_property(ctx, "light_brightness", brightness.to_string());
    } else {
        // A disabled-mode report of 0 is not a supported slider setting.
        il::publish_absent(ctx, "light_brightness");
    }
    ctx.state_set("lighting_ready", mode == "always");
    if mode == "always" && brightness >= 10 {
        ctx.state_set("last_always_brightness", brightness);
    }
}

// Captured always-mode template. Only B[8] (percentage) changes.
// Schedule bytes are zero because this command always selects always mode.
fn brightness_frame(percent) {
    let message = hex_decode("f01008110001010d46000000000000000000000000");
    message[8] = percent;
    aabb_wrap(message)
}

// App's always -> disabled command, captured and echoed by this appliance:
// AA0BF010080300000095BB. No schedule or brightness bytes are overwritten.
fn disable_frame() { aabb_wrap(hex_decode("f0100803000000")) }

// Literal 35-byte F0 17 body from the app capture. Non-FF fixed bytes
// (including B[10]=01, B[19]=00, B[31..33]=00) are preserved.
// The other zone remains FF: never copy its possibly stale setpoint.
fn temperature_frame(prop, temperature) {
    let message = hex_decode("f017ffffffffffffffff01ffffffffffffffff00ffffffffffffffffffffff000000ff");
    let position = if prop == "upper_setpoint" { 3 } else { 5 };
    message[position] = 19 - temperature;
    aabb_wrap(message)
}

fn on_set_property(ctx, prop, value) {
    // Validate even if the host has not called publish_config yet.
    if ctx.state_get("__il_descriptor") == () {
        il::publish_il(ctx, descriptor(ctx));
    }
    let checked = il::validate(ctx, prop, value);
    if checked == () { return; }
    if prop == "upper_setpoint" || prop == "lower_setpoint" {
        let ready = if prop == "upper_setpoint" { "upper_ready" } else { "lower_ready" };
        if ctx.state_get(ready) != true {
            c::reject(ctx, prop, "wait for a new valid temperature status report");
            return;
        }
        let temperature = checked.parse_float().round().to_int();
        ctx.send_raw(temperature_frame(prop, temperature));
        // Wait for EC status; do not publish the requested temperature here.
        return;
    }
    if prop == "light_enabled" {
        // An explicit target needs no previous mode, unlike a toggle.
        // Prevent slider writes until the mode response arrives.
        ctx.state_set("lighting_ready", false);
        if checked == "false" {
            ctx.send_raw(disable_frame());
        } else {
            let remembered = ctx.state_get("last_always_brightness");
            let percent = if remembered == () { 70 } else { remembered };
            ctx.send_raw(brightness_frame(percent));
        }
        return;
    }
    if prop != "light_brightness" {
        c::reject(ctx, prop, "unknown or read-only property");
        return;
    }
    if ctx.state_get("lighting_ready") != true {
        c::reject(ctx, prop, "wait for a new always-mode status report");
        return;
    }
    let percent = checked.parse_float().round().to_int();
    ctx.send_raw(brightness_frame(percent));
    // Only the next appliance status may change the displayed brightness.
}
