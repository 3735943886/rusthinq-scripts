// LG kimchi refrigerator 3ROK2G03VI240SL2 (KR, three compartments): same 39-byte class 0x11
// records as 3REK2G04VK230D_2 (kimchi_3rek_common), without the right compartment, and with its
// own mode codes and the app's mode names (see the module). Top/middle/bottom modes are read and
// written as the ThinQ app does on one unit, as are one-touch deodorize and the button sound;
// the night glare guard is read-only.
import "kimchi_3rek_common";

// The ThinQ app's labels (its option names are already the app's, in the module).
fn shown_labels() {
    #{ "top_compartment": "상칸", "middle_compartment": "중칸", "bottom_compartment": "하칸",
       "one_touch_deodorize": "원터치 탈취", "door": "문 열림", "energy": "전력 사용량",
       "button_sound": "제품 버튼음", "night_glare_guard": "야간 눈부심 방지",
       "average_power": "평균 전력 (15분)" }
}
