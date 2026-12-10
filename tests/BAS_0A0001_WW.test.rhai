import "runtime_test" as runtime;
import "tlv_test" as t;

// Tests of BAS_0A0001_WW.rhai (bath air system). The status frames below were captured from a
// KR unit with rusthinqctl (December 2026), one function changed at a time in the ThinQ app.
// The write frames are frames the same unit accepted; its next status frame showed each change.
// Frames for modes 101 and 102 are constructed: those codes were observed live, not captured
// (see the driver header).

// ---- captured status frames (from the appliance) ----------------------------------------

// on, ventilation, low, swing off, mood light on, timer 0, sound on, 23 °C, 39 %
fn on_ventilation() { "000004000000a70204a3317f60002e7dc17e50647e8286e00000f0a000008140cda00186d55062e81000879001c8d000a99000a9d0008850004fd000a3b3" }
// off; mode/fan/swing read 100/2/0 while off; 23 °C, 38 %
fn off_frame() { "000004000000a7020476317f60002e7dc07e50647e8286e00000f0a000008140cda0017cd55062e81000879001c8d000a99000a9d0008850004fd0009ef3" }
// on, fan_only (mode 2), high (fan 6), 37 %
fn fan_only_high() { "000004000000a70204b8317f60002e7dc17e50027e8686e00000f0a000008140cda00172d55062e81000879001c8d000a99000a9d0008850004fd0004b34" }
// on, body_care (mode 103), low, swing on, 37 %
fn body_care_swing() { "000004000000a70204bb317f60002e7dc17e50677e8286e00000f0a000008141cda00172d55062e81000879001c8d000a99000a9d0008850004fd00015b7" }
// on, ventilation, mood light off, off timer 10 min, sound off (mute flag 1), 39 %
fn timer_ten_muted() { "000004000000a702043d317f60002e7dc17e50647e8286e0000af0a000008140cda00186d55062e81001879000c8d000a99000a9d0008850004fd000a2ec" }
// the same a minute later: off timer 9, 38 %
fn timer_nine() { "000004000000a7020440317f60002e7dc17e50647e8286e00009f0a000008140cda0017cd55062e81001879000c8d000a99000a9d0008850004fd000400d" }
// a short frame with only temperature (46 = 23 °C) and humidity (380 = 38 %)
fn sensors_only() { "000004000000a70204af0b7f60002ecda0017c4fd00067b2" }

// ---- captured write frames (to the appliance, each accepted) ----------------------------

fn w_power_off() { "01010400000065020100027DC073C2" }
fn w_power_on() { "01010400000065020100077DC17E50647E82DAA4" }
fn w_fan_only_low() { "01010400000065020100047E427E823DFB" }
fn w_fan_only_high() { "01010400000065020100047E427E867D7F" }
fn w_swing_off() { "01010400000065020100028140B4E6" }
fn w_mood_off() { "01010400000065020100028780C70C" }
fn w_mute() { "0101040000006502010002E8015DB1" }
fn w_timer_ten() { "010104000000650201000286CA1DB3" }

// A captured write's TLVs in the `[[tag, value], ..]` shape `sent_tlvs` returns. The captures
// hold the frame as it went to the unit: 10 header bytes, a length byte, the TLV body, a CRC.
fn tlvs_of(hex) {
    let b = hex_decode(hex);
    let out = [];
    for e in tlv_parse(b.extract(11, b[10].to_int())) { out.push([e.t, e.v]); }
    out
}

fn ready(frame) {
    let d = device();
    d.start();
    d.feed(frame);
    d
}

// ---- descriptor -----------------------------------------------------------------------

fn test_the_descriptor() {
    let d = ready(on_ventilation());
    let desc = runtime::descriptor(d);
    expect_eq(desc.kind, "fan");
    expect_eq(desc.props.power.role, "on");
    expect_eq(desc.props.mode.role, "mode");
    expect_eq(desc.props.fan.role, "fan_speed");
    expect_eq(desc.props.fan.options, ["low", "medium", "high"]);
    expect(desc.props.mode.options.contains("ventilation"), "ventilation offered");
    expect(desc.props.mode.options.contains("fan_only"), "fan_only offered");
    expect(desc.props.mode.options.contains("body_care"), "body_care offered");
    expect(desc.props.mode.options.contains("heating"), "heating offered");
    expect(desc.props.mode.options.contains("space_care"), "space_care offered");
    expect_eq(desc.props.mode.options.len(), 5);
    expect_eq(desc.props.temperature["class"], "temperature");
    expect_eq(desc.props.humidity["class"], "humidity");
    expect_eq(desc.props.off_timer.step, 10);
    expect_eq(desc.props.off_timer.max, 540);
    expect_eq(d.script_error(), ());
}

// ---- reads (captured) ---------------------------------------------------------------

fn test_a_captured_state_becomes_il_properties() {
    expect_props(ready(on_ventilation()), #{
        available: "true", power: "true", mode: "ventilation", fan: "low", swing: "false",
        mood_light: "true", off_timer: "0", button_sound: "true", temperature: "23.0", humidity: "39.0"
    });
}

fn test_captured_mode_fan_and_swing() {
    let d = ready(on_ventilation());
    d.feed(fan_only_high());
    expect_props(d, #{ mode: "fan_only", fan: "high", swing: "false", humidity: "37.0" });
    d.feed(body_care_swing());
    expect_props(d, #{ mode: "body_care", fan: "low", swing: "true" });
}

// 0x3a0 is a mute flag: 1 means the button sounds are off.
fn test_captured_timer_mood_and_inverted_button_sound() {
    let d = ready(on_ventilation());
    d.feed(timer_ten_muted());
    expect_props(d, #{ off_timer: "10", mood_light: "false", button_sound: "false" });
    d.feed(timer_nine());
    expect_props(d, #{ off_timer: "9", humidity: "38.0" });
}

fn test_a_sensor_only_frame_keeps_the_rest() {
    let d = ready(on_ventilation());
    d.feed(sensors_only());
    expect_props(d, #{ temperature: "23.0", humidity: "38.0", power: "true", mode: "ventilation" });
}

// While off the unit reports mode 100, fan 2 and swing 0; temperature and humidity still come.
fn test_the_captured_off_frame() {
    let d = ready(body_care_swing());
    d.feed(off_frame());
    expect_props(d, #{
        power: "false", mode: "ventilation", fan: "low", swing: "false",
        temperature: "23.0", humidity: "38.0"
    });
}

// ---- reads (constructed) ----------------------------------------------------------------

// 101 and 102 were seen live (the app showed 온풍 / 공간케어), not captured.
fn test_heating_and_space_care_codes() {
    let d = ready(on_ventilation());
    d.feed(t::notify([[0x1f9, 101], [0x1fa, 4]]));
    expect_props(d, #{ mode: "heating", fan: "medium" });
    d.feed(t::notify([[0x1f9, 102]]));
    expect_props(d, #{ mode: "space_care" });
}

// 104 (listed by the unit) reads back as mode 2 when used, so a bare 104 is not a mode here;
// fan 7 is not a step this unit reports.
fn test_an_unknown_code_is_absent() {
    let d = ready(on_ventilation());
    d.feed(t::notify([[0x1f9, 104], [0x1fa, 7]]));
    expect_props(d, #{ mode: "", fan: "" });
    expect_eq(d.script_error(), ());
}

// ---- handshake ----------------------------------------------------------------------

fn test_the_first_frame_ends_the_handshake() {
    let d = device();
    d.start();
    expect_eq(d.timers(), [["caps_retry", 15000]]);
    d.feed(on_ventilation());
    expect_eq(d.timers(), [["refresh", 900000]]);
    expect_eq(d.sent().len(), 2);
    expect_eq(hex_encode(d.sent()[1]), hex_encode(t::query(2)));
    d.feed(fan_only_high());
    expect_eq(d.sent().len(), 2);
}

// ---- writes, against captured accepted frames -------------------------------------------

fn test_power_writes_match_the_captures() {
    let d = ready(on_ventilation());
    let n = d.sent().len();
    d.set("power", "false");
    expect_eq(t::last_sent(d), tlvs_of(w_power_off()));
    d.feed(off_frame());
    d.set("power", "true");
    expect_eq(t::last_sent(d), tlvs_of(w_power_on()));
    expect_eq(d.sent().len(), n + 2);
    expect_eq(d.property("power"), "false"); // the state's, not the write's
}

// Mode and fan writes carry each other and no power tag.
fn test_mode_and_fan_writes_match_the_captures() {
    let d = ready(on_ventilation());
    d.set("mode", "fan_only");
    expect_eq(t::last_sent(d), tlvs_of(w_fan_only_low()));
    d.feed(t::notify([[0x1f9, 2]]));
    d.set("fan", "high");
    expect_eq(t::last_sent(d), tlvs_of(w_fan_only_high()));
}

fn test_heating_write() {
    let d = ready(on_ventilation());
    d.set("mode", "heating");
    expect_eq(t::last_sent(d), [[0x1f9, 101], [0x1fa, 2]]);
    d.set("mode", "space_care");
    expect_eq(t::last_sent(d), [[0x1f9, 102], [0x1fa, 2]]);
}

// The other settings go as one tag alone.
fn test_setting_writes_match_the_captures() {
    let d = ready(body_care_swing());
    d.set("swing", "false");
    expect_eq(t::last_sent(d), tlvs_of(w_swing_off()));
    d.set("mood_light", "false");
    expect_eq(t::last_sent(d), tlvs_of(w_mood_off()));
    d.set("button_sound", "false");
    expect_eq(t::last_sent(d), tlvs_of(w_mute()));
    d.set("off_timer", "10");
    expect_eq(t::last_sent(d), tlvs_of(w_timer_ten()));
    d.set("button_sound", "true");
    expect_eq(t::last_sent(d), [[0x3a0, 0]]);
}

fn test_writes_are_not_optimistic() {
    let d = ready(on_ventilation());
    d.set("fan", "high");
    d.set("swing", "true");
    d.set("off_timer", "30");
    expect_props(d, #{ fan: "low", swing: "false", off_timer: "0" });
}

fn test_a_power_on_without_a_state_starts_in_ventilation() {
    let d = device();
    d.start();
    d.set("power", "true");
    expect_eq(t::last_sent(d), [[0x1f7, 1], [0x1f9, 100], [0x1fa, 2]]);
}

fn test_bad_writes_are_refused() {
    let d = ready(on_ventilation());
    let n = d.sent().len();
    d.set("fan", "turbo");
    d.set("mode", "blow");
    d.set("off_timer", "5");
    d.set("off_timer", "600");
    d.set("temperature", "20");
    d.set("nonsense", "1");
    expect_eq(d.sent().len(), n);
    expect(d.event("reject") != (), "a refusal is reported");
}

// ---- reconnect --------------------------------------------------------------------------

fn test_reconnect_publishes_no_defaults() {
    let d = ready(timer_ten_muted());
    d.drop_device();
    expect_eq(d.property("available"), "false");
    d.start();
    expect_props(d, #{ available: "true", mode: "ventilation", off_timer: "10", button_sound: "false" });
    expect_eq(d.script_error(), ());
}
