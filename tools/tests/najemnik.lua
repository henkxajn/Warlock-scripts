-- Test bramki najemnika (modules/najemnik.lua), na materiale z gry.
--
-- CO TEN TEST SPRAWDZA, A CZEGO NIE
-- ---------------------------------
-- Sprawdza CZYSTA MASZYNE STANOW, karmiona liniami przepisanymi doslownie
-- z logow z 14.09.2026 (tools/tests/logi/najemnik.txt). Nie uruchamia Mudleta.
--
-- Sprawdza tez WZORZEC triggera otwierajacego - przez tools/tests/zaslepka_rex.lua,
-- czyli tak samo, jak robi to tools/tests/wzorce.lua. Bez tego test powtorzylby
-- blad z rytualu pogrzebowego: funkcja przetestowana, wzorzec nigdy nie trafia.
--
-- NAJWAZNIEJSZA ASERCJA jest na koncu: kazdy fragment przepuszczamy DWA RAZY,
-- raz z triggerem otwierajacym przed odliczajacym, raz odwrotnie - i wynik
-- musi byc identyczny. Mudlet nie gwarantuje kolejnosci triggerow na tej
-- samej linii, wiec bramka, ktora zalezy od kolejnosci, dzialalaby losowo.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki Mudleta (te same, co w tools/tests/lup.lua) -------------------

function cecho() end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTimer",
                     "tempBeginOfLineTrigger", "tempTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger" }) do
  _G[n] = newId
end

-- tempAlias zapamietuje kod, zeby dalo sie komende naprawde WYWOLAC, a nie
-- tylko sprawdzic, ze sie zarejestrowala. Rysowanie ramek potrafi paskudnie
-- padnac na nil-u i gracz zobaczylby w grze surowy blad Lua.
local zarejestrowaneAliasy = {}
function tempAlias(regex, kod)
  zarejestrowaneAliasy[regex] = kod
  return newId()
end
for _, n in ipairs({ "killTrigger", "killAlias", "killTimer" }) do
  _G[n] = function() return true end
end

-- rex_pcre: te sama zaslepka, ktorej uzywa tools/tests/wzorce.lua. Dzieki niej
-- wl.pasuje("regex", ...) naprawde dopasowuje, zamiast zwracac "nie umiem".
assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()   -- instaluje rex_pcre

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}
wl.problems = {}
wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/widok.lua"))()(wl)
assert(loadfile(BASE .. "/modules/najemnik.lua"))()(wl)

local N = wl.najemnik
ok(N ~= nil, "modul wystawia wl.najemnik")
ok(type(N.teraz) == "function", "wl.najemnik.teraz istnieje (kontrakt dla innych modulow)")
ok(type(N.imie) == "string", "wl.najemnik.imie jest stringiem")

-- --- wczytanie materialu ----------------------------------------------------
--
-- Format opisany w naglowku tools/tests/logi/najemnik.txt:
--   @tresc   echo Mudleta - NIE idzie przez triggery, test to pomija
--   =tresc   linia najemnika (oczekiwanie)
--   [PUSTA]  linia pusta
--   #        komentarz

local sekcje, kolejnosc, biezaca = {}, {}, nil
local f = assert(io.open(BASE .. "/tools/tests/logi/najemnik.txt", "r"))
for l in f:lines() do
  l = l:gsub("\r$", "")
  local naglowek = l:match("^### (%S+)")
  if naglowek then
    biezaca = {}
    sekcje[naglowek] = biezaca
    kolejnosc[#kolejnosc + 1] = naglowek
  elseif l:sub(1, 1) == "#" then                      -- komentarz
  elseif l == "" then                                  -- odstep w pliku
  elseif biezaca then
    local wpis
    if l == "[PUSTA]" then
      wpis = { tekst = "", echo = false, najemnik = false }
    elseif l:sub(1, 1) == "@" then
      wpis = { tekst = l:sub(2), echo = true, najemnik = false }
    elseif l:sub(1, 1) == "=" then
      wpis = { tekst = l:sub(2), echo = false, najemnik = true }
    else
      wpis = { tekst = l, echo = false, najemnik = false }
    end
    biezaca[#biezaca + 1] = wpis
  end
end
f:close()

ok(#kolejnosc >= 7, "material ma wszystkie sekcje (" .. #kolejnosc .. ")")
ok(sekcje["rozkazy"] and #sekcje["rozkazy"] == 12,
   "sekcja 'rozkazy' ma 12 roznych linii rozkazu")

-- ===========================================================================
print("\n-- mianownik imienia: celownik z serwera -> forma, ktorej uzywa reszta gry --")
-- ===========================================================================
rowne(N.mianownik("Gorzomowi"), "Gorzom", "Gorzomowi -> Gorzom")
rowne(N.mianownik("  Gorzomowi  "), "Gorzom", "odstepy nie przeszkadzaja")
-- Imie odmieniane inaczej zostawiamy w spokoju. Wolimy oddac to, co przyszlo,
-- niz wymyslic imie, ktorego w grze nie ma.
rowne(N.mianownik("Indrze"), "Indrze", "zenska odmiana zostaje bez zmian")
rowne(N.mianownik("Owi"), "Owi", "zbyt krotki rdzen zostaje bez zmian")
rowne(N.mianownik(""), "", "pusta forma daje pusty string")
rowne(N.mianownik(nil), "", "nil daje pusty string")

-- ===========================================================================
print("\n-- wzorzec triggera lapie KAZDA linie rozkazu z logu --")
-- ===========================================================================
local function pcrePasuje(linia)
  return wl.pasuje("regex", N.WZORZEC_PCRE, linia) == true
end

local wszystkie = true
for _, w in ipairs(sekcje["rozkazy"]) do
  if not pcrePasuje(w.tekst) then
    wszystkie = false
    print("     NIE LAPIE: " .. w.tekst)
  end
end
ok(wszystkie, "wzorzec PCRE lapie wszystkie 12 roznych linii rozkazu")

-- Probka triggera musi byc w materiale - inaczej jest zmyslona.
local probkaJestWLogu = false
for _, w in ipairs(sekcje["rozkazy"]) do
  if w.tekst == "Rozkazujesz Gorzomowi: inwentarz." then probkaJestWLogu = true end
end
ok(probkaJestWLogu, "probka triggera ('Rozkazujesz Gorzomowi: inwentarz.') pochodzi z logu")

print("\n-- ... i nie lapie niczego innego --")
for _, w in ipairs(sekcje["nie-rozkazy"]) do
  ok(not pcrePasuje(w.tekst),
     "nie lapie: " .. w.tekst:sub(1, 58) .. (#w.tekst > 58 and "..." or ""))
end

print("\n-- znak zachety z przodu (serwer przykleja go, gdy komendy ida szybko) --")
ok(pcrePasuje("> Rozkazujesz Gorzomowi: wesprzyj."), "lapie z prefiksem '> '")
ok(pcrePasuje(">> Rozkazujesz Gorzomowi: wesprzyj."), "lapie z podwojonym prefiksem")

print("\n-- obie skladnie wzorca (PCRE dla Mudleta, Lua dla maszyny stanow) zgadzaja sie --")
local zgodne = true
for _, nazwa in ipairs(kolejnosc) do
  for _, w in ipairs(sekcje[nazwa]) do
    local a = pcrePasuje(w.tekst)
    local b = w.tekst:match(N.WZORZEC_LUA) ~= nil
    if a ~= b then
      zgodne = false
      print("     ROZJAZD (" .. nazwa .. "): " .. w.tekst:sub(1, 70))
    end
  end
end
ok(zgodne, "PCRE i wzorzec Lua daja ten sam wynik na calym materiale")

-- ===========================================================================
print("\n-- bramka: stan poczatkowy --")
-- ===========================================================================
local b = N.bramka{}
rowne(b.otwarte, false, "swiezo zalozona bramka jest zamknieta")
rowne(b:linia("Trzymasz polyskujaca blekitna szable w prawej rece."), false,
      "przy zamknietej bramce linia nie jest przypisana najemnikowi")
rowne(N.teraz(), false, "teraz() przed pierwszym rozkazem jest falszem")

-- ===========================================================================
print("\n-- bramka: rozkaz otwiera okno, pusta linia je zamyka --")
-- ===========================================================================
b = N.bramka{}
rowne(b:rozkaz("Gorzomowi", "inwentarz."), "Gorzom", "rozkaz zwraca mianownik imienia")
rowne(b.otwarte, true, "okno otwarte")
rowne(b.ostatniRozkaz, "inwentarz", "tresc rozkazu zapamietana bez kropki")
rowne(b:linia("Trzymasz polyskujaca blekitna szable w prawej rece."), true, "1. linia odpowiedzi")
rowne(b:linia("Masz na sobie plomienista kunsztowna pawez, ciezka wytrzymala pare butow, pelna czarna zbroje plytowa, matowy solidny helm i ciezkie czarne spodnie."),
      true, "2. linia odpowiedzi - TO JEST TA, KTORA PSULA BAZE")
rowne(b:linia("  Nie masz nic przy sobie."), true, "3. linia odpowiedzi (z wcieciem)")
rowne(b:linia(""), false, "pusta linia nie nalezy do odpowiedzi")
rowne(b.otwarte, false, "... i zamyka okno")
rowne(b.powod, "pusta", "powod zamkniecia zapisany")
rowne(b:linia("Czerwonooki dojrzaly hobgoblin z trudem plytko nakluwa cie krotka bojowa wlocznia trafiajac w korpus."),
      false, "nastepna linia to znowu my")
rowne(b.zebrane, 3, "zliczono trzy linie odpowiedzi")

-- ===========================================================================
print("\n-- bramka: sama linia rozkazu nie zjada miejsca z limitu --")
-- ===========================================================================
-- Gdyby trigger odliczajacy odpalil sie PO otwierajacym, dostalby do oceny
-- te sama linie "Rozkazujesz ...". Nie moze jej policzyc jako odpowiedzi.
b = N.bramka{}
b:rozkaz("Gorzomowi", "inwentarz.")
rowne(b:linia("Rozkazujesz Gorzomowi: inwentarz."), true,
      "linia rozkazu jest 'najemnikowa', ale...")
rowne(b.zebrane, 0, "... nie zwieksza licznika linii odpowiedzi")
rowne(b:linia("> Rozkazujesz Gorzomowi: inwentarz."), true, "to samo ze znakiem zachety")
rowne(b.zebrane, 0, "... nadal zero")

-- ===========================================================================
print("\n-- bramka: znak zachety --")
-- ===========================================================================
b = N.bramka{}
b:rozkaz("Gorzomowi", "stan.")
rowne(b:linia("> "), false, "sam znak zachety konczy odpowiedz")
rowne(b.powod, "prompt", "powod zamkniecia: prompt")
b = N.bramka{}
b:rozkaz("Gorzomowi", "stan.")
rowne(b:linia("> Jestes trzezwy."), true,
      "znak zachety PRZYKLEJONY do tresci to nadal tresc, nie koniec")

-- ===========================================================================
print("\n-- bramka: bezpiecznik na dlugosc odpowiedzi --")
-- ===========================================================================
-- Najdluzsza zmierzona odpowiedz to 25 linii ("umiejetnosci"); domyslny limit
-- to 30. W calym logu bezpiecznik nie zadzialal ani razu - testujemy go na
-- malym limicie, zeby w ogole dalo sie go zobaczyc.
b = N.bramka{ limit = 3 }
b:rozkaz("Gorzomowi", "umiejetnosci.")
rowne(b:linia("miecze: powierzchownie"), true, "limit 3: linia 1")
rowne(b:linia("szable: znosnie"), true, "limit 3: linia 2")
rowne(b:linia("sztylety: powierzchownie"), true, "limit 3: linia 3")
rowne(b:linia("topory: powierzchownie"), false, "limit 3: linia 4 juz nie")
rowne(b.powod, "limit", "powod zamkniecia: limit")
rowne(b.otwarte, false, "okno zamkniete przez bezpiecznik")
rowne(N.LIMIT, 30, "domyslny limit to 30 (25 zmierzonych + zapas)")

-- ===========================================================================
print("\n-- bramka: nowy rozkaz w trakcie otwartego okna zaczyna liczenie od nowa --")
-- ===========================================================================
-- W logu miedzy dwoma rozkazami zawsze stoi pusta linia, ale nie ma na to
-- gwarancji - gracz potrafi wcisnac makro dwa razy z rzedu.
b = N.bramka{}
b:rozkaz("Gorzomowi", "wesprzyj.")
b:linia("Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby zaatakowac kogos innego.")
rowne(b.zebrane, 1, "jedna linia zebrana")
b:rozkaz("Gorzomowi", "inwentarz.")
rowne(b.zebrane, 0, "nowy rozkaz zeruje licznik")
rowne(b.otwarte, true, "... i okno jest nadal otwarte")
rowne(b.rozkazow, 2, "oba rozkazy zliczone")

-- ===========================================================================
print("\n-- bramka: liczniki --")
-- ===========================================================================
b = N.bramka{}
b:rozkaz("Gorzomowi", "wesprzyj.")
b:linia("Wspierasz Indre w walce z czerwonookim klekoczacym szkieletem.")
b:linia("")
b:rozkaz("Gorzomowi", "wesprzyj.")
b:linia("Spokojnie... walka dopiero sie zaczela, musisz chwilke poczekac aby zaatakowac kogos innego.")
b:linia("")
b:rozkaz("Gorzomowi", "inwentarz.")
b:linia("Trzymasz polyskujaca blekitna szable w prawej rece.")
b:linia("")
rowne(b.rozkazow, 3, "trzy rozkazy")
rowne(b.linii, 3, "trzy linie przejete")
rowne(b.rozkazy["wesprzyj"], 2, "histogram: wesprzyj dwa razy")
rowne(b.rozkazy["inwentarz"], 1, "histogram: inwentarz raz")

-- ===========================================================================
print("\n-- przebieg fragmentow z gry, w OBU kolejnosciach triggerow --")
-- ===========================================================================
--
-- Symulujemy to, co robi Mudlet: dla kazdej linii odpalaja sie oba nasze
-- triggery. Kolejnosc nie jest gwarantowana, wiec kazdy fragment lecimy dwa
-- razy i wynik musi byc ten sam.
--
-- 'kiedy' mowi, w ktorym momencie CUDZY trigger (np. lupu) pyta o teraz():
-- przed naszymi, miedzy nimi i po nich. Interesuje nas najgorszy przypadek,
-- czyli "przed" - wtedy nasz trigger odliczajacy jeszcze nie zdazyl zadzialac.

local function przebieg(wpisy, otwierajacaPierwsza)
  N.aktywna = N.bramka{}          -- swiezy stan na kazdy przebieg
  N.imie, N.imieOdmiana = "", ""
  local wynik = {}
  for i, w in ipairs(wpisy) do
    if w.echo then
      -- echo Mudleta nie przechodzi przez triggery - pomijamy, tak jak w grze
      wynik[i] = { pominieta = true }
    else
      local function otwierajaca()
        local imieForma, tresc = w.tekst:match(N.WZORZEC_LUA)
        if imieForma then N.rozkaz(imieForma, tresc) end
      end
      local przed = N.teraz()
      local srodek, po
      if otwierajacaPierwsza then
        otwierajaca(); srodek = N.teraz(); N.linia(w.tekst)
      else
        N.linia(w.tekst); srodek = N.teraz(); otwierajaca()
      end
      po = N.teraz()
      wynik[i] = { przed = przed, srodek = srodek, po = po }
    end
  end
  return wynik
end

local nazwyFragmentow = { "inwentarz", "pawez", "umiejetnosci", "stan",
                          "rozkaz-nie-doszedl", "walka-miedzy-echem", "znak-zachety" }

for _, nazwa in ipairs(nazwyFragmentow) do
  local wpisy = sekcje[nazwa]
  ok(wpisy ~= nil and #wpisy > 0, "fragment '" .. nazwa .. "' wczytany")
  if wpisy then
    local a = przebieg(wpisy, true)
    local b2 = przebieg(wpisy, false)

    -- 1. Ta sama odpowiedz niezaleznie od kolejnosci triggerow.
    local zgodna = true
    for i = 1, #wpisy do
      if not wpisy[i].echo
         and (a[i].przed ~= b2[i].przed or a[i].po ~= b2[i].po) then
        zgodna = false
        print("     ROZJAZD KOLEJNOSCI w " .. nazwa .. ", linia " .. i
              .. ": " .. wpisy[i].tekst:sub(1, 60))
      end
    end
    ok(zgodna, nazwa .. ": kolejnosc triggerow nie zmienia wyniku")

    -- 2. Flaga zgadza sie z oczekiwaniem zapisanym w materiale.
    --
    -- Sa DWIE linie, na ktorych flaga z zalozenia zmienia sie w trakcie, wiec
    -- sprawdzamy na nich tylko stan koncowy. Obie sa bezpieczne, bo zadna nie
    -- niesie lupu ani niczego, co ktorykolwiek modul chcialby zapisac:
    --   * linia rozkazu "Rozkazujesz ..." - przed naszym triggerem bramka jest
    --     jeszcze zamknieta, po nim otwarta,
    --   * linia pusta konczaca odpowiedz - przed naszym triggerem bramka jest
    --     jeszcze otwarta, po nim zamknieta.
    -- Dla KAZDEJ innej linii flaga musi byc taka sama przez cala linie, i to
    -- jest tu sprawdzane w obu punktach pomiaru (przed naszymi triggerami
    -- i po nich).
    local dobrze, zle = 0, 0
    local function zle_(i, co)
      zle = zle + 1
      print("     ZLE (" .. nazwa .. "), linia " .. i .. ": " .. co
            .. " dla: " .. string.format("%q", wpisy[i].tekst:sub(1, 70)))
    end
    for i = 1, #wpisy do
      local w = wpisy[i]
      if not w.echo then
        if w.tekst:match(N.WZORZEC_LUA) then
          if a[i].po == true then dobrze = dobrze + 1 else zle_(i, "rozkaz nie otworzyl bramki") end
        elseif w.tekst == "" then
          if a[i].po == false then dobrze = dobrze + 1 else zle_(i, "pusta linia nie zamknela bramki") end
        elseif a[i].przed ~= w.najemnik or a[i].po ~= w.najemnik then
          zle_(i, "oczekiwano najemnik=" .. tostring(w.najemnik)
                  .. ", bylo przed=" .. tostring(a[i].przed)
                  .. " po=" .. tostring(a[i].po))
        else
          dobrze = dobrze + 1
        end
      end
    end
    ok(zle == 0, nazwa .. ": " .. dobrze .. " linii przypisanych zgodnie z logiem")
  end
end

-- ===========================================================================
print("\n-- to, po co ta bramka w ogole powstala --")
-- ===========================================================================
-- Fragment 'pawez' to dowod rzeczowy: bez bramki pawez najemnika trafilaby
-- do bazy jako nasze wyposazenie, a "Dajesz ... Indrze" jako nasze oddanie.
przebieg(sekcje["pawez"], true)
local pawez = sekcje["pawez"]
local znalezione = 0
for i, w in ipairs(pawez) do
  if w.tekst:find("pawez", 1, true) then znalezione = znalezione + 1 end
end
ok(znalezione >= 3, "fragment 'pawez' zawiera trzy linie o pawezy")

N.aktywna = N.bramka{}
N.rozkaz("Gorzomowi", "inwentarz.")
ok(N.linia("Masz przy sobie plomienista kunsztowna zniszczona pawez."),
   "pawez Z INWENTARZA NAJEMNIKA jest oznaczona jako nie nasza")
rowne(N.imie, "Gorzom", "imie najemnika zapamietane w wl.najemnik.imie")
N.linia("")
ok(not N.linia("Odkladasz plomienista kunsztowna zniszczona pawez otoczona delikatna szara poswiata."),
   "ta sama pawez odlozona PRZEZ NAS jest juz nasza")

-- ===========================================================================
print("\n-- wl.najemnik.stan() dla komendy 'wl najemnik' --")
-- ===========================================================================
local s = N.stan()
rowne(s.imie, "Gorzom", "stan podaje imie")
rowne(s.otwarte, false, "stan podaje, ze okno zamkniete")
rowne(s.limit, 30, "stan podaje limit")
ok(type(s.rozkazy) == "table", "stan podaje histogram rozkazow")

-- Komenda musi byc zarejestrowana i opisana - inaczej nie trafi do spisu,
-- ktory wypisuje "indra-pomoc".
local wpis = nil
for _, k in ipairs(wl.komendy or {}) do
  if k.komenda == "wl najemnik" then wpis = k end
end
ok(wpis ~= nil, "komenda 'wl najemnik' zarejestrowana")
if wpis then
  ok(type(wpis.opis) == "string" and wpis.opis ~= "", "komenda ma opis")
  ok(not wpis.komenda:find("[<>]"), "opis komendy bez nawiasow ostrych (zjadlby je cecho)")
end
-- Komenda nie moze zajmowac slowa, ktore gracz wpisuje w grze albo przy
-- logowaniu - "indra" kiedys uniemozliwilo zalogowanie sie do Warlocka.
ok(wpis and wpis.komenda:sub(1, 3) == "wl ", "komenda ma bezpieczny przedrostek 'wl '")

-- Komenda musi dac sie WYWOLAC. Rysowanie ramek przez wl.widok potrafi padnac
-- na nil-u albo na zlej liczbie argumentow, a wtedy gracz zobaczylby w grze
-- surowy blad Lua zamiast tabelki. cecho zbieramy do bufora, zeby sprawdzic,
-- ze cokolwiek sie wypisalo.
local kodKomendy = zarejestrowaneAliasy["^wl najemnik$"]
ok(type(kodKomendy) == "function", "kod komendy dostepny przez zaslepke tempAlias")
if kodKomendy then
  local bufor = {}
  local staryCecho = cecho
  _G.cecho = function(t) bufor[#bufor + 1] = tostring(t) end
  local poszlo, err = pcall(kodKomendy)
  _G.cecho = staryCecho
  ok(poszlo, "komenda 'wl najemnik' wykonuje sie bez bledu" ..
             (poszlo and "" or (": " .. tostring(err))))
  ok(#bufor > 0, "komenda cos wypisuje (" .. #bufor .. " wywolan cecho)")
  local calosc = table.concat(bufor, "")
  ok(calosc:find("Gorzom", 1, true) ~= nil, "wypis zawiera imie najemnika")
end

-- ===========================================================================
print("\n-- imiona z linii gry (log 17.09.2026: nowy najemnik Brumb) --")
-- ===========================================================================
do
  local M = wl.najemnik
  local function imie(l) local i, skad = M.imieZLinii(l) return i, skad end
  local i, skad = imie("Wzywasz Brumba, placac 6 zlotych i 86 srebrnych monet.")
  ok(i == "Brumb" and skad == "wezwanie", "'Wzywasz Brumba, placac' -> Brumb (biernik bez -a)")
  i = imie("Wzywasz Gorzoma, placac 30 zlotych i 48 srebrnych monet.")
  rowne(i, "Gorzom", "'Wzywasz Gorzoma' -> Gorzom")
  i, skad = imie("Brumb dolacza do twojej druzyny.")
  ok(i == "Brumb" and skad == "druzyna", "'Brumb dolacza do twojej druzyny.' -> Brumb")
  i, skad = imie("Za toba przybywa Brumb.")
  ok(i == "Brumb" and skad == "towarzysz", "'Za toba przybywa Brumb.' -> Brumb")
  i, skad = imie("| Brumb  |  pryszczaty dlugobrody niziolek |     doswiadczony | magia powietrza |    0 pt,    6 zl, 86 sr,    0 md |")
  ok(i == "Brumb" and skad == "nalista", "wiersz tabeli 'nalista' -> Brumb")
  i = imie("| Gorzom |              opalony wysoki ork | wyspecjalizowany |   tarczownictwo |    0 pt,   30 zl, 48 sr,    0 md |")
  rowne(i, "Gorzom", "wiersz tabeli 'nalista' -> Gorzom")
  rowne(imie("| Imie   |                          Wyglad |    Doswiadczenie |   Specjalizacja |"), nil, "naglowek tabeli to nie imie")
  rowne(imie("Brumb wbiega lekko zdyszany."), nil, "'wbiega' nie uczy imienia")
  rowne(imie("Za toba przybywa Gorzom i Brumb."), nil, "dwa imiona naraz - nie zgadujemy")
  rowne(imie("Nie mozesz wezwac nikogo takiego."), nil, "odmowa wezwania to nie imie")

  ok(not M.czyZnany("Brumb"), "przed nauka: Brumb nieznany")
  ok(M.zapamietajZnanego("Brumb", "wezwanie"), "zapamietany: pierwszy raz -> true")
  ok(not M.zapamietajZnanego("Brumb", "druzyna"), "drugi raz -> false (bez dublowania)")
  ok(M.czyZnany("Brumb") and M.czyZnany("brumb"), "czyZnany: wielkosc liter bez znaczenia")
  ok(not M.czyZnany("Br"), "za krotkie imie nie jest znane")
  ok(not M.zapamietajZnanego("ab", "x"), "imie ponizej 3 liter odrzucone")

  -- przez trigger: prawdziwa linia z logu
  local kod
  for _, t in ipairs(zarejestrowane or {}) do
    if t.name == "najemnik-imiona" then kod = t.code end
  end
  if kod then
    _G.line = "Krynnn dolacza do twojej druzyny."
    kod()
    ok(M.czyZnany("Krynnn"), "trigger: 'Krynnn dolacza do twojej druzyny.' zapamietany")
  else
    ok(false, "trigger 'najemnik-imiona' zarejestrowany")
  end
end

-- ===========================================================================
print("")
if #failures > 0 then
  print("!!! NIEZALICZONE (" .. #failures .. "):")
  for _, f2 in ipairs(failures) do print("   - " .. f2) end
  os.exit(1)
end
print("WSZYSTKIE TESTY BRAMKI NAJEMNIKA ZALICZONE")
