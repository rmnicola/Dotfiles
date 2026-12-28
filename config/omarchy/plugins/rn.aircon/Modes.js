.pragma library

// The units share one outdoor unit, which either cools or heats. Fan only and
// auto go with both. The helper enforces this; here it only shapes the UI.
var cycles = { COOL: "cold", AIR_DRY: "cold", HEAT: "hot" }
var names = {
  COOL: "aircon.cool", HEAT: "aircon.heat", FAN: "aircon.fanOnly",
  AIR_DRY: "aircon.dry", AUTO: "aircon.auto"
}

function clash(a, b) {
  return !!cycles[a] && !!cycles[b] && cycles[a] !== cycles[b]
}

// The first unit running against `mode`, other than the one with `id`.
function blocker(devices, id, mode) {
  for (var i = 0; i < devices.length; i++) {
    var other = devices[i]
    if (other.id !== id && other.on === true && !other.error && clash(mode, other.mode)) return other
  }
  return null
}

// Two units already running against each other, which the remotes allow.
function mixed(devices) {
  for (var i = 0; i < devices.length; i++) {
    if (devices[i].on !== true || devices[i].error) continue
    var other = blocker(devices, devices[i].id, devices[i].mode)
    if (other) return [devices[i], other]
  }
  return null
}
