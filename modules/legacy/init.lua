-- ---------------------------------------------------------------------------
-- modules/legacy/init.lua - loader starego zestawu.
--
-- Ten plik jest PISANY RECZNIE (tools/migrate.py go nie nadpisuje).
-- Czyta manifest.lua (co wlaczyc) oraz index.lua (lista wygenerowanych
-- plikow w kolejnosci ladowania) i wykonuje kolejne moduly.
-- ---------------------------------------------------------------------------

return function(wl)

local manifest = wl.loadModule("modules/legacy/manifest.lua")
if type(manifest) ~= "table" then
  wl.warn("nie moge wczytac modules/legacy/manifest.lua - stary zestaw pominiety")
  return
end

local index = wl.loadModule("modules/legacy/index.lua")
if type(index) ~= "table" then
  wl.warn("nie moge wczytac modules/legacy/index.lua - uruchom: python tools/migrate.py")
  return
end

-- Statystyka per galaz, zeby bylo widac co realnie weszlo.
local per = {}
local order = {}
for _, entry in ipairs(index) do
  if per[entry.tier] == nil then
    per[entry.tier] = { files = 0, items = 0, active = 0, loaded = false }
    table.insert(order, entry.tier)
  end
  local t = per[entry.tier]
  t.files = t.files + 1
  t.items = t.items + entry.items
  t.active = t.active + entry.active
end

for _, entry in ipairs(index) do
  if manifest[entry.tier] then
    per[entry.tier].loaded = true
    local mod = wl.loadModule("modules/legacy/" .. entry.file)
    if type(mod) == "function" then
      local ok, err = pcall(mod, wl)
      if not ok then
        wl.warn("blad w " .. entry.file .. ": " .. tostring(err))
      end
    elseif mod ~= nil then
      wl.warn(entry.file .. " nie zwrocil funkcji - pomijam")
    end
  end
end

for _, tier in ipairs(order) do
  local t = per[tier]
  if t.loaded then
    table.insert(wl.manifestSummary, string.format(
      "<green>[wl]<reset> legacy/%-15s wlaczone  (%d plikow, %d elementow, %d aktywnych)",
      tier, t.files, t.items, t.active))
  else
    table.insert(wl.manifestSummary, string.format(
      "<grey>[  ]  legacy/%-15s wylaczone (%d plikow, %d elementow) - modules/legacy/manifest.lua<reset>",
      tier, t.files, t.items))
  end
end

end
