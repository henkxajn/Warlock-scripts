-- ---------------------------------------------------------------------------
-- modules/alarmy.lua - kolorowanie linii, ktore nie powinny Ci umknac.
--
-- SKAD SIE TO WZIELO
-- ------------------
-- W logu z 11.09.2026 szabla najemnika PEKLA w linii 7125, a rozkaz dobycia
-- nowej poszedl dopiero w 7150 - dwadziescia piec linii walki z bossem, przez
-- ktore Gorzom bil golymi piescmi. Ta linia ma 51 znakow i stoi w lawinie
-- opisow ciec po 150 znakow kazdy. Nie da sie jej zauwazyc.
--
-- Modul NICZEGO NIE WYSYLA do gry. Czyta linie i zmienia jej kolor - dlatego
-- kazdy wpis jest obserwatorem (patrz wl.checkConflicts) i moze spokojnie
-- dzielic linie ze starym zestawem.
--
-- TRZY POZIOMY
--   krytyczne   CZERWONY       trzeba zareagowac teraz
--   wazne       POMARANCZOWY   warto wiedziec
--   okazja      ZIELONY        cos zyskales, nie przegap
--
-- Wpisy z "krzyk = true" dokladaja jeszcze jedna linie tekstu - zarezerwowane
-- dla rzeczy, ktore w calej dwugodzinnej sesji padly raz albo dwa.
--
-- WSZYSTKIE LICZBY W KOMENTARZACH sa zmierzone na tamtym logu (10 442 linie
-- logiczne). "N zapalen" znaczy: tyle razy ten wpis zaswiecilby sie przez
-- dwie godziny gry. To jest jedyny sposob, zeby nie zrobic choinki - wzorzec,
-- ktory zapala sie przy kazdym ciosie, jest tak samo bezuzyteczny jak taki,
-- ktory nie zapala sie nigdy.
--
-- W grze:  wl alarmy            co jest wlaczone i ile razy zaswiecilo
--          wl alarmy <nazwa>    wlacza/wylacza pojedynczy wpis
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/alarmy.lua wymaga wl.txt")

local A = {}
wl.alarmy = A

-- ===========================================================================
-- Kolory
-- ===========================================================================
-- RGB, bo setFgColor w triggerze przyjmuje skladowe, nie nazwe. Trzymam je
-- w jednym miejscu, zeby dalo sie przestawic cala skale jedna zmiana.
A.kolory = {
  krytyczne = { 255,  70,  70 },
  wazne     = { 255, 165,  60 },
  okazja    = { 120, 230, 120 },
}

A.znaczniki = {
  krytyczne = "<red>",
  wazne     = "<orange>",
  okazja    = "<spring_green>",
}

-- Podswietla BIEZACA linie. Wydzielone, zeby dalo sie to sprawdzic w tescie
-- bez Mudleta - test podstawia wlasne selectCurrentLine/setFgColor i patrzy,
-- o jaki kolor poprosilismy.
function A.podswietl(poziom)
  local kolor = A.kolory[poziom]
  if not kolor then return false end
  local wybierz = rawget(_G, "selectCurrentLine")
  local ustaw = rawget(_G, "setFgColor")
  if type(wybierz) ~= "function" or type(ustaw) ~= "function" then return false end
  wybierz()
  ustaw(kolor[1], kolor[2], kolor[3])
  local zresetuj = rawget(_G, "resetFormat")
  if type(zresetuj) == "function" then zresetuj() end
  return true
end

-- ===========================================================================
-- Lista
-- ===========================================================================
-- Kazdy wpis: nazwa (klucz do "wl alarmy"), poziom, wzorzec, probka do kontroli
-- kolizji, krotkie "co to znaczy" do komendy, opcjonalny krzyk.
--
-- Wzorce sa sprawdzone na logu z 11.09.2026 - liczba przy kazdym to liczba
-- trafien. Kotwica "^[> ]*" jest wszedzie tam, gdzie wzorzec zaczyna sie od
-- poczatku linii: serwer przykleja znak zachety do tresci (359 linii w tamtej
-- sesji), a wzorzec bez tej tolerancji lapie raz, a raz nie.

A.lista = {

  -- --- KRYTYCZNE ---------------------------------------------------------

  {
    nazwa = "pekniecie", poziom = "krytyczne", krzyk = "BRON PEKLA - sprawdz, czym teraz walczysz",
    -- 1 zapalenie. To jedyna linia w calej sesji zakonczona trzema
    -- wykrzyknikami, wiec falszywy alarm jest tu praktycznie wykluczony.
    -- Do 05.10.2026 drugi czlon zgadywal TWOJA bron jako "Twoj ... peka" - i ani
    -- razu nie trafil. Gra pisze sama nazwe broni, z wielkiej litery:
    --   "Dlugi lsniacy miecz otoczony wyrazna czarna poswiata peka!!!"
    -- (5 razy w 68 logach, wszystkie przegapione - modules/bron.lua). Cudza
    -- bron ma "dzierzon[ay] przez X": najemnik z imieniem (wielka litera, 3x),
    -- mob z nazwa (mala litera: "Miecz dzierzony przez goblina", 3x) - pekniety
    -- miecz moba to dobra wiadomosc, a nie alarm, wiec lookahead go odsiewa.
    -- Zmierzone na 68 logach: 8 trafien (5 Twoich + 3 najemnika), 0 falszywych.
    wzorzec = "^[> ]*(?!.* dzierzon[aeoy] przez [a-z])[A-Z].*? pek(?:a|aja)!+",
    probka = "Czarna ciezka szabla dzierzona przez Gorzoma peka!!!",
    opis = "Twoja albo najemnika bron pekla w walce",
    -- Twoja bron wymienia modules/bron.lua (gdy "bron wl") - wtedy alarm tylko
    -- koloruje, a o tym, czym walczysz, mowi tamten modul.
    przejmuje = "bron",
  },
  {
    nazwa = "piesci", poziom = "krytyczne",
    -- 1 zapalenie na 25 467 liniach z 14.09 - i to jest CALE zjawisko w tej
    -- sesji. Poprzednia wersja dala zero, bo znala tylko JEDEN ksztalt
    -- komunikatu ("X nie udaje sie trafic Y piescia"), a gra opowiedziala ten
    -- jeden przypadek z drugiej strony - okiem moba, ktory unik wykonal.
    -- Kontekst z logu (sesja 21-10, linie 1062-1076): "opusc miecze", potem
    -- wyjmowanie miecza z plecaka - i przez te rundy cios poszedl piescia.
    --
    -- Dwa czlony, bo ten sam cios gra opisuje z dwu stron:
    --   1. pudlo postaci nazwanej: "<Imie>owi nie udaje sie trafic <mob> prawa
    --      piescia." - 2 trafienia w logu z 11.09 (najemnik po rozbrojeniu),
    --      0 w logu z 14.09;
    --   2. unik moba przed TWOIM ciosem: "... unika twojego uderzenia lewa
    --      piescia." - 1 trafienie, to wlasnie probka ponizej.
    -- Trzeciego czlonu ("unika uderzenia lewa piescia <Imie>." - cios
    -- najemnika okiem moba) celowo NIE MA: to forma, ktorej gra nie pokazala
    -- ani razu na 70 190 liniach z 12 logow, a slowo z wielkiej litery na
    -- koncu takiego zdania to nie tylko najemnik - w starszych logach stoja
    -- tam tez Mastah i Eoman, czyli PRZECIWNICY. Alarm "reka jest pusta"
    -- zapalalby sie wiec, gdy piescia bije obcy. Gdy gra pokaze pudlo
    -- najemnika piescia w tej formie - dopisac z probka.
    --
    -- DLACZEGO WASKO (tylko ty i najemnik): piescmi bija tez moby - 6 takich
    -- linii w tej sesji i 33 w sesji 21-34 (ozywience "swa piescia", szkielety
    -- "koscista piescia"). Alarm na nie bylby czystym tlem. Rozdziela ich
    -- GRAMATYKA, nie lista imion - imie najemnika nie jest wpisane na sztywno,
    -- bo zmiana najemnika zgasilaby alarm po cichu:
    --   * podmiot jednowyrazowy z wielkiej litery = imie postaci; nazwa moba
    --     to zawsze fraza ("Staremu niskiemu splugawionemu goborowi"), wiec
    --     "^[A-Z]\S* nie udaje sie trafic" ma na calym logu 0 trafien mobow;
    --   * "twojego uderzenia" moze byc tylko twoje - 1 wystapienie na 25 467
    --     linii.
    -- Zmierzone na wszystkich 12 logach gry w profilu (70 190 linii
    -- logicznych): 64 linie ze slowem "piesc", z czego wzorzec lapie 2 - obie
    -- prawdziwe, zero falszywych.
    --
    -- Kotwica "^[> ]*" stoi na poczatku CALEJ alternatywy, a nie tylko
    -- pierwszego czlonu - tools/tests/wzorce.lua sprawdza tolerancje na prompt
    -- wylacznie we wzorcach zaczynajacych sie od "^", i tak ma byc, zeby
    -- ta asercja obejmowala rowniez ten wpis.
    --
    -- UWAGA: aktywny trigger paczki (walka/bez_obrazen/pudlo) juz maluje fraze
    -- "nie udaje sie trafic" - na zloto, gdy pudluje najemnik, na PaleGreen,
    -- gdy pudlo idzie w ciebie. Tak czy tak wyglada to jak zwykle spudlowanie.
    -- My kolorujemy CALA linie, wiec zostanie czytelna niezaleznie od tego,
    -- ktory trigger odpali sie ostatni.
    wzorzec = "^[> ]*(?:\\[[^\\]]{1,12}\\] )*"
              .. "(?:[A-Z]\\S* nie udaje sie trafic .+? (?:lewa|prawa) piescia\\."
              .. "|.*? tw(?:ojego|oim|oje) uderzeni(?:a|em|e) (?:lewa|prawa) piescia)",
    -- DOSLOWNIE z logu 2026-09-14#21-10-36, linia logiczna 1076. Stara probka
    -- byla przepisana z czlonu 1 i przez to test samospojnosci swiecil na
    -- zielono, choc wzorzec nie lapal z tej sesji ani jednej linii.
    probka = "Kudlaty czarnooki piekielny ogar niemrawo unika twojego uderzenia lewa piescia.",
    opis = "ty albo najemnik bijecie piescia - czyjas reka jest pusta",
  },
  {
    nazwa = "agro", poziom = "krytyczne",
    -- 66 zapalen - najczestszy wpis na liscie, swiadomie. To jedyny komunikat
    -- mowiacy, ze przestales byc zaslaniany przez paweznika. Dla porownania:
    -- na Gorzoma moby przelaczyly sie tylko 11 razy.
    -- Jesli okaze sie za gesto: "wl alarmy agro" i gasnie.
    wzorzec = "^[> ]*[A-Z][^.!?]{2,60}? koncentruje sie na walce z toba!$",
    probka = "Okrutny dojrzaly hobgoblin koncentruje sie na walce z toba!",
    opis = "mob zszedl z najemnika na ciebie",
  },
  {
    nazwa = "nowy-wrog", poziom = "krytyczne",
    -- 18 zapalen. W podziemiach karlow siedem takich linii poszlo w czternastu
    -- liniach logu - bez koloru nie da sie policzyc, ilu naprawde doszlo.
    wzorzec = "^[> ]*[A-Z][^.!?]{2,60}? atakuje cie!$",
    probka = "Jaskiniowy odrazajacy ogrylion atakuje cie!",
    opis = "nowy przeciwnik wszedl do walki",
  },
  {
    nazwa = "modlitwa-stracona", poziom = "krytyczne",
    -- 25 zapalen (15 + 8 + 2). Trzy sposoby na strate calej rundy i cooldownu.
    -- Wszystkie trzy stoja dzis na bialo obok 367 pozytywnych linii
    -- zaczynajacych sie tak samo, od "Czujesz, ze...".
    wzorzec = "^[> ]*(?:[\\^*#+~?] )?(?:Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy"
              .. "|Cel twojego zaklecia gwaltownie i niespodziewanie zniknal"
              .. "|Nabozne skupienie potrzebne do wypowiedzenia slow modlitwy umyka ci)\\.$",
    probka = "Cel twojego zaklecia gwaltownie i niespodziewanie zniknal.",
    opis = "modlitwa poszla w prozne",
  },

  -- --- WAZNE -------------------------------------------------------------

  {
    nazwa = "komenda-w-prozne", poziom = "wazne",
    -- 35 zapalen (21 + 14). Obie wygladaja jak zwykle tlo, wiec czekasz na
    -- skutek, ktorego nie bedzie.
    wzorzec = "^[> ]*(?:Nie masz niczego takiego\\.|Erm\\.\\.\\. Slucham\\?)$",
    probka = "Nie masz niczego takiego.",
    opis = "komenda nie doszla",
  },
  {
    nazwa = "posilki", poziom = "wazne",
    -- 72 zapalenia, powyzej progu swiadomie: kazde wolanie to kolejny mob
    -- w drodze. WZORZEC NIE MOZE KONCZYC SIE NA "!!$" - w osmiu przypadkach
    -- serwer ucina zdanie na "Atakuja!! Oslaniac" bez kropki i wtedy wychodzi
    -- 64 zamiast 72.
    wzorzec = "^[> ]*[A-Z][^.!?]{2,60}? krzyczy(?: z oddali)?: Do broni! Atakuja!!",
    probka = "Jednooki dojrzaly hobgoblin krzyczy: Do broni! Atakuja!!",
    opis = "mob wola posilki",
  },
  {
    nazwa = "zlamane", poziom = "wazne",
    -- 9 zapalen. Po pekniecu serwer wkleja to slowo NA STALE w nazwe rzeczy,
    -- wiec nosisz ja ze soba godzinami. Siedem z dziewieciu trafien siedzi
    -- w spisach lokacji po 250+ znakow, jako ostatnia z dziewieciu pozycji.
    -- Formy mnogie sa celowo wyciete - inaczej zapalalo by sie na "zlamanych
    -- zeber" w srodku walki.
    wzorzec = "\\bzlaman(?:y|a|e|ego|ej)\\b",
    probka = "Odkladasz czarna ciezka zlamana szable.",
    opis = "masz przy sobie zlamana rzecz",
  },
  {
    nazwa = "sprzet-hamuje", poziom = "wazne",
    -- 8 zapalen. "Zawadza ci" to CICHA odmowa zalozenia zbroi - mozna przez
    -- to chodzic pol sesji bez pancerza, ktory sie wlasnie kupilo.
    wzorzec = "^[> ]*(?:Zawadza ci .+|Twoj rynsztunek .+? krepuje twoje ruchy w walce"
              .. "|Ciezar twego ekwipunku .+? ci wadzi)\\.$",
    probka = "Zawadza ci czarna zdobiona tunika otoczona nikla szara poswiata.",
    opis = "ubior nie wszedl albo cie spowalnia",
  },

  -- --- OKAZJA ------------------------------------------------------------

  {
    nazwa = "rytual-gotowy", poziom = "okazja",
    -- 12 zapalen. Po tej linii czekales srednio 233 sekundy, zanim faktycznie
    -- odprawiles rytual - w calej sesji okolo 43 minut zmarnowanego cooldownu
    -- przy 12 udanych rytualach na 73 proby.
    wzorzec = "^[> ]*Czujesz sie wystarczajaco wypoczety by moc pogrzebac kolejne cialo\\.$",
    probka = "Czujesz sie wystarczajaco wypoczety by moc pogrzebac kolejne cialo.",
    opis = "mozesz pogrzebac kolejne cialo",
  },
  {
    nazwa = "modlitwa-gotowa", poziom = "okazja",
    -- 39 zapalen. Rozklad w logu: lanca 162 (Twoj trigger ja koloruje),
    -- leczenie ciezkich ran 40 (nikt), aura zycia 1 (nikt). Lance widzisz na
    -- fioletowo, wiec nauczyles sie, ze gotowosc jest fioletowa - i leczenia
    -- po prostu nie zauwazasz. Lance wycinamy, zeby nie dublowac.
    wzorzec = "^[> ]*(?:[\\^*#+~?] )?Czujesz, ze Graam zezwoli ci ponownie odwolac sie"
              .. " do modlitwy (?!swietlista lanca)(.+)\\.$",
    probka = "Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie ciezkich ran.",
    opis = "modlitwa inna niz lanca znow gotowa",
  },
  {
    nazwa = "cenny-lup", poziom = "okazja",
    -- 23 zapalenia, 23 trafne, zero falszywych - sprawdzone recznie linia po
    -- linii. Lista kamieni to WYLACZNIE nazwy, ktore naprawde padly w logu;
    -- dopisywanie "typowych" klejnotow byloby zgadywaniem brzmienia
    -- komunikatow, czego ten projekt zabrania. Gdy zobaczysz nowy kamien -
    -- dopisz go tutaj.
    -- Drugi czlon lapie rzeczy Z AURA: "otoczona nikla teczowa poswiata".
    wzorzec = "^[> ]*Bierzesz .*(?:\\b(?:nefryt|beryl|bursztyn|agat|wiwianit|turmalin|kwarc"
              .. "|fluoryt|akwamaryn|lazuryt|krwawnik|krysztal|mithryl|anataz)\\w*\\b"
              .. "|otoczon\\w+ \\w+ \\w+ poswiata)",
    probka = "Bierzesz zielony nefryt, niebieski akwamaryn, 65 srebrnych monet i 21 miedzianych monet z ciala twardego energicznego karla.",
    opis = "podniesiony klejnot, krysztal albo rzecz z aura",
  },
  {
    nazwa = "skrzynia", poziom = "okazja",
    -- 10 zapalen. Odstep miedzy zobaczeniem skrzyni a wypadnieciem klucza
    -- wyniosl raz 57 linii, a raz 1374 linie i ponad pol godziny gry - bez
    -- podswietlenia nie ma szans tego zapamietac.
    wzorzec = "^[> ]*(?:Bierzesz .*\\bklucz\\b.* z ciala .+"
              .. "|Zamknie(?:ta|ty|te) [a-z ]*(?:skrzyni|skrzynk|kufer|kufr|szkatul|beczk|kasetk)[a-z ]*"
              .. "|Otwierasz .+ kluczem|Bierzesz .+ z otwartej .+ skrzyni)\\.$",
    probka = "Zamknieta malowana ozdobna skrzynia.",
    opis = "skrzynia albo klucz do niej",
  },
  {
    nazwa = "monokl", poziom = "okazja", krzyk = "monokl cos wyczul - rozejrzyj sie po okolicy",
    -- 1 zapalenie. Odezwal sie raz w calej sesji (linia 3989), wskazal ksiazke
    -- i zostal zignorowany - Mudlet zawinal te wiadomosc na trzy wiersze, wiec
    -- na ekranie wygladala jak trzy kolejne zdania opisowe.
    wzorzec = "^[> ]*Nagle tw(?:oj|oja|oje) .+? zaczyna drzec niespokojnie\\.",
    probka = "Nagle twoj zdobiony monokl zaczyna drzec niespokojnie.",
    opis = "przedmiot wykryl cos w okolicy",
  },
}

-- ===========================================================================
-- Rejestracja
-- ===========================================================================

A.wylaczone = {}
A.licznik = {}

-- Wpis z "przejmuje = <modul>": krzyk milknie, gdy ten modul mowi, ze sam
-- obsluguje TE linie (wl.<modul>.przejmie(linia) == true). Pytamy w chwili
-- zapalenia, wiec kolejnosc ladowania modulow nie ma znaczenia.
local function przejete(wpis)
  if not wpis.przejmuje then return false end
  local m = rawget(wl, wpis.przejmuje)
  if type(m) ~= "table" or type(m.przejmie) ~= "function" then return false end
  local ok, tak = pcall(m.przejmie, rawget(_G, "line"))
  return ok and tak == true
end
A.przejete = przejete

local function zarejestruj(wpis)
  local spec = {
    path = "/nowe/alarm/" .. wpis.nazwa,
    name = "alarm-" .. wpis.nazwa,
    active = true,
    -- Czytamy linie i zmieniamy jej kolor. Do gry nie idzie nic, zadnego
    -- wspolnego stanu nie ruszamy - wiec kolizja ze starym zestawem jest tu
    -- normalna i trafia do osobnego spisu zamiast na liste problemow.
    obserwator = true,
    patterns = { { "regex", wpis.wzorzec } },
    sample = wpis.probka,
    code = function()
      if A.wylaczone[wpis.nazwa] then return end
      A.licznik[wpis.nazwa] = (A.licznik[wpis.nazwa] or 0) + 1
      A.podswietl(wpis.poziom)
      if wpis.krzyk and not przejete(wpis) then
        cecho("\n" .. (A.znaczniki[wpis.poziom] or "<white>") .. "(!) "
              .. wpis.krzyk .. "<reset>\n")
      end
    end,
  }
  if wl.checkConflicts(spec) then
    wl.trigger(spec)
  end
end

for _, wpis in ipairs(A.lista) do
  zarejestruj(wpis)
end

-- ===========================================================================
-- Komenda "wl alarmy"
-- ===========================================================================

local W = wl.widok

local function wypisz()
  local razem = 0
  for _, w in ipairs(A.lista) do razem = razem + (A.licznik[w.nazwa] or 0) end

  if W then
    W.naglowek("ALARMY", razem .. (razem == 1 and " zapalenie" or " zapalen"))
    W.pusta()
  else
    cecho("\n<DeepSkyBlue>(alarmy)<reset>\n")
  end

  -- Wszystko wewnatrz zwoju (W.linia), nie gole cecho obok ramki. Dlugosc
  -- widoczna podajemy ze skladnikow, bo w tresci sa znaczniki koloru.
  local function linia(tresc, dl)
    if W then W.linia(tresc, dl) else cecho("\n  " .. tresc) end
  end
  local szary = W and W.k("drugoplan") or "<grey>"
  local poprzedni = nil
  for _, w in ipairs(A.lista) do
    if w.poziom ~= poprzedni then
      if poprzedni and W then W.pusta() end
      poprzedni = w.poziom
      local naz = W and W.rozstrzel(w.poziom:upper()) or w.poziom:upper()
      linia((A.znaczniki[w.poziom] or "<white>") .. naz .. "<reset>", #naz)
    end
    local ile = A.licznik[w.nazwa] or 0
    local stan = A.wylaczone[w.nazwa] and "WYLACZONY" or (ile .. "x")
    local kolorN = A.wylaczone[w.nazwa] and szary or (A.znaczniki[w.poziom] or "<white>")
    local opis = W and W.pole(w.opis, 42) or string.format("%-42s", w.opis)
    linia(string.format("  %s%-18s<reset> %s%s %7s<reset>", kolorN, w.nazwa, szary, opis, stan),
          2 + 18 + 1 + 42 + 1 + 7)
  end
  if W then W.przegroda() end
  -- "[nazwa]" w nawiasach kwadratowych: "<nazwa>" cecho wzieloby za kolor.
  local pomoc = "wl alarmy [nazwa]  wlacza/wylacza pojedynczy wpis"
  linia(szary .. pomoc .. "<reset>", #pomoc)
  if W then W.stopka() end
end

local function przelacz(nazwa)
  nazwa = wl.txt.trim(nazwa or "")
  for _, w in ipairs(A.lista) do
    if w.nazwa == nazwa then
      A.wylaczone[nazwa] = not A.wylaczone[nazwa] or nil
      wl.info("alarm " .. nazwa .. ": "
              .. (A.wylaczone[nazwa] and "<grey>wylaczony" or "<green>wlaczony") .. "<reset>")
      return
    end
  end
  wl.warn("nie znam alarmu '" .. nazwa .. "' - wpisz 'wl alarmy', zeby zobaczyc liste")
end

wl.komenda{
  komenda = "wl alarmy", regex = "^wl alarmy$", sample = "wl alarmy",
  grupa = "alarmy", opis = "lista alarmow i licznik, ile razy sie zapalily",
  code = wypisz,
}

wl.komenda{
  komenda = "wl alarmy [nazwa]", regex = "^wl alarmy (.+)$", sample = "wl alarmy agro",
  grupa = "alarmy", opis = "wylacza albo wlacza pojedynczy alarm (do przeladowania)",
  code = function() przelacz(matches[2]) end,
}

end
