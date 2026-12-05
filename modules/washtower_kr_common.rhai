// Korean split WashTower protocol. Models supply only their verified fields and course rules.
// State has AA FF length/CRC framing; controls use short byte-sum AABB frames.
// A model with `uniStart` (LG's "uniProtocol" models, such as T_VA_Y___W.B__GKOR) is driven
// through the F0 E5 key/value channel the power commands already use:
// F0 E5 00 02 01 FF <n> then n (<key> <value>) items. A start is the model's uniStart keys,
// each a draft setting or a fixed value, then operation 03 = 01; pause is 03 = 02, resume
// 03 = 03, and power off 02 = 00.
import "aabb_common" as c;
import "table_common" as t;
import "il_common" as il;
fn field(key) { for f in model().fields {if f.key==key {return f;}} () }
fn entity(key) {
 switch key {
 "reserveTimeMinute"=>"reserve_time","remainTimeMinute"=>"remaining_time","initialTimeMinute"=>"initial_time",
 "doorClose"=>"door","childLock"=>"child_lock","doorLock"=>"door_lock","remoteStart"=>"remote_start",
 "remoteMaintain"=>"remote_maintain","soilWash"=>"soil_wash","freshCare"=>"fresh_care","turboWash"=>"turbo_wash",
 "ecoHybrid"=>"eco_hybrid","wrinkleCare"=>"wrinkle_care","dryLevel"=>"dry_level",
 "preState"=>"pre_state","AIDDLed"=>"aidd_led","addGarment"=>"add_garment","applyBuzzer"=>"apply_buzzer",
 "applyRemoteMaintain"=>"apply_remote_maintain","autoSoak"=>"auto_soak","cloudCourse"=>"cloud_course",
 "creaseCare"=>"crease_care","currentDateDisplay"=>"current_date_display","currentTimeDisplay"=>"current_time_display",
 "detergentIdxShowBeforeStart"=>"detergent_idx_show","dnnReady"=>"dnn_ready","drumLight"=>"drum_light",
 "drumlightAutoOn"=>"drumlight_auto_on","drumlightOpt"=>"drumlight_opt","dryReady_state"=>"dry_ready_state",
 "endMelody"=>"end_melody","endReserveTime"=>"end_reserve_time","ezCSDetergentSetVal"=>"ez_detergent_set",
 "ezCSSoftenerSetVal"=>"ez_softener_set","ezDetergentState"=>"ez_detergent_state","ezSoftenerState"=>"ez_softener_state",
 "laundryCare"=>"laundry_care","preWash"=>"pre_wash","rinseSpin"=>"rinse_spin","smartCare_onOff"=>"smart_care",
 "smartGridEnable"=>"smart_grid","ushLaundryCareSettingOnOff"=>"laundry_care_setting","washLoadDisplay"=>"wash_load_display",
 "waterPlus"=>"water_plus",_=>key }
}
fn public_keys() { let mk=model().publicKeys;if mk!=() {return mk;} let out=["state","course","reserveTimeMinute","remainTimeMinute","initialTimeMinute","error","childLock","doorLock","remoteStart"];if model().tag==0x33 {out.push("doorClose");}out }
fn definition(f) {
 if f.def!=() {let d=f.def;if d.type=="select" && d.options==() {d.options=t::options(f.values);}return d;}
 if ["childLock","doorLock","remoteStart","doorClose"].contains(f.key) {return #{type:"binary"};}
 if f.values!=() {return #{type:"select",options:t::options(f.values)};}
 #{type:"number",unit:"min"}
}
fn descriptor(ctx) {
 let props=#{available:#{type:"binary",role:"available"},power:#{type:"binary",rw:true},
 power_transition:#{type:"select",category:"diagnostic",options:["standby","turning_on","turning_off","command_accepted","complete","timeout"]},
 wake:#{type:"trigger"},pause:#{type:"trigger"},start:#{type:"trigger"},remote_maintain:#{type:"binary",rw:true}};
 if model().uniStart!=() {props.resume=#{type:"trigger"};}
 if model().hidePowerOff!=true {props.power_off=#{type:"trigger"};}
 for key in public_keys() {let f=field(key);if f!=() {props[entity(key)]=definition(f);}}
 for key in settings() {
  let f=field(key);if f==() || f.values==() {continue;}
  let options=t::options(f.values);
  if key=="course" {options=[];for id in rules().keys() {options.push(f.values[id]);}}
  else {let codes=rule_codes(key);if codes!=() {options=options.filter(|n| codes.contains(t::code(f.values,n)));}}
  props["setting_"+entity(key)]=#{type:"select",rw:true,options:options};
 }
 json_stringify(#{il:0,kind:if model().tag==0x33 {"washer"} else {"dryer"},label:model().deviceName,vendor:"LG",model:ctx.model_id(),props:props})
}
fn publish_config(ctx) {il::publish_il(ctx,descriptor(ctx));}
// A model's `names` (by field key, or by property for the module's own properties) and `labels`
// (by property) are the names its app shows; il_common publishes them (see its shown names).
fn shown_names(prop) {
 let n=model().names;if n==() {return ();}
 for f in model().fields {let e=entity(f.key);if (prop==e || prop=="setting_"+e) && n[f.key]!=() {return n[f.key];}}
 n[prop]
}
fn shown_labels() {model().labels}
fn status_query(ctx) {ctx.send_raw(aabb_wrap(hex_decode("f0ed112101000000180411120000")));}
// Runs after publish_config on attach and on a watched hot reload: ask for a record so a
// reloaded driver republishes state instead of leaving entities unknown while the tower sleeps.
// power_transition is republished here too: kept driver state already marks it as seen, so
// on_data would not publish it again after a reload.
fn start(ctx) {
 if ctx.state_get("pending_power")!=true && ctx.state_get("pending_off")!=true {il::publish_property(ctx,"power_transition","standby");}
 status_query(ctx);
}
fn on_drop(ctx) {
 ctx.cancel_timer("power_on_timeout");ctx.cancel_timer("power_off_timeout");ctx.cancel_timer("status_refresh");
 ctx.state_remove("pending_power");ctx.state_remove("pending_off");il::publish_property(ctx,"available","false");
}
fn on_timer(ctx,name) {
 if name=="power_on_timeout" && ctx.state_get("pending_power")==true {
  ctx.state_remove("pending_power");ctx.state_remove("power_refresh");il::publish_property(ctx,"power_transition","timeout");
 }
 if name=="power_off_timeout" && ctx.state_get("pending_off")==true {
  ctx.state_remove("pending_off");ctx.state_remove("off_accepted");il::publish_property(ctx,"power_transition","timeout");
 }
 if name=="status_refresh" {
  status_query(ctx);
  // One retry 2 s later (3 s after acceptance) if the transition has not settled yet.
  if ctx.state_get("refresh_retry")==true && (ctx.state_get("pending_power")==true || ctx.state_get("pending_off")==true) {
   ctx.state_set("refresh_retry",false);ctx.set_timer("status_refresh",2000);
  }
 }
}
fn checksum(data) {
 if data.len()<4 || data[0]!=0xaa || data[data.len()-1]!=0xbb {return false;}
 let sum=0;for i in 0..data.len()-2 {sum+=data[i];}
 data[data.len()-2]==((sum & 255)^0x55)
}
// The tower answers an F0 E5 power command with an E6 frame: 000201ff010200 accepts ON and
// 000001ff010200 accepts OFF (both captured live 2026-11-06). Acceptance arms a status query
// 1 s later and one retry at 3 s, so the transition settles without waiting for the tower to
// volunteer a record (it usually does ~3 s after the command, but not always after a long
// sleep); a record that settles it first cancels the rest. Only the first acceptance counts.
fn power_response(ctx,data) {
 let m=model();
 if ![13,13+m.liveRecordLength,13+m.recordLength].contains(data.len()) || data[1]!=data.len() || data[2]!=m.tag || data[3]!=0xe6 || !checksum(data) {return;}
 let reply=hex_encode(data.extract(4,7));
 if reply=="000201ff010200" && ctx.state_get("pending_power")==true && ctx.state_get("power_refresh")!=true {
  ctx.state_set("power_refresh",true);
 } else if (reply=="000001ff010200" || (model().uniStart!=() && reply=="000201ff010200")) && ctx.state_get("pending_off")==true && ctx.state_get("off_accepted")!=true {
  ctx.state_set("off_accepted",true);
 } else {return;}
 il::publish_property(ctx,"power_transition","command_accepted");
 ctx.state_set("refresh_retry",true);ctx.set_timer("status_refresh",1000);
}
fn record(data) {
 let m=model();
 if data.len()<18+m.liveRecordLength || data[0]!=0xaa || data[1]!=0xff || data[2]!=m.tag || data[3]!=0x0a || data[data.len()-1]!=0xbb {return ();}
 if data[5]+data[6]*256!=data.len() || data[11]!=0 || ![0xeb,0xec].contains(data[12]) {return ();}
 let n=data[13]*256+data[14];if n!=data.len()-18 {return ();}
 if crc16(data.extract(0,data.len()-3))!=data[data.len()-3]*256+data[data.len()-2] {return ();}
 if data[12]==0xeb {if [m.liveRecordLength,m.recordLength].contains(n) {return data.extract(15,n);}return ();}
 let size=if n==m.liveRecordLength*2 {m.liveRecordLength} else if n==m.recordLength*2 {m.recordLength} else {return ();};
 data.extract(15+size,size)
}
fn raw_value(r,f) {
 let raw=0;for i in 0..f.length {raw=raw*256+r[f.offset+i];}
 if f.bit!=() {raw=(raw>>f.bit) & ((1<<(f.bits ?? 1))-1);}raw
}
// With optionsFromRules, every code some course's rule allows for a setting: only those are
// offered and staged. () otherwise, or when no rule names the setting (the whole table then).
fn rule_codes(key) {
 if model().optionsFromRules!=true {return ();}
 let out=[];let named=false;
 for rule in rules().values() {let r=rule[key];if r==() {continue;}named=true;for c in [r[0]]+(if r.len()>1 {r[1]} else {[]}) {if !out.contains(c) {out.push(c);}}}
 if named {out} else {()}
}
fn observed(ctx) {ctx.state_get("observed") ?? #{}}
fn draft(ctx) {ctx.state_get("draft") ?? #{}}
fn dirty(ctx) {ctx.state_get("dirty") ?? #{}}
fn publish_draft(ctx) {
 let draft=draft(ctx);
 for key in settings() {let f=field(key);if draft[key]!=() && f.values!=() {c::pub_name(ctx,"setting_"+entity(key),t::name(f.values,draft[key]));}}
}
fn course_defaults(ctx,course,preserve) {
 let rule=rules()[course.to_string()];if rule==() {return false;}
 let d=draft(ctx);let dirty=dirty(ctx);
 let updates=#{course:course,baseDownloadCourseData:0,downloadCourse:0};
 for key in rule.keys() {updates[key]=rule[key][0];}
 for key in updates.keys() {if preserve && dirty[key]==true {continue;}d[key]=updates[key];dirty[key]=true;}
 ctx.state_set("draft",d);ctx.state_set("dirty",dirty);publish_draft(ctx);true
}
fn on_data(ctx,data) {
 c::ack(ctx,data);
 power_response(ctx,data);
 let r=record(data);if r==() {return;}
 let obs=observed(ctx);let d=draft(ctx);let dirty=dirty(ctx);
 // A unit that keeps its last course and times in the record after power off (clearOnPowerOff):
 // those values mean nothing once it is off, so they are published absent instead.
 let off_clear=if model().clearOnPowerOff==true && raw_value(r,field("state"))==0 {["course","reserveTimeMinute","remainTimeMinute","initialTimeMinute"]} else {[]};
 for f in model().fields {
  if f.offset+f.length>r.len() {continue;}
  let raw=raw_value(r,f);obs[f.key]=raw;if dirty[f.key]!=true {d[f.key]=raw;}
  if public_keys().contains(f.key) || f.key=="remoteMaintain" {
   let prop=entity(f.key);
   if off_clear.contains(f.key) {il::publish_absent(ctx,prop);}
   else if ["childLock","doorLock","remoteStart","remoteMaintain"].contains(f.key) {il::publish_property(ctx,prop,c::on_off(raw));}
   else if f.key=="doorClose" {il::publish_property(ctx,prop,if raw==0 {"true"} else {"false"});}
   else if f.def!=() && f.def.type=="binary" {il::publish_property(ctx,prop,c::on_off(raw));}
   else if f.values!=() {let value=t::name(f.values,raw);if value==() {il::publish_absent(ctx,prop);} else {il::publish_property(ctx,prop,value);}}
   else {il::publish_property(ctx,prop,raw.to_string());}
  }
 }
 ctx.state_set("observed",obs);ctx.state_set("draft",d);
 if ctx.state_get("reconciled")!=true {
  ctx.state_set("reconciled",true);
  if dirty.course!=true {let course=obs.course;if course==() || rules()[course.to_string()]==() {course=if model().tag==0x33 {46} else {7};}course_defaults(ctx,course,true);}
 }
 il::publish_property(ctx,"power",if obs.state==0 {"false"} else {"true"});
 if obs.state!=0 && ctx.state_get("pending_power")==true {
  ctx.state_remove("pending_power");ctx.state_remove("power_refresh");ctx.cancel_timer("power_on_timeout");ctx.cancel_timer("status_refresh");il::publish_property(ctx,"power_transition","complete");
 } else if obs.state==0 && ctx.state_get("pending_off")==true {
  ctx.state_remove("pending_off");ctx.state_remove("off_accepted");ctx.cancel_timer("power_off_timeout");ctx.cancel_timer("status_refresh");il::publish_property(ctx,"power_transition","complete");
 } else if ctx.state_get("transition_seen")!=true && ctx.state_get("pending_power")!=true && ctx.state_get("pending_off")!=true {il::publish_property(ctx,"power_transition","standby");}
 ctx.state_set("transition_seen",true);
}
fn option_byte(d,offset) {
 let value=0;
 for f in model().fields {if f.offset==offset && f.bit!=() && settings().contains(f.key) {value|=((d[f.key] ?? 0) & ((1<<(f.bits ?? 1))-1))<<f.bit;}}
 value
}
fn valid_draft(d) {
 let rule=rules()[(d.course ?? -1).to_string()];if rule==() {return false;}
 for key in rule.keys() {let r=rule[key];let value=d[key];if value==() {return false;}if r.len()>1 {if !r[1].contains(value) {return false;}} else if value!=r[0] {return false;}}
 if model().tag==0x33 {
  let no_wash=(d.soilWash ?? 0)==0;
  if no_wash && (d.temp ?? 0)!=0 {return false;}
  if (no_wash || (d.spin ?? 0)==0 || (d.rinse ?? 0)==0) && (d.turboWash ?? 0)!=0 {return false;}
 } else if (d.steam ?? 0)==1 && ((d.dryLevel ?? 0)==1 || ((d.dryLevel ?? 0)==3 && (d.ecoHybrid ?? 0)==2)) {return false;}
 true
}
fn uni_frame(items) {
 let msg=[0xf0,0xe5,0,2,1,0xff,items.len()];
 for item in items {msg+=item;}
 msg
}
// The start of a uniStart model: each key with its draft setting (a field key) or its fixed
// bytes, then operation 03 = 01.
fn uni_start(d) {
 let items=[];
 for e in model().uniStart {
  let v=e[1];
  let bytes=if type_of(v)=="string" {[d[v] ?? 0]} else if type_of(v)=="array" {v} else {[v]};
  items.push([e[0]]+bytes);
 }
 items.push([0x03,0x01]);
 uni_frame(items)
}
fn start_payload(d) {
 let course=d.course ?? 0;
 if model().tag==0x33 {
  return [course,d.soilWash ?? 0,d.spin ?? 0,d.temp ?? 0,d.rinse ?? 0,0,0,option_byte(d,34),option_byte(d,35),option_byte(d,36),course,d.downloadCourse ?? 0,0,0,0,d.dryLevel ?? 0,0,0,0,0,0];
 }
 let reserve=d.reserveTimeMinute ?? 0;
 [course,d.dryLevel ?? 0,d.ecoHybrid ?? 0,d.moreLessTime ?? 0,0,0,reserve/256,reserve%256,0,option_byte(d,24),option_byte(d,25),option_byte(d,26),d.downloadCourse ?? 0,0]
}
fn rejected(ctx,prop) {c::reject(ctx,prop,"command unavailable in current state or option combination");}
fn set_property(ctx,prop,value) {
 if prop.starts_with("setting_") {
  for key in settings() {
   if "setting_"+entity(key)!=prop {continue;}
   let f=field(key);let code=t::code(f.values,value);if code==() {rejected(ctx,prop);return;}
   if key=="course" {if !course_defaults(ctx,code,false) {rejected(ctx,prop);}return;}
   let codes=rule_codes(key);if codes!=() && !codes.contains(code) {rejected(ctx,prop);return;}
   let d=draft(ctx);let dirty=dirty(ctx);d[key]=code;dirty[key]=true;
   ctx.state_set("draft",d);ctx.state_set("dirty",dirty);il::publish_property(ctx,prop,value);return;
  }
 }
 let obs=observed(ctx);let state=obs.state;
 if state==() {rejected(ctx,prop);return;}
 if prop=="wake" {if state!=0 {rejected(ctx,prop);return;}ctx.send_raw(aabb_wrap([0xf0,0x2a,1,0]));return;}
 if prop=="power" && c::to_bool(value) {
  if state!=0 || ctx.state_get("pending_power")==true {rejected(ctx,prop);return;}
  ctx.send_raw(aabb_wrap(hex_decode("f0e5000201ff010201")));
  ctx.state_set("pending_power",true);ctx.state_set("power_refresh",false);ctx.state_set("transition_seen",true);
  ctx.set_timer("power_on_timeout",120000);il::publish_property(ctx,"power_transition","turning_on");return;
 }
 if prop=="remote_maintain" {
  let enable=c::to_bool(value);
  if (enable && state!=0 && state!=1) || (!enable && state!=1) {rejected(ctx,prop);return;}
  ctx.send_raw(aabb_wrap([0xf0,0x24,0x10,1,if enable {1} else {0}]));return;
 }
 if prop=="start" {
  let d=draft(ctx);
  if state!=1 || obs.remoteStart!=1 || (model().tag==0x33 && (obs.reserveTimeMinute ?? 0)!=0) || !valid_draft(d) {rejected(ctx,prop);return;}
  if model().uniStart!=() {ctx.send_raw(aabb_wrap(uni_start(d)));return;}
  ctx.send_raw(aabb_wrap([0xf0,0x26]+start_payload(d)));return;
 }
 if prop=="power_off" || (prop=="power" && !c::to_bool(value)) {
  // Power off rides the F0 E5 power channel with value 0, as the official app does
  // (AA0DF0E5000001FF010200DABB, captured live 2026-11-05 and confirmed to switch both
  // a FAKPK21021 washer and a BDH_D39302_KR dryer off on 2026-11-06); it is not gated on
  // remote start. Tracked like power on: turning_off -> command_accepted -> complete, or
  // timeout. A repeated request resends and restarts the wait; an OFF supersedes a pending ON.
  if state==0 {rejected(ctx,prop);return;}
  ctx.send_raw(aabb_wrap(hex_decode(if model().uniStart!=() {"f0e5000201ff010200"} else {"f0e5000001ff010200"})));
  ctx.state_remove("pending_power");ctx.state_remove("power_refresh");ctx.cancel_timer("power_on_timeout");ctx.cancel_timer("status_refresh");
  ctx.state_set("pending_off",true);ctx.state_set("off_accepted",false);ctx.state_set("transition_seen",true);
  ctx.set_timer("power_off_timeout",60000);il::publish_property(ctx,"power_transition","turning_off");return;
 }
 if prop=="pause" {
  if state==0 || (obs.remoteStart!=1 && obs.remoteMaintain!=1) {rejected(ctx,prop);return;}
  if model().uniStart!=() {ctx.send_raw(aabb_wrap(uni_frame([[0x03,0x02]])));return;}
  ctx.send_raw(aabb_wrap([0xf0,0x24,4,1,0]));return;
 }
 if prop=="resume" {
  // Paused is 2 on the washer and 3 on the dryer: the state table names it.
  if model().uniStart==() || t::name(field("state").values,state)!="pause" || (obs.remoteStart!=1 && obs.remoteMaintain!=1) {rejected(ctx,prop);return;}
  ctx.send_raw(aabb_wrap(uni_frame([[0x03,0x03]])));return;
 }
 rejected(ctx,prop);
}
fn on_set_property(ctx,prop,value) {let value=il::validate(ctx,prop,value);if value!=() {set_property(ctx,prop,value);}}
