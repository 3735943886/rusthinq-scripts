// IL output for drivers that speak the IL: `import "il_common" as il;`. rusthinq itself is
// IL-agnostic: it only carries `ctx.publish_raw(topic, payload, retain)` to MQTT and delivers
// `<prefix>/<id>/<prop>/set` commands to `on_set_property`. Everything below (descriptor,
// values, command validation and rejects) is this repository's, per il.md / il-mqtt.md.
//
// A driver publishes through `il::publish_il(ctx, descriptor)`, `il::publish_property(ctx,
// prop, value)` and `il::publish_event(ctx, suffix, payload)`, and validates a command before
// acting on it:
//
//   fn on_set_property(ctx, prop, value) {
//       let value = il::validate(ctx, prop, value);
//       if value != () { set_property(ctx, prop, value); }
//   }
//
// Shown names (optional). A driver, or its family module, whose app names options and properties
// in another language defines `fn shown_names(prop)`, returning #{ canonical option: shown name }
// for that property or (), and `fn shown_labels()`, a map from property to label. The driver
// keeps working with its canonical names: the descriptor lists the shown names, publish_property
// and publish_event emit them, and validate hands the driver back the canonical one. An option
// with no shown name keeps its canonical one. Nothing is stored: the host bounds driver state.

fn names_for(prop) {
    if is_def_fn("shown_names", 1) { shown_names(prop) } else { () }
}

fn shown(ctx, prop, value) {
    if type_of(value) != "string" { return value; }
    let table = names_for(prop);
    if table == () { return value; }
    table[value] ?? value
}

fn canonical(ctx, prop, value) {
    let table = names_for(prop);
    if table == () { return value; }
    for key in table.keys() { if table[key] == value { return key; } }
    value
}

fn publish_property(ctx, prop, value) {
    value = shown(ctx, prop, value);
    let values = ctx.state_get("__il_values");
    if values == () { values = #{}; }
    values[prop] = value;
    ctx.state_set("__il_values", values);
    ctx.publish_raw(ctx.device_topic() + "/" + prop, value, true);
}

// The property no longer has a value (il.md V-1): an empty retained payload (il-mqtt.md M-10),
// rather than a placeholder.
fn publish_absent(ctx, prop) {
    let values = ctx.state_get("__il_values");
    if values != () && values.contains(prop) {
        values.remove(prop);
        ctx.state_set("__il_values", values);
    }
    ctx.publish_raw(ctx.device_topic() + "/" + prop, "", true);
}

fn publish_event(ctx, suffix, payload) {
    if suffix == "reject" {
        let doc = json_parse(payload);
        if doc.code == () { doc.code = "invalid_value"; }
        payload = json_stringify(doc);
    } else {
        payload = shown(ctx, suffix, payload);
    }
    ctx.publish_raw(ctx.device_topic() + "/" + suffix, payload, false);
}

fn publish_il(ctx, text) {
    let doc = json_parse(text);
    doc.id = ctx.id();
    doc.source = "rusthinq";
    if doc["x-mqtt"] == () {
        let base = ctx.device_topic();
        let root = base.sub_string(0, base.len() - ctx.id().len());
        doc["x-mqtt"] = #{state: root + "{id}/{prop}", set: root + "{id}/{prop}/set", reject: root + "{id}/reject"};
    }
    let labels = if is_def_fn("shown_labels", 0) { shown_labels() } else { () };
    if doc.props != () && (labels != () || is_def_fn("shown_names", 1)) {
        for prop in doc.props.keys() {
            let definition = doc.props[prop];
            if labels != () && labels[prop] != () { definition.label = labels[prop]; }
            if definition.options != () {
                let options = [];
                for option in definition.options { options.push(shown(ctx, prop, option)); }
                definition.options = options;
            }
            if type_of(definition.requires) == "map" && definition.requires["in"] != () {
                let wanted = [];
                for option in definition.requires["in"] { wanted.push(shown(ctx, definition.requires.prop, option)); }
                definition.requires["in"] = wanted;
            }
            doc.props[prop] = definition;
        }
    }
    ctx.state_set("__il_descriptor", doc);
    ctx.publish_raw(ctx.device_topic() + "/descriptor", json_stringify(doc), true);
    // The broker keeps each property's last value, which a driver version without shown names
    // published under its canonical name. A reload keeps the published values: such a value is
    // republished as its shown name. A new session knows none of them: each writable select with
    // shown names is cleared, as the device's next record restores what it reports and a choice
    // only the last session held is gone with it.
    let values = ctx.state_get("__il_values");
    if is_def_fn("shown_names", 1) && doc.props != () {
        if values == () {
            for prop in doc.props.keys() {
                let definition = doc.props[prop];
                if definition.type == "select" && definition.rw == true && names_for(prop) != () { publish_absent(ctx, prop); }
            }
        } else {
            for prop in values.keys() {
                let table = names_for(prop);
                if table != () && table[values[prop]] != () { publish_property(ctx, prop, values[prop]); }
            }
        }
    }
    // The host initializes drivers only for online devices. Reinitialization
    // restores availability without waiting for an appliance state report.
    if doc.props != () {
        for prop in doc.props.keys() {
            let definition = doc.props[prop];
            if definition.role == "available" {
                publish_property(ctx, prop, "true");
            }
        }
    }
}

fn to_bool(text) {
    if type_of(text) != "string" { return (); }
    text.trim();
    let value = text.to_lower();
    if ["true", "on", "1"].contains(value) { return true; }
    if ["false", "off", "0"].contains(value) { return false; }
    ()
}

fn reject(ctx, prop, code, reason) {
    publish_event(ctx, "reject", json_stringify(#{prop: prop, code: code, reason: reason}));
    ()
}

// The canonical value for a command against the published descriptor, or () after publishing
// its reject. Without a descriptor the value passes through unchanged.
fn validate(ctx, prop, value) {
    let doc = ctx.state_get("__il_descriptor");
    if doc == () || doc.props == () { return value; }
    let def = doc.props[prop];
    if def == () { return reject(ctx, prop, "unknown_property", "unknown property"); }
    if def.type != "trigger" && def.rw != true { return reject(ctx, prop, "read_only", "read-only property"); }
    let values = ctx.state_get("__il_values");
    if type_of(def.requires) == "string" {
        if values == () || to_bool(values[def.requires]) != true {
            return reject(ctx, prop, "requires_unmet", "requires " + def.requires);
        }
    } else if type_of(def.requires) == "map" {
        let requirement = def.requires;
        if values == () || requirement["in"] == () || !requirement["in"].contains(values[requirement.prop]) {
            return reject(ctx, prop, "requires_unmet", "requires " + requirement.prop);
        }
    }
    switch def.type {
        "binary" => {
            let canonical = to_bool(value);
            if canonical == () { return reject(ctx, prop, "invalid_value", "not a boolean"); }
            return canonical.to_string();
        }
        "number" => {
            let n = (); try { let trimmed = value; trimmed.trim(); n = trimmed.parse_float(); } catch {}
            if n == () || n.is_nan() || n.is_infinite() { return reject(ctx, prop, "invalid_value", "not a number"); }
            if def.min != () && n < def.min { return reject(ctx, prop, "out_of_range", "below the minimum of " + def.min); }
            if def.max != () && n > def.max { return reject(ctx, prop, "out_of_range", "above the maximum of " + def.max); }
            if def.step != () && def.step > 0 {
                let base = if def.min == () { 0.0 } else { def.min };
                let steps = (n - base) / def.step;
                if abs(steps - round(steps)) > 0.000000001 { return reject(ctx, prop, "bad_step", "not a multiple of step"); }
            }
            return n.to_string();
        }
        "select" => {
            if def.options != () && !def.options.contains(value) { return reject(ctx, prop, "invalid_value", "not one of the options"); }
            return canonical(ctx, prop, value);
        }
        "text" => { if value == "" { return reject(ctx, prop, "invalid_value", "empty text"); } }
    }
    value
}
