// LG induction cooktop WBEI3_WHOLE (KR, "Aries Hybrid2_VER9" in its model file, three
// burners): device -> IL driver, READ-ONLY. Written from one unit's capture (2026-12-05,
// rusthinqctl capture, LG bridge on) while its owner used each burner and said which.
//
// Class 0x42 status: 42 EC carries the previous record and then the current one, 82 bytes
// each. The model file lists 66 Monitoring fields, so its order does not give the offsets;
// these were read from the capture. Burner blocks are 9 bytes, as on WBEI3ANHL:
//   offset 2 left front (the owner's 좌측 아래: power 7, then 9, then 7, off at 20:09),
//   offset 11 right (우측 화구: power 2, turned off before it lit),
//   offset 20 left rear (좌측 위: power 1).
// Within a block:
//   +0 state: 1 while the burner cooked, 0 before it lit and after it was turned off; the model
//      file's cooktopState enum is INIT, COOKING_IN_PROGRESS, PAUSED, LOCK, so 0 / 1 are the
//      first two (2 and 3 were never seen and are not published);
//   +1 power level, set on the panel before the burner lit (the model file: 0-11);
//   +2/+3/+4 cooking time, seconds / minutes / hours (counted up while lit);
//   +5 timer display, 1 with +6/+7/+8 the remaining seconds / minutes / hours: every burner
//      started a 1-hour countdown (from 1:00:00) although the owner set no timer, matching the
//      model file's cooktopTimerDefault (60 in the unit's cloud snapshot). What happens when it
//      reaches zero was not captured, so it is published only as the burner timer's time left.
// While a burner is lit the unit reports about once a minute (at :00 and :01 of each counted
// minute), so both times are published in whole minutes: cooking time rounded down, timer
// remaining rounded up (as a countdown display shows it).
// Not published: [0] (the model file's WiFiAccess bitset: 5, 4 or 0, FOTA / remote start /
// recipe download), and [69], which alternated 9 / 10 only while the left front burner was at
// power 9 (meaning unknown). No command has been captured, so nothing is ever sent.

import "aabb_common" as c;
import "il_common" as il;

fn record_len() { 82 }
fn cooking_state() { 1 }

fn burners() {
    [
        #{ key: "lf", offset: 2, label: "Left front burner" },
        #{ key: "rf", offset: 11, label: "Right burner" },
        #{ key: "lr", offset: 20, label: "Left rear burner" }
    ]
}

fn descriptor(ctx) {
    let props = #{
        available: #{ type: "binary", role: "available" },
        cooking: #{ type: "binary", class: "heat" }
    };
    for b in burners() {
        props[b.key] = #{ type: "binary", group: b.key, label: b.label };
        props[b.key + "_power_level"] = #{ type: "number", series: "gauge", group: b.key, label: b.label + " power level" };
        props[b.key + "_cooking_time"] = #{ type: "number", class: "duration", unit: "min", group: b.key,
                                            label: b.label + " cooking time" };
        props[b.key + "_timer_remaining"] = #{ type: "number", class: "duration", unit: "min", group: b.key,
                                               label: b.label + " timer remaining" };
    }
    json_stringify(#{ il: 0, kind: "cooktop", label: "Cooktop", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

// The cooktop reports on change; a reload re-decodes the kept record and sends nothing.
fn start(ctx) {
    let kept = ctx.state_get("last_record");
    if kept != () { publish_record(ctx, hex_decode(kept)); }
}

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let inner = c::inner(data, 0x42);
    let o = c::common_status_offset(inner, record_len());
    if o == () { return; }
    let r = inner.extract(o, record_len());
    ctx.state_set("last_record", hex_encode_upper(r));
    publish_record(ctx, r);
}

// Whole minutes of the seconds / minutes / hours bytes at `at`, rounded down or up.
fn minutes_down(r, at) { r[at + 2] * 60 + r[at + 1] }
fn minutes_up(r, at) { minutes_down(r, at) + if r[at] > 0 { 1 } else { 0 } }

fn publish_record(ctx, r) {
    il::publish_property(ctx, "available", "true");
    let any_on = false;
    let any_unknown = false;
    for b in burners() {
        let o = b.offset;
        let state = r[o];
        if state == cooking_state() { any_on = true; }
        if state == 0 || state == cooking_state() {
            il::publish_property(ctx, b.key, if state == cooking_state() { "true" } else { "false" });
        } else {
            any_unknown = true;
            il::publish_absent(ctx, b.key);
        }
        il::publish_property(ctx, b.key + "_power_level", r[o + 1].to_string());
        il::publish_property(ctx, b.key + "_cooking_time", minutes_down(r, o + 2).to_string());
        if r[o + 5] == 1 {
            il::publish_property(ctx, b.key + "_timer_remaining", minutes_up(r, o + 6).to_string());
        } else {
            il::publish_absent(ctx, b.key + "_timer_remaining");
        }
    }
    // A burner in a state never seen (the model file's PAUSED or LOCK) may still be heating.
    if any_on {
        il::publish_property(ctx, "cooking", "true");
    } else if any_unknown {
        il::publish_absent(ctx, "cooking");
    } else {
        il::publish_property(ctx, "cooking", "false");
    }
}

fn on_set_property(ctx, prop, value) {
    // Every property is read-only, so il::validate publishes the reject; nothing is sent.
    let value = il::validate(ctx, prop, value);
    if value != () { c::reject(ctx, prop, "read-only on this model"); }
}
