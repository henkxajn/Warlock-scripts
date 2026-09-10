-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/Dodatki Galowe
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Ogluszenie tarcza GK",
  name = "Ogluszenie tarcza GK",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Biorac potezny zamach (.+?) skracasz dystans do (.+?) i z calej sily uderzasz (go|ja) w korpus ogluszajac na (.+?)." },
    { "regex",    "Biorac potezny zamach (.+?) skracasz dystans do (.+?) probujac z calej sily uderzyc (go|ja) w korpus. Niestety twoj przeciwnik przewidujac twoj manewr unika twego ciosu." },
  },
  code = function()
if #matches == 4 then
  prefix("<blue>[OGLUCH-MISS] ", cecho)
else
  prefix("<red>[OGLUCH] ", cecho)
end
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Smoczy Ring",
  name = "Smoczy Ring",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^(Rubin na smoczym zlocistym (splugawionym |)sygnecie (otoczonym nikla szara poswiata |)pulsuje w rytm uderzen twojego serca.)$" },
  },
  code = function()
selectCurrentLine()
fg'dark_khaki'
prefix("[LECZY] ")
resetFormat()
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Spec MO",
  name = "Spec MO",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Rozpedzony (.+?) poziomym zamachem (.+?).$" },
  },
  matchAll   = true,
  code = function()
selectCurrentLine()
fg'PaleTurquoise'
prefix("<tan>[MO-Obszarowka] ", cecho)
  end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Gagi walki",
  name = "Gagi walki",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^(.+?) wyprowadza (.+?), lecz zastawiasz sie (.+?)." },
    { "regex",    "^(.+?) unika twojego (.+?)." },
    { "regex",    "^(.+?) nie udaje sie trafic (.+?)." },
    { "regex",    "^(.+?) wykonuje (.+?) wciebie, lecz udaje ci (.+?)." },
    { "regex",    "^Wyprowadzasz (.+?), lecz (.+?) szczesliwie paruje je (.+?)." },
    { "regex",    "^Wykonujesz (.+?) lecz (.+?) uchyla sie przed tym ciosem." },
    { "regex",    "^(.+?) probuje cie trafic (.+?), lecz tobie udaje sie uniknac tego ciosu." },
    { "regex",    "^(.+?) wykonuje (.+?) w ciebie, lecz (.+?)." },
    { "regex",    "^Wyprowadzasz (.+?), lecz (.+?) zastawia sie (.+?)." },
    { "regex",    "^(.+?) unikasz (.+?)." },
    { "regex",    "^(.+?) w ciebie, lecz udaje ci (.+?)." },
    { "regex",    "^(.+?) trafia (.+?),lecz (.+?) wyparowany (.+?)." },
    { "regex",    "^Wyprowadzasz (.+?), lecz (.+?) paruje (.+)." },
    { "regex",    "^(.+?) wyprowadza (.+?), lecz (.+?) parujesz je (.+?).$" },
    { "regex",    "^(.+?), lecz (.+?), zatrzymuje sie (.+?)." },
    { "regex",    "^(.+?), lecz (.+?) zatrzymuje (.+?)." },
    { "regex",    "^(.+?). Uderzenie (.+?) zadnej krzywdy." },
    { "regex",    "^(.+?)trafic, lecz (.+?) ciosu." },
    { "regex",    "^(.+?), (.+?) w ciebie, lecztobie udaje sie oslonic (.+?)." },
    { "regex",    "^(.+?) trafia (.+?), lecz (.+?) wyparowany (.+?)." },
    { "regex",    "^(.+?) chwyta (.+?), lecz (.+?)." },
  },
  matchAll   = true,
  code = function()
deleteLine()
  end,
}


end
