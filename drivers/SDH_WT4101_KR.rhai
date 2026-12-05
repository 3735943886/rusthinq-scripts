// LG WashTower dryer SDH_WT4101_KR (KR, deviceType 222), the dryer half of the LG WashTower
// whose washer is T_VA_Y___W.B__GKOR. Captured on one unit on 2026-12-05 through rusthinq's LG
// bridge (`rusthinqctl capture`), driven from the unit's panel and from the ThinQ web app.
//
// Status: BDH_D39301_KR's 50-byte class 0x34 record with the same offsets. Each course chosen
// on the panel was read back with the defaults this model's LG model file gives: 표준 7, 이불 4,
// 울/섬세 11, 침구털기 15, 소량급속 9, 패딩리프레쉬 20, 콘덴서케어 18, 통살균 19, 시간건조 21, and
// 255 (downloaded_course) while a downloaded course is chosen. The panel's 건조정도 cycled
// dryLevel [1] through 1, 3, 5, 절약모드 ecoHybrid [2] through 1, 2, 3, and 구김방지 set [24] bit 3.
// This model has no steam option (its model file hides it on every course), so it is left out.
// Errors are the thirteen its model file lists (MonitoringValue.error); 18 is ERROR_NOFILTER.
//
// Controls go through the F0 E5 key/value channel ("uniProtocol"), as on the washer. The ThinQ
// web started 표준 with 에너지, 강력 and 구김방지 by
// F0 E5 00 02 01 FF 09 0A 07 1F 01 1E 05 34 00 3F 00 0F 01 70 00 00 7F 00 00 03 01
// (course, ecoHybrid, dryLevel, two keys at 0, wrinkleCare, two 2-byte keys at 0, then start),
// and the record read back course 7, dryLevel 5, ecoHybrid 1, [24] bit 3. It paused with
// ... 01 03 02, resumed with ... 01 03 03 and switched off with ... 01 02 00. When the unit
// already held the chosen settings the web sent fewer keys (only 03 01; or 0A 09 03 01 for
// 소량급속 with its defaults); this driver always sends the full set, as the web did when an
// option changed. A start needs remote control armed on the unit; switching it off disarms it.
// 시간건조 is not offered to start: its time setting's key was not captured. Downloaded courses
// are not offered to start.
import "washtower_kr_common";
fn model() {
    #{
        "tag": 52,
        "recordLength": 51,
        "liveRecordLength": 50,
        "deviceName": "LG WashTower Dryer",
        "uniStart": [[0x0a, "course"], [0x1f, "ecoHybrid"], [0x1e, "dryLevel"], [0x34, 0], [0x3f, 0],
                     [0x0f, "wrinkleCare"], [0x70, [0, 0]], [0x7f, [0, 0]]],
        "hidePowerOff": true,
        "clearOnPowerOff": true,
        "optionsFromRules": true,
        // The ThinQ app's Korean names (its language pack, @WM_MP_<model>_*, @WM_STATE_* and the
        // error titles) and labels, published by il_common; the driver keeps the canonical names.
        "names": #{
            "dryLevel": #{
                "off": "꺼짐", "delicate": "섬세", "standard": "표준", "intensive": "강력"
            },
            "ecoHybrid": #{
                "off": "꺼짐", "energy": "에너지", "auto": "자동", "speed": "스피드"
            },
            "course": #{
                "none": "없음", "bedding": "이불", "standard": "표준", "small_quick": "소량급속", "wool_delicate": "울/섬세",
                "bedding_shake": "침구털기", "condenser_care": "콘덴서케어", "tub_sterilize": "통살균",
                "padding_refresh": "패딩리프레쉬", "timed_dry": "시간건조", "downloaded_course": "다운로드코스"
            },
            "state": #{
                "power_off": "전원 꺼짐", "on": "켜짐", "drying": "건조 중", "pause": "일시정지", "dry_complete": "건조 완료",
                "error_occurred": "에러 발생", "smart_diagnosing": "스마트 진단 중", "blowing": "송풍 중",
                "wrinkle_preventing": "구김 방지 중", "detecting_weight": "무게 감지 중", "reserved": "예약됨",
                "steaming": "스팀 중", "recognizing_garment": "의류 인식 중",
                "condenser_auto_clean_running": "콘덴서 자동 세척 중", "bedding_shake_running": "침구털기 중",
                "refreshing": "리프레쉬 중", "sterilizing": "살균 중", "condenser_care_running": "콘덴서케어 중",
                "preparing_to_dry": "건조 준비 중", "laundry_care_running": "세탁물 케어 중", "dehumidifying": "제습 중",
                "awaiting_completion": "완료 대기중"
            },
            "error": #{
                "no_error": "없음", "temp_sensor_fault_1": "온도 센서 에러 (TE1)",
                "temp_sensor_fault_2": "온도 센서 에러 (TE2)", "not_draining": "배수 펌프 에러",
                "drain_check_notice": "물통 비움 필요", "door_not_closed": "문 열림 에러",
                "filter_missing": "필터 없음 에러 (IF)", "drum_temp_fault": "F1 에러",
                "compressor_fault_1": "압축기 에러 (LE2)", "compressor_fault_2": "압축기 에러 (AE)",
                "drum_motor_fault": "드럼 모터 에러 (LE1)", "door_not_locked": "문 잠금 에러 (dE2)"
            },
            "downloadCourse": #{
                "none": "없음", "baby_clothes": "아기옷", "sportswear": "스포츠웨어", "rainy_season_dry": "장마철 건조",
                "iron_dry": "다림질용 건조", "wrinkle_ease_dry": "구김 완화 건조", "outdoor_refresh": "아웃도어리프레쉬",
                "quiet": "조용조용", "functional_garments": "기능성 의류", "towels": "타월", "shelf_dry": "선반 건조",
                "shrink_ease": "수축 완화", "wool_delicate": "울/섬세", "single_shirt": "셔츠 한 벌", "shirt": "셔츠",
                "air_blow": "송풍", "intensive_dry": "강력 건조", "padding_refresh": "패딩리프레쉬"
            },
            "wrinkleCare": #{
                "off": "꺼짐", "on": "켜짐"
            },
            "power_transition": #{
                "standby": "대기", "turning_on": "켜는 중", "turning_off": "끄는 중", "command_accepted": "명령 수신",
                "complete": "완료", "timeout": "시간 초과"
            },
        },
        "labels": #{
            "state": "상태", "course": "코스", "remaining_time": "남은 시간", "initial_time": "전체 시간",
            "reserve_time": "예약 시간", "error": "에러", "child_lock": "버튼 잠금", "door_lock": "도어 잠김",
            "remote_start": "원격제어", "power": "전원", "pause": "일시정지", "resume": "다시 시작", "start": "시작",
            "wake": "깨우기", "remote_maintain": "원격제어 유지", "power_transition": "전원 전환 상태",
            "setting_course": "시작할 코스", "setting_dry_level": "건조정도", "setting_eco_hybrid": "절약모드",
            "setting_wrinkle_care": "구김방지"
        },
        "fields": [
            // The model file's dryLevel codes.
            #{
                "key": "dryLevel",
                "offset": 1,
                "length": 1,
                "values": #{ "0": "off", "1": "delicate", "3": "standard", "5": "intensive" }
            },
            #{
                "key": "ecoHybrid",
                "offset": 2,
                "length": 1,
                "values": #{ "0": "off", "1": "energy", "2": "auto", "3": "speed" }
            },
            // The model file's Course list, none and download.
            #{
                "key": "course",
                "offset": 5,
                "length": 1,
                "values": #{ "0": "none", "4": "bedding", "7": "standard", "9": "small_quick", "11": "wool_delicate", "15": "bedding_shake", "18": "condenser_care", "19": "tub_sterilize", "20": "padding_refresh", "21": "timed_dry", "255": "downloaded_course" }
            },
            #{ "key": "reserveTimeMinute", "offset": 7, "length": 2 },
            #{ "key": "remainTimeMinute", "offset": 9, "length": 2 },
            #{ "key": "initialTimeMinute", "offset": 11, "length": 2 },
            #{
                "key": "state",
                "offset": 13,
                "length": 1,
                "values": #{
                    "0": "power_off",
                    "1": "on",
                    "2": "drying",
                    "3": "pause",
                    "4": "dry_complete",
                    "5": "error_occurred",
                    "6": "smart_diagnosing",
                    "7": "drying",
                    "8": "blowing",
                    "9": "wrinkle_preventing",
                    "11": "detecting_weight",
                    "12": "reserved",
                    "14": "detecting_weight",
                    "15": "steaming",
                    "16": "recognizing_garment",
                    "17": "condenser_auto_clean_running",
                    "18": "bedding_shake_running",
                    "19": "refreshing",
                    "20": "sterilizing",
                    "21": "condenser_care_running",
                    "22": "dry_complete",
                    "23": "preparing_to_dry",
                    "24": "laundry_care_running",
                    "25": "dehumidifying",
                    "26": "dry_complete",
                    "27": "awaiting_completion"
                }
            },
            #{
                "key": "error",
                "offset": 15,
                "length": 1,
                "values": #{
                    "0": "no_error",
                    "1": "temp_sensor_fault_1",
                    "2": "temp_sensor_fault_2",
                    "14": "not_draining",
                    "15": "drain_check_notice",
                    "16": "door_not_closed",
                    "18": "filter_missing",
                    "20": "drum_temp_fault",
                    "21": "compressor_fault_1",
                    "22": "compressor_fault_2",
                    "31": "drum_motor_fault",
                    "38": "door_not_closed",
                    "43": "door_not_locked"
                }
            },
            #{
                "key": "baseDownloadCourseData",
                "offset": 20,
                "length": 1,
                "values": #{
                    "0": "none",
                    "1": "steam_refresh",
                    "4": "bedding",
                    "7": "standard",
                    "9": "small_quick",
                    "15": "bedding_shake",
                    "16": "steam_sterilize",
                    "18": "condenser_care",
                    "19": "tub_sterilize",
                    "21": "timed_dry",
                    "44": "ai_dry"
                }
            },
            #{
                "key": "downloadCourse",
                "offset": 23,
                "length": 1,
                "values": #{
                    "0": "none",
                    "101": "baby_clothes",
                    "102": "sportswear",
                    "105": "rainy_season_dry",
                    "110": "iron_dry",
                    "114": "wrinkle_ease_dry",
                    "119": "outdoor_refresh",
                    "126": "quiet",
                    "129": "functional_garments",
                    "135": "towels",
                    "140": "shelf_dry",
                    "142": "shrink_ease",
                    "143": "wool_delicate",
                    "145": "single_shirt",
                    "146": "shirt",
                    "147": "air_blow",
                    "148": "intensive_dry",
                    "149": "padding_refresh"
                }
            },
            #{
                "key": "wrinkleCare",
                "offset": 24,
                "length": 1,
                "bit": 3,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "remoteStart",
                "offset": 26,
                "length": 1,
                "bit": 6,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "childLock",
                "offset": 26,
                "length": 1,
                "bit": 4,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "doorLock",
                "offset": 26,
                "length": 1,
                "bit": 0,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            },
            #{
                "key": "remoteMaintain",
                "offset": 27,
                "length": 1,
                "bit": 1,
                "bits": 1,
                "values": #{ "0": "off", "1": "on" }
            }
        ]
    }
}
fn settings() { ["course", "ecoHybrid", "dryLevel", "wrinkleCare"] }
// [default, [selectable]] per course, from this model's LG model file (Course.<id>.function),
// with the course codes and defaults read back from the unit's records as each course was
// chosen on its panel (2026-12-05). dryLevel: 1 섬세, 3 표준, 5 강력; ecoHybrid: 1 에너지, 2 자동,
// 3 스피드.
fn rules() {
    #{
        "7": #{ "ecoHybrid": [2, [1, 2, 3]], "dryLevel": [3, [1, 3, 5]], "wrinkleCare": [0, [0, 1]] },
        "4": #{ "ecoHybrid": [3], "dryLevel": [0], "wrinkleCare": [0, [0, 1]] },
        "11": #{ "ecoHybrid": [2], "dryLevel": [0], "wrinkleCare": [0, [0, 1]] },
        "15": #{ "ecoHybrid": [3], "dryLevel": [0], "wrinkleCare": [0, [0, 1]] },
        "9": #{ "ecoHybrid": [3], "dryLevel": [0], "wrinkleCare": [0, [0, 1]] },
        "20": #{ "ecoHybrid": [3], "dryLevel": [0], "wrinkleCare": [0, [0, 1]] },
        "18": #{ "ecoHybrid": [3], "dryLevel": [0], "wrinkleCare": [0] },
        "19": #{ "ecoHybrid": [3], "dryLevel": [0], "wrinkleCare": [0] }
    }
}
