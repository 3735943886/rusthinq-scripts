import "runtime_test" as runtime;

// Tests of 2RES1VE61PFA2, ported from upstream rethink's test suite (commit 7cee9b8; captures of the
// two-door unit and of the commands the LG app sent). fahrenheit, filter_6, filter_ff and learner_off
// are the initial capture with those bytes changed, as upstream constructs them.

fn initial_closed() { "AA2110EB0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020288BB" }
fn door_open() { "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB" }
fn door_closed() { "AA3C10EC0206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB" }
fn did_open() { "AA3C10EC0206030102000600010001FFFFFF00FF0000FFFFFFFFFFFFFF02790206030102000601010001FFFFFF00FF0000FFFFFFFFFFFFFF0279BABB" }
fn did_closed() { "AA3C10EC0206030102000601010001FFFFFF00FF0000FFFFFFFFFFFFFF02790206030102000600010001FFFFFF00FF0000FFFFFFFFFFFFFF0279BABB" }
fn fahrenheit() { "AA2110EB0206090107000200000001FFFFFF00FF0001FFFFFFFFFFFFFF020289BB" }
fn filter_6() { "AA2110EB0206090207000600010001FFFFFF00FF0101FFFFFFFFFFFFFF0202B6BB" }
fn filter_ff() { "AA2110EB020609010700FF00010001FFFFFF00FF0001FFFFFFFFFFFFFF02028FBB" }
fn learner_off() { "AA2110EB0206090107000200010001FFFFFF00FF0000FFFFFFFFFFFFFF020289BB" }

// property, value, the command, the appliance's response
fn controls() {
    [
        ["fridge_setpoint", "3", "AA2FF017FF05FFFFFFFFFFFF01FFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF91BB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020205090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02025ABB"],
        ["fridge_setpoint", "2", "AA2FF017FF06FFFFFFFFFFFF01FFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF90BB",
         "AA3C10EC0205090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02025ABB"],
        ["freezer_setpoint", "-22", "AA2FF017FFFF08FFFFFFFFFF01FFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF92BB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206080107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02025ABB"],
        ["freezer_setpoint", "-23", "AA2FF017FFFF09FFFFFFFFFF01FFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFF9DBB",
         "AA3C10EC0206080107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02025ABB"],
        ["express_cool", "true", "AA2FF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF01FFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFFEBBB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0101FFFFFFFFFFFFFF020244BB"],
        ["express_cool", "false", "AA2FF017FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF00FFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFFE8BB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0101FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB"],
        ["express_freeze", "true", "AA2FF017FFFFFF02FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFFEABB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090207000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB"],
        ["express_freeze", "false", "AA2FF017FFFFFF01FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF000000FFFF00FFFFFFFF00FFFFFFFFFFFFFFFFFFEBBB",
         "AA3C10EC0206090207000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB"],
    ]
}

fn doors() {
    [
        "AA0810A8020138BB",
        "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB",
        "AA0810A8020039BB",
        "AA3C10EC0206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB",
        "AA0810A8010139BB",
        "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB",
        "AA0810A801003EBB",
        "AA3C10EC0206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB",
    ]
}

fn overlaps() {
    [
        ["AA0810A8020138BB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB",
         "AA0810A8010139BB",
         "AA0810A8020039BB",
         "AA0810A801003EBB",
         "AA3C10EC0206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB"],
        ["AA0810A8010139BB",
         "AA3C10EC0206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB",
         "AA0810A8020138BB",
         "AA0810A801003EBB",
         "AA0810A8020039BB",
         "AA3C10EC0206090107000201010001FFFFFF00FF0001FFFFFFFFFFFFFF02020206090107000200010001FFFFFF00FF0001FFFFFFFFFFFFFF020244BB"],
    ]
}

fn last(d) { let s = d.sent(); hex_encode_upper(s[s.len() - 1]) }

fn ready() { let d = device(); d.start(); d.feed(initial_closed()); d }
fn door_states(d) { [d.property("fridge_door"), d.property("freezer_door"), d.property("door")] }

// status request; real initial and delta captures
fn test_the_captured_status() {
    let d = device();
    d.start();
    expect_eq(last(d), "AA0EF0ED1211010000010400EBBB");
    d.feed(initial_closed());
    expect_props(d, #{ fridge_setpoint: "2", freezer_setpoint: "-23", door: "false", express_cool: "false",
                       express_freeze: "false", water_filter_months: "2", water_filter_status: "good",
                       smart_learner: "true" });
    let props = runtime::descriptor(d).props;
    expect_eq(props.fridge_setpoint.unit, "°C");
    expect_eq([props.fridge_setpoint.min, props.fridge_setpoint.max], [1, 7]);
    expect_eq([props.freezer_setpoint.min, props.freezer_setpoint.max], [-23, -15]);
    d.feed(door_open()); expect_props(d, #{ door: "true" });
    d.feed(door_closed()); expect_props(d, #{ door: "false" });
}

// individual physical captures update the correct compartment; the aggregate names neither
fn test_the_individual_doors() {
    let d = ready();
    expect_eq(door_states(d), ["false", "false", "false"]);
    let expected = [["false", "true", "false"], ["false", "true", "true"], ["false", "false", "true"],
                    ["false", "false", "false"], ["true", "false", "false"], ["true", "false", "true"],
                    ["false", "false", "true"], ["false", "false", "false"]];
    for i in 0..8 {
        d.feed(doors()[i]);
        expect_eq(door_states(d), expected[i]);
    }
}

// physical overlaps preserve the other open compartment through partial closure in both orders
fn test_overlapping_doors() {
    let f = "false";
    let t = "true";
    let expected = [
        [[f, t, f], [f, t, t], [t, t, t], [t, f, t], [f, f, t], [f, f, f]],
        [[t, f, f], [t, f, t], [t, t, t], [f, t, t], [f, f, t], [f, f, f]],
    ];
    for order in 0..2 {
        let d = ready();
        for i in 0..6 {
            d.feed(overlaps()[order][i]);
            expect_eq(door_states(d), expected[order][i]);
        }
    }
}

// Door-in-Door captures (another unit) keep the fridge-side sensor open until both doors close
fn test_door_in_door() {
    let d = device();
    d.feed(did_closed()); expect_eq(door_states(d), ["false", "false", "false"]);
    d.feed(doors()[4]); expect_eq(door_states(d), ["true", "false", "false"]);
    d.feed(did_open()); expect_eq(door_states(d), ["true", "false", "true"]);
    d.feed(doors()[6]); expect_eq(door_states(d), ["false", "false", "true"]);
    d.feed(did_closed()); expect_eq(door_states(d), ["false", "false", "false"]);
}

// closed captures resynchronize both compartments after missed close events
fn test_a_closed_status_closes_both_doors() {
    for frame in [initial_closed(), door_closed()] {
        let d = device();
        d.feed(doors()[0]);
        d.feed(doors()[4]);
        expect_eq(door_states(d), ["true", "true", ()]);
        d.feed(frame);
        expect_eq(door_states(d), ["false", "false", "false"]);
    }
}

// unconfirmed channels and malformed A8 events leave all door states unchanged
fn test_other_door_events_are_ignored() {
    let d = ready();
    d.feed(doors()[0]);
    d.feed(doors()[4]);
    let seen = door_states(d);
    for inner in ["10a80000", "10a8", "10a801", "10a80100ff", "11a80100", "10a80300", "10a80102", "10a802ff"] {
        d.feed(aabb_wrap(hex_decode(inner)));
        expect_eq(door_states(d), seen);
    }
}

// all captured controls produce exact payloads without optimistic state changes, and their
// responses decode
fn test_the_captured_controls() {
    let d = ready();
    for w in controls() {
        d.feed(initial_closed());
        d.set(w[0], w[1]);
        expect_eq(last(d), w[2]);
        expect_props(d, #{ fridge_setpoint: "2", freezer_setpoint: "-23", express_cool: "false", express_freeze: "false" });
        d.feed(w[3]);
        expect_eq(d.property(w[0]), w[1]);
    }
}

// Smart Learner reports and controls enablement
fn test_smart_learner() {
    let d = ready();
    d.feed(learner_off());
    expect_props(d, #{ smart_learner: "false" });
    let n = d.sent().len();
    d.set("smart_learner", "true");
    d.set("smart_learner", "false");
    expect_eq(d.sent()[n][4 + 17], 1);
    expect_eq(d.sent()[n + 1][4 + 17], 0);
}

// descriptor-derived Fahrenheit uses the shared conversion and range mapping
fn test_fahrenheit() {
    let d = device();
    d.start();
    d.feed(fahrenheit());
    let props = runtime::descriptor(d).props;
    expect_eq([props.fridge_setpoint.min, props.fridge_setpoint.max], [33, 43]);
    expect_eq([props.freezer_setpoint.min, props.freezer_setpoint.max], [-7, 5]);
    let n = d.sent().len();
    d.set("fridge_setpoint", "33");
    d.set("freezer_setpoint", "-7");
    expect_eq([d.sent()[n][5], d.sent()[n][12]], [11, 0]);
    expect_eq([d.sent()[n + 1][6], d.sent()[n + 1][12]], [13, 0]);
}

// filter months follow the descriptor replace threshold; 255 is no reading
fn test_the_water_filter() {
    let d = ready();
    d.feed(filter_6());
    expect_props(d, #{ water_filter_months: "6", water_filter_status: "replace", express_cool: "true", express_freeze: "true" });
    d.feed(filter_ff());
    expect_eq(d.published("rusthinq/test-device/water_filter_months"), "");
    expect_eq(d.published("rusthinq/test-device/water_filter_status"), "");
}

fn test_bad_writes_send_nothing() {
    let d = ready();
    let n = d.sent().len();
    d.set("fridge_setpoint", "8");
    d.set("freezer_setpoint", "-24");
    d.set("fridge_door", "true");
    expect_eq(d.sent().len(), n);
}
