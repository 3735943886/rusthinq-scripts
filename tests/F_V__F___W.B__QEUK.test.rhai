import "runtime_test" as runtime;

// Tests of F_V__F___W.B__QEUK (CV9011EC4, washer_v__f_common), ported from upstream rethink's test
// suite (commit 9db6988). The record is the current half of a F_V__F___W.B_1QEUK capture with the
// course byte set to Cotton+, as upstream constructs it, bare and in the 0x20 envelope.

fn bare() { "AA2D20EB002501030603060400030704010400000100010002000010006400000400000000000000000000F8BB" }
fn enveloped() { "AA38200A0000000001000000EB0027002501030603060400030704010400000100010002000010006400000400000000000000000000BFBB" }

fn last(d) { let s = d.sent(); hex_encode_upper(s[s.len() - 1]) }

// course 0x04 is Cotton+; status inside the 0x20 envelope is decoded like a bare one
fn test_cotton_plus_bare_and_enveloped() {
    for frame in [bare(), enveloped()] {
        let d = device();
        d.start();
        d.feed(frame);
        expect_props(d, #{ status: "standby", course: "cotton_plus", spin: "1000", temp: "40" });
        let courses = runtime::descriptor(d).props.course.options;
        expect(courses.contains("cotton_plus") && !courses.contains("eco_40_60"), "the dial's courses");
    }
}

fn test_power_and_pause() {
    let d = device();
    d.start();
    d.set("power", "true"); expect_eq(last(d), "AA08F02A010098BB");
    d.set("pause", ""); expect_eq(last(d), "AA09F02404010099BB");
}
