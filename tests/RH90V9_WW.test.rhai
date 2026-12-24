// Tests of RH90V9_WW (RC10V9AV2W, dryer_rc90_common), ported from upstream rethink's test suite
// (commit 8e3db5d; captures from a bridged unit).

fn eb_ready() { "AA2130EB0019010000000000000000000000000000080000000000000073002EBB" }
fn sports_wear() { "AA3C30EC001901003000000A0000010200000000000800000000000000730000190100320000080000010200000000000820000000000000730093BB" }
fn downloaded_shoes() { "AA3C30EC001901030000000C00000102000000000008000000000000007300001901030000000C0000010200000000000800000000730000730096BB" }
fn cotton_plus() { "AA3C30EC001901022D00000700030302000000000008000000000000007300001901022D00001900030102000000000008000000000000007300EDBB" }
fn tub_clean() { "AA3C30EC001901030000000C000001020000000008080000000000000073000019010300000013000003030000000008080000000000000073003FBB" }
fn delay_end_on() { "AA3C30EC0019010300000013000003030000000000080000000000000073000019010300000013000003030300030001080000000000000073003EBB" }
fn start() { "AA3C30EC001901030000001300000303000000000008000000000000007300001902030003001300000303000000000008500000010000007300ECBB" }
fn pause() { "AA3C30EC0019020300030013000003030000000000085000000100000073000019030300030013000003030000000008080000000200000073009DBB" }
fn power_off() { "AA3C30EC0019030300030013000003030000000008080000000200000073000019000000000000000000000000000000080000000300000073000CBB" }

// decodes the knob, Delay End, a start, a pause and power off
fn test_the_knob_delay_end_a_start_a_pause_and_power_off() {
    let d = device();
    d.feed(eb_ready()); expect_props(d, #{ power: "true", status: "ready", course: "none" });
    d.feed(sports_wear());
    expect_props(d, #{ course: "sportswear", dry_level: "none", eco_hybrid: "eco", remaining_time: "50" });
    d.feed(downloaded_shoes()); expect_props(d, #{ course: "shoes_fabric_doll", remaining_time: "180" });
    d.feed(cotton_plus());
    expect_props(d, #{ course: "cotton_plus", dry_level: "cupboard", eco_hybrid: "eco", remaining_time: "165" });
    d.feed(tub_clean());
    expect_props(d, #{ course: "tub_clean", dry_level: "none", eco_hybrid: "time", remaining_time: "180" });
    d.feed(delay_end_on()); expect_props(d, #{ delay: "true", reserve_time: "180", wrinkle_care: "false" });
    d.feed(start());
    expect_props(d, #{ status: "running", phase: "drying", remaining_time: "180", initial_time: "180", delay: "false" });
    d.feed(pause()); expect_props(d, #{ status: "paused", phase: "drying", error: "false" });
    d.feed(power_off()); expect_props(d, #{ power: "false", status: "off", course: "none" });
}
