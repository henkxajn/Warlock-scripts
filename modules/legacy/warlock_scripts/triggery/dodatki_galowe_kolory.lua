-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak ognia",
  name = "Zywiolak ognia",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) ognia)" },
  },
  matchAll   = true,
  highlight  = { fg = "#d60000", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak ziemi",
  name = "Zywiolak ziemi",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) ziemi)" },
  },
  matchAll   = true,
  highlight  = { fg = "#aa5500", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak magmy",
  name = "Zywiolak magmy",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) magmy)" },
  },
  matchAll   = true,
  highlight  = { fg = "#ff33b1", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/zywiolak dymu",
  name = "zywiolak dymu",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) dymu)" },
  },
  matchAll   = true,
  highlight  = { fg = "#d5dda0", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak soli",
  name = "Zywiolak soli",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) soli)" },
  },
  matchAll   = true,
  highlight  = { fg = "#ffffff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Wir/Kula",
  name = "Wir/Kula",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawion(y|a)|\\w+ \\w+) (wir|kula))$" },
  },
  matchAll   = true,
  highlight  = { fg = "#aaff00", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak pary",
  name = "Zywiolak pary",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) pary)" },
  },
  matchAll   = true,
  highlight  = { fg = "#54e68e", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak lodu",
  name = "Zywiolak lodu",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) lodu)" },
  },
  matchAll   = true,
  highlight  = { fg = "#0fffff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak powietrza",
  name = "Zywiolak powietrza",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) powietrza)" },
  },
  matchAll   = true,
  highlight  = { fg = "#ffd849", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zywiolaki/Zywiolak wody",
  name = "Zywiolak wody",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((\\w+ \\w+ splugawiony|\\w+ \\w+) zywiolak(|i) wody)" },
  },
  highlight  = { fg = "#027cff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Gubienie",
  name = "Gubienie",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "Gdzies po drodze zagubiles *" },
  },
  matchAll   = true,
  highlight  = { fg = "#ff0000", bg = "#ffff00" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Aury",
  name = "Aury",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "^(Wyczuwasz, ze posiada aure, ktora (.*).)$" },
    { "regex",    "^(Emanuj(a|e) ciemna energia, ktora (.*).)$" },
  },
  highlight  = { fg = "#00ffff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Klejnoty",
  name = "Klejnoty",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(\\b(ogromny stos|\\w+) (gladki|przezroczyst|efektown|owaln|lsniac|lustrzan)(e|ych|ch) (wielobarwn|teczow|migotliw|tajemnicz|jednobarwn|refleksyjn)(e|ych) krysztal(y|ow)|(gladki wielobarwny|przezroczysty teczowy|efektowny migotliwy|owalny tajemniczy|lsniacy jednobarwny|lustrzany refleksyjny) krysztal\\b)" },
  },
  matchAll   = true,
  highlight  = { fg = "#aaaaff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/NPCE",
  name = "NPCE",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "\\b(((\\w+|(dobrze|bardzo) \\w+) (\\w+ (splugawiony |)(kobold|gnoll|ogr|troll|ryboczlek|gigant|topielec|topielce|hobgoblin|szkielet|czarnotrup|kula|zombie|zombi|cien|goblin|wodz|barbarzynca|minotaur|goblinka|piekielny ogar|zmijoszpon|harpia|ork|uruk|(karzel|karly)|ogrylion|harpie|gobor|mezczyzna|mezczyzni|hobgobor|kosciej|kosciotrup|upior|marynarz|zjawa)(e|y|i|))))\\b" },
  },
  matchAll   = true,
  highlight  = { fg = "#ff37d1", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Monety",
  name = "Monety",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(\\b(ogromny stos|\\w+) (zlot|platynow|srebrn|miedzian)(e|ych) monet(y|)|(zlota|srebrna|miedziana|platynowa) (moneta|monete)\\b)" },
  },
  matchAll   = true,
  highlight  = { fg = "#ffaa00", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Bossy",
  name = "Bossy",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(\\w+ (\\w+ (splugawiony |)berserker|wladczy (splugawiony |)hobgoblin|wielki (splugawiony |)gobor|wielki (splugawiony |)hobgobor|potezny (splugawiony |)minotaur|czarny (splugawiony |)uruk))" },
    { "regex",    "((T|t)ytaniczny ogromny (splugawiony |)troll)" },
    { "regex",    "((W|w)ielki drapiezny (splugawiony |)gnoll)" },
    { "regex",    "Varedor" },
    { "regex",    "(Przygarbiony wladczy (splugawiony |)goblin|Wazzock)" },
    { "regex",    "((W|w)idmowy niebezpieczny (splugawiony |)rycerz)" },
    { "regex",    "((S|s)tara (splugawiony |)mumia)" },
    { "regex",    "((W|w)ysoki zasuszony (splugawiony |)licz)" },
    { "regex",    "(Momo|(K|k)rzywonogi zezowaty (splugawiony |)ogr)" },
    { "regex",    "((M|m)onstrualny tepooki (splugawiony |)ogr)" },
    { "regex",    "((B|b)ezlitosna dostojna (splugawiona |)harpia)" },
    { "regex",    "((P|p)otezny wielki (splugawiony |)troll)" },
    { "regex",    "Ramirez" },
    { "regex",    "(\\w+ \\w+ (splugawiony |)kolos)" },
    { "regex",    "((G|g)liniany piaskowy (splugawiony |)golem)" },
    { "regex",    "((D|d)ziki szalony (splugawiony |)kmaran)" },
    { "regex",    "((M|m)ajestatyczny wladczy (splugawiony |)ozywieniec)" },
    { "regex",    "(Armand|(S|s)iwy wysoki (splugawiony |)czlowiek)" },
    { "regex",    "((W|w)yrosniety poblizniony (splugawiony |)goblin)" },
    { "regex",    "((Z|z)arosniety ogromny (splugawiony |)zwierzoludz)" },
    { "regex",    "((O|o)pancerzony \\w+ (splugawiony |)poltroll)" },
    { "regex",    "((R|r)ogaty koszmarny (splugawiony |)uruk)" },
    { "regex",    "((O|o)krutny muskularny (splugawiony |)uruk)" },
    { "regex",    "((K|k)udlaty gruby karzel|Mastah)" },
    { "regex",    "((W|w)ytatuowany okrutny (splugawiony |)kobold)" },
    { "regex",    "((Z|z)bielaly zlowieszczy (splugawiony |)kosciej)" },
    { "regex",    "((W|w)ysoki przerazajacy mezczyzna|(W|w)ysoki przerazajacy splugawiony mezczyzna)" },
    { "regex",    "((B|b)lada milczaca kobieta)" },
    { "regex",    "((P|p)rastary (\\w+ splugawioniony|\\w+) duch lodowego giganta)" },
    { "regex",    "((C|c)zarna gigantyczna (|splugawiona )pajeczyca)" },
    { "regex",    "((O|o)blakany (\\w+ splugawiony|\\w+) mezczyzna)" },
    { "regex",    "((O|o)gromny plomiennooki (|splugawiony )zmijoszpon)" },
    { "regex",    "((W|w)lochata ogromna (|splugawiona )pajeczyca)" },
  },
  matchAll   = true,
  highlight  = { fg = "#f2ff98", bg = "#2d08ff" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Ksiazki",
  name = "Ksiazki",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(\\b(nadpalon(a|e|ych) czerwon(a|e|ych)|ziemist(a|e|ych) brazow(a|e|ych)|rozmyt(a|e|ych) niebiesk(a|ie|ich)|kruczoczarn(a|e|ych) matow(a|e|ych)|morsk(a|ie|ich) turkusow(a|e|ych)) ksiaz(ka|ki|ke|ek)\\b)" },
  },
  matchAll   = true,
  highlight  = { fg = "#efacff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Zwoje",
  name = "Zwoje",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(\\b\\w+ zwoj(|e|i|ow)\\b)" },
  },
  matchAll   = true,
  highlight  = { fg = "#aa55ff", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Skrzynie",
  name = "Skrzynie",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "((Z|z)amknieta \\w+ \\w+ skrzynia)" },
    { "regex",    "((O|o)twarta \\w+ \\w+ skrzynia)" },
  },
  matchAll   = true,
  highlight  = { fg = "#87ff53", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Magia",
  name = "Magia",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(\\b\\w+ (otoczon(ych|ego|y|e|a) (delikatna|wyrazna|nikla) (.+?) poswiata)|splugawion(ych|a|e|y)\\b)" },
  },
  matchAll   = true,
  highlight  = { fg = "#ff6347", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/Dodatki Galowe/Kolory/Znikajace itemy",
  name = "Znikajace itemy",
  active = false,
  -- UWAGA: wylaczony przez nadrzedny folder
  patterns = {
    { "regex",    "(Zdajesz sobie sprawe, ze podczas snu zagubil(es|as))" },
  },
  matchAll   = true,
  highlight  = { fg = "#80ff52", bg = "#5c35d3" },
  code = function() end,
}


end
