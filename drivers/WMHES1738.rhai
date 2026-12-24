// LG over-the-range microwave WMHES1738 (MHES1738F): WMVEM1825's status records, door events and
// hood commands with a five-speed vent fan. Port of upstream rethink's driver (commit d8c0c62),
// where the fan and light commands were confirmed on the appliance. microwave_vem_common.
import "microwave_vem_common";

fn max_fan() { 5 }
