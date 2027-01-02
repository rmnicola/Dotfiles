-- HDR forçado (toggle contextual) para mpv e Jellyfin MPV Shim.
--
-- Estado normal (config/mpv/mpv.conf): target-colorspace-hint-mode=source —
-- SDR sai SDR e HDR faz passthrough (o render.cm_auto_hdr=1 do Hyprland
-- alterna a saída quando a fonte é HDR).
--
-- F8 (input.conf) alterna o HDR forçado ON/OFF, de forma contextual:
--   ON + fonte SDR -> SDR para HDR  (alvo PQ/BT.2020 + inverse tone mapping)
--   ON + fonte HDR -> HDR para SDR  (alvo sRGB/BT.709, tone mapping)
--   OFF            -> volta ao normal (source)
-- O estado reseta sozinho ao carregar o próximo arquivo (não vaza entre vídeos).
-- Jogos não passam por aqui: HDR de jogo é o setting nativo + cm_auto_hdr.

local mp = require "mp"
local msg = require "mp.msg"

local MODIFIED = {
  "target-colorspace-hint-mode",
  "target-trc",
  "target-prim",
  "target-peak",
  "inverse-tone-mapping",
}

local defaults = {}
for _, key in ipairs(MODIFIED) do
  defaults[key] = mp.get_property_native(key)
end

local active = false

local function restore_defaults()
  for _, key in ipairs(MODIFIED) do
    local value = defaults[key]
    if value ~= nil then
      mp.set_property_native(key, value)
    end
  end
end

local function source_is_hdr()
  local gamma = tostring(mp.get_property("video-params/gamma") or ""):lower()
  local prim = tostring(mp.get_property("video-params/primaries") or ""):lower()
  return gamma == "pq" or gamma == "hlg" or prim == "bt.2020"
end

local function apply_forced(hdr)
  -- Alvo explícito: o hint de colorspace passa a seguir o target (não a fonte),
  -- então o compositor vê HDR no SDR forçado e SDR no HDR forçado.
  mp.set_property_native("target-colorspace-hint-mode", "target")
  if hdr then
    -- Fonte HDR -> SDR: tone-map para sRGB/BT.709.
    mp.set_property_native("target-trc", "srgb")
    mp.set_property_native("target-prim", "bt.709")
    mp.set_property_native("target-peak", "auto")
    mp.set_property_native("inverse-tone-mapping", false)
  else
    -- Fonte SDR -> HDR: PQ/BT.2020 com expansão de faixa.
    mp.set_property_native("target-trc", "pq")
    mp.set_property_native("target-prim", "bt.2020")
    -- Em target-peak=auto o mpv lê o sdrMaxLuminance do compositor (~80 nits)
    -- e o SDR->HDR sai escuro; 800 nits é o pico aproximado da TV (LG C1).
    mp.set_property_native("target-peak", 800)
    mp.set_property_native("inverse-tone-mapping", true)
  end
end

local function toggle()
  local gamma = mp.get_property("video-params/gamma")
  if not gamma or gamma == "" then
    mp.osd_message("HDR forçado: sem vídeo", 2)
    return
  end
  active = not active
  if active then
    local hdr = source_is_hdr()
    apply_forced(hdr)
    mp.osd_message("HDR forçado: ON", 2)
    msg.info(("HDR forçado: ON (fonte %s)"):format(hdr and "HDR->SDR" or "SDR->HDR"))
  else
    restore_defaults()
    mp.osd_message("HDR forçado: OFF", 2)
    msg.info("HDR forçado: OFF")
  end
end

local function reset_state()
  if active then
    active = false
    restore_defaults()
  end
end

mp.register_script_message("hdr-force-toggle", toggle)
mp.register_event("file-loaded", reset_state)
mp.register_event("end-file", reset_state)
