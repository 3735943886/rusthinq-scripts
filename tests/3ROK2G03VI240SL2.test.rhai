import "runtime_test" as runtime;
import "aabb_test" as a;

// Tests of 3ROK2G03VI240SL2 (kimchi refrigerator, three compartments) on kimchi_3rek_common.
// Both EC frames are real captures from one unit (2026-11-25, rusthinqctl capture) taken as a
// door was opened and closed, with [1] 1, [3] 4 and [4] 3. The LG cloud's view noted then
// (left 맛지킴 김치 (강), middle 야채·과일 (강), bottom 야채·과일 (중)) is the 3REK tables'
// reading; the ThinQ app's own choices captured on 2026-12-03 (below) show this model's
// strong/medium codes swapped, so they read as (중), (중) and (강) (the app's 야채/과일). [2] (right) is 0 on this
// unit and is not published.

fn ec_open() { "AA5411EC0201000403FF0001000123030000000000000000000000000000000000000000000000000078010201000403FF00010101230300000000000000000000000000000000000000000000000000780105BB" }
fn ec_close() { "AA5411EC0201000403FF0001010123030000000000000000000000000000000000000000000000000078010201000403FF00010001230300000000000000000000000000000000000000000000000000780105BB" }

fn test_start_sends_the_family_query() {
    let d = device();
    d.start();
    expect_eq(a::inner_hex(d, 0), "f0ed1211010000010400");
    expect_eq(d.script_error(), ());
}

fn test_the_captured_ec_becomes_il_properties() {
    let d = device();
    d.feed(ec_open());
    expect_props(d, #{
        available: "true",
        top_compartment: "kimchi_keep_medium",
        middle_compartment: "vegetable_fruit_medium",
        bottom_compartment: "vegetable_fruit_high",
        one_touch_deodorize: "false",
        door: "true"
    });
    d.feed(ec_close());
    expect_eq(d.property("door"), "false");
    expect_eq(d.property("right_compartment"), ());
    expect_eq(d.script_error(), ());
}

fn test_three_compartments_and_the_writable_properties() {
    let d = device();
    d.start();
    let props = runtime::descriptor(d).props;
    expect_eq(props.right_compartment, ());
    expect_eq(props.left_compartment, ());
    expect_eq(props.one_touch_deodorize.rw, true);
    expect_eq(props.top_compartment.rw, true);
    expect_eq(props.middle_compartment.rw, true);
    expect_eq(props.bottom_compartment.rw, true);
    expect_eq(props.one_touch_deodorize.rw, true);
    expect_eq(props.button_sound.rw, true);
    expect_eq(props.night_glare.rw, ());
    let sent = d.sent().len();
    d.set("night_glare", "off");
    d.set("right_compartment", "fridge_medium");
    expect_eq(d.sent().len(), sent);
    expect(d.event("reject") != (), "a reject event is published");
    expect_eq(d.script_error(), ());
}

// Captured 2026-12-03 from the ThinQ app: 원터치 탈취 on and off, 제품 버튼음 off and on, each
// write as the app sent it and the unit's 11 EC answer.
fn test_deodorize_and_button_sound_write_as_the_app() {
    let d = device();
    d.start();
    let cases = [
        ["one_touch_deodorize", "true", "AA0FF0E5000201FF0100060001CDBB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF010100012D020000000000000000000000000000000000000000000000000078010BBB"],
        ["one_touch_deodorize", "false", "AA0FF0E5000201FF0100060000C2BB", "AA5411EC0201000104FF010100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"],
        ["button_sound", "false", "AA0FF0E5000201FF0100260000E2BB", "AA5411EC0201000104FF0001000131020000000000000000000000000000000000000000000000000078010201000104FF00010001310200000000000000000000000000000000000000000000000000780031BB"],
        ["button_sound", "true", "AA0FF0E5000201FF0100260001EDBB", "AA5411EC0201000104FF0001000131020000000000000000000000000000000000000000000000000078000201000104FF00010001310200000000000000000000000000000000000000000000000000780131BB"]
    ];
    for c in cases {
        let n = d.sent().len();
        d.set(c[0], c[1]);
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode(d.sent()[n]).to_upper(), c[2]);
        d.feed(c[3]);
        expect_eq(d.property(c[0]), c[1]);
    }
    expect_eq(d.script_error(), ());
}

// Captured 2026-12-03: the app's 야간 눈부심 방지 set to 사용 안 함, 시간 설정, then back to
// 일몰에서 일출까지; [11] followed and [10] counted each write.
fn test_the_night_glare_reads_as_the_app_set_it() {
    let d = device();
    d.feed("aa2d11eb0201000104ff000100012d02000000000000000000000000000000000000000000000000007801d1bb");
    expect_eq(d.property("night_glare"), "sunset_to_sunrise");
    expect_eq(d.property("button_sound"), "true");
    d.feed("AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012E0000000000000000000000000000000000000000000000000000780109BB");
    expect_eq(d.property("night_glare"), "off");
    d.feed("AA5411EC0201000104FF000100012E000000000000000000000000000000000000000000000000000078010201000104FF000100012F030000000000000000000000000000000000000000000000000078010ABB");
    expect_eq(d.property("night_glare"), "custom_schedule");
    d.feed("AA5411EC0201000104FF0001000130030000000000000000000000000000000000000000000000000078010201000104FF00010001310200000000000000000000000000000000000000000000000000780130BB");
    expect_eq(d.property("night_glare"), "sunset_to_sunrise");
}

// Three 11 3E reports captured 2026-12-03, 15 minutes apart: [2..3] is each step of the
// running total [4..5] (49, 53, 54 Wh).
fn test_the_power_reports_give_energy_and_average_power() {
    let d = device();
    d.feed("aa0b113e00010031141fbb");
    expect_eq(d.property("energy"), "49");
    expect_eq(d.property("average_power"), "4");
    d.feed("aa0b113e000400351507bb");
    expect_eq(d.property("energy"), "53");
    expect_eq(d.property("average_power"), "16");
    d.feed("aa0b113e000100361604bb");
    expect_eq(d.property("energy"), "54");
    expect_eq(d.property("average_power"), "4");
}

// Captured 2026-12-03: the ThinQ app's 상칸, 하칸 and 중칸 set to (강), (약), then back to (중),
// each write as the app sent it and the 11 EC record the unit answered with.
fn app_changes() {
    [
        ["top_compartment", "kimchi_keep_high", "AA0FF0E5000201FF0100010000C7BB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010200000104FF000100012D0200000000000000000000000000000000000000000000000000780109BB"],
        ["top_compartment", "kimchi_keep_low", "AA0FF0E5000201FF0100010002C1BB", "AA5411EC0200000104FF000100012D020000000000000000000000000000000000000000000000000078010202000104FF000100012D0200000000000000000000000000000000000000000000000000780108BB"],
        ["top_compartment", "kimchi_keep_medium", "AA0FF0E5000201FF0100010001C6BB", "AA5411EC0202000104FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"],
        ["bottom_compartment", "vegetable_fruit_high", "AA0FF0E5000201FF0100040003CDBB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010201000103FF000100012D0200000000000000000000000000000000000000000000000000780109BB"],
        ["bottom_compartment", "vegetable_fruit_low", "AA0FF0E5000201FF0100040005CFBB", "AA5411EC0201000103FF000100012D020000000000000000000000000000000000000000000000000078010201000105FF000100012D0200000000000000000000000000000000000000000000000000780108BB"],
        ["bottom_compartment", "vegetable_fruit_medium", "AA0FF0E5000201FF0100040004CCBB", "AA5411EC0201000105FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"],
        ["middle_compartment", "kimchi_keep_high", "AA0FF0E5000201FF0100030000C1BB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010201000004FF000100012D0200000000000000000000000000000000000000000000000000780109BB"],
        ["middle_compartment", "kimchi_keep_low", "AA0FF0E5000201FF0100030002C3BB", "AA5411EC0201000004FF000100012D020000000000000000000000000000000000000000000000000078010201000204FF000100012D0200000000000000000000000000000000000000000000000000780108BB"],
        ["middle_compartment", "kimchi_keep_medium", "AA0FF0E5000201FF0100030001C0BB", "AA5411EC0201000204FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"]
    ]
}

fn test_compartment_writes_are_the_apps_and_read_back_as_the_app_showed() {
    let d = device();
    d.start();
    for c in app_changes() {
        let n = d.sent().len();
        d.set(c[0], c[1]);
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode(d.sent()[n]).to_upper(), c[2]);
        d.feed(c[3]);
        expect_eq(d.property(c[0]), c[1]);
    }
    expect_eq(d.script_error(), ());
}

// The unit's answer to the start query while the app showed (중), (중) and 야채/과일 (중).
fn test_the_start_answer_reads_as_the_app_showed() {
    let d = device();
    d.feed("aa2d11eb0201000104ff000100012d02000000000000000000000000000000000000000000000000007801d1bb");
    expect_props(d, #{
        top_compartment: "kimchi_keep_medium",
        middle_compartment: "kimchi_keep_medium",
        bottom_compartment: "vegetable_fruit_medium"
    });
}

// Captured 2026-12-03: every other mode the ThinQ app offered on 상칸 and 중칸, chosen in the app
// and then set back to (중); each write as the app sent it (다목적 보관 modes with their own byte) and the
// unit's 11 EC answer.
fn more_app_changes() {
    [
        ["top_compartment", "kimchi_keep_high_plus", "AA0FF0E5000201FF0100010016FDBB", "AA5411EC0201000104FF0001000134020000000000000000000000000000000000000000000000000078010216000104FF000100013402000000000000000000000000000000000000000000000000007801D5BB"],
        ["top_compartment", "kimchi_keep_low_minus", "AA0FF0E5000201FF0100010015F2BB", "AA5411EC0216000104FF0001000134020000000000000000000000000000000000000000000000000078010215000104FF000100013402000000000000000000000000000000000000000000000000007801C1BB"],
        ["top_compartment", "probiotic_kimchi_plus", "AA0FF0E5000201FF010001000BC8BB", "AA5411EC0215000104FF000100013402000000000000000000000000000000000000000000000000007801020B000104FF000100013402000000000000000000000000000000000000000000000000007801DCBB"],
        ["top_compartment", "ripen", "AA0FF0E5000201FF010001000DCABB", "AA5411EC020B000104FF0001000134028D0000000000000000000000000000000000000000000000007801020D000104FF0001000134020000000000000000000000000000000000000000000000000078015BBB"],
        ["top_compartment", "beer_soju", "AA0FF0E5000201FF010001042E91BB", "AA5411EC020D000104FF000100013402540000000000000000000000000000000000000000000000007801022E000104FF000100013402000000000000000000000000000000000000000000000000007801ADBB"],
        ["top_compartment", "milk_yogurt", "AA0FF0E5000201FF010001042F90BB", "AA5411EC022E000104FF000100013402000000000000000000000000000000000000000000000000007801022F000104FF00010001340200000000000000000000000000000000000000000000000000780193BB"],
        ["top_compartment", "juice_soda_sauce", "AA0FF0E5000201FF010001043093BB", "AA5411EC022F000104FF0001000134020000000000000000000000000000000000000000000000000078010230000104FF0001000134020000000000000000000000000000000000000000000000000078019DBB"],
        ["top_compartment", "fridge_high", "AA0FF0E5000201FF0100010003C0BB", "AA5411EC0230000104FF0001000134020000000000000000000000000000000000000000000000000078010203000104FF000100013402000000000000000000000000000000000000000000000000007801C9BB"],
        ["top_compartment", "fridge_medium", "AA0FF0E5000201FF0100010004C3BB", "AA5411EC0203000104FF0001000134020000000000000000000000000000000000000000000000000078010204000104FF00010001340200000000000000000000000000000000000000000000000000780125BB"],
        ["top_compartment", "fridge_low", "AA0FF0E5000201FF0100010005C2BB", "AA5411EC0204000104FF0001000134020000000000000000000000000000000000000000000000000078010205000104FF00010001340200000000000000000000000000000000000000000000000000780127BB"],
        ["top_compartment", "beer_soju", "AA0FF0E5000201FF010001042E91BB", "AA5411EC0205000104FF000100013402000000000000000000000000000000000000000000000000007801022E000104FF000100013402000000000000000000000000000000000000000000000000007801C9BB"],
        ["top_compartment", "freezer", "AA0FF0E5000201FF010001000AC9BB", "AA5411EC022E000104FF000100013402000000000000000000000000000000000000000000000000007801020A000104FF000100013402000000000000000000000000000000000000000000000000007801F4BB"],
        ["top_compartment", "beer_soju", "AA0FF0E5000201FF010001042E91BB", "AA5411EC020A000104FF000100013402000000000000000000000000000000000000000000000000007801022E000104FF000100013402000000000000000000000000000000000000000000000000007801F4BB"],
        ["top_compartment", "kimchi_keep_medium", "AA0FF0E5000201FF0100010001C6BB", "AA5411EC022E000104FF0001000134020000000000000000000000000000000000000000000000000078010201000104FF000100013402000000000000000000000000000000000000000000000000007801CDBB"],
        ["middle_compartment", "store_bought_kimchi", "AA0FF0E5000201FF0100030006CFBB", "AA5411EC0201000104FF0001000134020000000000000000000000000000000000000000000000000078010201000604FF00010001340200000000000000000000000000000000000000000000000000780125BB"],
        ["middle_compartment", "vegetable_salad", "AA0FF0E5000201FF010003041FE2BB", "AA5411EC0201000604FF0001000134020000000000000000000000000000000000000000000000000078010201001F04FF000100013402000000000000000000000000000000000000000000000000007801DBBB"],
        ["middle_compartment", "vegetable_fruit_high", "AA0FF0E5000201FF0100030003C2BB", "AA5411EC0201001F04FF0001000134020000000000000000000000000000000000000000000000000078010201000304FF000100013402000000000000000000000000000000000000000000000000007801DEBB"],
        ["middle_compartment", "vegetable_salad", "AA0FF0E5000201FF010003041FE2BB", "AA5411EC0201000304FF0001000134020000000000000000000000000000000000000000000000000078010201001F04FF000100013402000000000000000000000000000000000000000000000000007801DEBB"],
        ["middle_compartment", "kimchi_keep_medium", "AA0FF0E5000201FF0100030001C0BB", "AA5411EC0201001F04FF0001000134020000000000000000000000000000000000000000000000000078010201000104FF000100013402000000000000000000000000000000000000000000000000007801DCBB"],
        ["middle_compartment", "fruit_apple", "AA0FF0E5000201FF0100030320E2BB", "AA5411EC0201000104FF0001000134020000000000000000000000000000000000000000000000000078010201002004FF000100013402000000000000000000000000000000000000000000000000007801DFBB"],
        ["middle_compartment", "kimchi_keep_medium", "AA0FF0E5000201FF0100030001C0BB", "AA5411EC0201002004FF0001000134020000000000000000000000000000000000000000000000000078010201000104FF000100013402000000000000000000000000000000000000000000000000007801DFBB"]
    ]
}

fn test_the_other_app_modes_write_and_read_back_as_the_app() {
    let d = device();
    d.start();
    for c in more_app_changes() {
        let n = d.sent().len();
        d.set(c[0], c[1]);
        expect_eq(d.sent().len(), n + 1);
        expect_eq(hex_encode(d.sent()[n]).to_upper(), c[2]);
        d.feed(c[3]);
        expect_eq(d.property(c[0]), c[1]);
    }
    expect_eq(d.script_error(), ());
}

fn test_the_options_are_the_apps_in_its_order() {
    let d = device();
    d.start();
    let props = runtime::descriptor(d).props;
    expect_eq(props.top_compartment.options, ["kimchi_keep_high_plus", "kimchi_keep_high", "kimchi_keep_medium", "kimchi_keep_low", "kimchi_keep_low_minus", "fridge_high", "fridge_medium", "fridge_low", "freezer", "probiotic_kimchi_plus", "ripen", "beer_soju", "milk_yogurt", "juice_soda_sauce", "makgeolli"]);
    expect_eq(props.middle_compartment.options, ["kimchi_keep_high_plus", "kimchi_keep_high", "kimchi_keep_medium", "kimchi_keep_low", "kimchi_keep_low_minus", "vegetable_fruit_high", "vegetable_fruit_medium", "vegetable_fruit_low", "store_bought_kimchi", "probiotic_kimchi_plus", "ripen", "vegetable_salad", "fruit_apple", "fruit_pear", "fruit_peach", "fruit_melon", "fruit_grape_plum", "fruit_kiwi", "fruit_watermelon", "fruit_strawberry_orange", "leafy_vegetables", "stem_vegetables", "root_vegetables"]);
    expect_eq(props.bottom_compartment.options, ["vegetable_fruit_high", "vegetable_fruit_medium", "vegetable_fruit_low", "vegetable_salad", "fruit_apple", "fruit_pear", "fruit_peach", "fruit_melon", "fruit_banana", "fruit_grape_plum", "fruit_kiwi", "fruit_watermelon", "fruit_strawberry_orange", "squash_eggplant", "leafy_vegetables", "stem_vegetables", "root_vegetables"]);
}

// The app's F0 0B save of the 다목적 보관 lists (2026-12-03) gives each mode's byte and code,
// e.g. AAFFF00B003700550C000109020025040104042E042F0430052D02000305041F0320032103220523040506
// 2406290425032605276DCEBB, that is (byte, code in decimal): 상칸 (4, 46) (4, 47) (4, 48) (5, 45),
// 중칸 (4, 31) (3, 32) (3, 33) (3, 34) (5, 35), 하칸 (6, 36) (6, 41) (4, 37) (3, 38) (5, 39); another
// save gave (4, 40) (4, 42) (4, 43) (3, 44). A write carries the same pair (as 과일 (사과) did above).
fn test_each_multi_purpose_mode_is_written_with_its_byte() {
    let d = device();
    d.start();
    let cases = [
        ["top_compartment", "01", "makgeolli", "052D"], ["top_compartment", "01", "juice_soda_sauce", "0430"],
        ["middle_compartment", "03", "fruit_melon", "0523"], ["middle_compartment", "03", "fruit_strawberry_orange", "0428"],
        ["middle_compartment", "03", "leafy_vegetables", "042A"], ["middle_compartment", "03", "stem_vegetables", "042B"],
        ["middle_compartment", "03", "root_vegetables", "032C"], ["bottom_compartment", "04", "vegetable_salad", "041F"],
        ["bottom_compartment", "04", "fruit_banana", "0624"], ["bottom_compartment", "04", "fruit_grape_plum", "0425"],
        ["bottom_compartment", "04", "fruit_kiwi", "0326"], ["bottom_compartment", "04", "fruit_watermelon", "0527"],
        ["bottom_compartment", "04", "squash_eggplant", "0629"], ["bottom_compartment", "04", "fruit_pear", "0321"],
        ["bottom_compartment", "04", "fruit_peach", "0322"]
    ];
    for c in cases {
        let n = d.sent().len();
        d.set(c[0], c[2]);
        expect_eq(d.sent().len(), n + 1);
        let sent = hex_encode(d.sent()[n]).to_upper();
        expect_eq(sent.sub_string(0, 26), "AA0FF0E5000201FF0100" + c[1] + c[3]);
    }
    expect_eq(d.script_error(), ());
}

// The unit of the 2026-11-25 frames above (#32; firmware clip_ble_v2.9.244), captured again on
// 2026-12-03 with rusthinqctl capture while the ThinQ app showed 상칸 (중), 중칸 (중) and
// 하칸 (강). The app's 상칸 was set to (강) and back to (중); the LG cloud reported
// kmcState.room1Temp 0 and then 1. The first frame is the unit's answer to the return to (중):
// its earlier record still holds [1] 0 (the app's (강)), its later record [1] 1. The second frame
// is a door event with nothing else changed. This unit agrees with the table of #39.
fn test_the_first_unit_reads_as_its_app_showed() {
    let d = device();
    d.feed("AA5411EC0200000403FF0001010104030000000000000000000000000000000000000000000000000078010201000403FF00010101040300000000000000000000000000000000000000000000000000780147BB");
    expect_props(d, #{
        top_compartment: "kimchi_keep_medium",
        middle_compartment: "vegetable_fruit_medium",
        bottom_compartment: "vegetable_fruit_high"
    });
    d.feed("AA5411EC0201000403FF0001010104030000000000000000000000000000000000000000000000000078010201000403FF00010001040300000000000000000000000000000000000000000000000000780147BB");
    expect_eq(d.property("top_compartment"), "kimchi_keep_medium");
    expect_eq(d.script_error(), ());
}
