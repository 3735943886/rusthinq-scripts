// LG WashTower washer T_VA_Y___W.B__GKOR (KR, deviceType 221), the washer half of an LG
// WashTower whose dryer is SDH_WT4101_KR. Captured on one unit on 2026-12-05 through rusthinq's
// LG bridge (`rusthinqctl capture`), driven from the ThinQ web app and from the unit's panel.
//
// Status: FAKPK21021's 67-byte class 0x33 record, with the same offsets (course [5], soil [1],
// temperature [2], rinse [3], spin [4], times [11..16], state [21], remote start [37] bit 4,
// turbo wash [34] bit 5 ...): each course chosen on the panel was read back with the defaults
// this model's LG model file gives. Its own value codes: soil 10 is intensive (강력), 9 time
// save; spin 1/2/4/6 are 섬세/약/중/강, 11 최강 (SPIN_MAX, chosen on the panel) and 12 drain only
// (통세척); temperature 8 is cold water. Courses: 표준 46, 이불 27, 울/섬세 94, 삶음 10, 스피드14 75,
// 통세척 85, and 255 (downloaded_course) while a downloaded course is chosen.
//
// Controls ("uniProtocol" in its model file) go through the F0 E5 key/value channel, not
// FAKPK21021's F0 26 start: the ThinQ app started 표준 with
// F0 E5 00 02 01 FF 12 0A 2E 1E 0A 1F 02 21 06 20 04 22 00 34 00 42 00 35 00 3E 00 3B 00 3D 00
// 43 00 26 00 0F 00 52 00 7F 00 00 03 01 (course, soil, temperature, spin, rinse, turbo wash,
// eleven option keys at 0, then operation start), paused with ... 01 03 02, resumed with
// ... 01 03 03 and switched off and on with ... 01 02 00 / 01 02 01. A start needs remote
// control armed on the unit; switching the unit off disarms it. The eleven option keys are
// sent at 0, as the app did; which option each one is was not captured, so only the course,
// soil, temperature, spin, rinse and turbo wash are offered. Downloaded courses are not offered
// to start.
import "washtower_kr_common";
fn model() {
    #{
        "tag": 51,
        "recordLength": 72,
        "liveRecordLength": 67,
        "deviceName": "LG WashTower Washer",
        "uniStart": [[0x0a, "course"], [0x1e, "soilWash"], [0x1f, "temp"], [0x21, "spin"], [0x20, "rinse"],
                     [0x22, "turboWash"], [0x34, 0], [0x42, 0], [0x35, 0], [0x3e, 0], [0x3b, 0], [0x3d, 0],
                     [0x43, 0], [0x26, 0], [0x0f, 0], [0x52, 0], [0x7f, [0, 0]]],
        "hidePowerOff": true,
        "clearOnPowerOff": true,
        "optionsFromRules": true,
        "publicKeys": [
            "state", "course", "reserveTimeMinute", "remainTimeMinute", "initialTimeMinute",
            "error", "childLock", "doorLock", "remoteStart", "doorClose",
            "preState", "buzzer", "ezCSDetergentSetVal", "ezCSSoftenerSetVal", "waterPlus",
            "preWash", "autoSoak", "rinseSpin", "smartGridEnable", "favorite",
            "smartCare_onOff", "creaseCare", "drumLight", "addGarment", "washLoadDisplay",
            "ezSoftenerState", "ezDetergentState", "delay", "AIDDLed", "dnnReady",
            "applyBuzzer", "applyRemoteMaintain", "dryReady_state", "cloudCourse",
            "laundryCare", "currentTimeDisplay", "endReserveTime", "currentDateDisplay", "drumlightAutoOn",
            "drumlightOpt", "detergentIdxShowBeforeStart", "ushLaundryCareSettingOnOff"
        ],
        // The ThinQ app's Korean names (its language pack, @WM_MP_<model>_*, @WM_STATE_* and the
        // error titles) and labels, published by il_common; the driver keeps the canonical names.
        "names": #{
            "soilWash": #{
                "off": "꺼짐", "standard": "표준", "prewash": "애벌", "time_save": "시간절약", "intensive": "강력"
            },
            "temp": #{
                "off": "꺼짐", "cold_water": "냉수", "20": "20℃", "30": "30℃", "40": "40℃", "50": "50℃", "60": "60℃",
                "95": "95℃"
            },
            "rinse": #{
                "off": "꺼짐", "1x": "1회", "2x": "2회", "3x": "3회", "4x": "4회", "5x": "5회", "rinse_6x": "6회",
                "rinse_7x": "7회", "rinse_8x": "8회"
            },
            "spin": #{
                "off": "꺼짐", "delicate": "섬세", "low": "약", "mid": "중", "high": "강", "max": "최강",
                "drain_only": "배수만"
            },
            "course": #{
                "none": "없음", "boil": "알뜰삶음", "bedding": "이불", "standard": "표준", "quick_14min": "소량급속",
                "tub_sterilize": "통살균", "wool": "울/섬세", "downloaded_course": "다운로드 코스"
            },
            "error": #{
                "no_error": "없음", "not_filling": "급수 에러 (IE)", "not_draining": "배수 에러 (OE)",
                "not_spinning": "탈수 에러 (UE)", "water_level_high": "물 수위 에러 (FE)",
                "water_level_not_detected": "물 수위 센서 에러 (PE)", "temp_not_detected": "온도 센서 에러 (tE)",
                "motor_rotation_fault": "드라이버 모터 에러 (LE)", "ce_error": "CE 에러", "dhe_error": "dHE 에러",
                "freeze_detected": "동결 감지 에러 (FF)", "dce_error": "dCE 에러", "ee_error": "EE 에러",
                "abnormal_voltage": "비정상 전압 인가 (PS)", "door_not_closed": "문 열림 에러 (dE1)",
                "door_not_locked": "문 잠금 에러 (dE2)", "de4_error": "dE4 에러", "vibration_sensor_fault": "vS 에러",
                "pf_error": "PF 에러"
            },
            "state": #{
                "power_off": "전원 꺼짐", "on": "켜짐", "pause": "일시정지", "detecting_weight": "무게 감지 중",
                "filling": "급수 중", "soaking": "불림 중", "prewashing": "애벌세탁 중", "washing": "세탁 중",
                "rinsing": "헹굼 중", "awaiting_rinse": "배수 멈춤", "spinning": "탈수 중", "drying": "건조 중",
                "wash_complete": "세탁 완료", "wrinkle_preventing": "구김 방지 중", "error_occurred": "에러 발생",
                "anti_freeze_standby": "동파 방지 대기", "running": "작동 중", "setting": "설정 중",
                "recognizing_garment": "의류 인식 중", "auto_detergent_dosing": "세제 자동 투입 중",
                "auto_softener_dosing": "유연제 자동 투입 중", "detecting_soil_level": "오염도 감지 중", "cleaning": "세척 중",
                "steaming": "스팀 중", "laundry_care_running": "세탁물 케어 중", "awaiting_completion": "완료 대기중"
            },
            "downloadCourse": #{
                "none": "없음", "single_shirt": "셔츠 한 벌", "sweat_stain_removal": "땀얼룩 제거", "shirt": "셔츠",
                "baby_clothes": "아기옷", "single_item_wash": "단품 세탁", "rainy_season_wash": "장마철 세탁",
                "color_care": "컬러 케어", "functional_garments": "기능성 의류", "fabric_protect": "옷감 보호",
                "kids_clothes": "아동복", "thorough_rinse": "꼼꼼 헹굼", "school_uniform": "교복", "spin_only": "탈수 단독",
                "cold_wash": "찬물 세탁", "wool_delicate": "울/섬세", "quiet": "조용조용", "heavy_soil": "찌든때",
                "towels": "타월", "wash_only": "세탁 단독", "rinse_only": "헹굼 단독"
            },
            "turboWash": #{
                "off": "꺼짐", "on": "켜짐"
            },
            "preState": #{
                "power_off": "전원 꺼짐", "on": "켜짐", "washing": "세탁 중", "rinsing": "헹굼 중",
                "awaiting_rinse": "배수 멈춤", "spinning": "탈수 중", "drying": "건조 중", "wash_complete": "세탁 완료",
                "pause": "일시정지", "wrinkle_preventing": "구김 방지 중", "error_occurred": "에러 발생",
                "anti_freeze_standby": "동파 방지 대기", "running": "작동 중", "detecting_weight": "무게 감지 중",
                "setting": "설정 중", "recognizing_garment": "의류 인식 중", "auto_detergent_dosing": "세제 자동 투입 중",
                "auto_softener_dosing": "유연제 자동 투입 중", "detecting_soil_level": "오염도 감지 중", "cleaning": "세척 중",
                "steaming": "스팀 중", "laundry_care_running": "세탁물 케어 중", "awaiting_completion": "완료 대기중",
                "filling": "급수 중", "soaking": "불림 중", "prewashing": "애벌세탁 중"
            },
            "buzzer": #{
                "mute": "무음", "small": "작게", "on": "켜짐", "normal": "보통", "large": "크게", "very_large": "매우 크게"
            },
            "ezCSDetergentSetVal": #{
                "off": "꺼짐", "low": "조금", "normal": "보통", "high": "많이"
            },
            "ezCSSoftenerSetVal": #{
                "off": "꺼짐", "low": "조금", "normal": "보통", "high": "많이"
            },
            "cloudCourse": #{
                "none": "없음", "sweat_stain_removal": "땀얼룩 제거", "shirt": "셔츠", "baby_clothes": "아기옷",
                "single_item_wash": "단품 세탁", "rainy_season_wash": "장마철 세탁", "color_care": "컬러 케어",
                "functional_garments": "기능성 의류", "fabric_protect": "옷감 보호", "kids_clothes": "아동복",
                "thorough_rinse": "꼼꼼 헹굼", "school_uniform": "교복", "spin_only": "탈수 단독", "cold_wash": "찬물 세탁",
                "wool_delicate": "울/섬세", "quiet": "조용조용", "heavy_soil": "찌든때", "towels": "타월",
                "wash_only": "세탁 단독", "rinse_only": "헹굼 단독", "single_shirt": "셔츠 한 벌"
            },
            "power_transition": #{
                "standby": "대기", "turning_on": "켜는 중", "turning_off": "끄는 중", "command_accepted": "명령 수신",
                "complete": "완료", "timeout": "시간 초과"
            },
        },
        "labels": #{
            "state": "상태", "pre_state": "이전 상태", "course": "코스", "remaining_time": "남은 시간",
            "initial_time": "전체 시간", "reserve_time": "예약 시간", "error": "에러", "child_lock": "버튼 잠금",
            "door_lock": "도어 잠김", "remote_start": "원격제어", "door": "문 열림", "power": "전원", "pause": "일시정지",
            "resume": "다시 시작", "start": "시작", "wake": "깨우기", "remote_maintain": "원격제어 유지",
            "power_transition": "전원 전환 상태", "setting_course": "시작할 코스", "setting_soil_wash": "세탁",
            "setting_temp": "물온도", "setting_rinse": "헹굼", "setting_spin": "탈수", "setting_turbo_wash": "터보샷",
            "dry_ready_state": "건조준비", "buzzer": "알림음", "drum_light": "드럼 라이트", "crease_care": "구김 방지",
            "pre_wash": "애벌", "rinse_spin": "헹굼+탈수", "add_garment": "빨래 추가", "aidd_led": "AI DD 표시등",
            "apply_buzzer": "알림음 적용", "apply_remote_maintain": "원격제어 유지 적용", "auto_soak": "자동 불림",
            "cloud_course": "클라우드 코스", "current_date_display": "날짜 표시", "current_time_display": "현재 시각 표시",
            "delay": "예약", "detergent_idx_show": "세제량 안내", "dnn_ready": "AI 준비",
            "drumlight_auto_on": "드럼 라이트 자동 켜짐", "drumlight_opt": "드럼 라이트 설정", "end_reserve_time": "종료 예약",
            "ez_detergent_set": "세제 자동투입량", "ez_detergent_state": "세제 자동투입", "ez_softener_set": "유연제 자동투입량",
            "ez_softener_state": "유연제 자동투입", "favorite": "즐겨찾기", "laundry_care": "세탁물 케어",
            "laundry_care_setting": "세탁물 케어 설정", "smart_care": "스마트케어", "smart_grid": "스마트 그리드",
            "wash_load_display": "세탁량 표시", "water_plus": "물 추가"
        },
        "fields": [
            #{
                "key": "soilWash",
                "offset": 1,
                "length": 1,
                "values": #{ "0": "off", "3": "standard", "6": "prewash", "9": "time_save", "10": "intensive" }
            },
            #{
                "key": "temp",
                "offset": 2,
                "length": 1,
                "values": #{ "0": "off", "8": "cold_water", "1": "20", "2": "30", "3": "40", "4": "50", "5": "60", "6": "95" }
            },
            #{
                "key": "rinse",
                "offset": 3,
                "length": 1,
                "values": #{
                    "0": "off",
                    "1": "1x",
                    "2": "2x",
                    "3": "3x",
                    "4": "4x",
                    "5": "5x",
                    "6": "rinse_6x",
                    "7": "rinse_7x",
                    "8": "rinse_8x"
                }
            },
            #{
                "key": "spin",
                "offset": 4,
                "length": 1,
                "values": #{ "0": "off", "1": "delicate", "2": "low", "4": "mid", "6": "high", "11": "max", "12": "drain_only" }
            },
            // The model file's Course list (표준 46, 이불 27, 울/섬세 94, 알뜰삶음 10, 소량급속 75, 통살균 85), none and download.
            #{
                "key": "course",
                "offset": 5,
                "length": 1,
                "values": #{ "0": "none", "10": "boil", "27": "bedding", "46": "standard", "75": "quick_14min", "85": "tub_sterilize", "94": "wool", "255": "downloaded_course" }
            },
            #{
                "key": "dryLevel",
                "offset": 6,
                "length": 1,
                "values": #{
                    "0": "off",
                    "11": "timed_dry_30min",
                    "12": "timed_dry_60min",
                    "13": "timed_dry_90min",
                    "14": "timed_dry_120min",
                    "15": "timed_dry_150min",
                    "19": "20min",
                    "20": "40min",
                    "21": "180min",
                    "22": "240min"
                }
            },
            #{ "key": "reserveTimeMinute", "offset": 11, "length": 2 },
            #{ "key": "remainTimeMinute", "offset": 13, "length": 2 },
            #{ "key": "initialTimeMinute", "offset": 15, "length": 2 },
            // The model file's MonitoringValue.error codes. 10, 11, 14, 15, 22 and 35 carry LG's ERROR_* code name (their meaning is not known); 19 is the app's 비정상 전압 인가.
            #{
                "key": "error",
                "offset": 19,
                "length": 1,
                "values": #{ "0": "no_error", "2": "not_filling", "3": "not_draining", "4": "not_spinning", "5": "water_level_high", "7": "water_level_not_detected", "8": "temp_not_detected", "9": "motor_rotation_fault", "10": "ce_error", "11": "dhe_error", "13": "freeze_detected", "14": "dce_error", "15": "ee_error", "19": "abnormal_voltage", "20": "door_not_closed", "21": "door_not_locked", "22": "de4_error", "23": "vibration_sensor_fault", "35": "pf_error" }
            },
            #{
                "key": "baseDownloadCourseData",
                "offset": 20,
                "length": 1,
                "values": #{
                    "0": "none",
                    "27": "bedding",
                    "46": "standard",
                    "74": "small_quick",
                    "76": "eco_boil",
                    "85": "tub_sterilize",
                    "114": "ai_wash"
                }
            },
            #{
                "key": "state",
                "offset": 21,
                "length": 1,
                "values": #{
                    "0": "power_off",
                    "1": "on",
                    "2": "pause",
                    "3": "detecting_weight",
                    "5": "filling",
                    "6": "detecting_weight",
                    "8": "soaking",
                    "9": "prewashing",
                    "11": "washing",
                    "12": "rinsing",
                    "13": "awaiting_rinse",
                    "14": "spinning",
                    "15": "drying",
                    "16": "wash_complete",
                    "21": "wrinkle_preventing",
                    "23": "error_occurred",
                    "27": "anti_freeze_standby",
                    "28": "pause",
                    "29": "running",
                    "35": "pause",
                    "36": "setting",
                    "37": "recognizing_garment",
                    "38": "auto_detergent_dosing",
                    "39": "auto_softener_dosing",
                    "40": "detecting_soil_level",
                    "41": "cleaning",
                    "42": "wash_complete",
                    "43": "steaming",
                    "47": "laundry_care_running",
                    "48": "cleaning",
                    "49": "awaiting_completion"
                }
            },
            #{
                "key": "downloadCourse",
                "offset": 23,
                "length": 1,
                "values": #{
                    "0": "none",
                    "97": "single_shirt",
                    "101": "sweat_stain_removal",
                    "102": "shirt",
                    "104": "baby_clothes",
                    "107": "single_item_wash",
                    "109": "rainy_season_wash",
                    "111": "color_care",
                    "117": "functional_garments",
                    "122": "fabric_protect",
                    "123": "kids_clothes",
                    "127": "thorough_rinse",
                    "128": "school_uniform",
                    "129": "spin_only",
                    "131": "cold_wash",
                    "154": "wool_delicate",
                    "192": "quiet",
                    "197": "heavy_soil",
                    "224": "towels",
                    "236": "wash_only",
                    "237": "rinse_only"
                }
            },
            #{
                "key": "turboWash",
                "offset": 34,
                "length": 1,
                "bit": 5,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "steam",
                "offset": 35,
                "length": 1,
                "bit": 4,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "freshCare",
                "offset": 36,
                "length": 1,
                "bit": 6,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "doorClose",
                "offset": 37,
                "length": 1,
                "bit": 0,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "remoteStart",
                "offset": 37,
                "length": 1,
                "bit": 4,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "childLock",
                "offset": 37,
                "length": 1,
                "bit": 5,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "doorLock",
                "offset": 38,
                "length": 1,
                "bit": 0,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "remoteMaintain",
                "offset": 40,
                "length": 1,
                "bit": 2,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{ "key": "preState", "offset": 22, "length": 1, "values": #{ "0": "power_off", "1": "on", "11": "washing", "12": "rinsing", "13": "awaiting_rinse", "14": "spinning", "15": "drying", "16": "wash_complete", "2": "pause", "21": "wrinkle_preventing", "23": "error_occurred", "27": "anti_freeze_standby", "28": "pause", "29": "running", "3": "detecting_weight", "35": "pause", "36": "setting", "37": "recognizing_garment", "38": "auto_detergent_dosing", "39": "auto_softener_dosing", "40": "detecting_soil_level", "41": "cleaning", "42": "wash_complete", "43": "steaming", "47": "laundry_care_running", "48": "cleaning", "49": "awaiting_completion", "5": "filling", "6": "detecting_weight", "8": "soaking", "9": "prewashing" }, "def": #{ "type": "select", "category": "diagnostic" } },
            #{ "key": "buzzer", "offset": 29, "length": 1, "values": #{ "0": "mute", "1": "small", "15": "on", "2": "normal", "3": "large", "4": "very_large" } },
            #{ "key": "ezCSDetergentSetVal", "offset": 30, "length": 1, "values": #{ "0": "off", "1": "low", "2": "normal", "3": "high" } },
            #{ "key": "ezCSSoftenerSetVal", "offset": 31, "length": 1, "values": #{ "0": "off", "1": "low", "2": "normal", "3": "high" } },
            #{ "key": "waterPlus", "offset": 34, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "preWash", "offset": 34, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "autoSoak", "offset": 34, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "rinseSpin", "offset": 35, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "smartGridEnable", "offset": 36, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "favorite", "offset": 36, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "smartCare_onOff", "offset": 36, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "creaseCare", "offset": 36, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "drumLight", "offset": 37, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "addGarment", "offset": 37, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "washLoadDisplay", "offset": 38, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "ezSoftenerState", "offset": 39, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "ezDetergentState", "offset": 39, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "delay", "offset": 39, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary" } },
            #{ "key": "AIDDLed", "offset": 40, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "dnnReady", "offset": 40, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "applyBuzzer", "offset": 40, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "applyRemoteMaintain", "offset": 40, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "dryReady_state", "offset": 40, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "cloudCourse", "offset": 42, "length": 1, "values": #{ "0": "none", "101": "sweat_stain_removal", "102": "shirt", "104": "baby_clothes", "107": "single_item_wash", "109": "rainy_season_wash", "111": "color_care", "117": "functional_garments", "122": "fabric_protect", "123": "kids_clothes", "127": "thorough_rinse", "128": "school_uniform", "129": "spin_only", "131": "cold_wash", "154": "wool_delicate", "192": "quiet", "197": "heavy_soil", "224": "towels", "236": "wash_only", "237": "rinse_only", "97": "single_shirt" }, "def": #{ "type": "select", "category": "diagnostic" } },
            #{ "key": "laundryCare", "offset": 47, "length": 1, "bit": 3, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "currentTimeDisplay", "offset": 47, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "endReserveTime", "offset": 49, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "currentDateDisplay", "offset": 49, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "drumlightAutoOn", "offset": 50, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "drumlightOpt", "offset": 50, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "detergentIdxShowBeforeStart", "offset": 63, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
            #{ "key": "ushLaundryCareSettingOnOff", "offset": 63, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" }, "def": #{ "type": "binary", "category": "diagnostic" } },
        ]
    }
}
fn settings() { ["course", "soilWash", "spin", "temp", "rinse", "turboWash"] }
// [default, [selectable]] per course, from this model's LG model file (Course.<id>.function),
// with the course codes and defaults read back from the unit's records as each course was
// chosen on its panel (2026-12-05).
// soilWash 0 (no wash) is left out: the model file lists it, but washtower_kr_common then needs
// temp 0, which no course here offers, and no start without a wash step was captured.
fn rules() {
    #{
        "46": #{ "soilWash": [3, [3, 10, 6]], "temp": [3, [8, 2, 3, 5, 6]], "spin": [4, [0, 1, 2, 4, 6, 11]],
                 "rinse": [2, [0, 1, 2, 3, 4, 5]], "turboWash": [1, [0, 1]] },
        "27": #{ "soilWash": [3, [3, 10]], "temp": [2, [8, 2, 3]], "spin": [4, [0, 1, 2, 4, 6]],
                 "rinse": [3, [0, 1, 2, 3, 4, 5]], "turboWash": [0, [0, 1]] },
        "94": #{ "soilWash": [3, [3, 10]], "temp": [8, [8, 2, 3]], "spin": [4, [0, 1, 2, 4]],
                 "rinse": [2, [0, 1, 2, 3, 4, 5]], "turboWash": [0] },
        "10": #{ "soilWash": [3, [3, 10, 6]], "temp": [6, [5, 6]], "spin": [4, [0, 1, 2, 4, 6, 11]],
                 "rinse": [3, [0, 1, 2, 3, 4, 5]], "turboWash": [0, [0, 1]] },
        "75": #{ "soilWash": [3, [3]], "temp": [8, [8, 2]], "spin": [4, [0, 1, 2, 4, 6, 11]],
                 "rinse": [1, [0, 1, 2, 3, 4, 5]], "turboWash": [1, [0, 1]] },
        "85": #{ "soilWash": [3], "temp": [5], "spin": [12], "rinse": [2], "turboWash": [0] }
    }
}
