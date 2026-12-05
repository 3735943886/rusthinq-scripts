// LG water purifier 1WPU4CIHCR__2 (Korea, "ATOM-U STS T20 내수 냉온정" in its model file): device -> IL
// driver. The body is water_purifier_u4_common (1WPU4CIGCR__2's): this unit's status record has
// the same 26-byte layout, checked against a Korean user's unit (rusthinqctl capture,
// 2026-12-05) and the ThinQ app at the same moment -- status 2 normal, 1 tap UV standby (the
// app's "UV nano 대기 중"), 10 default water 3 cold and 11 default amount 2 250 mL (the app's
// 기본 출수 냉수 250 mL), 15-18 the next self-clean 12-10 18:00 UTC (the app's 고온살균 예약
// 12. 11. 오전 3:00 KST), 20 auto care 1. The app's default-amount writes were the base's
// frames byte for byte: F0 17 with 0x01 (120 mL) and then 0x02 (250 mL) at offset 11, each
// answered by a status record carrying it.
import "water_purifier_u4_common";
