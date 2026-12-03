import "runtime_test" as runtime;
import "aabb_test" as a;

// Tests of 3ROK2G03VI240SL2 (kimchi refrigerator, three compartments) on kimchi_3rek_common.
// Both EC frames are real captures from one unit (2026-11-25, rusthinqctl capture) taken as a
// door was opened and closed, with [1] 1, [3] 4 and [4] 3. The LG cloud's view noted then
// (left 맛지킴 김치 (강), middle 야채·과일 (강), bottom 야채·과일 (중)) is the 3REK tables'
// reading; the ThinQ app's own choices captured on 2026-12-03 (below) show this model's
// strong/medium codes swapped, so they read as (중), (중) and (강). [2] (right) is 0 on this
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
        top_compartment: "맛지킴 김치 (중)",
        middle_compartment: "야채·과일 (중)",
        bottom_compartment: "야채·과일 (강)",
        one_touch_deodorize: "false",
        door: "true"
    });
    d.feed(ec_close());
    expect_eq(d.property("door"), "false");
    expect_eq(d.property("right_compartment"), ());
    expect_eq(d.script_error(), ());
}

fn test_three_compartments_and_a_read_only_filter() {
    let d = device();
    d.start();
    let props = runtime::descriptor(d).props;
    expect_eq(props.right_compartment, ());
    expect_eq(props.left_compartment, ());
    expect_eq(props.one_touch_filter, ());
    expect_eq(props.top_compartment.rw, true);
    expect_eq(props.middle_compartment.rw, true);
    expect_eq(props.bottom_compartment.rw, true);
    expect_eq(props.one_touch_deodorize.rw, false);
    let sent = d.sent().len();
    d.set("one_touch_deodorize", "true");
    d.set("right_compartment", "냉장 (중)");
    expect_eq(d.sent().len(), sent);
    expect(d.event("reject") != (), "a reject event is published");
    expect_eq(d.script_error(), ());
}

// Captured 2026-12-03: the ThinQ app's 상칸, 하칸 and 중칸 set to (강), (약), then back to (중),
// each write as the app sent it and the 11 EC record the unit answered with.
fn app_changes() {
    [
        ["top_compartment", "맛지킴 김치 (강)", "AA0FF0E5000201FF0100010000C7BB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010200000104FF000100012D0200000000000000000000000000000000000000000000000000780109BB"],
        ["top_compartment", "맛지킴 김치 (약)", "AA0FF0E5000201FF0100010002C1BB", "AA5411EC0200000104FF000100012D020000000000000000000000000000000000000000000000000078010202000104FF000100012D0200000000000000000000000000000000000000000000000000780108BB"],
        ["top_compartment", "맛지킴 김치 (중)", "AA0FF0E5000201FF0100010001C6BB", "AA5411EC0202000104FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"],
        ["bottom_compartment", "야채·과일 (강)", "AA0FF0E5000201FF0100040003CDBB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010201000103FF000100012D0200000000000000000000000000000000000000000000000000780109BB"],
        ["bottom_compartment", "야채·과일 (약)", "AA0FF0E5000201FF0100040005CFBB", "AA5411EC0201000103FF000100012D020000000000000000000000000000000000000000000000000078010201000105FF000100012D0200000000000000000000000000000000000000000000000000780108BB"],
        ["bottom_compartment", "야채·과일 (중)", "AA0FF0E5000201FF0100040004CCBB", "AA5411EC0201000105FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"],
        ["middle_compartment", "맛지킴 김치 (강)", "AA0FF0E5000201FF0100030000C1BB", "AA5411EC0201000104FF000100012D020000000000000000000000000000000000000000000000000078010201000004FF000100012D0200000000000000000000000000000000000000000000000000780109BB"],
        ["middle_compartment", "맛지킴 김치 (약)", "AA0FF0E5000201FF0100030002C3BB", "AA5411EC0201000004FF000100012D020000000000000000000000000000000000000000000000000078010201000204FF000100012D0200000000000000000000000000000000000000000000000000780108BB"],
        ["middle_compartment", "맛지킴 김치 (중)", "AA0FF0E5000201FF0100030001C0BB", "AA5411EC0201000204FF000100012D020000000000000000000000000000000000000000000000000078010201000104FF000100012D020000000000000000000000000000000000000000000000000078010BBB"]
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
        top_compartment: "맛지킴 김치 (중)",
        middle_compartment: "맛지킴 김치 (중)",
        bottom_compartment: "야채·과일 (중)"
    });
}
