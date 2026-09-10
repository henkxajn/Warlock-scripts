-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /run-lua-code
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.alias{
  path = "/run-lua-code/run lua code",
  name = "run lua code",
  active = true,
  regex = "^lua (.*)$",
  code = function()
local f, e = loadstring("return "..matches[2])
if not f then
  f, e = assert(loadstring(matches[2]))
end

local r =
  function(...)
    if not table.is_empty({...}) then
      display(...)
    end
  end
r(f())
  end,
}

wl.alias{
  path = "/deleteOldProfiles/delete old profiles",
  name = "delete old profiles",
  active = true,
  regex = "^delete old (profiles|maps|modules)(?: (\\d+))?$",
  code = function()
deleteOldProfiles(matches[3], matches[2])

--Syntax examples: "delete old profiles"  -> deletes profiles older than 31 days
--					"delete old maps 10"	-> deletes maps older than 10 days
  end,
}

wl.alias{
  path = "/enable-accessibility/mudlet accessibility on",
  name = "mudlet accessibility on",
  active = true,
  regex = "^mudlet access(?:ibility)? on$",
  code = function()
echo("Welcome to Mudlet!\n")
echo("Let's adjust a few preferences to improve the visually impaired experience:\n")

setConfig("autoClearInputLine", true)
echo("Text will now be removed from the input line after it was sent ✓\n")
setConfig("showSentText", false)
echo("Text sent to the game will not appear in the main window ✓\n")

setConfig("caretShortcut", "ctrltab")
echo("Shortcut to switch between input line and main window set to Ctrl+Tab. You can also change it to either Tab or F6 in settings.\n")

if getOS() == "windows" then
  setConfig("blankLinesBehaviour", "hide")
  echo("Blank lines will be removed from the output ✓\n")
end

if getOS() == "mac" then
  echo("\nYou're on a mac and VoiceOver will skip reading text when there's lots of it coming in. Would you like to install a third-party TTS plugin to alleviate this issue?\n")
  echo("Type 'mudlet access reader' if so.\n")
  echo("See https://wiki.mudlet.org/w/Accessibility_on_OSX if you'd like to learn more.\n")
end

echo("\nThat's all, enjoy Mudlet!\n")
  end,
}

wl.alias{
  path = "/enable-accessibility/mudlet accessibility reader",
  name = "mudlet accessibility reader",
  active = true,
  regex = "^mudlet access(?:ibility)? reader$",
  code = function()
uninstallPackage"reader"
installPackage"https://github.com/tspivey/mudlet-reader/releases/latest/download/reader.mpackage"
  end,
}

wl.alias{
  path = "/echo/`echo",
  name = "`echo",
  active = true,
  regex = "`echo (.+)",
  code = function()
local s = matches[2]

s = string.gsub(s, "%$", "\n")
feedTriggers("\n" .. s .. "\n")
echo("\n")
  end,
}

wl.alias{
  path = "/echo/`cecho",
  name = "`cecho",
  active = true,
  regex = "`cecho (.+)",
  code = function()
local s = matches[2]

s = string.gsub(s, "%$", "\n")
cfeedTriggers("\n" .. s .. "\n")
echo("\n")
  end,
}

wl.alias{
  path = "/echo/`decho",
  name = "`decho",
  active = true,
  regex = "`decho (.+)",
  code = function()
local s = matches[2]

s = string.gsub(s, "%$", "\n")
dfeedTriggers("\n" .. s .. "\n")
echo("\n")
  end,
}

wl.alias{
  path = "/echo/`hecho",
  name = "`hecho",
  active = true,
  regex = "`hecho (.+)",
  code = function()
local s = matches[2]

s = string.gsub(s, "%$", "\n")
hfeedTriggers("\n" .. s .. "\n")
echo("\n")
  end,
}


end
