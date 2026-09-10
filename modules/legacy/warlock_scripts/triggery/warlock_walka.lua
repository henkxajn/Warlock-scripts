-- ---------------------------------------------------------------------------
-- PLIK WYGENEROWANY AUTOMATYCZNIE - NIE EDYTUJ RECZNIE.
-- Zrodlo : legacy/stary-setup.xml
-- Folder : /warlock_scripts/warlock/walka
-- Generator: tools/migrate.py  (uruchom ponownie, zeby odtworzyc)
--
-- Wzorce i kod Lua sa przepisane 1:1 z oryginalu. Poprawki merytoryczne
-- nie zostaly wprowadzone - lista uwag jest w MIGRACJA-UWAGI.md.
-- ---------------------------------------------------------------------------

return function(wl)

wl.trigger{
  path = "/warlock_scripts/warlock/walka/gonienie",
  name = "gonienie",
  active = true,
  patterns = {
    { "regex",    "(.*) uciekl(|a|o) ci\\.$" },
    { "regex",    "(.*) (odchodzi|w panice wybiega|odlatuje|wjezdza) na ([a-z-]+)\\.$" },
  },
  multiline  = true,
  lineDelta  = 2,
  code = function()
triggers_gonienie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/gonienie_team",
  name = "gonienie_team",
  active = true,
  patterns = {
    { "regex",    "(.*) uciekl(|a|o) ci\\.$" },
    { "regex",    "^Razem z (.*) na ([a-z-]+) podaza (.*)\\.$" },
  },
  multiline  = true,
  lineDelta  = 2,
  code = function()
triggers_gonienie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/zgony",
  name = "zgony",
  active = true,
  patterns = {
    { "regex",    "^()Zabil(a|e|o)s (.+)." },
    { "regex",    "(.+) zabil(|a|o) (.+)." },
  },
  code = function()
trigger_zgony_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/ataki",
  name = "ataki",
  active = true,
  patterns = {
    { "regex",    "^()Atakujesz (.+)$" },
    { "regex",    "(.+) atakuje (.+)(.|!)$" },
  },
  code = function()
trigger_ataki_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/uniki/uniki_moje",
  name = "uniki_moje",
  active = true,
  patterns = {
    { "regex",    "^(Powolnie|Niezgrabnie|Nieporadnie|Szczesliwie|Niezrecznie|Niemrawo|Wprawnie|Pewnie|Plynnie|Prosto|Zwinnie|Zrecznie|Pewnie|Zrecznie|Dynamicznie|Plynnie|Zgrabnie|Blyskawicznie|Mistrzowsko|Perfekcyjnie) unikasz (ciecia|pchniecia|uderzenia) (.+).$" },
  },
  code = function()
trigger_uniki_moje_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/uniki/uniki_moje_ani",
  name = "uniki_moje_ani",
  active = true,
  patterns = {
    { "regex",    "(.+) probuje cie trafic (.+), lecz tobie udaje sie uniknac tego ciosu.$" },
  },
  code = function()
trigger_uniki_moje_ani_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/uniki/uniki_czyjes",
  name = "uniki_czyjes",
  active = true,
  patterns = {
    { "regex",    "(.+) (powolnie|niezgrabnie|nieporadnie|szczesliwie|niezrecznie|niemrawo|wprawnie|pewnie|plynnie|prosto|zwinnie|zrecznie|pewnie|zrecznie|dynamicznie|plynnie|zgrabnie|blyskawicznie|mistrzowsko|perfekcyjnie) unika (twojego) (ciecia|pchniecia|uderzenia) (.+).$" },
  },
  code = function()
trigger_uniki_czyjes_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/uniki/uniki_ktos_kogos",
  name = "uniki_ktos_kogos",
  active = true,
  patterns = {
    { "regex",    "(.+) (powolnie|niezgrabnie|nieporadnie|szczesliwie|niezrecznie|niemrawo|wprawnie|pewnie|plynnie|prosto|zwinnie|zrecznie|pewnie|zrecznie|dynamicznie|plynnie|zgrabnie|blyskawicznie|mistrzowsko|perfekcyjnie) unika (ciecia|pchniecia|uderzenia) (.+).$" },
  },
  code = function()
trigger_uniki_ktos_kogos_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/parowanie/parowania_moje",
  name = "parowania_moje",
  active = true,
  patterns = {
    { "regex",    "(.+) wyprowadza (uderzenie|ciecie|pchniecie) (.+), lecz (szczesliwie|niemrawo|z trudem|z wysilkiem|z mozolem|pewnie|zgrabnie|umiejetnie|wprawnie|zrecznie|zwinnie|szybko|perfekcyjnie) (parujesz) je (.+).$" },
    { "regex",    "(.+) wyprowadza (cios) (.+), (lecz) (udaje ci sie go zblokowac).$" },
  },
  code = function()
trigger_parowania_moje_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/parowanie/parowania_czyjes",
  name = "parowania_czyjes",
  active = true,
  patterns = {
    { "regex",    "^Wyprowadzasz (uderzenie|ciecie|pchniecie) (.+), lecz (.+) (szczesliwie|niemrawo|z trudem|z wysilkiem|z mozolem|pewnie|zgrabnie|umiejetnie|wprawnie|zrecznie|zwinnie|szybko|perfekcyjnie) (paruje) je (.+).$" },
  },
  code = function()
trigger_parowania_czyjes_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/tarcza/tarcza_moja",
  name = "tarcza_moja",
  active = true,
  patterns = {
    { "regex",    "(.+) wyprowadza (ciecie|pchniecie|uderzenie) (.+), lecz (zastawiasz sie) (.+)." },
  },
  code = function()
trigger_tarcza_moja_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/tarcza/tarcza_czyjas",
  name = "tarcza_czyjas",
  active = true,
  patterns = {
    { "regex",    "(.+) wyprowadza (ciecie|pchniecie|uderzenie) (.+), lecz (.+) (zastawia sie) (.+)." },
  },
  code = function()
trigger_tarcza_czyjas_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/tarcza/tarcza_ja_kogos",
  name = "tarcza_ja_kogos",
  active = true,
  patterns = {
    { "regex",    "(Uderzasz|Tniesz|Pchasz|Wyprowadzasz ciecie|pchniecie|uderzenie) (.+), lecz (.+) (zastawia sie) (.+)." },
  },
  code = function()
trigger_tarcza_ja_kogos_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/zbroja/zbroja_moja",
  name = "zbroja_moja",
  active = true,
  patterns = {
    { "regex",    "(.+) (uderza|tnie|kluje) cie (.+) w (.+), lecz (jego|jej) (bron|cios) ((przebijajac|zesliznawszy sie) .+ |)(zatrzymuje sie) na twojej (.+)." },
    { "regex",    "(.+) (uderza|tnie|kluje) cie (.+) w (.+) (nie wyrzadzajac ci zadnej krzywdy)." },
  },
  code = function()
trigger_zbroja_moja_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/zbroja/zbroja_czyjas",
  name = "zbroja_czyjas",
  active = true,
  patterns = {
    { "regex",    "(.+) (uderza|tnie|kluje) (.+) w (.+), lecz (twoj|jeg|jego) cios (zatrzymuje sie) na (jego|jej) (.+)." },
  },
  code = function()
trigger_zbroja_czyjas_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/zbroja/zbroja_czyjas_ani",
  name = "zbroja_czyjas_ani",
  active = true,
  patterns = {
    { "regex",    "(.+) trafia (.+) w (.+), lecz caly impet uderzenia (wyparowany) zostaje przez (.+)." },
  },
  code = function()
trigger_zbroja_czyjas_ani_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/zbroja/zbroja_moja_ani",
  name = "zbroja_moja_ani",
  active = true,
  patterns = {
    { "regex",    "(.+) trafia cie (.+) w (.+), lecz caly impet uderzenia (wyparowany) zostaje przez (.+)." },
  },
  code = function()
trigger_zbroja_moja_ani_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/bez_obrazen/pudlo",
  name = "pudlo",
  active = true,
  patterns = {
    { "regex",    "(.+) nie udaje sie trafic (ciebie|.+?) (.+?).$" },
  },
  code = function()
trigger_pudlo_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/ciosy_obrazenia/ciosy_hum",
  name = "ciosy_hum",
  active = true,
  patterns = {
    { "regex",    "(.+) (szczesliwie|ledwo|niezdarnie|z trudem|z wysilkiem|udanie|wprawnie|prosto|gladko|umiejetnie|z latwoscia|bez trudu|bez problemu|z latwoscia|dokladnie|perfekcyjnie) (.+? (cie |).+) trafiajac w (.+).$" },
  },
  code = function()
trigger_ciosy_hum_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/ciosy_obrazenia/moje",
  name = "moje",
  active = true,
  patterns = {
    { "regex",    "^(Szczesliwie|Ledwo|Niezdarnie|Z trudem|Z wysilkiem|Udanie|Wprawnie|Prosto|Gladko|Umiejetnie|Z latwoscia|Bez trudu|Bez problemu|Z latwoscia|Dokladnie|Perfekcyjnie) ((.+)sz) (.+) trafiajac w (.+).$" },
    { "regex",    "^()((Nacina|Rozcina|Tnie|Siecze|Rabie|Rznie)sz) (.+) (.+), trafiajac (go|ja|je|jego) w (.+).$" },
  },
  code = function()
trigger_ciosy_moje_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/ciosy_obrazenia/ciosy_ani",
  name = "ciosy_ani",
  active = true,
  patterns = {
    { "regex",    "(.+?) (ledwo muska|lekko rani|rani|powaznie rani|bardzo ciezko rani|potwornie rani|masakruje) (cie|.+) (.+?), trafiajac (cie|go|ja|je) w (.+)." },
  },
  code = function()
trigger_ciosy_ani_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/opis_walki",
  name = "opis_walki",
  active = true,
  patterns = {
    { "begin",    "Walczy z " },
    { "begin",    "Walczysz z " },
  },
  code = function()
trigger_opis_walki_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/szermierze",
  name = "szermierze",
  active = true,
  patterns = {
    { "regex",    "[Mm]arkuje(sz|)" },
    { "regex",    "[Pp]robuje(sz|) piruetem wyminac" },
    { "regex",    "[Ww]irujac w zgrabnym piruecie przepuszcza(sz|)" },
    { "regex",    "[Pp]erfekcyjnie wykorzystujac przewage wyszkolenia w fechtunku zwodniczo mlynkuje(sz|)" },
    { "regex",    "[Zz]decydowanie napiera(sz|)" },
  },
  code = function()
trigger_spec_autor_func(matches[2])
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/szermierze/obrazenia",
  name = "obrazenia",
  active = true,
  patterns = {
    { "regex",    "(nikla ranke|niewielka rane|zauwazalna rane|spora rane|gleboka rane|paskudna rane|prawie smiertelna rane, tnac miesnie i pryskajac krwia|przedziurawione na wylot cialo, ktore pada na ziemie)" },
    { "regex",    "(mija jednak cel|uchyla sie)" },
    { "regex",    "(nieznaczny uszczerbek|niewielki uszczerbek|zauwazalny uszczerbek|spory uszczerbek|gleboka dziure|paskudny uszczerbek|prawie smiertelny w skutkach brak|zmasakrowane szczatki)" },
  },
  parents = {
    { name = "szermierze", patterns = {
      { "regex",    "[Mm]arkuje(sz|)" },
      { "regex",    "[Pp]robuje(sz|) piruetem wyminac" },
      { "regex",    "[Ww]irujac w zgrabnym piruecie przepuszcza(sz|)" },
      { "regex",    "[Pp]erfekcyjnie wykorzystujac przewage wyszkolenia w fechtunku zwodniczo mlynkuje(sz|)" },
      { "regex",    "[Zz]decydowanie napiera(sz|)" },
    } },
  },
  code = function()
trigger_szermierze_spec_obrazenia_func(matches[2])
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/szermierze/rozbrojenie",
  name = "rozbrojenie",
  active = true,
  patterns = {
    { "regex",    "(z okrzykiem bolu opuszcza|nie pozwalajac jej upasc na ziemie)" },
  },
  parents = {
    { name = "szermierze", patterns = {
      { "regex",    "[Mm]arkuje(sz|)" },
      { "regex",    "[Pp]robuje(sz|) piruetem wyminac" },
      { "regex",    "[Ww]irujac w zgrabnym piruecie przepuszcza(sz|)" },
      { "regex",    "[Pp]erfekcyjnie wykorzystujac przewage wyszkolenia w fechtunku zwodniczo mlynkuje(sz|)" },
      { "regex",    "[Zz]decydowanie napiera(sz|)" },
    } },
  },
  code = function()
trigger_szermierze_spec_rozbrojenie_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/szermierze/unik",
  name = "unik",
  active = true,
  patterns = {
    { "regex",    "(zmuszajac do odsloniecia sie|sie to nie udaje)" },
  },
  parents = {
    { name = "szermierze", patterns = {
      { "regex",    "[Mm]arkuje(sz|)" },
      { "regex",    "[Pp]robuje(sz|) piruetem wyminac" },
      { "regex",    "[Ww]irujac w zgrabnym piruecie przepuszcza(sz|)" },
      { "regex",    "[Pp]erfekcyjnie wykorzystujac przewage wyszkolenia w fechtunku zwodniczo mlynkuje(sz|)" },
      { "regex",    "[Zz]decydowanie napiera(sz|)" },
    } },
  },
  code = function()
trigger_szermierze_spec_unik_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/ciecie",
  name = "ciecie",
  active = true,
  patterns = {
    { "substring", "ciecie" },
    { "substring", "tnie" },
  },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/ciecie/trafienie",
  name = "trafienie",
  active = true,
  patterns = {
    { "substring", "trafia" },
  },
  parents = {
    { name = "ciecie", patterns = {
      { "substring", "ciecie" },
      { "substring", "tnie" },
    } },
  },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/ciecie/trafienie/zbroja",
  name = "zbroja",
  active = true,
  patterns = {
    { "regex",    "(.*) cieciem z (gory|dolu|boku) trafia(sz|) .* w .*, lecz (twoj|twoja|jego|jej) .* niweluje sile ciosu\\." },
  },
  highlight  = { fg = "#aaffff", bg = "#000000" },
  parents = {
    { name = "ciecie", patterns = {
      { "substring", "ciecie" },
      { "substring", "tnie" },
    } },
    { name = "trafienie", patterns = {
      { "substring", "trafia" },
    } },
  },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/ciecie/trafienie/skora",
  name = "skora",
  active = true,
  patterns = {
    { "regex",    "(.*) cieciem z (gory|dolu|boku) trafia(sz|) .* w .*, lecz nie wyrzadzasz (jemu|jej) zadnej krzywdy\\." },
    { "regex",    "(.*) cieciem z (gory|dolu|boku) trafia(sz|) .* w .*, lecz (jego|jej) cios nie wyrzadza ci zadnej szkody\\." },
  },
  highlight  = { fg = "#aaffff", bg = "#000000" },
  parents = {
    { name = "ciecie", patterns = {
      { "substring", "ciecie" },
      { "substring", "tnie" },
    } },
    { name = "trafienie", patterns = {
      { "substring", "trafia" },
    } },
  },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/ciecie/trafienie/obrazenia",
  name = "obrazenia",
  active = true,
  patterns = {
    { "regex",    "(Kolejnym |^[> ]*)([^.]+?) cieciem z (gory|boku|dolu) trafiasz .*? w .*?, pozostawiajac ([^.]+?)\\." },
    { "regex",    "(Kolejnym |^[> ]*)([^.]+?) cieciem z (gory|boku|dolu) .*? trafia cie w .*?, pozostawiajac ([^.]+?)\\." },
    { "regex",    "(Kolejnym |^[> ]*)([^.]+?) cieciem z (gory|boku|dolu) .*? trafia .*? w .*?, pozostawiajac ([^.]+?)\\." },
  },
  matchAll   = true,
  parents = {
    { name = "ciecie", patterns = {
      { "substring", "ciecie" },
      { "substring", "tnie" },
    } },
    { name = "trafienie", patterns = {
      { "substring", "trafia" },
    } },
  },
  code = function()
trigger_bractwo_spec_obrazenia_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/ciecie/pudlo",
  name = "pudlo",
  active = true,
  patterns = {
    { "regex",    "(.*? (wyprowadza|wykonuje)|Wyprowadzasz|Wykonujesz) ciecie .*? w (.*?), lecz ((on|ona|ono) uchyla|uchylasz) sie przed tym ciosem\\." },
    { "regex",    "Plynnie kontynuujac ruch[,] tnie(sz|) .* w (.*), lecz ((on|ona|ono) uchyla|uchylasz) sie przed tym ciosem\\." },
  },
  highlight  = { fg = "#aaffff", bg = "#000000" },
  parents = {
    { name = "ciecie", patterns = {
      { "substring", "ciecie" },
      { "substring", "tnie" },
    } },
  },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/jest_rownowaga",
  name = "jest_rownowaga",
  active = true,
  patterns = {
    { "substring", "Czujesz, ze odzyskujesz rytm i rownowage." },
  },
  highlight  = { fg = "#55aa00", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/Bractwo_switu/brak_rownowagi",
  name = "brak_rownowagi",
  active = true,
  patterns = {
    { "regex",    "^(Jeszcze nie odzyskal(es|as|os) rownowagi\\.)$" },
    { "substring", "Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby poznac swojego przeciwnika." },
  },
  highlight  = { fg = "#aa5500", bg = "#000000" },
  code = function() end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/spece druid/susy",
  name = "susy",
  active = true,
  patterns = {
    { "regex",    "^W dwoch szybkich susach skracasz dystans do (.*?) i przemykajac tuz obok (.*?) umykasz (.*?) zastawie. Wykonujesz nagly zwrot, by z dziko obnazonymi klami rzucic sie do ataku!$" },
    { "regex",    "^Z poteznym rykiem stajesz na tylnych nogach, dajac (.*?) do zrozumienia, ze oto zbliza sie potezny atak! Opadasz ciezko na cztery lapy i rozpoczynasz dzika szarze, nie zwracajac uwagi na wymierzone w ciebie ciosy!$" },
    { "regex",    "^Zwinnie skrecasz cialo do skoku i juz masz rzucic sie na (.*?), lecz zupelnie niespodziewanie przeskakujesz nad (.*?), by znalezc sie za (.*?) plecami. Wykonujesz nagly zwrot, by z rzucic sie do ataku!$" },
    { "regex",    "^Nieznacznie zmieniasz tempo by z dzikim blyskiem w oku ominac zastawe (.*?) i ze skutecznoscia atakujacej pantery wyprowadzic szybki atak!$" },
    { "regex",    "^Instynktownie wyczuwasz luke w obronie (.*?) i nie zwlekajac ani chwili rzucasz sie do ataku niczym polujacy jastrzab!$" },
    { "regex",    "^W dwoch szybkich krokach skracasz dystans do (.*?) i wirujac tuz kolo (.*?) umykasz (.*?) zastawie. Wykonujesz nagly zwrot, by z wilczo obnazonymi zebami rzucic sie do ataku!$" },
  },
  code = function()
deleteLine()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/spece druid/spec_wilk",
  name = "spec_wilk",
  active = true,
  patterns = {
    { "regex",    "^Wykorzystujac swa zwierzeca zajadlosc, probujesz dosiegnac (.*?) wyszczerzonymi zebami. Twoj cios trafia w (.*?), (.*?) Z satysfakcja umykasz poza zasieg przeciwnika.$" },
  },
  code = function()
spec_druid_wilk_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/spece druid/spec_pantera",
  name = "spec_pantera",
  active = true,
  patterns = {
    { "regex",    "^Wykorzystujac swa zwierzeca zrecznosc, probujesz dosiegnac (.*?) ostrymi pazurami. Twoj cios trafia w (.*?), (.*?) Z satysfakcja umykasz poza zasieg przeciwnika.$" },
  },
  code = function()
spec_druid_pantera_func()
  end,
}

wl.trigger{
  path = "/warlock_scripts/warlock/walka/spece/spece druid/spec_niedzwiedz",
  name = "spec_niedzwiedz",
  active = true,
  patterns = {
    { "regex",    "Wykorzystujac swa zwierzeca sile, probujesz dosiegnac (.*?) wielkimi lapami. Twoj cios trafia w (.*?), (.*?) Z satysfakcja umykasz poza zasieg przeciwnika." },
  },
  code = function()
spec_druid_niedzwiedz_func()
  end,
}


end
