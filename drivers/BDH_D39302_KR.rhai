// LG WashTower dryer BDH_D39302_KR: Korean domestic unit (deviceType 222).
// Port of the owner's rethink TypeScript driver (washtower_bdh_d39302_kr.ts), itself
// adapted from kjy8850/rethink's washtower.ts. The field table below is kjy's
// BDH_D39301_KR table (DRYER_PROTOCOL_EX 4.1 / DRYER_CONVERT_EX 7.8) carried over in
// full: our TS verified it against this unit's own real extended frames and its LG
// modelJSON (fetched from the running rethink server, 2026-11-04). Enum names are the
// TS driver's labels in snake_case, the same names the sibling BDH_D39301_KR.rhai uses
// for the same wire codes; that driver exposes only a 17-field subset of this table.
// Protocol, controls and the published surface come from washtower_kr_common.
import "washtower_kr_common";
fn model() {
    #{
        "tag": 52,
        "recordLength": 51,
        "liveRecordLength": 50,
        "deviceName": "LG WashTower Dryer",
        "fields": [
            #{ "key": "protocolVersion", "offset": 0, "length": 1 },
            #{ "key": "dryLevel", "offset": 1, "length": 1, "values": #{ "0": "off", "1": "delicate", "2": "low", "3": "standard", "4": "standard_plus", "5": "intensive" } },
            #{ "key": "ecoHybrid", "offset": 2, "length": 1, "values": #{ "0": "off", "1": "energy", "2": "auto", "3": "speed" } },
            #{ "key": "temp", "offset": 3, "length": 1, "values": #{ "0": "no_temp_set" } },
            #{ "key": "timeDry", "offset": 4, "length": 1, "values": #{ "0": "off", "1": "20min", "2": "30min", "3": "40min", "4": "50min", "5": "60min", "6": "70min", "7": "80min" } },
            #{ "key": "course", "offset": 5, "length": 1, "values": #{ "0": "none", "1": "steam_refresh", "2": "towels", "3": "jeans", "4": "bedding", "5": "shirt", "6": "mixed_garments", "7": "standard", "8": "functional_garments", "9": "small_quick", "10": "delicate_dry", "11": "wool_delicate", "12": "shelf_dry", "13": "air_blow", "14": "warm_air", "15": "bedding_shake", "16": "steam_sterilize", "17": "intensive_dry", "18": "condenser_care", "19": "tub_sterilize", "20": "padding_refresh", "21": "timed_dry", "22": "outdoor_refresh", "23": "baby_clothes", "24": "small_dry", "25": "standard_plus", "26": "wrinkle_prevent", "27": "pet_care", "28": "single_shirt", "29": "heavy_soil", "30": "ultra_delicate", "31": "kids_clothes", "32": "low_temp_dry", "33": "large_dry", "34": "quick_dry", "35": "air_dry", "36": "spot_clean", "37": "steam_refresh", "38": "steam_sterilize", "39": "refresh", "40": "garment_refresh", "41": "mist_refresh", "42": "intensive_dry", "43": "low_temp_dry_plus", "44": "ai_dry", "45": "quiet", "46": "shrink_ease", "47": "wrinkle_ease", "48": "thin_bedding", "49": "sportswear", "50": "rainy_season_dry", "51": "iron_dry", "52": "duvet_cover", "53": "blanket_warm", "54": "night_dry", "55": "half_load_dry", "56": "full_load_dry", "57": "room_dehumidify", "58": "turbo_dry", "114": "wrinkle_ease_dry", "255": "downloaded_course" } },
            #{ "key": "reserveTimeMinute", "offset": 7, "length": 2 },
            #{ "key": "remainTimeMinute", "offset": 9, "length": 2 },
            #{ "key": "initialTimeMinute", "offset": 11, "length": 2 },
            #{ "key": "state", "offset": 13, "length": 1, "values": #{ "0": "power_off", "1": "on", "2": "drying", "3": "paused", "4": "dry_complete", "5": "error_occurred", "6": "smart_diagnosing", "7": "drying", "8": "blowing", "9": "wrinkle_preventing", "11": "detecting_weight", "12": "reserved", "14": "detecting_weight", "15": "steaming", "16": "recognizing_garment", "17": "condenser_auto_clean_running", "18": "bedding_shake_running", "19": "refreshing", "20": "sterilizing", "21": "condenser_care_running", "22": "dry_complete", "23": "preparing_to_dry", "24": "laundry_care_running", "25": "dehumidifying", "26": "dry_complete", "27": "awaiting_completion" } },
            #{ "key": "preState", "offset": 14, "length": 1, "values": #{ "0": "power_off", "1": "on", "2": "drying", "3": "paused", "4": "dry_complete", "5": "error_occurred", "6": "smart_diagnosing", "7": "drying", "8": "blowing", "9": "wrinkle_preventing", "11": "detecting_weight", "12": "reserved", "14": "detecting_weight", "15": "steaming", "16": "recognizing_garment", "17": "condenser_auto_clean_running", "18": "bedding_shake_running", "19": "refreshing", "20": "sterilizing", "21": "condenser_care_running", "22": "dry_complete", "23": "preparing_to_dry", "24": "laundry_care_running", "25": "dehumidifying", "26": "dry_complete", "27": "awaiting_completion" } },
            #{ "key": "error", "offset": 15, "length": 1, "values": #{ "0": "no_error", "1": "temp_sensor_fault_1", "2": "temp_sensor_fault_2", "4": "temp_sensor_fault_4", "5": "temp_sensor_fault_5", "6": "temp_sensor_fault_6", "10": "steam_not_operating", "11": "steam_water_refill", "12": "steam_not_operating", "14": "not_draining", "15": "drain_check_notice", "16": "door_not_closed", "18": "filter_installed", "20": "drum_temp_fault", "21": "compressor_fault_1", "22": "compressor_fault_2", "31": "drum_motor_fault", "38": "door_not_closed", "40": "fan_motor_fault", "43": "door_not_locked", "49": "ir_sensor_fault", "50": "internal_fan_fault", "52": "door_closed", "53": "dehumidify_kit_not_detected", "54": "low_temp_detected" } },
            #{ "key": "courseSpendPower", "offset": 17, "length": 2 },
            #{ "key": "buzzer", "offset": 19, "length": 1, "values": #{ "0": "mute", "1": "small", "2": "normal", "3": "large", "4": "very_large", "15": "on" } },
            #{ "key": "baseDownloadCourseData", "offset": 20, "length": 1, "values": #{ "0": "none", "1": "steam_refresh", "4": "bedding", "7": "standard", "9": "small_quick", "15": "bedding_shake", "16": "steam_sterilize", "18": "condenser_care", "19": "tub_sterilize", "21": "timed_dry", "44": "ai_dry" } },
            #{ "key": "loadItem", "offset": 21, "length": 1, "values": #{ "0": "off", "1": "1level", "2": "2level", "3": "3level", "4": "4level", "5": "5level", "6": "6level" } },
            #{ "key": "ductClogging", "offset": 22, "length": 1 },
            #{ "key": "downloadCourse", "offset": 23, "length": 1, "values": #{ "0": "none", "101": "baby_clothes", "102": "sportswear", "105": "rainy_season_dry", "110": "iron_dry", "114": "wrinkle_ease_dry", "119": "outdoor_refresh", "126": "quiet", "129": "functional_garments", "135": "towels", "140": "shelf_dry", "142": "shrink_ease", "143": "wool_delicate", "145": "single_shirt", "146": "shirt", "147": "air_blow", "148": "intensive_dry", "149": "padding_refresh" } },
            #{ "key": "handIron", "offset": 24, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "dampDryBeep", "offset": 24, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "drumLight", "offset": 24, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "favorite", "offset": 24, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "wrinkleCare", "offset": 24, "length": 1, "bit": 3, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "dnnReady", "offset": 24, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "reduceStatic", "offset": 24, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "antiBacterial", "offset": 24, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "energySaver", "offset": 25, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "energySaverDefault", "offset": 25, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "turboSteam", "offset": 25, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "smartGridEnable", "offset": 25, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "ductSensingOnOff", "offset": 25, "length": 1, "bit": 3, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "steam", "offset": 25, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "AIDDLed", "offset": 25, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "smartPairing", "offset": 26, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "remoteStart", "offset": 26, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "selfCleaning", "offset": 26, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "childLock", "offset": 26, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "reservation", "offset": 26, "length": 1, "bit": 3, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "detectLoad", "offset": 26, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "standby", "offset": 26, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "doorLock", "offset": 26, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "wifiConnected", "offset": 27, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "wifiSetting", "offset": 27, "length": 1, "bit": 6, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "voiceState", "offset": 27, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "addItem", "offset": 27, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "smartCare_onOff", "offset": 27, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "remoteMaintain", "offset": 27, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "autoCourseArrange", "offset": 27, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "currentDateDisplay", "offset": 28, "length": 1, "bit": 7, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "currentDisplay_12_24", "offset": 28, "length": 1, "bit": 6, "bits": 1 },
            #{ "key": "currentTimeDisplay", "offset": 28, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "laundryCare", "offset": 28, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "BLEOnOff", "offset": 28, "length": 1, "bit": 3, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "applyLaundryCollection", "offset": 28, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "applyRemoteMaintain", "offset": 28, "length": 1, "bit": 1, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "applyBuzzer", "offset": 28, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "setDownloadedCourse", "offset": 29, "length": 1, "values": #{ "0": "none", "101": "baby_clothes", "102": "sportswear", "105": "rainy_season_dry", "110": "iron_dry", "114": "wrinkle_ease_dry", "119": "outdoor_refresh", "126": "quiet", "129": "functional_garments", "135": "towels", "140": "shelf_dry", "142": "shrink_ease", "143": "wool_delicate", "145": "single_shirt", "146": "shirt", "147": "air_blow", "148": "intensive_dry", "149": "padding_refresh" } },
            #{ "key": "masterCard", "offset": 30, "length": 1 },
            #{ "key": "cloudCourse", "offset": 31, "length": 1, "values": #{ "0": "none", "101": "baby_clothes", "102": "sportswear", "105": "rainy_season_dry", "110": "iron_dry", "114": "wrinkle_ease_dry", "119": "outdoor_refresh", "126": "quiet", "129": "functional_garments", "135": "towels", "140": "shelf_dry", "142": "shrink_ease", "143": "wool_delicate", "145": "single_shirt", "146": "shirt", "147": "air_blow", "148": "intensive_dry", "149": "padding_refresh" } },
            #{ "key": "endMelody", "offset": 32, "length": 1, "values": #{ "0": "default_sound", "1": "vivaldi_winter" } },
            #{ "key": "initLCD", "offset": 33, "length": 1 },
            #{ "key": "drylevelSubDamp", "offset": 34, "length": 1, "values": #{ "0": "default", "2": "high" } },
            #{ "key": "drylevelSubLess", "offset": 35, "length": 1, "values": #{ "0": "default", "1": "low", "2": "high" } },
            #{ "key": "drylevelSubIron", "offset": 36, "length": 1, "values": #{ "0": "default", "1": "low", "2": "high" } },
            #{ "key": "drylevelSubCup", "offset": 37, "length": 1, "values": #{ "0": "default", "1": "low", "2": "high" } },
            #{ "key": "drylevelSubVery", "offset": 38, "length": 1, "values": #{ "0": "default", "1": "low" } },
            #{ "key": "moreLessTime", "offset": 39, "length": 2 },
            #{ "key": "applyExtendedIcontrol", "offset": 41, "length": 1, "bit": 6, "bits": 1 },
            #{ "key": "ushLaundryCareSettingOnOff", "offset": 41, "length": 1, "bit": 5, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "drumlightOpt", "offset": 41, "length": 1, "bit": 4, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "drumlightAutoOn", "offset": 41, "length": 1, "bit": 3, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "noti3MinEnd", "offset": 41, "length": 1, "bit": 2, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "endReserveTime", "offset": 41, "length": 1, "bit": 0, "bits": 1, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "drumlightBright", "offset": 42, "length": 2 },
            #{ "key": "drumlightOnTime", "offset": 44, "length": 2 },
            #{ "key": "laundryCareSettingTime", "offset": 46, "length": 2 },
            #{ "key": "drumlightPreview", "offset": 48, "length": 2, "values": #{ "0": "off", "1": "on" } },
            #{ "key": "energySavingAvailable", "offset": 50, "length": 1, "bit": 0, "bits": 1 },
            #{ "key": "energySavingEnabled", "offset": 50, "length": 1, "bit": 1, "bits": 1 },
            #{ "key": "energySavingRunning", "offset": 50, "length": 1, "bit": 2, "bits": 1 },
            #{ "key": "endMelodyOnOff", "offset": 50, "length": 1, "bit": 3, "bits": 1 },
            #{ "key": "laundryCollectionPushSetting", "offset": 50, "length": 1, "bit": 4, "bits": 1 },
            #{ "key": "childSafetyModeOnOff", "offset": 50, "length": 1, "bit": 5, "bits": 1 },
            #{ "key": "smartReadyOnOff", "offset": 50, "length": 1, "bit": 6, "bits": 1 }
        ]
    }
}
fn settings() { ["course", "ecoHybrid", "wrinkleCare", "steam", "dryLevel"] }
fn rules() {
    #{
        "1": #{ "ecoHybrid": [3], "dryLevel": [0], "steam": [1], "wrinkleCare": [0, [0, 1]], "moreLessTime": [0] },
        "4": #{ "ecoHybrid": [2], "dryLevel": [0], "steam": [0], "wrinkleCare": [0, [0, 1]], "moreLessTime": [0] },
        "7": #{
            "ecoHybrid": [2, [1, 2, 3]],
            "dryLevel": [3, [1, 2, 3, 4, 5]],
            "steam": [0, [0, 1]],
            "wrinkleCare": [0, [0, 1]],
            "moreLessTime": [0]
        },
        "9": #{ "ecoHybrid": [3], "dryLevel": [0], "steam": [0], "wrinkleCare": [0, [0, 1]], "moreLessTime": [0] },
        "15": #{
            "ecoHybrid": [2],
            "dryLevel": [0],
            "steam": [0, [0, 1]],
            "wrinkleCare": [0, [0, 1]],
            "moreLessTime": [0]
        },
        "16": #{
            "ecoHybrid": [3],
            "dryLevel": [0],
            "steam": [1, [0, 1]],
            "wrinkleCare": [0, [0, 1]],
            "moreLessTime": [0]
        },
        "18": #{ "ecoHybrid": [3], "dryLevel": [0], "steam": [0], "wrinkleCare": [0], "moreLessTime": [0] },
        "19": #{ "ecoHybrid": [3], "dryLevel": [0], "steam": [1], "wrinkleCare": [0], "moreLessTime": [0] },
        "21": #{ "ecoHybrid": [2], "dryLevel": [0], "steam": [0], "wrinkleCare": [0, [0, 1]], "moreLessTime": [30] },
        "44": #{ "ecoHybrid": [2], "dryLevel": [0], "steam": [0], "wrinkleCare": [0, [0, 1]], "moreLessTime": [0] }
    }
}
