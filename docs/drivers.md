# Supported drivers

Every driver in this repository, with how far it has been verified against a real
appliance. The filename in `drivers/` is the `modelId` the appliance reports. To add
a row, see [writing-a-driver.md](writing-a-driver.md#8-wiring-it-in).

## Verification status

- **live**: run against the real appliance; reads and writes confirmed.
- **captured**: tested against frames captured from a real appliance and, where
  available, writes the LG app sent; not yet run live.
- **constructed**: status frames built from documented offsets or around a
  captured record; writes match captured frames.
- **unverified**: ported from a source with no tests and no captures; frames are
  constructed from the source's code, so the tag map is the source's word alone.

Each test file cites the captures its driver is checked against.

## Drivers

| model | appliance | protocol | status |
|---|---|---|---|
| `2REW2KRNV1__2` | wine cellar (upper/lower setpoints, lighting mode and brightness, door, cycle energy; schedule editing pending) | AABB | live |
| `2RSFL2DBN3K_Z` | refrigerator | AABB | live |
| `2REB1GLVB1__2` | refrigerator | AABB | captured |
| `2REBGLUB_2P__` | bottom-freezer refrigerator (GBBSJ2CCEP) | AABB | captured |
| `2REF11EBIVPC4` | refrigerator | AABB | constructed |
| `2REF11EIDA__4` | refrigerator | AABB | captured |
| `2REF11EIDG__4` | refrigerator | AABB | captured |
| `2REF11EBIW__4` | refrigerator (LRFLC2706S; alias of `2REF11EIDG__4`) | AABB | captured |
| `2REF11EII__M2` | refrigerator (LMXS28626) | AABB | captured |
| `2REF21EBNSX_3` | refrigerator (setpoints, express freeze, Smart Care+, section doors, ambient, energy) | AABB | captured |
| `2REFT1DIC4P_U` | refrigerator | AABB | captured |
| `2REFTBDII4P_U` | refrigerator | AABB | captured |
| `2RES1VE600FWC` | refrigerator | AABB | captured |
| `2RES1VE61NFWA` | refrigerator (alias of `2RES1VE600FWC`) | AABB | captured |
| `2RES1VE61NFA2` | refrigerator | AABB | captured |
| `2RES1VE61PFA2` | refrigerator (setpoints, express cool and freeze, fridge and freezer doors, water filter age, smart learner) | AABB | captured |
| `2REFO1DBN3K_U` | refrigerator (setpoints, express freeze, door, energy, average power, fresh air filter, sounds, Smart Care+ and night glare guard; 65-byte records and 120-byte writes of `2ROFL2DBN3K_U`'s layout) | AABB | live |
| `2ROFL1DBN3K_U` | refrigerator (read-only: setpoints, express freeze, door, energy; 96-byte variant of `2ROFL2DBN3K_U`) | AABB | captured |
| `1WPU4CIGCR__2` | water purifier | AABB | captured |
| `1WPU4CIHCR__2` | water purifier (Korea; `1WPU4CIGCR__2`'s record, on `water_purifier_u4_common`) | AABB | captured |
| `3REK2G03VI200S_2` | kimchi refrigerator (three compartment modes, one-touch deodorize, energy) | AABB | captured |
| `3ROK2G03VI240SL2` | kimchi refrigerator (three compartments read and written with its own mode codes and the ThinQ app's mode names, `3REK2G03VI200S_2`'s property names; deodorize and button sound written, night glare guard read-only, average power; on `3REK2G04VK230D_2`'s module) | AABB | live |
| `2REK1G04AR180` | kimchi refrigerator (read-only: four compartment modes, per-door sensors, room temperature estimate) | AABB | constructed |
| `1WPD6CMIDR__3` | water/ice purifier (WD722RH) | AABB | captured |
| `1WPD4CMBIR__3` | water purifier (read-only: selected water, hot water level, dispensed amounts, session energy) | AABB | captured |
| `AIR_910604_WW` | air purifier | TLV | captured |
| `AIR_2C0001_WW` | air purifier (alias of `AIR_910604_WW`) | TLV | captured |
| `HUM_056905_WW` | humidifying air purifier | TLV | captured |
| `HWWA9K_F2` | CordZero A9 stick vacuum | AABB | captured |
| `IV12SNNWW` | robot vacuum (RoboKing AI all-in-one) | JSON | live |
| `PAC_910604_WW` | floor-standing air conditioner | TLV | captured |
| `CST_170004_WW` | ceiling-cassette air conditioner (`cst_common`) | TLV | constructed |
| `CST_1A4001_WW` | ceiling-cassette air conditioner (`cst_common`; air purify, auto air purify, display and air-quality lights, filter %, PM) | TLV | live |
| `CST_570004_WW` | ceiling-cassette air conditioner (`cst_common`) | TLV | captured |
| `POT_056905_WW` | portable air conditioner | TLV | captured |
| `RAC_056905_WW` | split air conditioner | TLV or ThinQ1 | captured |
| `RAC_0B0001_WW` | split air conditioner (alias of `RAC_056905_WW`) | TLV | captured |
| `WIN_056905_WW` | window air conditioner | TLV | constructed |
| `VENT_725601_WW` | ventilator (ERV: power, mode, fan, UVnano, temperatures, filters, air quality) | TLV | unverified |
| `BAS_0A0001_WW` | bath air system (Korea: power, mode with warm air, body care with warm air and space care, fan with turbo, wind direction, mood light, button sound, off timer, temperature, humidity, mode auto-off time, filter remaining, error) | TLV | live |
| `D140110` | dishwasher (read-only) | AABB | captured |
| `D0211` | dishwasher (read-only) | AABB | captured |
| `D2211` | dishwasher (read-only; alias of `D0211`) | AABB | captured |
| `D2201` | dishwasher (XD3A15MB; `D0211` plus rinse aid and softening levels, chime, machine clean reminder, indicator light and downloaded courses) | AABB | captured |
| `D30` | dishwasher (read-only) | AABB | captured |
| `H11` | dishwasher | AABB | captured |
| `H05` | dishwasher (alias of `H11`; writes not exercised) | AABB | captured |
| `H04` | dishwasher (KR; H11's status and commands, own settings, steam, storage dry, dry only, every downloaded course but the H11-only ones) | AABB | live |
| `H01` | dishwasher (power, six settings; course start and energy unverified) | AABB | captured |
| `N17` | dishwasher | AABB | captured |
| `DHUM_056905_WW` | dehumidifier | TLV | captured |
| `DHUM_231006_WW` | dehumidifier | TLV | captured |
| `F_V8_Y___W.B_2QEUK` | washer | AABB | captured |
| `F_V7_Y___W.B_2QEUK`, `F_V7_Y___W.B__QEUK`, `F_V__Y___W.B_2QEUK`, `F_V__Y___W.B__QEUK` | washer (alias of `F_V8_Y___W.B_2QEUK`) | AABB | captured |
| `F_V3_Y___W.B_2QEUK` | washer (F82AV35WHS; alias of `F_V8_Y___W.B_2QEUK`) | AABB | captured |
| `F_VB_Y___W.B_2QEUK` | washer | AABB | captured |
| `F_VB_F___W.B_2QEUK` | washer-dryer | AABB | constructed |
| `F_V__F___W.B_1QEUK`, `F_VA_F___W.B__QEUK` | washer-dryer | AABB | constructed |
| `F_V__F___W.B__QEUK` | washer-dryer (CV9011EC4; `F_V__F___W.B_1QEUK` with Cotton+) | AABB or envelope | constructed |
| `F_C__Y___W.A__QEUK` | washer | AABB | captured |
| `F_V7_Y___W.A__QEUK` | washer (alias of `F_C__Y___W.A__QEUK`) | AABB | captured |
| `VCDWL2QEUK` | washer (read-only) | AABB envelope | captured |
| `G2V7_Y___W.B_2QEUK` | slim washer (F2NX50S9TKC) | AABB envelope | captured |
| `Y_V8_Y___W.B32QEUK` | washer | AABB envelope | captured |
| `Y_V8_Y___W.B_2QEUK` | washer (F2WR709S2W; `Y_V8_Y___W.B32QEUK` without pause, resume, delay end and the option bits) | AABB envelope | captured |
| `Y_VB_Y___W.B32QEUK` | washer with ezDispense | AABB envelope | captured |
| `Y_V8_F___W.B_2QEUK` | washer-dryer | AABB envelope | captured |
| `F24VDD` | washer | AABB monitoring | captured |
| `F24D7N_KR_WIFI_V2` | washer (read-only; 25-byte monitoring record) | AABB monitoring | constructed |
| `RH14_N_KR` | dryer | AABB monitoring | captured |
| `RH16_T_KR` | heat-pump dryer | AABB | captured |
| `RD20_S` | dryer (power, drum light auto-on) | AABB | captured |
| `S3BF_POD_DN4` | styler | AABB monitoring | captured |
| `ST_B_E4H01Y_APL` | styler | AABB | captured |
| `ST_B_F4H01Y_APL` | styler (ST_B_E4H01Y_APL with 46-byte records) | AABB | captured |
| `S5MPC` | styler | AABB | captured |
| `STUDIO_HOOD` | range hood | AABB | captured |
| `WBEY3GT` | cooktop | AABB | captured |
| `WBEI3ANHL` | induction cooktop (read-only: three burners lit/power level; left rear by position only) | AABB | captured |
| `WBEI3_WHOLE` | induction cooktop (Korea; three burners lit, power level, cooking time and timer; with remote start: lower a power level or timer, power off) | AABB | captured |
| `WFV474PGV` | double oven range | AABB | captured |
| `WLREL6323S` | electric range (read-only) | AABB | captured |
| `WLSI_633_` | induction range (read-only) | AABB | captured |
| `WMLJ32RS` | combi oven (KR; cook start and cancel, display brightness, alarm volume, cook energy; some modes' starts only match the app's frames) | AABB | live |
| `WMVEL2137` | microwave/hood | AABB | captured |
| `WMVEF1337F` | microwave/hood (`WMVEL2137` with 53-byte records) | AABB | captured |
| `WMVEM1825` | microwave | AABB | captured |
| `WMHES1738` | microwave (MHES1738F; `WMVEM1825` with a five-speed vent fan) | AABB | captured |
| `ML32PWFOTA` | lightwave oven (read-only; polls status every 30 s) | AABB | captured |
| `Pd0F_F` | mini washer | AABB monitoring | constructed |
| `MI2D7B` | MiniWash (power, pause/resume; start unverified) | AABB | captured |
| `T1789EFH_F` | top-load washer | AABB | captured |
| `T1872EFFSD_F` | top-load washer (WT7800HVA; alias of `T1789EFH_F`) | AABB | captured |
| `TLVE5BB` | top-load washer (read-only) | AABB envelope | captured |
| `F3L2CYU__` | washer (read-only) | AABB | captured |
| `F3L7CYK5W_US_WIFI` | washer (read-only) | AABB | captured |
| `F3P3CYK2_` | washer (power off only) | AABB | captured |
| `F3P2CYVAT__` | washer (alias of `F3P3CYK2_`; run live, reads and power off confirmed) | AABB | live |
| `FAFXU25006` | washer (read-only) | AABB envelope | captured |
| `FX___N` | FX25 washer (power, course, cycle settings, remote start, laundry care) | AABB envelope | captured |
| `FX___S` | FX25 washer, KR (power, course from the dial, cycle settings, reservation, start/pause/resume, appliance settings) | AABB | captured |
| `RV13B6BSD_D_US_WIFI` | dryer (read-only) | AABB | captured |
| `RV13B6ES_D_US_WIFI` | dryer (read-only) | AABB | captured |
| `RV13U6AM8W_D_US_WIFI` | dryer (read-only) | AABB | captured |
| `RV13D5JSD_D_US` | dryer (DLEX4200B; power off only) | AABB | captured |
| `BDH_D30007_US` | heat pump dryer (read-only) | AABB envelope | captured |
| `RC90U2_WW` | heat pump dryer (read-only) | AABB | captured |
| `RC90V9_WW` | heat pump dryer (read-only; alias of `RC90U2_WW`) | AABB | captured |
| `RC90V9_AUS` | heat pump dryer (read-only; alias of `RC90U2_WW`) | AABB | captured |
| `RH90V9_WW` | heat pump dryer (RC10V9AV2W, read-only; `RC90U2_WW` with Cotton+ and Tub Clean) | AABB | captured |
| `WTL_FXU_BDV_NA_01` | WashTower (washer and dryer) | AABB | captured |
| `FAKPK21021` | Korean WashTower washer | AABB envelope | captured |
| `T_VA_Y___W.B__GKOR` | Korean WashTower washer (FAKPK21021's record; start, pause, resume and power through the F0 E5 key/value channel; six panel courses; downloaded courses read only) | AABB envelope | live |
| `BDH_D39301_KR` | Korean WashTower dryer | AABB envelope | captured |
| `SDH_WT4101_KR` | Korean WashTower dryer (`BDH_D39301_KR`'s record; start, pause, resume and power through the F0 E5 key/value channel; eight panel courses, 시간건조 and downloaded courses read only; no steam) | AABB envelope | live |
| `WTDN3` | washer-dryer | ThinQ1 | captured |
| `WTWN3` | washer | ThinQ1 | captured |
| `WTWN3H` | washer (F4J7VY2WD; alias of `WTWN3`, no captures of its own) | ThinQ1 | captured |

## Not yet here

Drivers planned from upstream rethink are tracked in [porting.md](porting.md).
Additional open PR ports from `dohun0310` and `tunarabuuu`, including exact revisions
and runtime differences, are recorded in [porting-prs.md](porting-prs.md).
