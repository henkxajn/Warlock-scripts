-- Test klawisza kontekstowego (modules/podreczny.lua) na zaslepkach.
--
-- CO SPRAWDZA
--   1. wybor akcji z kontekstu (GMCP + linie gry), w kolejnosci priorytetow;
--   2. brame: seria bez wiedzy -> nauka czasownika po sukcesie -> nastepnym
--      razem jedna komenda; kierunek z komunikatu -> po otwarciu klawisz idzie;
--      drzwi z GMCP oznaczane jako otwarte po sukcesie (bez tego klawisz
--      otwieralby w kolko);
--   3. wode: "f" -> "Pijesz wode z misy." -> nauka zrodla + rozkaz dla
--      najemnika DOKLADNIE RAZ, i NIE z linii nalezacej do najemnika (petla);
--      buklak (z plecaka) nie jest zapamietywany dla lokacji;
--   4. balon vs zeppelin: "wejdz na" to, co przylecialo; odlot gasi kontekst;
--   5. zmiana lokacji (GMCP id) gasi brame/balon/picie;
--   6. wzorce triggerow na liniach z logu (przez zaslepke rex);
--   7. klawisz zarejestrowany jako ctrl+\ (92 / 67108864), komenda w spisie.
-- Linie z gry przepisane doslownie z logow 11-15.09.2026.

local BASE = "e:/programy/Warlock-scripts"
local failures = {}
local function ok(cond, msg)
  if not cond then failures[#failures + 1] = msg else print("  ok: " .. msg) end
end
local function rowne(a, b, msg)
  ok(a == b, msg .. "  (dostalem: " .. string.format("%q", tostring(a)) .. ")")
end

-- --- zaslepki ---------------------------------------------------------------
local wypisane = {}
function cecho(s) wypisane[#wypisane + 1] = tostring(s) end
function echo(s) wypisane[#wypisane + 1] = tostring(s) end
local wyslane = {}
function expandAlias(c) wyslane[#wyslane + 1] = tostring(c) end
function send(c) wyslane[#wyslane + 1] = tostring(c) end
local nid = 0
local function newId() nid = nid + 1 return nid end
for _, n in ipairs({ "tempRegexTrigger", "tempTrigger", "tempBeginOfLineTrigger",
                     "tempExactMatchTrigger", "tempComplexRegexTrigger", "tempTimer" }) do _G[n] = newId end
local aliasy = {}
function tempAlias(regex, kod) aliasy[regex] = kod return newId() end
local klawisze = {}
function tempKey(mod, code, fn) klawisze[#klawisze + 1] = { mod = mod, code = code, fn = fn } return newId() end
local handlery = {}
function registerAnonymousEventHandler(ev, fn) handlery[ev] = fn return newId() end
for _, n in ipairs({ "killTrigger", "killAlias", "killKey", "killTimer",
                     "killAnonymousEventHandler", "disableTrigger" }) do _G[n] = function() return true end end

assert(loadfile(BASE .. "/tools/tests/zaslepka_rex.lua"))()()
assert(loadfile(BASE .. "/tools/tests/zaslepka_db.lua"))()()

local wl = {}
_G.wl = wl
wl.base = BASE
wl.ids = { triggers = {}, aliases = {}, keys = {}, handlers = {}, timers = {} }
wl.stats = {}; wl.problems = {}; wl.loadId = 1
assert(loadfile(BASE .. "/modules/core.lua"))()(wl)
local zarejestrowane = {}
local prawdziwyTrigger = wl.trigger
wl.trigger = function(spec) zarejestrowane[#zarejestrowane + 1] = spec return prawdziwyTrigger(spec) end
assert(loadfile(BASE .. "/modules/wspolne/narzedzia.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wspolne/baza.lua"))()(wl)
assert(loadfile(BASE .. "/modules/wiedza/widok.lua"))()(wl)
assert(loadfile(BASE .. "/modules/najemnik.lua"))()(wl)
assert(loadfile(BASE .. "/modules/podreczny.lua"))()(wl)

local P = wl.podreczny
ok(P ~= nil, "modul wystawia wl.podreczny")

local function znajdz(nazwa)
  for _, t in ipairs(zarejestrowane) do if t.name == nazwa then return t end end
end
local function linia(tekst)
  -- podaje linie WSZYSTKIM zarejestrowanym triggerom, ktorych wzorzec pasuje
  -- (przez zaslepke rex) - jak Mudlet. Trigger najemnika tez, bo od niego
  -- zalezy bramka "to Gorzom pije".
  _G.line = tekst
  for _, t in ipairs(zarejestrowane) do
    for _, p in ipairs(t.patterns or {}) do
      if wl.pasuje("regex", p[2], tekst) == true then
        local m = rex_pcre.new(p[2]):match(tekst) or {}
        _G.matches = { tekst, unpack(m) }
        t.code()
        break
      end
    end
  end
end
local function ostatnie() return wyslane[#wyslane] end
local function wyczysc() wyslane = {} wypisane = {} end

-- ===========================================================================
print("\n-- rejestracja --")
-- ===========================================================================
ok(#klawisze == 1 and klawisze[1].code == 92 and klawisze[1].mod == 67108864,
   "klawisz zarejestrowany jako ctrl+\\ (92 / 67108864)")
ok(type(handlery["gmcp.Room.Glance"]) == "function", "nasluch na gmcp.Room.Glance")
ok(type(handlery["gmcp.Room.Info"]) == "function", "nasluch na gmcp.Room.Info")
ok(aliasy["^wl podreczny$"] ~= nil, "komenda 'wl podreczny' zarejestrowana")
for _, n in ipairs({ "podreczny-brama-zamknieta", "podreczny-brama-otworz", "podreczny-brama-dlon",
                     "podreczny-brama-stukanie", "podreczny-brama-lomot", "podreczny-brama-zostala-otwarta",
                     "podreczny-balon-laduje", "podreczny-balon-odlatuje", "podreczny-przylot",
                     "podreczny-balon-stoi", "podreczny-statek-przystan", "podreczny-statek-przybil",
                     "podreczny-picie" }) do
  ok(znajdz(n) ~= nil, "trigger " .. n)
end
ok(znajdz("podreczny-picie").obserwator ~= true, "trigger picia NIE jest obserwatorem (wysyla rozkaz)")
for _, t in ipairs(zarejestrowane) do
  if t.name and t.name:match("^podreczny") and t.name ~= "podreczny-picie" then
    ok(t.obserwator == true, t.name .. " jest obserwatorem")
  end
end

-- ===========================================================================
print("\n-- pusto: nic podrecznego --")
-- ===========================================================================
P.lokacjaZ({ id = "r1", nazwa = "Trakt.", wyjscia = { "polnoc", "poludnie" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "zwykla droga: brak akcji")
wyczysc()
P.nacisnij()
ok(#wyslane == 0, "klawisz w pustym miejscu nic nie wysyla")
ok(#wypisane > 0 and table.concat(wypisane):find("nic podrecznego", 1, true), "...i mowi, ze nie ma co robic")

-- ===========================================================================
print("\n-- brama z komunikatu gry: seria -> nauka -> jedna komenda -> przejscie --")
-- ===========================================================================
P.lokacjaZ({ id = "r2", nazwa = "Przed wieza.", wyjscia = { "wschod", "zachod" }, drzwi = {}, usluga = 0 })
linia("Brama prowadzaca na polnocny-wschod jest zamknieta.")
local a = P.akcja()
ok(a and a.co == "brama", "po 'jest zamknieta' akcja = brama")
rowne(a and a.kierunek, "polnocny-wschod", "kierunek z komunikatu")
ok(a and #a.komendy == #P.BRAMY, "lokacja nieznana -> seria wszystkich czasownikow (" .. (a and #a.komendy or 0) .. ")")
wyczysc()
P.nacisnij()
ok(ostatnie() and ostatnie():find("otworz brame", 1, true) and ostatnie():find("przyloz dlon do bramy", 1, true),
   "seria wyslana jednym ciagiem z ';'")
linia("Otwierasz brame prowadzaca na polnocny-wschod.")
rowne(P.znane("brama"), "otworz brame", "po sukcesie zapamietany czasownik dla lokacji r2")
a = P.akcja()
ok(a and a.co == "przejscie", "po otwarciu klawisz = przejscie")
rowne(a and a.komendy[1], "ne", "...w kierunku z komunikatu, skrotem gry")
wyczysc()
P.nacisnij()
rowne(ostatnie(), "ne", "klawisz idzie przez brame")
ok(P.akcja() == nil, "po przejsciu nic wiecej")

-- wracamy: ta sama lokacja, brama znowu zamknieta -> tylko nauczony czasownik
linia("Brama prowadzaca na polnocny-wschod jest zamknieta.")
a = P.akcja()
ok(a and #a.komendy == 1 and a.komendy[1] == "otworz brame", "nastepnym razem JEDNA komenda: otworz brame")

-- ===========================================================================
print("\n-- brama Ereboru: sukces innego czasownika, bez kierunku --")
-- ===========================================================================
P.lokacjaZ({ id = "erebor", nazwa = "U podnoza Samotnej Gory.", wyjscia = { "poludnie" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "sama nazwa lokacji nie robi bramy")
linia("Brama prowadzaca do wnetrza twierdzy jest zamknieta.")
a = P.akcja()
ok(a and a.co == "brama" and a.kierunek == nil, "'do wnetrza twierdzy' -> brama bez kierunku")
wyczysc(); P.nacisnij()
linia("Przykladasz dlon do kamiennej bramy, a chwile pozniej wrota Ereboru rozstepuja sie przed toba niemal bezszelestnie.")
rowne(P.znane("brama"), "przyloz dlon do bramy", "Erebor: nauczono 'przyloz dlon do bramy'")
ok(P.akcja() == nil, "bez kierunku nie ma przejscia do zaproponowania")
ok(P.znane("brama") ~= nil and pamiec == nil, "pamiec jest w bazie, nie w zmiennej testu")

-- ===========================================================================
print("\n-- brama z GMCP (drzwi zamkniete) - po sukcesie oznaczone jako otwarte --")
-- ===========================================================================
P.lokacjaZ({ id = "r3", nazwa = "Straznica.", wyjscia = { "poludnie" }, drzwi = { { "polnoc", 0 } }, usluga = 0 })
a = P.akcja()
ok(a and a.co == "brama" and a.kierunek == "polnoc", "zamkniete drzwi z GMCP -> brama na polnoc")
wyczysc(); P.nacisnij()
linia("Otwierasz brame prowadzaca na polnoc.")
a = P.akcja()
ok(a and a.co == "przejscie", "po otwarciu GMCP-drzwi klawisz proponuje przejscie, nie znowu otwieranie")
P.nacisnij()
ok(P.akcja() == nil, "...i po przejsciu drzwi z GMCP nie wracaja jako zamkniete")

-- ===========================================================================
print("\n-- stukanie: czasownik przyjety, otwarcie przychodzi pozniej --")
-- ===========================================================================
P.lokacjaZ({ id = "impur", nazwa = "Przed wioska Impur-kir.", wyjscia = { "polnoc", "zachod" }, drzwi = {}, usluga = 0 })
linia("Brama prowadzaca do wioski jest zamknieta.")
wyczysc(); P.nacisnij()
linia("Energicznie stukasz w brame.")
rowne(P.znane("brama"), "zastukaj w brame", "Impur-kir: nauczono 'zastukaj w brame' juz po przyjeciu stukania")
ok(P.akcja() and P.akcja().co == "brama", "brama nadal zamknieta - czekamy")
linia("Zgrzyty i trzaski zaklocily cisze panujaca w tym miejscu. Brama zostala otwarta.")
ok(P.stan.brama == nil, "'Brama zostala otwarta' gasi stan zamknietej bramy")

-- ===========================================================================
print("\n-- woda: f -> nauka zrodla -> rozkaz dla najemnika RAZ; nie z linii Gorzoma --")
-- ===========================================================================
P.lokacjaZ({ id = "plac", nazwa = "Plac przed srebrna brama palacu.", wyjscia = { "wschod", "zachod", "poludnie", "polnoc" }, drzwi = {}, usluga = 6 })
a = P.akcja()
ok(a and a.co == "woda", "usluga 6 (WATER) -> woda")
rowne(a and #a.komendy, 1, "zrodlo nieznane -> tylko 'f'")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "f", "klawisz wysyla f")
linia("Pijesz wode z misy.")
rowne(P.znane("woda"), "z misy", "zrodlo zapamietane dla lokacji")
rowne(ostatnie(), "narozkaz napij sie z misy", "po 'Pijesz wode z misy' rozkaz dla najemnika")
local ile = #wyslane
-- odpowiedz gry na rozkaz: linia najemnika w drugiej osobie
linia("Rozkazujesz Gorzomowi: napij sie z misy.")
linia("Pijesz wode z misy.")
rowne(#wyslane, ile, "'Pijesz' NALEZACE DO NAJEMNIKA nie wysyla nic (bramka najemnika - bez petli)")
linia("")
linia("Pijesz wode z misy.")
rowne(#wyslane, ile, "drugie wlasne 'Pijesz' po tym samym nacisnieciu tez nic (raz na nacisniecie)")

-- nastepne nacisniecie: zrodlo znane -> oba od razu
wyczysc(); P.nacisnij()
ok(ostatnie() == "f;narozkaz napij sie z misy", "zrodlo znane -> f i rozkaz w jednym  (" .. tostring(ostatnie()) .. ")")

-- studnia: inna forma komunikatu
P.lokacjaZ({ id = "studnia", nazwa = "Przy studni.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
a = P.akcja()
ok(a and a.co == "woda", "'Przy studni.' bez GMCP-uslugi -> woda z nazwy lokacji")
wyczysc(); P.nacisnij()
linia("Nachylasz sie i za pomoca liny wyciagasz ze studni wiadro z woda. Przykladasz je do ust i nasycasz swe pragnienie zimna woda.")
rowne(P.znane("woda"), "ze studni", "studnia -> 'ze studni'")
rowne(ostatnie(), "narozkaz napij sie ze studni", "rozkaz: napij sie ze studni")

-- zrodelko: przyimek "ZE" (log 16.09.2026, Lesne zrodelko - GMCP dalo
-- usluga = 6, klawisz wyslal "f", gra odpowiedziala "Pijesz wode ze zrodelka."
-- i na tym sie konczylo: wzorzec "(z .+)" nie lapal "ze", najemnik nigdy nie
-- dostal rozkazu, a "wl podreczny" pokazywalo "zrodlo nieznane")
P.lokacjaZ({ id = "$1$$pleg8zJVhK8sQ3QNTtGxk/", nazwa = "Lesne zrodelko.", wyjscia = { "poludniowy-wschod" }, drzwi = {}, usluga = 6 })
a = P.akcja()
ok(a and a.co == "woda" and a.zrodlo == nil, "zrodelko: woda z GMCP, zrodlo jeszcze nieznane")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "f", "zrodelko: klawisz wysyla f")
linia("Pijesz wode ze zrodelka.")
rowne(P.znane("woda"), "ze zrodelka", "zrodelko -> 'ze zrodelka' (przyimek 'ze')")
rowne(ostatnie(), "narozkaz napij sie ze zrodelka", "rozkaz: napij sie ze zrodelka")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "f;narozkaz napij sie ze zrodelka", "zrodelko drugi raz: oboje od razu")

-- studnia na placu w Impur-kir: trzecie brzmienie (log 2026-09-16#20-15-00,
-- fiz. 5641) - "Czerpiesz troche wody ze studni i zaspokajasz swoje pragnienie."
P.lokacjaZ({ id = "plac-impur", nazwa = "Na placu w Impur-kir.", wyjscia = { "polnoc", "wschod", "poludnie", "zachod" }, drzwi = {}, usluga = 6 })
wyczysc(); P.nacisnij()
rowne(ostatnie(), "f", "plac Impur-kir: klawisz wysyla f")
linia("Czerpiesz troche wody ze studni i zaspokajasz swoje pragnienie.")
rowne(P.znane("woda"), "ze studni", "'Czerpiesz troche wody ze studni' -> 'ze studni'")
rowne(ostatnie(), "narozkaz napij sie ze studni", "rozkaz po czerpaniu: napij sie ze studni")

-- oczko wodne w Jasnej dzungli (log 2026-09-26#20-35-49, fiz. 14714): czwarte
-- brzmienie i jedyne bez slowa "Pijesz" na poczatku. Klawisz mowil tam
-- "pijesz (f); najemnik, gdy poznam zrodlo" siedem razy pod rzad.
P.lokacjaZ({ id = "dzungla-1", nazwa = "Jasna dzungla.", wyjscia = { "wschod", "zachod", "polnoc", "poludnie" }, drzwi = {}, usluga = 6 })
wyczysc(); P.nacisnij()
rowne(ostatnie(), "f", "Jasna dzungla: klawisz wysyla f")
linia("Ostroznie schodzisz do oczka wodnego i pijesz wode o dziwnym smaku i zapachu, ale raczej nie jest ona trujaca.")
rowne(P.znane("woda"), "z oczka wodnego", "oczko wodne -> 'z oczka wodnego' (przyimek dorobiony)")
rowne(ostatnie(), "narozkaz napij sie z oczka wodnego", "rozkaz: napij sie z oczka wodnego")

-- druga lokacja o tej samej nazwie: woda jest pewna z GMCP, a zrodlo bierzemy
-- z sasiadki o tej samej nazwie - najemnik pije od pierwszego nacisniecia
P.lokacjaZ({ id = "dzungla-2", nazwa = "Jasna dzungla.", wyjscia = { "wschod", "polnoc" }, drzwi = {}, usluga = 6 })
a = P.akcja()
ok(a and a.co == "woda" and a.zrodlo == "z oczka wodnego" and a.zNazwy == true,
   "druga 'Jasna dzungla': zrodlo z lokacji o tej samej nazwie")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "f;narozkaz napij sie z oczka wodnego", "...i oboje pija od razu")

-- ale NAZWA nie robi wody tam, gdzie jej nie ma: "Trakt Krolewski" bez uslugi
P.lokacjaZ({ id = "trakt-bez-wody", nazwa = "Jasna dzungla.", wyjscia = { "wschod" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "ta sama nazwa, ale bez uslugi wody z GMCP = nie ma wody")

-- buklak jest w plecaku, nie w lokacji
P.lokacjaZ({ id = "las", nazwa = "Las.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 6 })
wyczysc(); P.nacisnij()
linia("Pijesz troche wody z niewielkiego buklaka.")
ok(P.znane("woda") == nil, "buklak nie jest zapamietywany jako zrodlo lokacji")
rowne(ostatnie(), "f", "...i nie rozkazuje najemnikowi pic z mojego buklaka")

-- ===========================================================================
print("\n-- balon / zeppelin --")
-- ===========================================================================
P.lokacjaZ({ id = "targ", nazwa = "Na targu.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
linia("Czerwony ogromny balon laduje nieopodal.")
a = P.akcja()
ok(a and a.co == "balon" and a.rodzaj == "balon", "balon wyladowal -> akcja balon")
wyczysc(); P.nacisnij()
ok(ostatnie() == "zz;wmzp;kup bilet;wejdz na balon;nawezwij;wmdp", "sekwencja z 'wejdz na balon'  (" .. tostring(ostatnie()) .. ")")
linia("Czerwony ogromny balon odlatuje.")
ok(P.akcja() == nil, "odlot gasi kontekst")
linia("Kolorowy zeppelin nadlatuje i zgrabnie laduje na ziemi.")
a = P.akcja()
ok(a and a.rodzaj == "zeppelin" and a.komendy[4] == "wejdz na zeppelin", "zeppelin -> 'wejdz na zeppelin'")
linia("Kolorowy zeppelin majestatycznie wzbija sie w powietrze.")
ok(P.akcja() == nil, "odlot zeppelina gasi kontekst")

-- ===========================================================================
print("\n-- przylot: wysiadka tylko na pokladzie --")
-- ===========================================================================
-- Po poprzednim bloku pamietamy jeszcze wsiadanie klawiszem (pojazd). Dwie
-- zmiany lokacji bez kosza = wysiedlismy recznie -> pamiec gasnie.
ok(P.stan.pojazd ~= nil, "po wsiadaniu klawiszem w poprzednim bloku pojazd jest pamietany")
P.lokacjaZ({ id = "gdzies1", nazwa = "Gondola.", wyjscia = {}, drzwi = {}, usluga = 0 })
ok(P.stan.pojazd ~= nil, "pierwsza zmiana lokacji (wsiadanie, nieznana nazwa) nie gasi pojazdu")
P.lokacjaZ({ id = "gdzies2", nazwa = "Laka.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
ok(P.stan.pojazd == nil, "druga zmiana lokacji (wysiadanie) gasi pojazd")
-- Na ziemi: kapitan krzyczy "Dolecielismy", bo balon przylecial DO NAS.
P.lokacjaZ({ id = "rozdroza", nazwa = "Rozdroza.", wyjscia = { "wschod" }, drzwi = {}, usluga = 0 })
linia("Jednooki niezrownowazony karzel krzyczy: Dolecielismy w okolice Pol Pelennoru i ogromnej cytadeli Minas-Tirith!")
ok(P.akcja() == nil, "'Dolecielismy' na ziemi (nie na pokladzie) nie robi wysiadki")

-- Wsiadamy klawiszem -> lokacja Kosz -> przylot -> klawisz = /y
linia("Czerwony ogromny balon laduje nieopodal.")
wyczysc(); P.nacisnij()
ok(P.stan.pojazd and P.stan.pojazd.rodzaj == "balon", "po wsiadaniu klawiszem pamietamy pojazd")
P.lokacjaZ({ id = "kosz", nazwa = "Kosz.", wyjscia = {}, drzwi = {}, usluga = 0 })
ok(P.stan.pojazd ~= nil, "lokacja 'Kosz.' nie gasi pojazdu")
ok(P.akcja() == nil, "w locie, przed przylotem, klawisz nie ma co robic")
linia("Kapitan opuszcza worki z piaskiem, unieruchamiajac balon.")
linia("Jednooki niezrownowazony karzel krzyczy: Dolecielismy do Orchii. Ziemie te sa mi obce, zatem czas wracac.")
a = P.akcja()
ok(a and a.co == "wysiadka", "po 'Dolecielismy' na pokladzie akcja = wysiadka")
rowne(a and a.komendy[1], "/y", "klawisz wysyla /y (alias gracza)")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "/y", "wyslane /y")
ok(P.stan.przylot == nil and P.stan.pojazd == nil, "po wysiadce przylot i pojazd wygaszone")
-- na ziemi po wysiadce
P.lokacjaZ({ id = "rozdroza", nazwa = "Rozdroza.", wyjscia = { "wschod" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "po wyjsciu nic (balon stoi, ale 'laduje' juz bylo przed lotem)")

-- Wsiedlismy RECZNIE (/t), ale lokacja to Kosz -> tez wysiadka
P.lokacjaZ({ id = "kosz2", nazwa = "Kosz.", wyjscia = {}, drzwi = {}, usluga = 0 })
linia("Jednooki niezrownowazony karzel krzyczy: Dolecielismy w okolice Pol Pelennoru i ogromnej cytadeli Minas-Tirith!")
ok(P.akcja() and P.akcja().co == "wysiadka", "w Koszu bez pamieci pojazdu 'Dolecielismy' tez = wysiadka")
-- wysiadamy recznie: zmiana lokacji gasi przylot
P.lokacjaZ({ id = "ziemia", nazwa = "Rozdroza.", wyjscia = { "wschod" }, drzwi = {}, usluga = 0 })
ok(P.stan.przylot == nil, "reczne wyjscie (nowa lokacja) gasi przylot")

-- ===========================================================================
print("\n-- statek: wsiadanie i schodzenie --")
-- ===========================================================================
-- Log 2026-09-26#20-35-49: trzy rejsy, za kazdym razem klawisz mowil "nic
-- podrecznego", a gracz robil wszystko z reki. Linie przepisane doslownie.
P.stan.pojazd, P.stan.przylot, P.stan.balon = nil, nil, nil
P.lokacjaZ({ id = "nabrzeze", nazwa = "Na nabrzezu portowym.", wyjscia = { "wschod", "poludniowy-zachod" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "pusta przystan: nic")
linia("Niewielki statek wplywa do przystani.")
a = P.akcja()
ok(a and a.co == "balon" and a.rodzaj == "statek", "statek wplynal -> akcja pojazdu")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "zz;wmzp;kup bilet;wejdz na statek;nawezwij;wmdp", "sekwencja z 'wejdz na statek' (nie 'wejdz na balon')")
ok(P.stan.pojazd and P.stan.pojazd.rodzaj == "statek", "po wsiadaniu klawiszem pamietamy statek")
P.lokacjaZ({ id = "poklad", nazwa = "Poklad.", wyjscia = {}, drzwi = {}, usluga = 0 })
ok(P.stan.pojazd ~= nil, "lokacja 'Poklad.' nie gasi pojazdu")
ok(P.naPokladzie(), "'Poklad.' to poklad")
rowne(P.pojazdTeraz(), "statek", "pojazd = statek")
ok(P.akcja() == nil, "w rejsie, przed przybiciem, klawisz nie ma co robic")
linia("Statek sunie szybko po wodzie.")
ok(P.akcja() == nil, "fale i kolysanie niczego nie wlaczaja")
linia("Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg.")
a = P.akcja()
ok(a and a.co == "wysiadka", "po wyrzuceniu kotwicy akcja = wysiadka")
rowne(a and a.komendy[1], "zejdz ze statku", "ze statku schodzi sie 'zejdz ze statku', nie /y")
wyczysc(); P.nacisnij()
rowne(ostatnie(), "zejdz ze statku", "wyslane 'zejdz ze statku'")
ok(P.stan.przylot == nil and P.stan.pojazd == nil, "po zejsciu przylot i pojazd wygaszone")

-- Wsiadl RECZNIE (tak bylo we wszystkich trzech rejsach) - poznajemy po nazwie lokacji.
P.lokacjaZ({ id = "poklad2", nazwa = "Poklad.", wyjscia = {}, drzwi = {}, usluga = 0 })
linia("Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg.")
a = P.akcja()
ok(a and a.co == "wysiadka" and a.komendy[1] == "zejdz ze statku", "na pokladzie bez pamieci pojazdu tez 'zejdz ze statku'")
-- ...a z kosza balonu nadal /y
P.lokacjaZ({ id = "kosz3", nazwa = "Kosz.", wyjscia = {}, drzwi = {}, usluga = 0 })
linia("Jednooki niezrownowazony karzel krzyczy: Dolecielismy do Orchii. Ziemie te sa mi obce, zatem czas wracac.")
a = P.akcja()
ok(a and a.co == "wysiadka" and a.komendy[1] == "/y", "z kosza balonu nadal /y")
P.stan.pojazd, P.stan.przylot, P.stan.balon = nil, nil, nil

-- statek stojacy przy pomoscie (opis lokacji)
P.lokacjaZ({ id = "przystan-wiez", nazwa = "Przystan na Wyspie Wiez.", wyjscia = { "polnocny-wschod" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "przed opisem: nic")
linia("Niewielki statek.")
a = P.akcja()
ok(a and a.co == "balon" and a.rodzaj == "statek", "'Niewielki statek.' w opisie -> akcja pojazdu")
ok(P.balonStoi("Stary ork zsiada z statku.") == nil, "'zsiada z statku' to nie statek w opisie")
ok(P.balonStoi("Niewielki statek wplywa do przystani.") == nil, "'wplywa do przystani' obsluguje osobny trigger")
ok(P.balonStoi("Przedziwny smukly okret.") == nil, "okret NIE jest pojazdem klawisza (nigdy na niego nie wchodzilismy)")
P.stan.balon = nil

-- ===========================================================================
print("\n-- priorytety i zmiana lokacji --")
-- ===========================================================================
P.lokacjaZ({ id = "brama-i-woda", nazwa = "Przy studni.", wyjscia = { "polnoc", "brama" }, drzwi = { { "brama", 0 } }, usluga = 6 })
a = P.akcja()
ok(a and a.co == "brama", "brama przed woda")
linia("Czerwony ogromny balon laduje nieopodal.")
ok(P.akcja().co == "brama", "brama przed balonem")
P.stan.brama = nil; P.stan.lokacja.drzwi = {}
ok(P.akcja().co == "balon", "balon przed woda")
P.balonOdlecial()
ok(P.akcja().co == "woda", "woda przed wyjsciem nazwanym")
P.stan.lokacja.usluga = 5
P.lokacjaZ({ id = "brama-i-woda", nazwa = "Rynek.", wyjscia = { "polnoc", "brama" }, drzwi = {}, usluga = 5 })
ok(P.akcja().co == "tablica" and P.akcja().komendy[1] == "przejrzyj", "usluga 5 -> przejrzyj")
P.lokacjaZ({ id = "brama-i-woda", nazwa = "Rynek.", wyjscia = { "polnoc", "kuznia" }, drzwi = {}, usluga = 0 })
ok(P.akcja().co == "wyjscie" and P.akcja().komendy[1] == "kuznia", "wyjscie nazwane 'kuznia'")

-- balon, ktory JUZ STOI w lokacji (log 17.09.2026, "Droga nieopodal gory" pod Ereborem)
P.lokacjaZ({ id = "erebor-balon", nazwa = "Droga nieopodal gory.", wyjscia = { "polnoc", "poludniowy-zachod" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "przed opisem: nic")
linia("Czerwony ogromny balon.")
ok(P.akcja() and P.akcja().co == "balon" and P.akcja().rodzaj == "balon", "'Czerwony ogromny balon.' w opisie lokacji -> akcja balon")
linia("Jednooki niezrownowazony karzel.")
ok(P.akcja().co == "balon", "pilot w opisie niczego nie psuje")
-- GMCP nowej lokacji moze przyjsc PO opisie - swiezy balon przezywa zmiane id
P.lokacjaZ({ id = "erebor-balon-2", nazwa = "Droga nieopodal gory.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
ok(P.akcja() and P.akcja().co == "balon", "zmiana lokacji tuz po opisie nie kasuje balonu (laska 2 s)")
P.stan.balon.czas = P.stan.balon.czas - P.BALON_LASKA_S - 1
P.lokacjaZ({ id = "dalej", nazwa = "Droga.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
ok(P.akcja() == nil, "starsza zmiana lokacji kasuje balon")
ok(P.balonStoi("Jednooki niezrownowazony karzel wsiada na balon.") == nil, "'wsiada na balon' to nie balon w opisie")
ok(P.balonStoi("Czerwony ogromny balon laduje nieopodal.") == nil, "'laduje' obsluguje osobny trigger")
ok(P.balonStoi("Kolorowy zeppelin.") ~= nil and P.stan.balon.rodzaj == "zeppelin", "'Kolorowy zeppelin.' -> zeppelin")
P.stan.balon = nil

-- kowal (usluga 2, wg mapper.lua paczki): oddaj, potem odbierz
P.lokacjaZ({ id = "kuznia1", nazwa = "Kuznia.", wyjscia = { "poludnie" }, drzwi = {}, usluga = 2 })
local a = P.akcja()
ok(a and a.co == "kowal" and a.komendy[1] == "wmzp" and a.komendy[2] == "napraw wszystkie zbroje"
   and a.komendy[3] == "naostrz wszystkie bronie" and a.komendy[4] == "wmdp",
   "usluga 2 -> monety z plecaka, napraw wszystkie zbroje, naostrz wszystkie bronie, monety do plecaka")
wyczysc()
P.nacisnij()
ok(wyslane[#wyslane] == "wmzp;napraw wszystkie zbroje;naostrz wszystkie bronie;wmdp",
   "klawisz u kowala wysyla caly ciag naraz (kowal kasuje przy oddaniu - 'Placisz' w tej samej odpowiedzi)")
a = P.akcja()
ok(a and a.co == "odbior" and a.komendy[1] == "odbierz zbroje" and a.komendy[2] == "odbierz bronie" and a.komendy[3] == "/dob",
   "drugie nacisniecie w tej samej kuzni -> odbierz zbroje i bronie, potem /dob (alias gracza)")
P.lokacjaZ({ id = "kuznia2", nazwa = "Inna kuznia.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 2 })
ok(P.akcja().co == "kowal", "w innej kuzni klawisz znow oddaje, nie odbiera")
P.lokacjaZ({ id = "kuznia1", nazwa = "Kuznia.", wyjscia = { "poludnie" }, drzwi = {}, usluga = 2 })
ok(P.akcja().co == "odbior", "powrot do pierwszej kuzni w oknie czasu -> odbior")
P.nacisnij()
ok(wyslane[#wyslane] == "odbierz zbroje;odbierz bronie;/dob", "odbior wyslany razem z /dob")
ok(P.akcja().co == "kowal", "po odbiorze klawisz znow oddaje")
P.stan.kowal = { czas = os.time() - P.KOWAL_ODBIOR_S - 1, idLokacji = "kuznia1" }
ok(P.akcja().co == "kowal", "stary odbior (po oknie) nie obowiazuje")
P.stan.kowal = nil

-- ===========================================================================
print("\n-- sklep / karczma: /tab (uzytkownik 20.09.2026) --")
-- ===========================================================================
-- Sklep z ekwipunkiem (log 18.09: /tab -> "Tabliczka ze wskazowkami dla
-- klientow." + "Oto przyklady tego, co mozesz tu uczynic: kup ..."), usluga 3
P.lokacjaZ({ id = "sklep1", nazwa = "Sklep z ekwipunkiem.", wyjscia = { "wyjscie" }, drzwi = {}, usluga = 3 })
a = P.akcja()
ok(a and a.co == "tabliczka" and #a.komendy == 1 and a.komendy[1] == "/tab", "usluga 3 (sklep) -> /tab (alias gracza)")
ok(a and a.opis:find("drugi raz: wyjscie", 1, true) ~= nil, "opis mowi, ze drugie nacisniecie to wyjscie")
wyczysc()
P.nacisnij()
ok(wyslane[#wyslane] == "/tab", "klawisz w sklepie wysyla /tab")
a = P.akcja()
ok(a and a.co == "wyjscie" and a.komendy[1] == "wyjscie", "drugie nacisniecie w tym samym sklepie -> wyjscie nazwane")
-- GMCP potrafi przyslac Glance tej samej lokacji jeszcze raz (np. po 'sp') - to nie jest nowa lokacja
P.lokacjaZ({ id = "sklep1", nazwa = "Sklep z ekwipunkiem.", wyjscia = { "wyjscie" }, drzwi = {}, usluga = 3 })
ok(P.akcja().co == "wyjscie", "ponowny Glance tej samej lokacji nie cofa do /tab")
P.nacisnij()
ok(wyslane[#wyslane] == "wyjscie", "...i klawisz wychodzi")
-- sklep bez wyjscia nazwanego: po /tab klawisz nie ma co robic (nie strzela /tab w kolko)
P.lokacjaZ({ id = "sklep-bez", nazwa = "Sklep wojskowy.", wyjscia = { "poludnie" }, drzwi = {}, usluga = 3 })
a = P.akcja()
ok(a and a.co == "tabliczka" and a.opis:find("drugi raz", 1, true) == nil, "bez wyjscia nazwanego opis nie obiecuje drugiego razu")
P.nacisnij()
ok(P.akcja() == nil, "po /tab bez wyjscia nazwanego klawisz milczy")
-- karczma (usluga 7 = ROOM_SERVICE_PUB)
P.lokacjaZ({ id = "karczma1", nazwa = "Karczma 'Pod Gora'.", wyjscia = { "wyjscie", "schody" }, drzwi = {}, usluga = 7 })
ok(P.akcja().co == "tabliczka", "usluga 7 (karczma) -> /tab")
P.nacisnij()
ok(wyslane[#wyslane] == "/tab" and P.akcja().co == "wyjscie", "w karczmie tak samo: /tab, potem wyjscie")
-- powrot do pierwszego sklepu = nowa lokacja -> znow /tab
P.lokacjaZ({ id = "sklep1", nazwa = "Sklep z ekwipunkiem.", wyjscia = { "wyjscie" }, drzwi = {}, usluga = 3 })
ok(P.akcja().co == "tabliczka", "powrot do sklepu (zmiana lokacji) -> znow /tab")
-- bez uslugi z GMCP: slowo w nazwie (z logow)
for _, nazwa in ipairs({ "Skup ziol.", "W sklepie.", "Gospoda Gornicza.", "Gospoda \"U Hassana\".", "Sklep 'Ostoja podroznych'." }) do
  P.lokacjaZ({ id = "n-" .. nazwa, nazwa = nazwa, wyjscia = { "wyjscie" }, drzwi = {}, usluga = 0 })
  ok(P.akcja().co == "tabliczka", "bez uslugi GMCP, nazwa '" .. nazwa .. "' -> /tab")
end
for _, nazwa in ipairs({ "Przed sklepami.", "Zachodnia czesc targowiska.", "Rynek.", "Przy karczmie." }) do
  P.lokacjaZ({ id = "n-" .. nazwa, nazwa = nazwa, wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
  ok(P.akcja() == nil, "nazwa '" .. nazwa .. "' to NIE sklep")
end
-- inna usluga z GMCP wygrywa z nazwa: kowal w "Sklepie kowalskim" to kowal, tablica to tablica
P.lokacjaZ({ id = "kuznia-sklep", nazwa = "Sklep kowalski.", wyjscia = { "wyjscie" }, drzwi = {}, usluga = 2 })
ok(P.akcja().co == "kowal", "usluga 2 w 'Sklepie kowalskim' -> kowal, nie /tab")
P.lokacjaZ({ id = "tablica-sklep", nazwa = "Sklep.", wyjscia = { "wyjscie" }, drzwi = {}, usluga = 5 })
ok(P.akcja().co == "tablica", "usluga 5 w 'Sklepie' -> przejrzyj tablice, nie /tab")
-- brama i balon nadal przed sklepem
P.lokacjaZ({ id = "sklep-brama", nazwa = "Sklep.", wyjscia = { "wyjscie" }, drzwi = { { "wyjscie", 0 } }, usluga = 3 })
ok(P.akcja().co == "brama", "zamkniete drzwi w sklepie -> najpierw otwieranie")
P.stan.lokacja.drzwi = {}
linia("Czerwony ogromny balon laduje nieopodal.")
ok(P.akcja().co == "balon", "balon przed sklepem")
P.balonOdlecial()
ok(P.akcja().co == "tabliczka", "bez balonu i drzwi -> /tab")
-- podpowiedz w sklepie sie pokazuje (w przeciwienstwie do samego wyjscia nazwanego)
wyczysc()
P.stan.ostatniaPodpowiedz = nil
P.odswiezPodpowiedz()
ok(table.concat(wypisane):find("/tab", 1, true) ~= nil, "podpowiedz w sklepie wymienia /tab")
ok(P.licznik.tabliczek == 3, "licznik sklepow: 3 nacisniecia z /tab (sklep1, sklep-bez, karczma1)  (" .. P.licznik.tabliczek .. ")")
P.stan.tabliczka = nil

-- zmiana lokacji gasi kontekst
linia("Brama prowadzaca na polnoc jest zamknieta.")
linia("Czerwony ogromny balon laduje nieopodal.")
P.lokacjaZ({ id = "inna", nazwa = "Droga.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 0 })
ok(P.stan.brama == nil and P.stan.balon == nil, "nowe id lokacji gasi brame i balon")
ok(P.akcja() == nil, "...i klawisz nie ma co robic")

-- podpowiedz: pokazuje sie przy zmianie kontekstu, nie dla wyjsc nazwanych
wyczysc()
P.stan.ostatniaPodpowiedz = nil
P.lokacjaZ({ id = "w1", nazwa = "Przy studni.", wyjscia = { "polnoc" }, drzwi = {}, usluga = 6 })
P.odswiezPodpowiedz()
ok(table.concat(wypisane):find("ctrl", 1, true) ~= nil, "podpowiedz przy wodzie")
wyczysc()
P.odswiezPodpowiedz()
ok(#wypisane == 0, "ta sama akcja drugi raz -> cicho")
wyczysc()
P.lokacjaZ({ id = "w2", nazwa = "Ulica.", wyjscia = { "polnoc", "sklep" }, drzwi = {}, usluga = 0 })
P.odswiezPodpowiedz()
ok(#wypisane == 0, "wyjscie nazwane nie robi podpowiedzi (szum w miastach)")

-- ===========================================================================
print("\n-- wzorce triggerow na liniach z logu --")
-- ===========================================================================
local function lapie(nazwa, tekst)
  local t = znajdz(nazwa)
  for _, p in ipairs(t.patterns) do
    local r = wl.pasuje("regex", p[2], tekst)
    if r == true then return true end
  end
  return false
end
ok(lapie("podreczny-brama-zamknieta", "Brama prowadzaca do wioski jest zamknieta."), "zamknieta 'do wioski'")
ok(lapie("podreczny-brama-zamknieta", "> Brama prowadzaca na poludnie jest zamknieta."), "zamknieta z promptem")
ok(not lapie("podreczny-brama-zamknieta", "Brama Ereboru."), "nazwa lokacji 'Brama Ereboru.' NIE jest komunikatem")
ok(lapie("podreczny-brama-otworz", "Otwierasz brame prowadzaca na polnocny-zachod."), "otwierasz brame")
ok(not lapie("podreczny-brama-otworz", "Otwierasz dlonie i slowami zaklecia przywolujesz na ich powierzchnie zlociste, lsniace symbole."),
   "'Otwierasz dlonie' (czar) NIE lapie")
ok(not lapie("podreczny-brama-otworz", "Otwierasz duza skrzynie."), "'Otwierasz duza skrzynie' NIE lapie")
ok(lapie("podreczny-balon-laduje", "Kolorowy zeppelin nadlatuje i zgrabnie laduje na ziemi."), "zeppelin nadlatuje")
ok(not lapie("podreczny-balon-laduje", "Balon wlatuje w chmure. Momentalnie przestajesz widziec cokolwiek i przemakasz do suchej nitki."),
   "'Balon wlatuje w chmure' NIE lapie")
ok(not lapie("podreczny-balon-laduje", "Czujesz jak silny podmuch wiatru uderza w balon. Wszystko zaczyna sie trzasc."),
   "'uderza w balon' NIE lapie")
ok(lapie("podreczny-statek-przystan", "Niewielki statek wplywa do przystani."), "statek wplywa do przystani")
ok(lapie("podreczny-statek-przystan", "Niezwykly statek wplywa do przystani."), "niezwykly statek tez")
ok(not lapie("podreczny-statek-przystan", "Statek sunie szybko po wodzie."), "'Statek sunie' NIE lapie")
ok(lapie("podreczny-statek-przybil", "Zaloga sprawnie wyrzuca kotwice i wysuwa trap na brzeg."), "kotwica i trap = przybilismy")
ok(not lapie("podreczny-statek-przybil", "Zaloga statku pracuje preznie i szybko."), "inne zdanie o zalodze NIE lapie")
ok(lapie("podreczny-balon-stoi", "Niewielki statek."), "statek w opisie lokacji")
ok(lapie("podreczny-balon-stoi", "Niezwykly statek."), "niezwykly statek w opisie lokacji")
ok(not lapie("podreczny-balon-stoi", "Stary ork zsiada z statku."), "'zsiada z statku' NIE lapie")
ok(lapie("podreczny-picie", "Pijesz wode z jeziorka."), "pijesz z jeziorka")
ok(lapie("podreczny-picie", "Pijesz wode ze zrodelka."), "pijesz ZE zrodelka (log 16.09)")
ok(lapie("podreczny-picie", "> Pijesz wode ze zrodelka."), "pijesz ze zrodelka z przyklejonym promptem")
ok(lapie("podreczny-picie", "Czerpiesz troche wody ze studni i zaspokajasz swoje pragnienie."), "czerpiesz ze studni (plac Impur-kir)")
ok(not lapie("podreczny-picie", "Czerpiesz troche wody ze studni, ale jest metna."), "inne zdanie o czerpaniu NIE lapie (nie zgadujemy brzmienia)")
ok(lapie("podreczny-picie", "Ostroznie schodzisz do oczka wodnego i pijesz wode o dziwnym smaku i zapachu, ale raczej nie jest ona trujaca."),
   "oczko wodne w Jasnej dzungli (log 26.09)")
ok(not lapie("podreczny-picie", "Ostroznie schodzisz do jaskini i rozgladasz sie."), "'schodzisz do' bez picia NIE lapie")
ok(lapie("podreczny-picie", "Pijesz troche wody z niewielkiego buklaka, oprozniajac go zupelnie."), "pijesz z buklaka (lapie, odsiew w kodzie)")
ok(not lapie("podreczny-picie", "Wypiles juz tak duzo, ze nie masz ochoty ani na krople wiecej!"), "'Wypiles juz' NIE lapie")
ok(not lapie("podreczny-picie", "Nie chce ci sie pic i jestes najedzony."), "'Nie chce ci sie pic' NIE lapie")
ok(lapie("podreczny-przylot", "Jednooki niezrownowazony karzel krzyczy: Dolecielismy do Orchii. Ziemie te sa mi obce, zatem czas wracac."), "przylot: Orchia")
ok(lapie("podreczny-przylot", "> Jednooki niezrownowazony karzel krzyczy: Dolecielismy w okolice Pol Pelennoru i ogromnej cytadeli Minas-Tirith!"), "przylot: Pelennor, z promptem")
ok(not lapie("podreczny-przylot", "Jednooki niezrownowazony karzel mowi: Za kilkanascie sekund wyruszamy w dalsza podroz."), "'wyruszamy' NIE lapie")
ok(not lapie("podreczny-przylot", "Mastah krzyczy: Do broni! Atakuja!! Oslaniac"), "inny krzyk NIE lapie")

-- ===========================================================================
print("\n-- komenda 'wl podreczny' --")
-- ===========================================================================
wyczysc()
local okk, err = pcall(aliasy["^wl podreczny$"])
ok(okk, "komenda wykonuje sie bez bledu  " .. tostring(err or ""))
ok(table.concat(wypisane):find("PODRECZNY", 1, true) ~= nil or table.concat(wypisane):find("P O D R E C Z N Y", 1, true) ~= nil,
   "wypis ma naglowek")

print("")
if #failures > 0 then
  print("BLEDY (" .. #failures .. "):")
  for _, f in ipairs(failures) do print("  ZLE: " .. f) end
  os.exit(1)
end
print("WSZYSTKIE TESTY PODRECZNEGO ZALICZONE")
