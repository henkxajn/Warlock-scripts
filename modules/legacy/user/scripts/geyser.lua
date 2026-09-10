-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /2026-02-21#20-32-00
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.script{
  path = "/2026-02-21#20-32-00/Geyser",
  name = "Geyser",
  active = true,
  code = function()
--- The Geyser Layout Manager for Mudlet.
-- <br/>See also: <a href="https://wiki.mudlet.org/w/Manual:Geyser">Mudlet Manual</a>
-- @author guy
-- @module Geyser

-- Load code in following order:
-- <pre>
--    Geyser.lua
--    GeyserGeyser.lua
--    GeyserUtil.lua
--    GeyserColor.lua
--    GeyserSetConstraints.lua
--    GeyserContainer.lua
--    GeyserWindow.lua
--    GeyserLabel.lua
--    GeyserGauge.lua
--    GeyserMiniConsole.lua
--    GeyserMapper.lua
--    GeyserReposition.lua
--    GeyserTests.lua
-- </pre>

-- UNCOMMENT EVERYTHING BELOW THIS LINE FOR VERSIONS PRIOR TO 1.1.0
--myoldresizer = myoldresizer or handleWindowResizeEvent
--function handleWindowResizeEvent()
--	raiseEvent("sysWindowResizeEvent")
--end
  end,
}


end
