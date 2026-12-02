// LG front-load washer F3P2CYVAT__: washer_f3p3_common unchanged, as this model sends the
// same 0x20 EB/EC 44-byte record as F3P3CYK2_. Run live 2026-11-29/30: three cycles (phase order, countdown, end, the
// completion latch) and a dial walk of all ten positions, matching the dial's courses, their
// soil/temperature/spin defaults and their lengths. Power off from standby reported off a second
// later, with status byte 0. Gaps: course 0xFF carries both Rinse+Spin and Downloaded, so that
// position reads downloaded; the extra rinse adds 9 minutes and shows in no field; status byte 36,
// unmapped, shows for about a second between standby and washing.
import "washer_f3p3_common";
