import "aabb_test" as a;
import "runtime_test" as runtime;

// Tests of WMLJ32RS.rhai (combi oven). The EC frames are real captures of 2026-11-06
// (an air-fry session, lined up with the LG cloud's state for the same seconds); the EB
// frame is the unit's older real idle capture (testdata/frames/WMLJ32RS.txt).

fn live_eb() { "AA6540EB00310001DD00000000000000000001000000000000000000000011110000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000075BB" }
fn pref185() { "AAC440EC07300000CC0B000000B40000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000007300000CC0B000000B90000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B00020000000000000000000000008CBB" }
fn preheat() { "AAC440EC07300000CC0B000000B90000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000001300000CC0B000000B90000000001000000000000000000003C11150000E300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000061BB" }
fn paused_preheat() { "AAC440EC01300000CC0B000000B90000000001000000000000000000003C11150000E300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000004300000CC0B000000B9000000000100000000000000000000B917150000E300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000045BB" }
fn cooking() { "AAC440EC02300000CC0B000000B9000000000100003200003200000000B917150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000002300000CC0B000000B9000000000100011100011400000000B917150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000088BB" }
fn paused_cook() { "AAC440EC02300000CC0B000000B9000000000100011100011400000000B917150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000004300000CC0B000000B9000000000100010E00011400000000B917150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B0002000000000000000000000000CABB" }
fn idle() { "AAC440EC00300001DD00000000000000000001000000000000000000000017150000C30000000D000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000000300001DD00000000000000000001000000000000000000000017150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B0002000000000000000000000000D0BB" }
fn dial210() { "AAC440EC07300000CC04000000000000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000007300000CC1500D200000000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000014BB" }

fn test_the_idle_eb_frame() {
    let d = device();
    d.feed(live_eb());
    expect_props(d, #{
        available: "true", oven_status: "initial", standby: "standby", cook_mode: "none",
        target_temperature: "0", remaining_time: "0", target_time: "0", preheat_phase: "false"
    });
    expect_eq(d.sent().len(), 0);
    expect_eq(d.script_error(), ());
}

fn test_setting_up_air_fry_at_185() {
    let d = device();
    d.feed(pref185());
    expect_props(d, #{ oven_status: "preference", standby: "in_use", cook_mode: "air_fry", target_temperature: "185" });
    expect_eq(d.script_error(), ());
}

fn test_dialling_through_defrost() {
    let d = device();
    d.feed(dial210());
    expect_props(d, #{ oven_status: "preference", cook_mode: "defrost", target_temperature: "0" });
}

fn test_preheating_and_pausing_in_preheat() {
    let d = device();
    d.feed(preheat());
    expect_props(d, #{ oven_status: "preheating", preheat_phase: "true", target_temperature: "185" });
    d.feed(paused_preheat());
    expect_props(d, #{ oven_status: "paused", preheat_phase: "true" });
}

fn test_cooking_counts_down_the_timer() {
    let d = device();
    d.feed(cooking());
    expect_props(d, #{ oven_status: "cooking", preheat_phase: "false", remaining_time: "77", target_time: "80" });
    d.feed(paused_cook());
    expect_props(d, #{ oven_status: "paused", remaining_time: "74", target_time: "80" });
}

fn test_back_to_idle() {
    let d = device();
    d.feed(cooking());
    d.feed(idle());
    expect_props(d, #{ oven_status: "initial", standby: "standby", cook_mode: "none", target_temperature: "0", remaining_time: "0" });
}

fn test_the_short_real_frames_are_ignored() {
    let d = device();
    d.feed("AA0740C302E3BB");
    d.feed("AA07F0E90AC1BB");
    expect(d.property("oven_status") == (), "nothing was published");
    expect_eq(d.sent().len(), 0);
    expect_eq(d.script_error(), ());
}

fn test_writes_are_rejected_and_nothing_is_sent() {
    let d = device();
    d.start();
    d.set("target_temperature", "200");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject") != (), "a reject event is published");
    expect_eq(d.script_error(), ());
}

fn test_a_reload_republishes_the_last_values() {
    let d = device();
    d.feed(pref185());
    d.start();
    expect_eq(d.script_error(), ());
    expect_props(d, #{ oven_status: "preference", cook_mode: "air_fry", target_temperature: "185" });
}

// Real capture, 20:34:20: a 10-second cook ran to the end; the cloud said "done".
fn done_frame() { "AAC440EC02300000CC04000000AF000000000100000A00000A00000000AF11150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000005300000CC04000000AF0000000001000000000000000000000017190000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B0002000000000000000000000000D7BB" }

fn test_a_finished_cook_is_done() {
    let d = device();
    d.feed(done_frame());
    expect_props(d, #{ oven_status: "done", cook_mode: "oven", target_temperature: "175", remaining_time: "0" });
    expect_eq(d.script_error(), ());
}

// Real capture, 20:38:28: an oven cook sent from the LG app, waiting for the start button.
fn app_sent_oven() { "AAC440EC00300001DD00000000000000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B00020000000000000000000000000A300000CC04000000B40000000001000000000000000000000011150000C300000000000353000000000000000001040B150203050609070A0D6300000019001700A900A6009D00DE0097000600A8009B000200000000000000000000000049BB" }

fn test_a_cook_sent_from_the_app_waits_to_start() {
    let d = device();
    d.feed(app_sent_oven());
    expect_props(d, #{ oven_status: "ready_to_start", cook_mode: "oven", target_temperature: "180" });
}

// ---- A second unit (KR, firmware 20250115), captured 2026-12-04 through rusthinq's LG bridge
// while the ThinQ web app drove it (rusthinqctl capture). Times are the capture's, KST.

// 20:15:56: idle; remote control armed on the unit's panel ([3] 01 -> 05).
fn armed_idle() { "AAC440EC00300001DD00000000000000000001000000000000000000000011150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000000300005DD00000000000000000001000000000000000000000011150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D20002000000000000000000000000B1BB" }
// 20:13:34: a 1:00 microwave cook at 1000 W sent from the app, waiting for the start button.
fn microwave_sent() { "AAC440EC00300005DD00000000000000000001000000000000000000000011150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D200020000000000000000000000000A300004CC01000000000003000001000000000000000000000011150000C3000100000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D20002000000000000000000000000B0BB" }
// 20:14:18: a 10 s oven cook at 180 C started from the app, 9 s left.
fn oven_cooking() { "AAC440EC00300005DD00000000000000000001000000000000000000000011150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000002300004CC04000000B4000000000100000900000A00000000B411150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000002BB" }
// 20:25:17: the same cook paused on the panel, which disarmed remote control ([3] 00).
fn panel_paused() { "AAC440EC02300004CC04000000B4000000000100010700010A00000000B419190000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000004300000CC04000000B4000000000100010700010A00000000B419190000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000089BB" }
// 20:10:01: display brightness set to 90 % in the app ([37] A3 -> 93).
fn brightness_90() { "AAC440EC00310005DD00000000000000000001000000000000000000000011150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000000300005DD00000000000000000001000000000000000000000011150000C300000000000093000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D200020000000000000000000000008CBB" }
// 20:11:27 and 20:11:41: alarm volume set to low, then mute ([37] A3 -> A1 -> A0).
fn volume_low() { "AAC440EC00300005DD00000000000000000001000000000000000000000011150000C3000000000000A3000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000000300005DD00000000000000000001000000000000000000000011150000C3000000000000A1000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D20002000000000000000000000000B3BB" }
fn volume_mute() { "AAC440EC00300005DD00000000000000000001000000000000000000000011150000C3000000000000A1000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D2000200000000000000000000000000300005DD00000000000000000001000000000000000000000011150000C3000000000000A0000000000000000001040B150203050609070A0D63000000AF00C900CB008400BA00B200EB00D0000700D20002000000000000000000000000B6BB" }

fn armed_device() {
    let d = device();
    d.start();
    d.feed(armed_idle());
    d
}

fn test_remote_control_and_standby_are_separate_bits() {
    let d = device();
    d.feed(armed_idle());
    expect_props(d, #{ oven_status: "initial", standby: "standby", remote_control: "true" });
    d.feed(oven_cooking());
    expect_props(d, #{ oven_status: "cooking", standby: "in_use", remote_control: "true", cook_mode: "oven",
                       target_temperature: "180", remaining_time: "9", target_time: "10" });
    d.feed(panel_paused());
    expect_props(d, #{ oven_status: "paused", remote_control: "false", remaining_time: "67", target_time: "70" });
    expect_eq(d.script_error(), ());
}

fn test_a_microwave_cook_sent_to_the_unit_has_no_time_yet() {
    let d = device();
    d.feed(microwave_sent());
    expect_props(d, #{ oven_status: "ready_to_start", cook_mode: "microwave", target_time: "0", remaining_time: "0" });
}

fn test_brightness_and_alarm_volume_are_read() {
    let d = device();
    d.feed(armed_idle());
    expect_props(d, #{ brightness: "100", alarm_volume: "high" });
    d.feed(brightness_90());
    expect_props(d, #{ brightness: "90" });
    d.feed(volume_low());
    expect_props(d, #{ alarm_volume: "low" });
    d.feed(volume_mute());
    expect_props(d, #{ alarm_volume: "mute" });
}

// A volume code the app never wrote (2) leaves the last reading.
fn test_an_unknown_volume_code_keeps_the_last_reading() {
    let d = device();
    d.feed(armed_idle());
    let body = hex_decode(armed_idle()).extract(2, 192);
    body[2 + 95 + 37] = 0xa2;
    d.feed(a::framed(body));
    expect_props(d, #{ alarm_volume: "high", brightness: "100" });
    expect_eq(d.script_error(), ());
}

// Captured writes, each answered 40 00 43 00 and followed by the record above.
fn test_settings_writes_match_the_app() {
    let d = armed_device();
    for w in [["brightness", "90", "AA09F04352010917BB"], ["brightness", "100", "AA09F04352010A16BB"],
              ["alarm_volume", "low", "AA09F0435101016CBB"], ["alarm_volume", "mute", "AA09F0435101006DBB"],
              ["alarm_volume", "high", "AA09F0435101036EBB"]] {
        let n = d.sent().len();
        d.set(w[0], w[1]);
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode_upper(d.sent()[n]), w[2]);
    }
    expect_eq(d.event("reject"), ());
}

// Nothing is published from a write: the unit's next record moves the value.
fn test_a_settings_write_publishes_nothing() {
    let d = armed_device();
    d.set("brightness", "50");
    expect_props(d, #{ brightness: "100" });
}

fn test_settings_writes_wait_for_a_record() {
    let d = device();
    d.start();
    d.set("alarm_volume", "low");
    expect_eq(d.sent().len(), 0);
    expect(d.event("reject").contains("not reported"), "a reject says the settings are unknown");
}

fn start_with(d, targets) {
    for k in targets.keys() { d.set(k, targets[k]); }
    let n = d.sent().len();
    d.set("start_cook", "");
    expect_eq(d.sent().len(), n + 1);
    hex_encode_upper(d.sent()[n])
}

// Every start frame below is the app's own, captured 2026-12-04. The microwave modes and
// defrost use F0 43 20 (the unit waits for its start button), the others F0 43 25.
fn test_start_frames_match_the_app() {
    for c in [
        [#{ target_cook_mode: "microwave", target_cook_time: "60", target_microwave_power: "1000" },
         "AA20F04320180100000000000A000000000100000000000000000000000014BB"],
        [#{ target_cook_mode: "steam_microwave", target_cook_time: "60", target_microwave_power: "1000" },
         "AA20F04320180200000000000A000000000100000000000000000000000017BB"],
        [#{ target_cook_mode: "defrost", target_defrost_weight: "0.2" },
         "AA20F04320181500000000000000140000000000000000000000000000000BBB"],
        [#{ target_cook_mode: "oven", target_cook_temperature: "180", target_cook_time: "10" },
         "AA20F043251804000000B4000000000000000A0000000000000000000000A9BB"],
        [#{ target_cook_mode: "oven", target_cook_temperature: "180", target_cook_time: "130" },
         "AA20F043251804000000B4000000000000020A0000000000000000000000ABBB"],
        [#{ target_cook_mode: "air_fry", target_cook_temperature: "180", target_cook_time: "10" },
         "AA20F04325180B000000B4000000000000000A000000000000000000000056BB"],
        [#{ target_cook_mode: "grill", target_cook_time: "1200" },
         "AA20F043251803000000000000000000001400000000000000000000000004BB"],
        [#{ target_cook_mode: "steam_oven", target_cook_temperature: "180", target_cook_time: "10" },
         "AA20F043251805000000B4000000000000000A0000000000000000000000A8BB"],
        [#{ target_cook_mode: "steam", target_cook_time: "600" },
         "AA20F043251806000000000000000000000A0000000000000000000000001FBB"],
        [#{ target_cook_mode: "dehydrate", target_cook_temperature: "40", target_cook_time: "21600" },
         "AA20F04325180700000028000000000006000000000000000000000000003ABB"],
        [#{ target_cook_mode: "ferment", target_cook_time: "1800" },
         "AA20F043251809000000000000000000001E00000000000000000000000034BB"],
        [#{ target_cook_mode: "steam_ferment", target_cook_time: "1800" },
         "AA20F04325180A000000000000000000001E00000000000000000000000037BB"],
        [#{ target_cook_mode: "air_sous_vide", target_cook_temperature: "60", target_cook_time: "7200" },
         "AA20F04325180D0000003C00000000000200000000000000000000000000D0BB"]
    ] {
        let d = armed_device();
        expect_eq(start_with(d, c[0]), c[1]);
        expect_eq(d.event("reject"), ());
    }
}

fn test_cancel_matches_the_app() {
    let d = armed_device();
    d.set("cancel", "");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]), "AA07F04400B0BB");
}

// Remote control is not required by the driver (the first unit took a cloud cook with [3] 00);
// the unit's own refusal is reported against the command that was sent last.
fn test_a_refusal_names_the_command_sent() {
    let d = device();
    d.start();
    d.feed(panel_paused());
    d.set("brightness", "50");
    d.feed("AA084000434123BB");
    let r = d.event("reject");
    expect(r.contains("brightness") && r.contains("0x41"), "the refused brightness write is reported");
    d.set("start_cook", "");
    expect_eq(hex_encode_upper(d.sent()[d.sent().len() - 1]).sub_string(0, 12), "AA20F0432518");
}

fn test_a_start_outside_the_mode_range_is_rejected() {
    for c in [#{ target_cook_mode: "oven", target_cook_temperature: "90" },
              #{ target_cook_mode: "oven", target_cook_temperature: "182" },
              #{ target_cook_mode: "dehydrate", target_cook_temperature: "45" },
              #{ target_cook_mode: "microwave", target_cook_time: "6000" },
              #{ target_cook_mode: "ferment", target_cook_time: "1810" }] {
        let d = armed_device();
        for k in c.keys() { d.set(k, c[k]); }
        let n = d.sent().len();
        d.set("start_cook", "");
        expect_eq(d.sent().len(), n);
        expect(d.event("reject").contains("start_cook"), "the start is rejected");
    }
}

// 40 00 <command> <status>: 0 accepted; 0x41 refused (fermentation, accepted again a minute
// later), 0x40 a cancel after the cook was done.
fn test_a_refused_command_is_reported() {
    let d = armed_device();
    d.feed("AA084000430060BB");
    expect_eq(d.event("reject"), ());
    d.feed("AA084000434123BB");
    expect(d.event("reject").contains("device_refused"), "a refused start is reported");
    d.feed("AA084000444023BB");
    expect(d.event("reject").contains("cancel"), "a refused cancel is reported");
    expect_eq(d.script_error(), ());
}

// 20:16:35, 20:19:56 and 20:22:03: the energy of three cooks (5, 9 and 6 Wh), added up.
fn test_the_cook_energy_is_a_session_counter() {
    let d = armed_device();
    d.feed("AA0B403E000500050068BB");
    expect_props(d, #{ energy: "5" });
    d.feed("AA0B403E000900090010BB");
    expect_props(d, #{ energy: "14" });
    d.feed("AA0B403E00060006006ABB");
    expect_props(d, #{ energy: "20" });
    expect_eq(runtime::descriptor(d).props.energy.series, "counter");
}

fn test_the_descriptor() {
    let d = armed_device();
    let p = runtime::descriptor(d).props;
    expect_eq(p.start_cook.requires, ());
    expect_eq(p.energy.series, "counter");
    expect_eq(p.alarm_volume.options, ["mute", "low", "high"]);
    expect_eq(p.target_cook_mode.options, ["microwave", "steam_microwave", "grill", "oven", "steam_oven",
              "steam", "dehydrate", "ferment", "steam_ferment", "air_fry", "air_sous_vide", "defrost"]);
    expect_eq(p.brightness.category, "config");
}

// A reload (start again with the state kept) republishes the last readings and the staged cook.
fn test_a_reload_keeps_the_staged_cook() {
    let d = armed_device();
    d.set("target_cook_mode", "air_fry");
    d.feed(oven_cooking());
    d.drop_device();
    d.start();
    expect_props(d, #{ target_cook_mode: "air_fry", oven_status: "cooking", remote_control: "true" });
}


fn test_staged_numbers_are_published_whole() {
    let d = armed_device();
    d.set("target_cook_temperature", "200");
    d.set("target_cook_mode", "defrost");
    d.set("target_defrost_weight", "0.5");
    expect_props(d, #{ target_cook_temperature: "200", target_defrost_weight: "0.5" });
}

fn test_bad_writes_are_rejected_and_nothing_is_sent() {
    for w in [["brightness", "95"], ["brightness", "0"], ["brightness", "abc"], ["alarm_volume", "loud"],
              ["target_cook_mode", "toaster"], ["target_cook_temperature", "300"],
              ["target_microwave_power", "350"], ["oven_status", "cooking"], ["no_such_prop", "1"]] {
        let d = armed_device();
        let n = d.sent().len();
        d.set(w[0], w[1]);
        expect_eq(d.sent().len(), n);
        expect(d.event("reject") != (), "a reject event for " + w[0] + "=" + w[1]);
    }
}

// A cook mode the table lacks (0x08) reads unknown_8 rather than a guessed name.
fn test_an_unknown_cook_mode_is_named_by_its_code() {
    let d = device();
    let body = hex_decode(oven_cooking()).extract(2, 192);
    body[2 + 95 + 5] = 0x08;
    d.feed(a::framed(body));
    expect_props(d, #{ cook_mode: "unknown_8", oven_status: "cooking" });
}

// Home Assistant offers a staged value only for the modes that take it.
fn test_staged_values_require_a_mode_that_takes_them() {
    let d = armed_device();
    let p = runtime::descriptor(d).props;
    expect_eq(p.target_cook_temperature.requires["in"], ["oven", "steam_oven", "dehydrate", "air_fry", "air_sous_vide"]);
    expect_eq(p.target_microwave_power.requires["in"], ["microwave", "steam_microwave"]);
    expect_eq(p.target_defrost_weight.requires["in"], ["defrost"]);
    expect(!p.target_cook_time.requires["in"].contains("defrost"), "defrost takes no time");
    d.set("target_cook_mode", "ferment");
    d.set("target_cook_temperature", "40");
    expect(d.event("reject").contains("requires_unmet"), "fermentation takes no temperature");
    expect_props(d, #{ target_cook_temperature: "180" });
}

// A mode change replaces a staged temperature or time the new mode cannot take.
fn test_a_mode_change_fits_the_staged_cook_to_the_mode() {
    let d = armed_device();
    // 180 C is too hot for dehydrating; 10 minutes is a time it takes, so it stays.
    d.set("target_cook_mode", "dehydrate");
    expect_props(d, #{ target_cook_temperature: "40", target_cook_time: "600" });
    d.set("target_cook_mode", "air_sous_vide");
    expect_props(d, #{ target_cook_temperature: "40" });
    d.set("target_cook_mode", "oven");
    expect_props(d, #{ target_cook_temperature: "180", target_cook_time: "600" });
    d.set("target_cook_time", "130");
    d.set("target_cook_mode", "air_fry");
    expect_props(d, #{ target_cook_time: "130" });
    d.set("target_cook_mode", "ferment");
    expect_props(d, #{ target_cook_time: "1800" });
}
