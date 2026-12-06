// LG Styler ST_R_ETH01Y_: device -> IL driver. Port of the owner's rethink
// TypeScript driver (styler_st_r_eth01y.ts, adapted from kshexe's), whose frames were
// captured against a real unit on 2026-09-09..18. This model does NOT use the plain
// EB/EC status family: status rides a MSG_TUNNEL envelope (from-device class 0x31,
// byte 1 = 0x0a), and all writes are F0 E5 settings writes
// (`f0 e5 00 02 01 ff <n> [<key> <value>]*n`; the reserve key 0x7f is 16-bit).
//
//   power      key 0x02, 0/1. Its command echo is not readable (one ambiguous
//              capture), so - as in the TS driver - the write is published
//              optimistically and the status record's power byte confirms it.
//   course     a local selection only (no frame): what the next `start` will use.
//              Defaults to the appliance's own default course (강력 스타일링, 0x04).
//   start      one 4-key write: course, key 0x23 = 0 (present in every capture,
//              meaning unconfirmed, reproduced literally), reserve 0x7f = 0,
//              operation key 0x03 = 1.
//   smart care keys 0x1c (fine dust), 0x1b (humidity), 0x1a (night care), captured in
//              both directions; published optimistically like the TS driver. The
//              status record carries no readback for them, so a write that never
//              lands stays published as set.
//
// Status record (36 bytes, extracted from the tunnel envelope the FX___S way):
//   [2] course id, [6] expected duration in minutes, [9] power (nonzero = on),
//   [20] smart care bits (1 fine dust, 2 humidity, 3 night care; 0 = master),
//   [23]/[25] night care start/end hour.
//   The record start (records from payload[10], body[14] overall) sits one byte
//   later than aabb_common::enveloped_status (body[13]). This model's framing
//   differs, but the offset is NOT yet verified against a raw live capture of
//   this model - the tests are constructed on the same assumption. Check this
//   offset first when a capture becomes available.
//   The course id resets to 0 while off, so active_course / duration_minutes are
//   only published while on. A course id with no confirmed name publishes
//   `unknown_<id>` (the TS driver's fallback).
// Notifications arrive as <0x31> 72 00 <code>: 0 = styling_is_complete,
// 100 = error_has_occurred (one sample only - tentative, as in the TS driver).
// They are published as non-retained events carrying {"event_type": ...}, the TS
// driver's shape. The write ack (<sub> 00 e5 00) is recognised and ignored.

import "aabb_common" as c;
import "table_common" as t;
import "il_common" as il;

fn courses() {
    #{
        "1": "styling_standard", "2": "styling_ai", "3": "styling_quick", "4": "styling_intensive",
        "5": "suit_coat", "6": "wool_knit", "9": "fine_dust", "10": "sterilize_standard",
        "11": "virus", "13": "dress_shirts", "14": "auto_dry", "15": "room_dehumidify",
        "17": "bedding_sterilize", "18": "fur_leather_care", "19": "padding_dry", "20": "padding_care",
        "23": "timed_dry", "27": "snow_rain_dry", "28": "blanket_warm", "29": "scarf_care",
        "31": "baby_clothes_sterilize", "37": "doll_sterilize", "42": "jeans_care"
    }
}

fn descriptor(ctx) {
    let props = #{
        available: #{ type: "binary", role: "available" },
        power: #{ type: "binary", rw: true, label: "Power" },
        course: #{ type: "select", rw: true, options: t::options(courses()), label: "Course for next start" },
        start: #{ type: "trigger", label: "Start course" },
        active_course: #{ type: "text", category: "diagnostic", label: "Active course" },
        duration_minutes: #{ type: "number", class: "duration", unit: "min", category: "diagnostic", label: "Course duration" },
        notification: #{ type: "text", category: "diagnostic", label: "Notification" },
        smart_care_fine_dust: #{ type: "binary", rw: true, category: "config", label: "Smart care fine dust" },
        smart_care_humidity: #{ type: "binary", rw: true, category: "config", label: "Smart care humidity" },
        smart_care_night_care: #{ type: "binary", rw: true, category: "config", label: "Smart care night care" }
    };
    json_stringify(#{ il: 0, kind: "clothing_care", label: "Styler", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn start(ctx) {
    // The TS driver publishes the initially selected course from its constructor.
    il::publish_property(ctx, "course", t::name(courses(), selected(ctx)));
    // A watched hot reload re-announces the entities, and an idle styler sends no record
    // to refill them (no status-request frame is known for this model). Republish what
    // the kept driver state already knows; a fresh attach has nothing kept and waits for
    // the styler's own record as before. Nothing is sent to the appliance.
    let power = ctx.state_get("power");
    if power != () { il::publish_property(ctx, "power", if power { "true" } else { "false" }); }
    if ctx.state_get("course_shown") == true {
        il::publish_property(ctx, "active_course", ctx.state_get("shown_course"));
        il::publish_property(ctx, "duration_minutes", ctx.state_get("shown_duration"));
    }
    let bits = ctx.state_get("smart_care_bits");
    if bits != () { publish_smart_care(ctx, bits); }
}

fn publish_smart_care(ctx, bits) {
    il::publish_property(ctx, "smart_care_fine_dust", c::on_off((bits >> 1) & 1));
    il::publish_property(ctx, "smart_care_humidity", c::on_off((bits >> 2) & 1));
    il::publish_property(ctx, "smart_care_night_care", c::on_off((bits >> 3) & 1));
}

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn selected(ctx) {
    let v = ctx.state_get("selected_course");
    if v == () { 4 } else { v } // 강력 스타일링, the appliance's own default
}

// Builds `f0 e5 00 02 01 ff <n> [<key> <value>]*n`; a pair value may be a two-byte
// array for the 16-bit reserve key.
fn settings_write(ctx, pairs) {
    let msg = [0xf0, 0xe5, 0x00, 0x02, 0x01, 0xff, pairs.len()];
    for pair in pairs {
        msg.push(pair[0]);
        if type_of(pair[1]) == "array" { msg.push(pair[1][0]); msg.push(pair[1][1]); }
        else { msg.push(pair[1]); }
    }
    ctx.send_raw(aabb_wrap(msg));
}

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let body = c::inner(data, 0x31);
    if body == () { return; }

    // Write ack: <sub> 00 e5 00 - confirms the write landed, nothing to publish.
    if body.len() == 4 && body[1] == 0x00 && body[2] == 0xe5 && body[3] == 0x00 { return; }

    // Notification channel: <0x31> 72 00 <code>; frame length is not fixed.
    if body[1] == 0x72 && body.len() > 3 && body[2] == 0 {
        let name = t::name(#{ "0": "styling_is_complete", "100": "error_has_occurred" }, body[3]);
        if name != () {
            il::publish_event(ctx, "notification", json_stringify(#{ event_type: name }));
        }
        return;
    }

    // Status record inside the MSG_TUNNEL envelope.
    if body[1] == 0x0a {
        let extended = body.len() >= 4 && (body[2] * 256 + body[3]) == body.len() + 4;
        let payload = if extended { body.extract(4) } else { body.extract(2) };
        if payload.len() <= 6 { return; }
        let offset = if payload[6] == 0xec { 36 } else if payload[6] == 0xeb { 0 } else { -1 };
        if offset < 0 { return; }
        let records = payload.extract(10);
        if records.len() < offset + 36 { return; }
        record(ctx, records.extract(offset, 36));
    }
}

fn record(ctx, r) {
    il::publish_property(ctx, "available", "true");
    let on = r[9] != 0;
    // Smart care flags live in [20] (mapped live 2026-11-06 by toggling each setting and
    // checking the cloud): bit 1 fine dust, bit 2 humidity, bit 3 night care; bit 0 stayed
    // set throughout (the cloud's smart-care master switch). The writes stay optimistic and
    // this confirms them, since the styler answers each write with a fresh record.
    publish_smart_care(ctx, r[20]);
    ctx.state_set("smart_care_bits", r[20]);
    // The TS driver publishes power only when it changes.
    if ctx.state_get("power") != on {
        ctx.state_set("power", on);
        il::publish_property(ctx, "power", if on { "true" } else { "false" });
    }
    if on {
        let name = t::name(courses(), r[2]);
        if name == () { name = "unknown_" + r[2].to_string(); }
        il::publish_property(ctx, "active_course", name);
        il::publish_property(ctx, "duration_minutes", r[6].to_string());
        ctx.state_set("course_shown", true);
        ctx.state_set("shown_course", name);
        ctx.state_set("shown_duration", r[6].to_string());
    } else if ctx.state_get("course_shown") != false {
        // Clear the course published while on. Keyed on what was published, not on a
        // power change: a remote power-off already set the power state optimistically,
        // so the off record is not a "change" here (seen live 2026-11-06).
        il::publish_absent(ctx, "active_course");
        il::publish_absent(ctx, "duration_minutes");
        ctx.state_set("course_shown", false);
    }
}

fn set_property(ctx, prop, value) {
    switch prop {
        "power" => {
            let on = c::to_bool(value);
            settings_write(ctx, [[0x02, if on { 1 } else { 0 }]]);
            ctx.state_set("power", on);
            il::publish_property(ctx, "power", value); // optimistic; the record confirms
        }
        "smart_care_fine_dust" => {
            settings_write(ctx, [[0x1c, if c::to_bool(value) { 1 } else { 0 }]]);
            il::publish_property(ctx, "smart_care_fine_dust", value); // optimistic
        }
        "smart_care_humidity" => {
            settings_write(ctx, [[0x1b, if c::to_bool(value) { 1 } else { 0 }]]);
            il::publish_property(ctx, "smart_care_humidity", value); // optimistic
        }
        "smart_care_night_care" => {
            settings_write(ctx, [[0x1a, if c::to_bool(value) { 1 } else { 0 }]]);
            il::publish_property(ctx, "smart_care_night_care", value); // optimistic
        }
        "course" => {
            let code = t::code(courses(), value);
            if code == () { c::reject(ctx, prop, "unknown course"); return; }
            ctx.state_set("selected_course", code);
            il::publish_property(ctx, "course", value); // a selection, not a frame
        }
        "start" => {
            settings_write(ctx, [
                [0x0a, selected(ctx)],
                [0x23, 0],
                [0x7f, [0, 0]],
                [0x03, 1]
            ]);
        }
        _ => { c::reject(ctx, prop, "unknown or read-only property"); }
    }
}

fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
