-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/Magia/Pasywne
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/Magia/Pasywne/Kosciany wir",
  name = "Kosciany wir",
  active = true,
  patterns = {
    { "regex",    "(Wokol) .* wiruja niezliczone kosci i czaszki umarlych." },
    { "regex",    "(Atak) .* spowalniaja wirujace kosci." },
  },
  code = function()
selectCurrentLine()
if matches[2]=="Wokol" then
fg'dark_khaki'
elseif matches[2]=="Atak" then
fg'ansi_light_black'
end
prefix("[WIR] ")
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia/Pasywne/Pajecza wspinaczka",
  name = "Pajecza wspinaczka",
  active = true,
  patterns = {
    { "regex",    "Dookola (ciebie|niego|niej) roztacza sie delikatna blekitna aura." },
  },
  code = function()
selectCurrentLine()
fg'dark_khaki'
prefix("[WSPINACZKA] ")
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia/Pasywne/Kamienna skora",
  name = "Kamienna skora",
  active = true,
  patterns = {
    { "substring", "Twoja skora jest chropowata i szarawa." },
  },
  code = function()
selectCurrentLine()
fg'dark_khaki'
prefix("[SKORA] ")
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia/Ofensywne/Promien smierci",
  name = "Promien smierci",
  active = true,
  patterns = {
    { "regex",    ".* w kierunku .* wystrzeliwuje(sz|) promien mrocznej energi.*" },
  },
  code = function()
if string.match(matches[1], 'Trafia') then
prefix("<dark_turquoise>[PROMIEN] ", cecho)
else
prefix("<thistle>[PROMIEN] ", cecho)
end
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/Magia/Inne/Leczenie ran",
  name = "Leczenie ran",
  active = true,
  patterns = {
    { "regex",    "^(.* wyciaga|Wyciagasz) reke .* szepczac slowa zaklecia. Chwile pozniej pojawia sie delikatne, blekitne swiatlo, .* (nie niosac zadnej poprawy|zasklepia czesciowo jedna z ran|zasklepia i leczy jedna z ran|ktore wnikajac w cialo, zasklepia i leczy kilka ran)." },
  },
  code = function()
local silaczaru = matches[3]
selectCaptureGroup(1)

if silaczaru == "nie niosac zadnej poprawy" then
fg'plum'
elseif silaczaru=="zasklepia czesciowo jedna z ran" then
fg("light_goldenrod_yellow")
fg'light_goldenrod_yellow'
elseif silaczaru == "zasklepia i leczy jedna z ran" then
fg("ansi_light_yellow")
elseif silaczaru == "zasklepia i leczy kilka ran" then
fg("gold")
end

resetFormat()
  end,
}


end
