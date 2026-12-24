// LG refrigerator 2RES1VE61PFA2: port of upstream rethink's driver (commit 7cee9b8). 27-byte status
// records; fridge_common decodes the shared fields, plus
//    6 water filter age in months (0-5 good, 6-12 replace, anything else absent)
//   16 express cool (0 off, 1 on)     17 smart learner (0 off, 1 on)
// 0x10 A8 <door> <0|1> tells the doors apart (1 fridge, 2 freezer). Status only knows that some door
// is open, so an open one names neither, and a closed one closes both, in case an event was missed.
// Writes are the first 41 bytes of the LG app's F0 17 record, with the unit only for the setpoints;
// the smart learner write follows that layout but was not captured. Every frame is acked.
import "aabb_common" as c;
import "fridge_common" as f;
import "table_common" as t;
import "il_common" as il;

fn record_len() { 27 }
fn command_len() { 41 }

fn water_filter() {
    let t = #{};
    for m in 0..13 { t[m.to_string()] = if m < 6 { "good" } else { "replace" }; }
    t
}

fn descriptor(ctx) {
    let props = f::props(f::unit(ctx));
    props += #{
        express_freeze: #{ type: "binary", rw: true, label: "Express freeze" },
        express_cool: #{ type: "binary", rw: true, label: "Express cool" },
        fridge_door: #{ type: "binary", class: "door", label: "Fridge door open" },
        freezer_door: #{ type: "binary", class: "door", label: "Freezer door open" },
        smart_learner: #{ type: "binary", rw: true, label: "Smart learner" },
        water_filter_status: #{ type: "select", options: t::options(water_filter()),
                                category: "diagnostic", label: "Water filter" },
        water_filter_months: #{ type: "number", unit: "months", category: "diagnostic",
                                label: "Water filter age" }
    };
    json_stringify(#{ il: 0, kind: "fridge", label: "Refrigerator", vendor: "LG",
                      model: ctx.model_id(), props: props })
}

fn start(ctx) { f::query(ctx); }

fn publish_config(ctx) { il::publish_il(ctx, descriptor(ctx)); }

fn on_drop(ctx) { il::publish_property(ctx, "available", "false"); }

fn on_data(ctx, data) {
    c::ack(ctx, data);
    let b = c::inner(data, 0x10);
    if b != () && b[1] == 0xa8 {
        if b.len() != 4 || b[3] > 1 { return; }
        if b[2] == 1 { il::publish_property(ctx, "fridge_door", c::on_off(b[3])); }
        else if b[2] == 2 { il::publish_property(ctx, "freezer_door", c::on_off(b[3])); }
        return;
    }
    let s = f::record(data, record_len());
    if s == () { return; }
    if f::publish(ctx, s) { il::publish_il(ctx, descriptor(ctx)); }
    if s[7] == 0 {
        il::publish_property(ctx, "fridge_door", "false");
        il::publish_property(ctx, "freezer_door", "false");
    }
    il::publish_property(ctx, "express_freeze", f::express_freeze(s));
    il::publish_property(ctx, "express_cool", c::on_off(s[16]));
    il::publish_property(ctx, "smart_learner", c::on_off(s[17]));
    let filter = t::name(water_filter(), s[6]);
    if filter == () {
        il::publish_absent(ctx, "water_filter_status");
        il::publish_absent(ctx, "water_filter_months");
    } else {
        il::publish_property(ctx, "water_filter_status", filter);
        il::publish_property(ctx, "water_filter_months", s[6].to_string());
    }
}

fn set_property(ctx, prop, value) {
    let base = f::app(command_len());
    if prop.ends_with("_setpoint") { base = f::with_unit(ctx, base); }
    if f::set(ctx, base, prop, value) { return; }
    let on = if c::to_bool(value) { 1 } else { 0 };
    switch prop {
        "express_cool" => f::write(ctx, base, 16, on),
        "smart_learner" => f::write(ctx, base, 17, on),
        _ => c::reject(ctx, prop, "unknown or read-only property")
    }
}

// il_common validates against the descriptor and rejects invalid commands.
fn on_set_property(ctx, prop, value) {
    let value = il::validate(ctx, prop, value);
    if value != () { set_property(ctx, prop, value); }
}
