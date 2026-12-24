// LG over-the-range microwave/hood WMVEF1337F: WMVEL2137's protocol with 53-byte status records,
// whose 7 extra bytes were zero in every capture. Port of upstream rethink's driver (commit
// 1d61fac), run there against the appliance; the kitchen timer, the done state and the sensor and
// auto menus were not captured on this model. It repeats a 41 0A content-sync envelope every 5 s
// until acked, so frames are acked as the LG cloud does. microwave_vel_common.
import "microwave_vel_common";

fn record_len() { 53 }
fn acked() { true }
