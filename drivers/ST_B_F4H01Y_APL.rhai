// LG Styler ST_B_F4H01Y_APL (KR): ST_B_E4H01Y_APL's frames with 46-byte state records (see
// styler_st_b_common). Read on one unit against the LG cloud's report; 마지막 코스 기억 written
// from the ThinQ app and from this driver, and a course started, paused and resumed, byte for byte
// as the app does.
import "styler_st_b_common";

// The ThinQ app's Korean names (its course, download course, sound and notification lists and
// status texts, 2026-12-03) and the labels this unit's owner uses, published by il_common; the
// module keeps the canonical names. Codes the app does not list (실내 제습, 패딩/청바지/모피 관리,
// 정장/교복 살균, pushes 200/201 and the error push) keep a plain translation of the canonical name.
fn shown_names(prop) {
    switch prop {
        "buzzer" => buzzers_ko(),
        "course" | "course_select" => courses_ko(),
        "error_message" => errors_ko(),
        "end_melody" => melodies_ko(),
        "notification" => pushes_ko(),
        "smart_course" | "download_course" => smart_courses_ko(),
        "status" | "previous_status" => states_ko(),
        _ => ()
    }
}

fn shown_labels() {
    #{
        "status": "상태", "previous_status": "이전 상태", "course": "코스", "course_select": "시작할 코스",
        "start_course": "코스 시작", "pause_course": "일시정지", "resume_course": "다시 시작",
        "smart_course": "스마트 코스", "download_course": "다운로드 코스", "remaining_time": "남은 시간",
        "initial_time": "코스 시간", "reserve_time": "예약 시간", "error": "오류",
        "error_message": "오류 내용", "child_lock": "잠금", "night_dry": "보관 (진행 중 코스)",
        "notification": "알림", "remote_start": "원격 시작", "remote_maintain": "원격제어 유지",
        "buzzer": "알림음 볼륨", "end_melody": "완료음", "keep_last_course": "마지막 코스 기억",
        "smart_care_finedust": "미세먼지 맞춤", "smart_care_humidity": "습도 맞춤",
        "smart_care_nightcare": "조용히", "night_care_start": "조용히 시작 (HH:MM, 30분 단위)",
        "night_care_end": "조용히 끝 (HH:MM, 30분 단위)", "tcl_count": "내부 살균 사용 횟수",
        "energy": "전력 사용량 (이번 코스)", "average_power": "평균 전력 (15분)", "night_dry_on_start": "보관",
        "power": "전원"
    }
}

fn buzzers_ko() {
    #{
        "mute": "무음", "small": "작게", "normal": "보통", "large": "크게", "very_large": "매우 크게"
    }
}

fn courses_ko() {
    #{
        "none": "없음", "styling_standard": "표준(스타일링)", "styling_quick": "급속",
        "styling_intensive": "강력", "wool_knit": "울/니트", "suit_coat": "정장/코트",
        "sterilize_standard": "표준(스팀살균)", "auto_dry": "자동건조", "timed_dry_30": "시간건조 30",
        "timed_dry_60": "시간건조 60", "timed_dry_90": "시간건조 90", "timed_dry_120": "시간건조 120",
        "room_dehumidify_120": "실내 제습 120", "room_dehumidify_240": "실내 제습 240",
        "padding_care": "패딩 관리", "fine_dust": "미세먼지", "virus": "바이러스", "jeans_care": "청바지 관리",
        "fur_leather_care": "모피/가죽 관리", "suit_uniform_sterilize": "정장/교복 살균", "silk": "실크",
        "cashmere": "캐시미어", "steam_dry": "스팀건조"
    }
}

fn errors_ko() {
    #{
        "normal": "정상", "te1": "tE1", "te2": "tE2", "te3": "tE3", "te4": "tE4", "te5": "tE5",
        "e1": "E1", "e2": "E2", "water_refill": "급수통 물 보충", "e4": "E4", "le2": "LE2", "ae": "AE",
        "le": "LE", "water_drain": "배수통 물 버림", "door_open": "문 열림",
        "check_door_closed": "문 닫힘 확인", "e6": "E6", "ps": "PS", "no_filter": "필터 없음"
    }
}

fn melodies_ko() {
    #{
        "default_sound": "기본음", "vivaldi_winter": "비발디 겨울", "bach_minuet": "바하 미뉴엣",
        "home_sweet_home": "행복한 우리집", "breeze": "산들산들", "old_macdonald": "올드 맥도날드",
        "verdi_brindisi": "베르디 축배의 노래", "bubble": "버블버블",
        "beethoven_symphony_no_5_5": "베토벤 운명교향곡5번", "arirang": "아리랑",
        "pachelbel_canon": "파헬벨 캐논", "beethoven_choral": "베토벤 합창"
    }
}

fn pushes_ko() {
    #{
        "course_complete": "코스 완료", "course_complete_storing": "코스 완료, 보관 실행 중", "error": "오류",
        "remote_start_off": "원격 시작 꺼짐", "remote_start_on": "원격 시작 켜짐"
    }
}

fn smart_courses_ko() {
    #{
        "none": "없음", "panel_course": "패널 코스", "suit_uniform_sterilize": "정장/교복 살균",
        "scarf_care": "목도리 관리", "pants_care": "바지 관리", "quiet_care": "조용조용 관리",
        "coat_warm": "외투 데우기", "static_removal": "정전기 제거", "old_clothes_care": "오래된 옷 관리",
        "blanket_warm": "담요 데우기", "dress_shirt_dry": "드레스셔츠 건조", "snow_rain_dry": "눈/비 건조",
        "fur_leather_care": "모피/가죽 관리", "jeans_care": "청바지 관리",
        "baby_clothes_sterilize": "아기옷 살균", "doll_sterilize": "인형 살균",
        "wool_knit_dry": "울/니트 건조", "rainy_season_laundry_dry": "장마철 빨래 건조",
        "uniform_care": "교복 관리", "padding_care": "패딩 관리", "thin_padding_dry": "얇은 패딩 건조",
        "thick_padding_dry": "두꺼운 패딩 건조", "yoga_pilates_care": "요가/필라테스복 관리",
        "yoga_pilates_dry": "요가/필라테스복 건조", "swimwear_dry": "수영복 건조", "functional": "기능성",
        "bedding_sterilize": "침구 살균"
    }
}

fn states_ko() {
    #{
        "power_off": "꺼짐", "standby": "대기 중", "styling": "스타일링 중", "pause": "일시정지",
        "course_complete": "코스 완료", "check_appliance": "제품 점검", "smart_diagnosing": "스마트 진단 중",
        "storing": "보관 중", "reserved": "예약 중", "power_save_running": "절전 운전 중",
        "steam_preparing": "스팀 준비 중", "refreshing": "리프레쉬 중", "drying": "건조 중",
        "sterilizing": "살균 중"
    }
}
