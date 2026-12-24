// Tests of WTWN3H (F4J7VY2WD, ThinQ1), an alias of WTWN3 (washer_wtwn3_common; upstream rethink
// commit c2dff16). Upstream adds no captures for it; this feeds a WTWN3 capture.

fn sample_state_washing_mix_1h33() { "06012101210700030704020000000040000001030039006400000400" }

// upstream maps this model to WTWN3
fn test_decodes_as_wtwn3() {
    let d = device_t1();
    d.feed(sample_state_washing_mix_1h33());
    expect_props(d, #{ power: "true", status: "washing", course: "mix", spin: "1000", temp: "40",
                       remaining_time: "93", tub_clean_count: "57" });
}
