-- ---------------------------------------------------------------------------
-- modules/expowisko.lua - LAZIK PO EXPOWISKACH: chodzi i bije moby
-- (wl.expowisko). Tryb "exp" lazika: chodzenie zostaje w modules/lazik.lua,
-- tutaj jest tylko to, co sie robi W LOKACJI - walka.
--
-- PO CO. Uzytkownik (25.09.2026): "zrobmy dodatkowy modul w laziku, aby lazil
-- po expowiskach i expil, zabijajac NPC. 2 opcje: pierwsza ot tak, gdzie nie
-- uzywamy Gorzoma jako walczacego w pierwszej linii i zaslaniajacego, a druga
-- gdzie od razu na wejscie na lokacje wykonujemy komende, ktora kaze Gorzomowi
-- mnie zaslonic (ctrl+1). Jak zabijemy wszystkich wrogow na lokacji to idziemy
-- dalej." Oraz: "podzielmy to na domeny gry - na Orchii nie bije orkow, bo to
-- inne orki, sa dobre; orki bije w Srodziemiu".
--
-- TWOJA RUTYNA Z LOGOW (2026-09-17#11-46-46, linie 4425-5029) - modul robi
-- doslownie to samo:
--   n                                     <- ruch (to robi lazik)
--   Mur wschodni.
--   Sa tutaj trzy widoczne wyjscia: ...
--   Wytatuowany ..., przebiegly ... i czerwonooki mlody hobgoblin.
--   gzabij wszystkich                     <- 321 razy w 7 logach
--   Atakujesz wytatuowanego ..., ... i czerwonookiego mlodego hobgoblina.
--   przejdz za gorzoma                    <- 300 razy (ctrl+1)
--   Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.
--   Zabiles wytatuowanego doswiadczonego hobgoblina.
--   Koncentrujesz sie na walce z przebieglym chudym hobgoblinem.   <- gra SAMA
--   Gorzom zabil czerwonookiego wychudzonego hobgoblina.
--   ... Zabiles ostatniego ...
--   w                                     <- dalej
--
-- TRZY RZECZY, KTORE TO UPRASZCZAJA (zmierzone na 7 logach, 1074 zabicia)
--   1. "gzabij wszystkich" atakuje WSZYSTKICH naraz (470 razy "Atakujesz A, B,
--      C."), a po kazdym trupie gra SAMA bierze nastepnego celu ("Koncentrujesz
--      sie na walce z ..." 828 razy). Jedna komenda na lokacje, zero celowania.
--      Gdy juz walczysz, ta sama komenda daje tylko "Tak, tak." (29 razy).
--   2. Kto stoi w lokacji, mowi GMCP: gmcp.Objects.Nums / .Data (paczka
--      warlock_scripts, walka/walka.lua). Nie parsujemy linii "A, B i C." -
--      ta miesza moby z przedmiotami i trupami ("Kosc piekielnego ogara i dluga
--      ostra halabarda.") i liczy je slownie ("dwa wytatuowane chude hobgobliny").
--   3. "przejdz za najemnika" dziala BEZ IMIENIA (2 razy w logach, te same
--      odpowiedzi co "przejdz za gorzoma") - nie trzeba odmieniac Gorzom /
--      Grunlu / Brumb.
--
-- CZEGO MODUL NIE ROBI, SWIADOMIE
--   - nie zbiera lupu: robi to TWOJ trigger z profilu "kosztownosci"
--     (aktywny, na "Zabiles" i "<Imie> zabil": "wez kosztownosci z ciala;
--     wloz monety do plecaka;wloz symbole do plecaka;wez kosztownosci;/zsk" -
--     1084 razy w logach). Modul tylko CZEKA, az ta paczka komend ucichnie,
--     bo rytual pogrzebowy jest czynnoscia czasowa;
--   - nie rzuca lancy ani innych czarow (gra bije sama, runda po rundzie);
--   - nie oskorowuje (/low): Twoj rytual /zsk i tak rozpuszcza cialo;
--   - nie ucieka przy niskim zdrowiu - alarm i stop. Wejscie w nieznana
--     lokacje w trakcie walki bywa gorsze niz stanie w niej;
--   - nie wzywa nowego najemnika (kosztuje: "Wzywasz Gorzoma, placac
--     30 zlotych i 48 srebrnych monet.").
--
-- BEZPIECZENSTWO (bo bot bije, a nie zbiera kwiatki)
--   1. ZAMEK NA OBSZAR domyslnie wlaczony. Kazde expowisko to osobny obszar
--      w GMCP - zmierzone na Twojej bazie: "Gobory", "Trakt_Krolewski,
--      hobgobliny", "Dol-Guldur, Wieza", "Moria, Kopalnia03", "Gory,
--      Jaskinie_Goblinow". Bot nie wyjdzie z obszaru, w ktorym go puscisz.
--   2. BIALA LISTA GATUNKOW NA OBSZAR, zasiana z Twoich wlasnych zabic
--      (Database_wl_znaleziska.db, skad = walka / rozklad / cialo): gatunek
--      wchodzi na liste, gdy widziales tam co najmniej E.ust.okazy (3) ROZNYCH
--      okazow. Stad "na Orchii nie bijemy orkow" wychodzi samo - nigdy ich
--      tam nie zabijales, wiec nie ma ich na liscie. Gdzie nie masz historii,
--      modul NIE ATAKUJE i czeka na "lazik exp cele +gatunek".
--   3. NIGDY nie atakuje: siebie, druzyny, gracza, najemnika, wierzchowca,
--      ani gatunku z listy E.NIGDY (elf, czlowiek, krasnolud, straznik...).
--   4. Gracz w lokacji, boss w lokacji, atak kogos spoza listy celow,
--      "Wpadasz w panike!", panika albo ucieczka najemnika, zdrowie <= prog,
--      walka dluzsza niz E.ust.maks, cisza w trakcie walki - STOP z alarmem.
--   5. Nie zaczyna walki przy zdrowiu <= E.ust.hpWalka ani przy zmeczeniu
--      <= ustawienia lazika: czeka w miejscu, az sie wylizesz.
--
-- W grze: lazik exp, lazik exp start [kierunek], lazik exp stop (F9),
--         lazik exp tryb sam|zaslona, lazik exp cele [+/-gatunek],
--         lazik exp lecz [n], lazik exp wsparcie wl|wyl, lazik exp progi [...],
--         lazik exp odstep [min], lazik exp zasieg [n], lazik exp boss wl|wyl,
--         lazik exp maks [s], lazik exp mapa, wl exp, wl obiekty.
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.baza and wl.widok and wl.lazik and wl.zbrojownia and wl.lup,
       "expowisko wymaga wl.txt, wl.baza, wl.widok, wl.lazik, wl.zbrojownia i wl.lup")

local E = {}
wl.expowisko = E

local txt, W, L = wl.txt, wl.widok, wl.lazik
local T = W.tablica

-- ===========================================================================
-- Slowniki i stale
-- ===========================================================================

-- Komendy do gry. "gzabij wszystkich" i "przejdz za najemnika" sa komendami
-- SERWERA (w profilu Mudleta ich nie ma - ctrl+1 wpisuje tylko tekst).
E.KOMENDA_ATAKU   = "gzabij wszystkich"
E.KOMENDA_ZASLONY = "przejdz za najemnika"
E.KOMENDA_PRZODU  = "przejdz do przodu"
E.ALIAS_LECZ_NAJM = "/mlekn"        -- mwypowiedz leczenie ciezkich ran wskazujac najemnika
E.ALIAS_LECZ_MNIE = "/mlek"         -- ... wskazujac siebie
E.ALIAS_WSPARCIE  = "/nw"           -- narozkaz wesprzyj

-- entity_type z GMCP, ktore znacza "to nie mob do bicia" (paczka,
-- walka/manewry.lua: player == 1 or entity_type == "mercenary"/"servant"/"horse"
-- -> "PK jest obecnie wylaczone").
E.POMOCNICY = { mercenary = true, servant = true, horse = true }

-- Gatunki (ostatnie slowo nazwy, wl.lup.gatunek), ktorych modul NIE ATAKUJE
-- nigdy, nawet gdy siedza w bazie zabic. To istoty, ktore w Warlocku bywaja
-- graczami albo NPC-ami z zadaniami - jedna pomylka to straz na karku.
-- W Twojej bazie stoja np. "Bagna, MartweBagna -> elf 4, mezczyzn 3"
-- i "Morgul-Mirkwood -> mezczyzn 10": z ta lista te obszary zostaja puste.
E.NIGDY = {
  "elf", "czlowiek", "mezczyzn", "kobiet", "dziewk", "krasnolud", "karzel",
  "hobbit", "niziolek", "gnom", "straznik", "strazniczk", "gwardzist",
  "zolnierz", "kupiec", "karczmarz", "handlarz", "sklepikarz", "zebrak",
  "chlop", "wiesniak", "mieszczan", "uczen", "mistrz", "kaplank",
}

-- Nazwy, ktore na wszelki wypadek uznajemy za "to nie zywa istota".
-- Czy gra wsadza zwloki i przedmioty do gmcp.Objects, NIE WIEMY - paczka
-- uzywa tej tabeli wylacznie do walki, a jej okienko kondycji czyta v.hp+1
-- dla KAZDEGO obiektu (okno_kondycji.lua), wiec przedmiot bez kondycji
-- wywalilby je z bledem. Skoro Twoje okienko dziala, w Objects sa same
-- istoty - ale odsiew zostaje, a "wl obiekty" pokazuje surowa tabele.
E.NIE_ISTOTA = { "^cialo ", "^zwloki", "^resztki", "^szczatki", "^martw", "^trup" }

-- Skad w katalogu znalezisk (wl.zbrojownia) bierzemy "tu sie bijemy":
-- walka = linia walki z mobem, rozklad = cialo sie rozlozylo, cialo = lup.
E.SKAD_WALKA = { walka = true, rozklad = true, cialo = true, ["rozklad-pusty"] = true }

-- Czasy (sekundy). Wszystko sterowane odpowiedziami gry; timery to odstepy
-- i watchdogi. Tempo z logow: 23-140 s na moba (znaczniki czasu licznika
-- postepow), 5 mobow w lokacji = 2-10 minut. Dlatego cierpliwie.
E.ZASLONA_S     = 1.5    -- po "gzabij" tyle czekamy z komenda zaslony (zmiana szeregu to czynnosc czasowa)
E.ZASLONA_PONOW_S = 8    -- "Musisz sie skupic po ostatniej zmianie szeregow!" -> ponow po
E.PULS_S        = 3.0    -- co tyle sprawdzamy stan walki (GMCP, zdrowie, szereg)
E.CISZA_S       = 2.5    -- po ostatnim wrogu: tyle ciszy (Twoj trigger lupu + rytual pogrzebowy)
E.CISZA_MAKS_S  = 25.0   -- ale nie dluzej (rytual pogrzebowy trwa i odswieza cisze)
E.BEZRUCHU_S    = 45     -- zywy wrog, a w grze cisza przez tyle = cos nie tak
E.ZDROWIE_S     = 20     -- co tyle sprawdzamy, czy mozna juz zaczac walke
E.ATAK_PONOW_S  = 4.0    -- brak potwierdzenia "Atakujesz"/"Tak, tak" -> ponow
E.ATAK_PROB     = 3

-- ===========================================================================
-- Ustawienia (trwale) i stan
-- ===========================================================================

local ustawieniaDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
-- Biala lista: obszar + gatunek -> wolno (1/0). Zasiana z katalogu znalezisk,
-- poprawiana komenda "lazik exp cele +/-gatunek". Wpis z wolno = 0 wygrywa
-- z zasiewem - raz zabroniony gatunek nie wroci sam.
local celeDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "cele",
  pola = { obszar = "", gatunek = "", wolno = 1, skad = "", kiedy = wl.baza.CZAS },
  klucz = { "obszar", "gatunek" }, indeks = { "obszar" },
}
local lokacjeDb = wl.baza.otworz{
  nazwa = "wlexp", tabela = "lokacje",
  pola = { id = "", obszar = "", nazwa = "", walk = 0, zabic = 0, pusto = 0, mobow = 0, kiedy = 0 },
  klucz = { "id" }, indeks = { "obszar" },
}
E.celeDb, E.lokacjeDb = celeDb, lokacjeDb

E.DOMYSLNE = {
  tryb = "zaslona",     -- sam | zaslona  (dwie opcje z opisu uzytkownika)
  lecz = 7,             -- kondycja najemnika (0..13) <= tyle -> /mlekn ; 0 = wyl
  leczMnie = 0,         -- moja kondycja <= tyle -> /mlek ; 0 = wyl
  wsparcie = false,     -- po kazdym nowym celu /nw (narozkaz wesprzyj)
  hpWalka = 10,         -- nie zaczynaj walki przy kondycji <= tyle (0..13)
  hpStop = 5,           -- kondycja <= tyle -> alarm i stop (prog lazika)
  boss = true,          -- boss w lokacji -> stop
  okazy = 3,            -- tyle roznych okazow gatunku w obszarze -> wchodzi na biala liste
  odstep = 8,           -- minuty: po tylu wracamy do wyczyszczonej lokacji (respawn; 0 = jedno przejscie)
  zasieg = 0,           -- max krokow od startu (0 = bez limitu)
  obszar = true,        -- trzymaj sie obszaru startu
  maks = 600,           -- sekundy: dluzsza walka w jednej lokacji -> stop
}
E.ust = {}

local function odczytajUstawienia()
  for k, v in pairs(E.DOMYSLNE) do E.ust[k] = v end
  for _, w in ipairs(ustawieniaDb:wszystko()) do
    local d = E.DOMYSLNE[w.klucz]
    if d ~= nil then
      if type(d) == "boolean" then E.ust[w.klucz] = (w.wartosc == "1")
      elseif type(d) == "number" then E.ust[w.klucz] = tonumber(w.wartosc) or d
      else E.ust[w.klucz] = w.wartosc end
    end
  end
end

function E.ustaw(klucz, wartosc)
  E.ust[klucz] = wartosc
  local tekst
  if type(wartosc) == "boolean" then tekst = wartosc and "1" or "0" else tekst = tostring(wartosc) end
  ustawieniaDb:zapisz{ klucz = klucz, wartosc = tekst }
  E.odswiezTryb()
  E.zapomnijCache()
end

odczytajUstawienia()

local function nowaWalka()
  return { celow = 0, zywych = 0, zabitych = 0, uciekli = 0, nowych = 0,
           gzabij = 0, prob = 0, zaslon = 0, zaslonieta = false, leczen = 0,
           zaslonaWyslana = 0, od = 0, ostatniaLinia = 0, cel = "" }
end

local function nowyStan()
  return {
    aktywny = false,
    faza = "spoczynek",   -- spoczynek | rozpoznanie | atak | walka | po-walce | pauza
    walka = nowaWalka(),
    powod = "",
    od = nil,
    -- cooldowny modlitw (z logow: 1753 razy "Graam zezwoli ci ponownie...",
    -- 1838 razy "mozesz ponownie oddac sie naboznemu skupieniu")
    skupienie = true,
    modlitwa = true,
    ostatnieLeczenie = 0,
    zdarzenia = {},
  }
end
E.stan = nowyStan()
E.lokacje = {}        -- id -> wpis z lokacjeDb
E.licznik = { lokacji = 0, pustych = 0, walk = 0, zabic = 0, ucieczek = 0, nowych = 0,
              gzabij = 0, zaslon = 0, leczen = 0, rund = 0, stopow = 0, pominietych = 0 }

function E.teraz() return os.time() end     -- podmieniane w testach
local function teraz() return E.teraz() end

-- ===========================================================================
-- Wypisy
-- ===========================================================================

local function prefiks()
  return "\n" .. W.kb("ozdoba") .. "(exp)<reset> "
end
function E.info(tekst) cecho(prefiks() .. tekst .. "\n") end
function E.cicho(tekst) cecho(prefiks() .. W.kb("drugoplan") .. tekst .. "<reset>\n") end
function E.blad(tekst) cecho(prefiks() .. W.kb("zle") .. tekst .. "<reset>\n") end

function E.zdarzenie(tekst)
  local z = E.stan.zdarzenia
  z[#z + 1] = os.date("%H:%M:%S") .. " " .. tekst
  while #z > 20 do table.remove(z, 1) end
end

-- Alarm z ramka - tego nie wolno przegapic, nawet gdy patrzysz w inne okno.
function E.alarm(naglowek, linie)
  local k = W.kb
  cecho("\n" .. k("ozdoba") .. "  /\\/\\/\\  " .. k("tytul") .. naglowek .. "<reset>"
        .. k("ozdoba") .. "  /\\/\\/\\<reset>")
  for _, l in ipairs(linie or {}) do
    cecho("\n" .. k("uwaga") .. "        " .. l .. "<reset>")
  end
  cecho("\n")
end

-- ===========================================================================
-- Wysylanie i timery
-- ===========================================================================

function E.wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda)
  E.zdarzenie("-> " .. komenda)
  return true
end

-- Aliasy z TWOJEGO profilu (/mlekn, /nw) rozwijamy przez expandAlias - robia
-- wtedy dokladnie to, co wpisanie ich z reki, i zmieniaja sie razem z profilem.
function E.rozwin(alias)
  local f = rawget(_G, "expandAlias")
  if type(f) ~= "function" then return false end
  f(alias)
  E.zdarzenie("=> " .. alias)
  return true
end

-- Jeden timer na nazwe - taka sama dyscyplina jak w laziku (L.zaplanuj):
-- ponowne zaplanowanie ubija poprzedni, stary nigdy nie odpala, a ID
-- schodzi z wl.ids.timers, zeby lista nie rosla o wpis na kazdy puls.
-- WLASNY rejestr, nie lazika: lazik trzyma "krok"/"watchdog" na swoje fazy
-- i nie wolno mu ich podmieniac spod reki.
local timery = {}

local function zapomnijTimer(id)
  local lista = wl.ids and wl.ids.timers
  if not lista then return end
  for i = #lista, 1, -1 do
    if lista[i] == id then table.remove(lista, i); break end
  end
end

function E.skasuj(nazwa)
  local id = timery[nazwa]
  if id then
    pcall(killTimer, tostring(id))   -- killTimer chce ID jako STRING (CoreMudlet.lua 4.19.1)
    zapomnijTimer(id)
    timery[nazwa] = nil
  end
end

function E.zaplanuj(nazwa, sekundy, fn)
  E.skasuj(nazwa)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then fn(); return end
  local id
  id = t(sekundy, function()
    if timery[nazwa] ~= id then return end
    zapomnijTimer(id)
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end

function E.skasujWszystko()
  for nazwa in pairs(timery) do E.skasuj(nazwa) end
end

function E.timeryNazwy()
  local out = {}
  for n in pairs(timery) do out[#out + 1] = n end
  table.sort(out)
  return out
end

local function faza(f)
  E.stan.faza = f
end
E.faza = faza

-- ===========================================================================
-- Lokacje (trwale): ile razy tu bilismy, kiedy ostatnio wyczyszczone
-- ===========================================================================

function E.wczytajLokacje()
  E.lokacje = {}
  for _, w in ipairs(lokacjeDb:wszystko()) do
    if w.id and w.id ~= "" then
      E.lokacje[w.id] = { id = w.id, obszar = w.obszar or "", nazwa = w.nazwa or "",
                          walk = tonumber(w.walk) or 0, zabic = tonumber(w.zabic) or 0,
                          pusto = tonumber(w.pusto) or 0, mobow = tonumber(w.mobow) or 0,
                          kiedy = tonumber(w.kiedy) or 0 }
    end
  end
end

function E.lokacja(id)
  local w = E.lokacje[id]
  if not w then
    w = { id = id, obszar = "", nazwa = "", walk = 0, zabic = 0, pusto = 0, mobow = 0, kiedy = 0 }
    E.lokacje[id] = w
  end
  return w
end

function E.zapiszLokacje(id)
  local w = E.lokacje[id]
  if not w or id == "" then return false end
  lokacjeDb:zapisz{ id = w.id, obszar = w.obszar, nazwa = w.nazwa, walk = w.walk,
                    zabic = w.zabic, pusto = w.pusto, mobow = w.mobow, kiedy = w.kiedy }
  return true
end

-- ===========================================================================
-- Biala lista celow
-- ===========================================================================

-- Region = pierwszy czlon obszaru ("Moria, Kopalnia03" -> "Moria"). Nowa
-- kopalnia Morii dziedziczy liste Morii; nowy obszar bez historii - nie.
function E.region(obszar)
  local r = tostring(obszar or ""):match("^([^,]+)")
  return txt.clean(r or "")
end

function E.zakazany(gatunek)
  local g = txt.norm(gatunek or "")
  if g == "" then return true end
  for _, s in ipairs(E.NIGDY) do
    if g:find("^" .. s) then return true end
  end
  -- imiona najemnikow i towarzyszy (Gorzom, Grunlu) - katalog zdarza sie
  -- zapisac ich jako moba, zanim bramka najemnika zdazy sie nauczyc imienia
  -- ("Indra, v1 -> gorzom 1" w Twojej bazie)
  local M = rawget(wl, "najemnik")
  if M and M.czyZnany then
    local ok, znany = pcall(M.czyZnany, g)
    if ok and znany then return true end
  end
  return false
end

-- Ile ROZNYCH okazow danego gatunku widzialem w walce. Liczymy okazy
-- (distinct zrodlo), nie wiersze: jeden boss z pieciu rzeczy dalby 5 wierszy,
-- a to nadal jeden okaz (ta sama regula, co w zbrojowni: zb.progi.okazy).
--
-- `region = true` bierze WSZYSTKIE obszary, ktorych pierwszy czlon to `gdzie`.
-- Trzeba tak, bo w bazie nie ma wiersza o obszarze rownym samemu regionowi:
-- sa "Gory, Jaskinie_Goblinow", "Moria, Kopalnia03", a nie "Gory" czy "Moria".
-- Zapytanie o rownosc nigdy nic nie znajdowalo, wiec zapas "wez liste regionu"
-- byl martwy - i w jaskini goblinow lista celow wychodzila pusta, choc baza
-- miala tam 62 okazy goblina (blad z gry, 25.09.2026).
function E.okazyZHistorii(gdzie, region)
  local out = {}
  if gdzie == nil or gdzie == "" then return out end
  local zb = wl.zbrojownia
  if not (zb and zb.znaleziska) then return out end
  local ok, wiersze
  if region then
    ok, wiersze = pcall(zb.znaleziska.wszystko, zb.znaleziska)
  else
    ok, wiersze = pcall(zb.znaleziska.znajdz, zb.znaleziska, { obszar = gdzie })
  end
  if not ok or type(wiersze) ~= "table" then return out end
  local zbior = {}
  for _, z in ipairs(wiersze) do
    local g = txt.norm(z.gatunek or "")
    local tutaj = region and (E.region(z.obszar) == gdzie) or (z.obszar == gdzie)
    if g ~= "" and tutaj and E.SKAD_WALKA[z.skad] then
      zbior[g] = zbior[g] or {}
      zbior[g][txt.norm(z.zrodlo or "")] = true
    end
  end
  for g, okazy in pairs(zbior) do
    local n = 0
    for _ in pairs(okazy) do n = n + 1 end
    out[g] = n
  end
  return out
end

-- Wpisy z bazy dla obszaru: gatunek -> wolno (true/false).
local function wpisyBazy(obszar)
  local out = {}
  for _, w in ipairs(celeDb:znajdz{ obszar = obszar } or {}) do
    out[txt.norm(w.gatunek or "")] = (tonumber(w.wolno) or 0) == 1
  end
  return out
end

-- Cache: puls pyta o biala liste co E.PULS_S, a kazde pytanie to dwa
-- zapytania do bazy znalezisk (obszar + region). Kasuje go kazda zmiana
-- ustawien i kazde "cele +/-".
E.cache = { obszar = nil, lista = nil, skad = nil }

function E.zapomnijCache()
  E.cache = { obszar = nil, lista = nil, skad = nil }
end

-- Biala lista dla obszaru (domyslnie biezacego): gatunek -> true.
-- Zrodla, po kolei:
--   1. wpis w bazie dla TEGO obszaru (Twoje "+gatunek" / "-gatunek") - wygrywa;
--   2. historia zabic w TYM obszarze (>= E.ust.okazy roznych okazow);
--   3. historia zabic w REGIONIE (pierwszy czlon obszaru);
-- a na koncu odsiew E.NIGDY. Zwraca tez, skad lista sie wziela (do karty).
function E.bialaLista(obszar)
  obszar = obszar or L.stan.tutaj.obszar or ""
  if E.cache.obszar == obszar and E.cache.lista then return E.cache.lista, E.cache.skad end
  local zapis = wpisyBazy(obszar)
  local lista, skad = {}, {}
  for g, wolno in pairs(zapis) do
    if wolno then lista[g] = true; skad[g] = "Twoj wpis" end
  end
  local hist = E.okazyZHistorii(obszar)
  for g, n in pairs(hist) do
    if n >= E.ust.okazy and zapis[g] == nil then
      lista[g] = true; skad[g] = "historia: " .. n .. " okazow"
    end
  end
  local region = E.region(obszar)
  if region ~= "" and region ~= obszar then
    for g, n in pairs(E.okazyZHistorii(region, true)) do
      if n >= E.ust.okazy and zapis[g] == nil and not lista[g] then
        lista[g] = true; skad[g] = "region " .. region .. ": " .. n .. " okazow"
      end
    end
  end
  for g in pairs(lista) do
    if E.zakazany(g) then lista[g] = nil; skad[g] = nil end
  end
  E.cache = { obszar = obszar, lista = lista, skad = skad }
  return lista, skad
end

function E.dopusc(gatunek, wolno)
  local obszar = L.stan.tutaj.obszar or ""
  if obszar == "" then E.blad("nie wiem, w jakim obszarze jestem (brak GMCP)"); return false end
  local g = txt.norm(gatunek)
  if g == "" then return false end
  if wolno and E.zakazany(g) then
    E.blad("'" .. g .. "' jest na stalej liscie zakazanych (E.NIGDY) - tego nie dopuszczam")
    return false
  end
  celeDb:zapisz{ obszar = obszar, gatunek = g, wolno = wolno and 1 or 0, skad = "uzytkownik",
                 kiedy = wl.baza.teraz() }
  E.zapomnijCache()
  E.info((wolno and "dopuszczam " or "zabraniam ") .. g .. " w obszarze " .. obszar)
  return true
end

-- ===========================================================================
-- Obecni w lokacji (GMCP)
-- ===========================================================================

-- KTO JEST OBECNY MOWI WYLACZNIE gmcp.Objects.Nums. `gmcp.Objects.Data` to
-- PACZKA ZMIAN, nie stan lokacji - dowod z gry (25.09.2026, "wl obiekty"
-- w Wysokiej jaskini po walce):
--
--     Nums    495274, 495101      <- obecni: Gorzom i Indra
--     495274  Gorzom              <- w Data JEST
--                                 <- Indry (495101) w Data NIE MA
--
-- Pelna liste trzyma narastajaco PACZKA w `scripts.walka.objects`: jej
-- `process_objects` najpierw wyrzuca z tej tabeli wszystko, czego nie ma
-- w `nums`, a potem doklada do niej to, co przyszlo w `Data` (walka/walka.lua).
-- Dlatego czytamy tak:
--   obecnosc  <- Nums (gdy jest; inaczej klucze tego, co mamy),
--   dane      <- scripts.walka.objects, a gdy tam pusto - Data.
-- Czytanie samego `Data` pokazywalo losowy podzbior obecnych: raz pustke, raz
-- moby, ktore juz wyszly z lokacji. To byl blad, z ktorego "lazik exp" nie
-- atakowal (25.09.2026).
--
-- Pola (zrzut z gry potwierdzil wszystkie): desc, hp 0..13, enemy, team,
-- avatar, player, mercenary, entity_type ("living" / "player" / "mercenary"),
-- attack_num, team_rank, oraz dodane przez paczke symbol i hostile.
-- Zwraca liste (moze byc pusta) albo nil, gdy GMCP nic nie podal.
-- Drugi zwracany argument: ile id z Nums nie mialo nigdzie danych.
function E.obiekty()
  local g = rawget(_G, "gmcp")
  local O = g and g.Objects
  if type(O) ~= "table" then return nil end
  local delta = (type(O.Data) == "table") and O.Data or nil
  local sc = rawget(_G, "scripts")
  local zebrane = (type(sc) == "table" and type(sc.walka) == "table"
                   and type(sc.walka.objects) == "table") and sc.walka.objects or nil
  local nums = (type(O.Nums) == "table") and O.Nums or nil
  if not nums and not delta and not zebrane then return nil end

  -- Kim sie zajmujemy: Nums, a bez niego wszystkim, o czym cokolwiek wiemy.
  local kolejnosc, wZbiorze = {}, {}
  local function wezId(id)
    local klucz = tostring(id)
    if wZbiorze[klucz] then return end
    wZbiorze[klucz] = true
    kolejnosc[#kolejnosc + 1] = klucz
  end
  if nums then
    for _, id in ipairs(nums) do wezId(id) end
  else
    for id in pairs(zebrane or delta or {}) do wezId(id) end
    if zebrane and delta then for id in pairs(delta) do wezId(id) end end
  end

  local out, braki = {}, 0
  for _, klucz in ipairs(kolejnosc) do
    local v = (zebrane and zebrane[klucz]) or (delta and delta[klucz])
    if type(v) ~= "table" then
      braki = braki + 1
    else
      local o = {
        id = klucz,
        desc = txt.clean(tostring(v.desc or "")),
        hp = tonumber(v.hp),
        enemy = tonumber(v.enemy) or 0,
        team = tonumber(v.team) or 0,
        avatar = tonumber(v.avatar) or 0,
        player = tonumber(v.player) or 0,
        mercenary = tonumber(v.mercenary) or 0,
        szereg = tonumber(v.team_rank),
        atakuje = tostring(tonumber(v.attack_num) or 0),
        typ = txt.norm(tostring(v.entity_type or "")),
        symbol = v.symbol ~= nil and tostring(v.symbol) or nil,
      }
      o.gatunek = wl.lup.gatunek(o.desc)
      out[#out + 1] = o
    end
  end
  return out, braki
end

function E.nieIstota(o)
  if o.hp == nil then return true end
  local d = txt.norm(o.desc)
  for _, w in ipairs(E.NIE_ISTOTA) do
    if d:find(w) then return true end
  end
  return false
end

-- Moje imie: gmcp.Char.Vitals (self = 1) albo gmcp.Gmcp.Init, a w ostatniej
-- kolejnosci scripts.character_name paczki. Potrzebne jako zabezpieczenie:
-- gdyby serwer w jakiejs sytuacji nie oznaczyl mnie polem avatar, bramka
-- "w lokacji jest gracz" zatrzymywalaby bota na moj wlasny widok.
function E.mojeImie()
  local g = rawget(_G, "gmcp")
  local v = g and g.Char and g.Char.Vitals
  if type(v) == "table" and (v.self == 1 or v.self == true) and v.nazwa then return txt.norm(v.nazwa) end
  local i = g and g.Gmcp and g.Gmcp.Init
  if type(i) == "table" and i.nazwa then return txt.norm(i.nazwa) end
  local sc = rawget(_G, "scripts")
  if type(sc) == "table" and type(sc.character_name) == "string" then return txt.norm(sc.character_name) end
  return ""
end

-- entity_type ze zrzutu z gry (25.09.2026): "living" (mob), "player" (gracz),
-- "mercenary" (najemnik). Cokolwiek innego to dla nas "inne" - nie atakujemy
-- czegos, czego nie umiemy nazwac, a "wl obiekty" to pokaze.
E.TYP_MOBA = { living = true, [""] = true }

-- ja | druzyna | gracz | najemnik | sluga | cialo | inne | mob
function E.rola(o)
  if o.avatar == 1 then return "ja" end
  local ja = E.mojeImie()
  if ja ~= "" and txt.norm(o.desc) == ja then return "ja" end
  if o.team == 1 then return "druzyna" end
  if o.player == 1 then return "gracz" end
  if o.mercenary == 1 or o.typ == "mercenary" then return "najemnik" end
  if E.POMOCNICY[o.typ] then return "sluga" end
  if E.nieIstota(o) then return "cialo" end
  if not E.TYP_MOBA[o.typ] then return "inne" end
  return "mob"
end

-- Cel = mob z bialej listy obszaru. Tylko takie atakujemy sami.
function E.cele(lista)
  lista = lista or E.obiekty() or {}
  local wolno = E.bialaLista()
  local out = {}
  for _, o in ipairs(lista) do
    if E.rola(o) == "mob" and wolno[o.gatunek] then out[#out + 1] = o end
  end
  return out
end

-- Wrog = ktokolwiek, kto WALCZY z nami (ze mna albo z druzyna) - niezaleznie
-- od bialej listy. Po tym poznajemy "zaatakowala mnie straz". Bierzemy
-- attack_num (kogo bije), a nie samo enemy: z kodu paczki nie wynika, czy
-- enemy = 1 znaczy "wrogi z natury" czy "wlasnie walczy" - do potwierdzenia
-- przez "wl obiekty" w lokacji z mobem, ktory jeszcze nie zaatakowal.
function E.wrogowie(lista)
  lista = lista or E.obiekty() or {}
  local nasi = {}
  for _, o in ipairs(lista) do
    if o.avatar == 1 or o.team == 1 then nasi[o.id] = true end
  end
  local out = {}
  for _, o in ipairs(lista) do
    local r = E.rola(o)
    if (r == "mob" or r == "gracz" or r == "najemnik") and nasi[o.atakuje] then
      out[#out + 1] = o
    end
  end
  return out
end

function E.jaZListy(lista)
  for _, o in ipairs(lista or {}) do
    if o.avatar == 1 then return o end
  end
  return nil
end

function E.najemnikZListy(lista)
  for _, o in ipairs(lista or {}) do
    if o.team == 1 and o.avatar ~= 1 then return o end
  end
  return nil
end

function E.bossWLokacji(lista)
  local B = rawget(wl, "bossowie")
  if not (B and B.znajdz) then return nil end
  for _, o in ipairs(lista or {}) do
    if E.rola(o) == "mob" then
      local ok, wpis = pcall(B.znajdz, o.desc)
      if ok and wpis then return o.desc, wpis end
    end
  end
  return nil
end

-- ===========================================================================
-- Tryb dla lazika
-- ===========================================================================

E.trybLazika = {
  nazwa = "exp",
  ust = {},
  wLokacji   = function() return E.wLokacji() end,
  walka      = function(linia) return E.liniaWalki(linia) end,
  juzTu      = function(id, m) return E.juzTu(id, m) end,
  wyczerpane = function() return E.wyczerpane() end,
  pomin      = function() return E.pomin() end,
  stop       = function(powod) return E.poStopie(powod) end,
}

-- Nadpisania ustawien lazika na czas expienia. Teren WYLACZONY: expowiska to
-- obozy, mury, korytarze i jaskinie - dokladnie to, co filtr terenu lazika
-- zielarskiego odrzuca (L.NIE_TEREN ma "oboz", "mur ", "jaskin", "korytarz",
-- "ruin", "baszt", "wiez", "plac"). Zamiast terenu trzyma nas obszar.
-- Odstep lazika na 0: o powrotach decyduje E.juzTu (wlasne znaczniki).
function E.odswiezTryb()
  E.trybLazika.ust = {
    teren = false,
    obszar = E.ust.obszar,
    zasieg = E.ust.zasieg,
    odstep = 0,
    hp = E.ust.hpStop,
  }
end
E.odswiezTryb()

-- ===========================================================================
-- Maszyna walki
-- ===========================================================================

function E.juzTu(id, m)
  if E.ust.odstep <= 0 then return nil end
  local w = E.lokacje[id]
  if not w or w.kiedy == 0 then return nil end
  local minelo = teraz() - w.kiedy
  if minelo < E.ust.odstep * 60 then
    return "wyczyszczona " .. math.floor(minelo / 60) .. " min temu - pomijam"
  end
  return nil
end

local function opisListy(lista, ile)
  local nazwy = {}
  for _, o in ipairs(lista) do
    nazwy[#nazwy + 1] = o.desc
    if #nazwy >= (ile or 4) then break end
  end
  return table.concat(nazwy, ", ") .. (#lista > #nazwy and (" i " .. (#lista - #nazwy) .. " wiecej") or "")
end

-- Wywolywane przez lazika, gdy dotarl do lokacji (L.tryb.wLokacji).
function E.wLokacji()
  local S = E.stan
  if not S.aktywny then return end
  if not L.wolnoDzialac(E.wLokacji) then faza("pauza"); return end
  E.skasujWszystko()
  S.walka = nowaWalka()
  S.walka.od = teraz()
  S.walka.ostatniaLinia = teraz()
  faza("rozpoznanie")

  local T2 = L.stan.tutaj
  local w = E.lokacja(T2.id)
  w.obszar, w.nazwa = T2.obszar or "", T2.nazwa or ""

  local lista = E.obiekty()
  if lista == nil then
    return E.stopAlarm("brak gmcp.Objects - nie wiem, kto stoi w lokacji",
                       { "paczka warlock_scripts musi byc wlaczona (to ona dostarcza te tabele)",
                         "sprawdz komenda: wl obiekty" })
  end

  -- gracz w lokacji: staje. Nie chcemy ani PK, ani bicia mobow komus pod nosem.
  for _, o in ipairs(lista) do
    if E.rola(o) == "gracz" then
      return E.stopAlarm("w lokacji jest gracz: " .. o.desc, { "staje - zdecyduj sam" })
    end
  end

  if E.ust.boss then
    local nazwa = E.bossWLokacji(lista)
    if nazwa then
      return E.stopAlarm("BOSS w lokacji: " .. nazwa,
                         { "bossa nie bije automatem - 'bossowie " .. nazwa .. "' pokaze karte",
                           "gdy chcesz, wylacz strazy: lazik exp boss wyl" })
    end
  end

  local cele = E.cele(lista)
  local wrogowie = E.wrogowie(lista)
  w.mobow = #cele

  if #cele == 0 then
    if #wrogowie > 0 then
      local o = wrogowie[1]
      return E.stopAlarm("atakuje mnie " .. o.desc .. " - a nie ma go na liscie celow",
                         { "dopusc go:  lazik exp cele +" .. o.gatunek,
                           "albo uciekaj sam - modul nie ucieka" })
    end
    w.pusto = w.pusto + 1
    w.kiedy = teraz()
    E.zapiszLokacje(T2.id)
    E.licznik.pustych = E.licznik.pustych + 1
    local mobow, obcy = 0, nil
    for _, o in ipairs(lista) do
      if E.rola(o) == "mob" then mobow = mobow + 1; obcy = obcy or o end
    end
    local powod = "pusto - ide dalej"
    if mobow > 0 then
      powod = mobow .. " mobow, zaden nie jest na liscie celow (" .. obcy.gatunek
              .. ") - ide dalej;  lazik exp cele +" .. obcy.gatunek .. " dopuszcza"
    end
    return L.dalej(powod)
  end

  -- bramka zdrowia: w walce nie wchodzimy poobijani
  local hp = L.stan.witalne.hp
  if hp and hp <= E.ust.hpWalka then
    faza("pauza")
    if not S.pauzaOglaszana then
      S.pauzaOglaszana = true
      E.cicho("kondycja " .. hp .. "/13 (prog " .. E.ust.hpWalka .. ") - czekam, az sie wylizesz  ["
              .. opisListy(cele) .. "]")
    end
    E.zaplanuj("zdrowie", E.ZDROWIE_S, function() if E.stan.aktywny then E.wLokacji() end end)
    return
  end
  S.pauzaOglaszana = false

  if E.ust.tryb == "zaslona" and not E.najemnikZListy(lista) then
    E.info(W.kb("uwaga") .. "tryb zaslony, a najemnika przy mnie nie ma<reset> - bije sam. "
           .. "Wezwij go ('nawezwij') albo: lazik exp tryb sam")
  end

  S.pusteObroty = 0
  E.licznik.lokacji = E.licznik.lokacji + 1
  E.licznik.walk = E.licznik.walk + 1
  w.walk = w.walk + 1
  E.zapiszLokacje(T2.id)
  S.walka.celow = #cele
  S.walka.zywych = #cele
  E.zdarzenie("walka: " .. #cele .. " celow (" .. opisListy(cele, 3) .. ")")
  E.cicho(#cele .. (#cele == 1 and " cel: " or " celow: ") .. opisListy(cele, 4))
  return E.atak()
end

-- Jedna komenda na cala lokacje. Zaslona OSOBNO i chwile pozniej: zmiana
-- szeregu to czynnosc czasowa ("Zaczynasz zmieniac swoja pozycje w szeregu."),
-- a w logach robisz to dokladnie w tej kolejnosci.
function E.atak()
  local S = E.stan
  if not S.aktywny then return false end
  faza("atak")
  S.walka.gzabij = S.walka.gzabij + 1
  S.walka.prob = S.walka.prob + 1
  E.licznik.gzabij = E.licznik.gzabij + 1
  E.wyslij(E.KOMENDA_ATAKU)
  E.zaplanuj("atak", E.ATAK_PONOW_S, function()
    -- brak potwierdzenia ("Atakujesz ..." / "Tak, tak.") - ale najpierw GMCP:
    -- moby moga byc juz martwe (zginely, zanim potwierdzenie doszlo), a wtedy
    -- ponowny "gzabij wszystkich" leci w pusta lokacje
    if not E.stan.aktywny or E.stan.faza ~= "atak" then return end
    local lista = E.obiekty()
    if lista ~= nil and #E.cele(lista) == 0 and #E.wrogowie(lista) == 0 then
      faza("walka")
      return E.koniecWalki()
    end
    if E.stan.walka.prob >= E.ATAK_PROB then
      return E.stopAlarm("gra nie odpowiada na '" .. E.KOMENDA_ATAKU .. "' (" .. E.ATAK_PROB .. " proby)")
    end
    E.atak()
  end)
  if E.ust.tryb == "zaslona" then
    E.zaplanuj("zaslona", E.ZASLONA_S, function() E.zaslon() end)
  end
  return true
end

function E.zaslon()
  local S = E.stan
  if not S.aktywny then return false end
  if E.ust.tryb ~= "zaslona" then return false end
  S.walka.zaslon = S.walka.zaslon + 1
  S.walka.zaslonaWyslana = teraz()
  E.licznik.zaslon = E.licznik.zaslon + 1
  E.wyslij(E.KOMENDA_ZASLONY)
  return true
end

-- Atak przyjety: "Atakujesz A, B i C." albo "Tak, tak." (gdy juz walczysz).
function E.atakPrzyjety(wyliczenie)
  local S = E.stan
  if not S.aktywny then return false end
  E.skasuj("atak")
  S.walka.prob = 0
  if wyliczenie and wyliczenie ~= "" then
    local ile = #wl.lup.rozdziel(wyliczenie)
    if ile > 0 then
      S.walka.zywych = math.max(S.walka.zywych, ile)
      S.walka.celow = math.max(S.walka.celow, ile)
    end
  end
  if S.faza == "atak" then
    faza("walka")
    E.puls()
  end
  return true
end

-- Serce walki: co E.PULS_S patrzymy, co mowi GMCP. Wszystkie decyzje sa TU,
-- w jednym miejscu - triggery tylko notuja, ze cos sie stalo.
-- Przyspieszenie pulsu po zdarzeniu (trup, ucieczka, zmiana obiektow w GMCP).
-- OSOBNA nazwa timera, zeby NIE przestawiac zwyklego pulsu: gdyby zdarzenia
-- szly gestiej niz to opoznienie, ciagle przesuwany "puls" nigdy by nie
-- odpalil - a to on podejmuje wszystkie decyzje.
function E.pobudka(sekundy)
  if not E.stan.aktywny then return false end
  if E.stan.faza ~= "walka" then return false end
  E.zaplanuj("pobudka", sekundy or 0.7, function() E.puls() end)
  return true
end

function E.puls()
  local S = E.stan
  E.skasuj("pobudka")
  if not S.aktywny then return end
  if S.faza ~= "walka" then return end
  local lista = E.obiekty()
  if lista == nil then
    -- GMCP zamilklo w trakcie walki: jedziemy na licznikach z tekstu
    if S.walka.zywych <= 0 then return E.koniecWalki() end
  else
    local cele = E.cele(lista)
    local wrogowie = E.wrogowie(lista)
    S.walka.zywych = #cele
    if #cele == 0 and #wrogowie == 0 then return E.koniecWalki() end
    if #cele == 0 and #wrogowie > 0 then
      local o = wrogowie[1]
      return E.stopAlarm("walczy ze mna " .. o.desc .. " - nie ma go na liscie celow",
                         { "dopusc go:  lazik exp cele +" .. o.gatunek })
    end
    E.mozeLeczyc(lista)
    E.pilnujSzeregu(lista)
  end

  local hp = L.stan.witalne.hp
  if hp and E.ust.leczMnie > 0 and hp <= E.ust.leczMnie then
    E.lecz(E.ALIAS_LECZ_MNIE, "siebie")
  end

  if (teraz() - S.walka.od) > E.ust.maks then
    return E.stopAlarm("walka trwa " .. math.floor((teraz() - S.walka.od) / 60) .. " min",
                       { "zostalo " .. S.walka.zywych .. " celow - cos nie idzie" })
  end
  if (teraz() - S.walka.ostatniaLinia) > E.BEZRUCHU_S then
    return E.stopAlarm("cisza " .. E.BEZRUCHU_S .. " s, a wrog zyje",
                       { "moze stoi w innym szeregu albo nie da sie go trafic" })
  end
  E.zaplanuj("puls", E.PULS_S, E.puls)
end

function E.koniecWalki()
  local S = E.stan
  if not S.aktywny then return false end
  if S.faza == "po-walce" then return false end
  faza("po-walce")
  E.skasuj("puls"); E.skasuj("atak"); E.skasuj("zaslona")
  -- Twoj trigger "kosztownosci" wyslal po kazdym zabiciu piec komend, a rytual
  -- pogrzebowy (/zsk) jest czynnoscia czasowa - ruch w jej trakcie dostaje
  -- "W tej chwili wykonujesz inna czynnosc" i ginie. Czekamy na cisze.
  E.zaplanuj("cisza", E.CISZA_S, function() E.poCiszy() end)
  E.zaplanuj("ciszaMaks", E.CISZA_MAKS_S, function() E.poCiszy() end)
  return true
end

function E.poCiszy()
  local S = E.stan
  if not S.aktywny or S.faza ~= "po-walce" then return false end
  E.skasuj("cisza"); E.skasuj("ciszaMaks")
  local T2 = L.stan.tutaj
  local w = E.lokacja(T2.id)
  w.zabic = w.zabic + S.walka.zabitych
  w.kiedy = teraz()
  E.zapiszLokacje(T2.id)
  local czas = teraz() - S.walka.od
  local opis = string.format("czysto: zabitych %d%s w %d:%02d - ide dalej",
      S.walka.zabitych,
      S.walka.uciekli > 0 and (", ucieklo " .. S.walka.uciekli) or "",
      math.floor(czas / 60), czas % 60)
  faza("spoczynek")
  return L.dalej(opis)
end

-- Kazda linia z gry: w fazie "po-walce" odsuwa moment "ucichlo" (to samo,
-- co L.liniaGry robi dla lazika po znalezisku).
function E.liniaGry()
  local S = E.stan
  if not S.aktywny then return end
  if S.faza == "po-walce" then
    E.zaplanuj("cisza", E.CISZA_S, function() E.poCiszy() end)
  end
end

-- ---------------------------------------------------------------------------
-- Zdarzenia walki
-- ---------------------------------------------------------------------------

-- Linia walki od lazika (L.tryb.walka): "X atakuje cie!", "X przebija sie
-- przez twoja obrone!", "Koncentrujesz sie na walce z X.", "Wpadasz w panike!".
-- true = obsluzone (lazik NIE staje).
function E.liniaWalki(linia)
  local S = E.stan
  if not S.aktywny then return false end
  linia = txt.clean(linia or "")
  if linia:find("Wpadasz w panike", 1, true) then
    E.stopAlarm("PANIKA - gra wyrzuca Cie z lokacji",
                { "sprawdz, gdzie jestes ('lazik' pokaze), dolecz sie i 'lazik exp start'" })
    return true
  end
  S.walka.ostatniaLinia = teraz()
  return true
end

-- "Koncentrujesz sie na walce z X." - gra sama wzielo nastepny cel.
function E.nowyCel(kogo)
  local S = E.stan
  if not S.aktywny then return false end
  local M = rawget(wl, "najemnik")
  if M and M.teraz and M.teraz() then return false end   -- to najemnik, nie ja
  S.walka.cel = txt.clean(kogo or "")
  S.walka.ostatniaLinia = teraz()
  if E.ust.wsparcie then E.rozwin(E.ALIAS_WSPARCIE) end
  return true
end

function E.zabity(kogo, kto)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.zabitych = S.walka.zabitych + 1
  S.walka.zywych = math.max(0, S.walka.zywych - 1)
  S.walka.ostatniaLinia = teraz()
  E.licznik.zabic = E.licznik.zabic + 1
  E.zdarzenie("zabity " .. txt.clean(kogo or "") .. (kto and (" (" .. kto .. ")") or ""))
  -- decyzje podejmuje puls; tutaj tylko go przyspieszamy, zeby nie czekac
  -- pelnego odstepu na ostatnim trupie
  E.pobudka(0.7)
  return true
end

function E.uciekl(kogo)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.uciekli = S.walka.uciekli + 1
  S.walka.zywych = math.max(0, S.walka.zywych - 1)
  S.walka.ostatniaLinia = teraz()
  E.licznik.ucieczek = E.licznik.ucieczek + 1
  E.zdarzenie("uciekl " .. txt.clean(kogo or ""))
  E.pobudka(0.7)
  return true
end

-- "X przybywa z polnocy." - nowy mob w trakcie walki (35 razy w logach).
-- Jeden "gzabij wszystkich" wiecej; puls sprawdzi, czy w ogole jest na liscie.
function E.przybyl(kogo)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.nowych = S.walka.nowych + 1
  S.walka.ostatniaLinia = teraz()
  E.licznik.nowych = E.licznik.nowych + 1
  E.zdarzenie("przybyl " .. txt.clean(kogo or ""))
  if S.faza ~= "walka" and S.faza ~= "po-walce" then return false end
  -- wracamy do walki: moze to nowy cel
  E.zaplanuj("nowy", 1.5, function()
    if not E.stan.aktywny then return end
    local lista = E.obiekty()
    local cele = E.cele(lista)
    if #cele == 0 then
      E.pobudka(0.5)
      return
    end
    E.skasuj("cisza"); E.skasuj("ciszaMaks")
    E.stan.walka.zywych = #cele
    E.atak()
  end)
  return true
end

-- Panika albo ucieczka najemnika. W trybie zaslony to koniec zaslony -
-- gra przestawia Cie wtedy do pierwszego szeregu ("Przechodzisz do pierwszego
-- szeregu druzyny, bo z tylu nie ma miejsca.").
function E.najemnikPanikuje(imie, gdzie)
  if not E.stan.aktywny then return false end
  imie = txt.clean(imie or "")
  -- Moby maja przymiotniki ("Czerwonooki wychudzony hobgoblin"), najemnicy
  -- i towarzysze to jedno slowo z wielkiej litery (Gorzom, Grunlu, Brumb).
  if imie == "" or imie:find("%s") then return false end
  local M = rawget(wl, "najemnik")
  local nasz = false
  if M and M.czyZnany then
    local ok, znany = pcall(M.czyZnany, imie)
    nasz = (ok and znany) and true or false
  end
  if not nasz then return false end
  E.stan.walka.zaslonieta = false
  return E.stopAlarm((imie or "najemnik") .. " w panice"
                     .. (gdzie and (" ucieka na " .. gdzie) or ""),
                     { "w trybie zaslony to koniec zaslony - stoje",
                       "dolecz go, sprowadz z powrotem i 'lazik exp start'" })
end

-- ---------------------------------------------------------------------------
-- Szeregi (tryb zaslona)
-- ---------------------------------------------------------------------------

-- Odpowiedzi gry na "przejdz za najemnika" (liczby = wystapienia w 7 logach):
--   Zaczynasz zmieniac swoja pozycje w szeregu.                          296
--   Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.   221  OK
--   Alez Gorzom stoi przed toba...                                        70  juz OK
--   Przechodzisz do pierwszego szeregu druzyny, bo z tylu nie ma miejsca. 20  nie wyszlo
--   Musisz sie skupic po ostatniej zmianie szeregow!                      12  cooldown
--   Przejdz gdzie? Do przodu? Do tylu? Za kogo? Przed kogo?                8  BRAK NAJEMNIKA
function E.szeregZmieniony(ktory, zaKogo)
  local S = E.stan
  if not S.aktywny then return false end
  S.walka.ostatniaLinia = teraz()
  if ktory == "drugiego" or ktory == "trzeciego" then
    S.walka.zaslonieta = true
    E.zdarzenie("zaslona OK (" .. ktory .. " szereg" .. (zaKogo and (", za " .. zaKogo) or "") .. ")")
  else
    S.walka.zaslonieta = false
    E.zdarzenie("w pierwszym szeregu")
    if E.ust.tryb == "zaslona" and S.faza == "walka" then
      E.zaplanuj("zaslona", E.ZASLONA_PONOW_S, function() E.zaslon() end)
    end
  end
  return true
end

function E.zaslonaJuzJest()
  if not E.stan.aktywny then return false end
  E.stan.walka.zaslonieta = true
  E.stan.walka.ostatniaLinia = teraz()
  return true
end

function E.szeregCooldown()
  if not E.stan.aktywny then return false end
  if E.ust.tryb ~= "zaslona" then return false end
  E.zaplanuj("zaslona", E.ZASLONA_PONOW_S, function() E.zaslon() end)
  return true
end

-- "Przejdz gdzie? ..." / "Nie widzisz przy sobie nikogo takiego." to odpowiedzi
-- OGOLNE - gra mowi je tez na inne komendy. Reagujemy tylko, gdy to my przed
-- chwila wyslalismy komende zaslony.
function E.brakNajemnika()
  local S = E.stan
  if not S.aktywny then return false end
  local kiedy = S.walka.zaslonaWyslana or 0
  if kiedy == 0 or (teraz() - kiedy) > 5 then return false end
  E.skasuj("zaslona")
  S.walka.zaslonieta = false
  E.info(W.kb("uwaga") .. "gra nie wie, kogo mam sie chowac za - najemnika przy mnie nie ma<reset>. "
         .. "Bije sam (nawezwij go albo: lazik exp tryb sam)")
  return true
end

-- Puls: czy nadal jestem zasloniety. team_rank z GMCP (paczka: 0 = poza
-- druzyna, 10 = trzeci szereg, inaczej numer szeregu).
function E.pilnujSzeregu(lista)
  if E.ust.tryb ~= "zaslona" then return end
  local ja = E.jaZListy(lista)
  local najm = E.najemnikZListy(lista)
  if not ja or ja.szereg == nil or not najm then return end
  local szereg = (ja.szereg == 10) and 3 or ja.szereg
  if szereg and szereg >= 2 then
    E.stan.walka.zaslonieta = true
    return
  end
  if szereg == 1 and not timery["zaslona"] then
    E.stan.walka.zaslonieta = false
    E.zdarzenie("wypadlem do 1. szeregu - wracam za najemnika")
    E.zaslon()
  end
end

-- ---------------------------------------------------------------------------
-- Leczenie najemnika
-- ---------------------------------------------------------------------------

-- Dwa niezalezne cooldowny (z logow):
--   skupienie - "W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw,
--               ochlon." -> czekaj na "Czujesz, ze mozesz ponownie oddac sie
--               naboznemu skupieniu przed modlitwa." (1838 razy)
--   modlitwa  - "Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy."
--               -> czekaj na "Czujesz, ze Graam zezwoli ci ponownie odwolac
--               sie do modlitwy leczenie ciezkich ran." (1753 razy)
E.LECZ_ODSTEP_S = 6

function E.lecz(alias, kogo)
  local S = E.stan
  if not S.skupienie or not S.modlitwa then return false end
  if (teraz() - S.ostatnieLeczenie) < E.LECZ_ODSTEP_S then return false end
  S.ostatnieLeczenie = teraz()
  S.skupienie = false       -- rzucanie zajmuje skupienie; gra powie, kiedy wolne
  S.walka.leczen = S.walka.leczen + 1
  E.licznik.leczen = E.licznik.leczen + 1
  E.zdarzenie("lecze " .. (kogo or "?"))
  return E.rozwin(alias)
end

function E.mozeLeczyc(lista)
  if E.ust.lecz <= 0 then return false end
  local najm = E.najemnikZListy(lista)
  if not najm or najm.hp == nil then return false end
  if najm.hp > E.ust.lecz then return false end
  return E.lecz(E.ALIAS_LECZ_NAJM, "najemnika (" .. najm.hp .. "/13)")
end

function E.skupienieWolne(wolne)
  E.stan.skupienie = wolne and true or false
  return true
end

function E.modlitwaWolna(wolna)
  E.stan.modlitwa = wolna and true or false
  return true
end

-- ---------------------------------------------------------------------------
-- Koniec rundy, pomijanie, stop
-- ---------------------------------------------------------------------------

-- Lazik nie ma gdzie isc (wszystko w zasiegu obeszlismy). Przy odstepie > 0
-- zaczynamy NOWA runde - moby sie odradzaja (w logach 21 wejsc do "W obozie
-- goborow" i za kazdym razem piec nowych goborow).
-- Ile razy pod rzad "nic niezbadanego" nie ruszylo sprawy z miejsca. Zerowane
-- w E.wLokacji (czyli gdy cokolwiek sie stalo); po E.RUNDY_PUSTE stop, zeby
-- nie krecic w kolko co minute po lokacjach, do ktorych nie ma jak wejsc.
E.RUNDY_PUSTE = 30

function E.wyczerpane()
  local S = E.stan
  if not S.aktywny then return false end
  if E.ust.odstep <= 0 then return false end   -- jedno przejscie: niech lazik stanie
  S.pusteObroty = (S.pusteObroty or 0) + 1
  if S.pusteObroty > E.RUNDY_PUSTE then
    return E.stopAlarm("kreci sie w miejscu (" .. S.pusteObroty .. " razy nic do zrobienia)",
                       { "sprawdz 'lazik mapa' - moze wszystkie wyjscia sa zablokowane" })
  end
  local LS = L.stan
  local gotowe, czekaja = 0, 0
  for id in pairs(LS.odwiedzone) do
    local w = E.lokacje[id]
    if not w or w.kiedy == 0 or (teraz() - w.kiedy) >= E.ust.odstep * 60 then
      LS.odwiedzone[id] = nil
      gotowe = gotowe + 1
    else
      czekaja = czekaja + 1
    end
  end
  if gotowe == 0 then
    E.cicho("cale expowisko czyste (" .. czekaja .. " lokacji) - czekam na odrodzenie ("
            .. E.ust.odstep .. " min)")
    E.zaplanuj("runda", 60, function() if E.stan.aktywny then L.wybierz() end end)
    return true
  end
  E.licznik.rund = E.licznik.rund + 1
  E.info("runda " .. (E.licznik.rund + 1) .. " zaczyna sie: " .. gotowe .. " lokacji gotowych na nowo")
  E.zaplanuj("runda", 1, function() if E.stan.aktywny then L.wybierz() end end)
  return true
end

function E.pomin()
  local S = E.stan
  if not S.aktywny then return false end
  E.licznik.pominietych = E.licznik.pominietych + 1
  if S.faza == "walka" or S.faza == "atak" then
    E.info("jestem w walce - z niej nie wychodze; 'lazik stop' (F9) zatrzymuje")
    return false
  end
  E.skasujWszystko()
  local w = E.lokacja(L.stan.tutaj.id)
  w.kiedy = teraz()
  E.zapiszLokacje(L.stan.tutaj.id)
  faza("spoczynek")
  return L.dalej("pomijam (na Twoje zadanie)")
end

-- Stop z ramka. Lazik zatrzymuje sie sam (L.zatrzymaj wola nasz E.poStopie).
function E.stopAlarm(powod, linie)
  E.alarm("EXP STOP", { powod, unpack(linie or {}) })
  E.stan.powod = powod
  return L.zatrzymaj("exp: " .. powod)
end

-- Lazik sie zatrzymal (z dowolnego powodu) - sprzatamy swoje timery.
function E.poStopie(powod)
  E.skasujWszystko()
  E.stan.aktywny = false
  faza("spoczynek")
  if powod and powod ~= "" and not tostring(powod):find("^exp: ") then
    E.stan.powod = tostring(powod)
  end
  E.licznik.stopow = E.licznik.stopow + 1
  return true
end

-- ===========================================================================
-- Start / stop
-- ===========================================================================

function E.start(kierunek)
  local S = E.stan
  if L.stan.aktywny then
    E.blad("lazik juz chodzi (" .. L.stan.faza .. ") - 'lazik stop' (F9) zatrzymuje")
    return false
  end
  if not L.odczytajGmcp() or L.stan.tutaj.id == "" then
    E.blad("nie wiem, gdzie jestem - brak gmcp.Room.Info (paczka warlock_scripts). "
           .. "Ruszsie o krok i sprobuj znowu.")
    return false
  end
  if E.obiekty() == nil then
    E.blad("brak gmcp.Objects - nie umiem sprawdzic, kto stoi w lokacji. "
           .. "Wpisz 'wl obiekty', zeby zobaczyc, co podaje GMCP.")
    return false
  end
  local obszar = L.stan.tutaj.obszar or ""
  local lista, skad = E.bialaLista(obszar)
  local ile = 0
  for _ in pairs(lista) do ile = ile + 1 end
  if ile == 0 then
    E.blad("w obszarze '" .. (obszar ~= "" and obszar or "?") .. "' nie mam ani jednego dopuszczonego"
           .. " gatunku - nie wiem, co tu wolno bic.")
    E.info("kto tu stoi teraz i jak go dopuscic: wpisz 'lazik exp cele'")
    return false
  end
  E.odswiezTryb()
  E.skasujWszystko()
  S.aktywny = true
  S.powod = ""
  S.od = teraz()
  S.walka = nowaWalka()
  faza("rozpoznanie")
  E.licznik = { lokacji = 0, pustych = 0, walk = 0, zabic = 0, ucieczek = 0, nowych = 0,
                gzabij = 0, zaslon = 0, leczen = 0, rund = 0, stopow = 0, pominietych = 0 }
  local gatunki = {}
  for g in pairs(lista) do gatunki[#gatunki + 1] = g end
  table.sort(gatunki)
  E.info("start: " .. (L.stan.tutaj.nazwa ~= "" and L.stan.tutaj.nazwa or L.stan.tutaj.id)
         .. "  obszar " .. (obszar ~= "" and obszar or "?")
         .. "  [tryb " .. E.ust.tryb .. (E.ust.lecz > 0 and (", lecze najemnika od " .. E.ust.lecz .. "/13 w dol") or "")
         .. (E.ust.odstep > 0 and (", runda co " .. E.ust.odstep .. " min") or ", jedno przejscie") .. "]")
  E.cicho("bije: " .. table.concat(gatunki, ", "))
  if not L.start(kierunek, E.trybLazika) then
    S.aktywny = false
    faza("spoczynek")
    return false
  end
  return true
end

function E.stop()
  if not E.stan.aktywny then E.info("nie expie"); return false end
  return L.zatrzymaj("na Twoje zadanie", true)
end

-- ===========================================================================
-- Karty
-- ===========================================================================

local function hpTekst(o)
  if not o or o.hp == nil then return "?" end
  return o.hp .. "/13"
end

function E.pokaz()
  local S = E.stan
  local T2 = L.stan.tutaj
  T.naglowek("EXPOWISKO", S.aktywny and ("walczy: " .. S.faza)
             or ("stoi" .. (S.powod ~= "" and (": " .. W.skroc(S.powod, 40)) or "")))
  T.pusta()
  T.wiersz("tutaj", (T2.nazwa ~= "" and T2.nazwa or "(brak GMCP)")
           .. (T2.obszar ~= "" and ("   obszar: " .. T2.obszar) or ""))
  local lista = E.obiekty()
  if lista == nil then
    T.wiersz("obecni", "brak gmcp.Objects - wpisz 'wl obiekty'", W.KB.zle)
  else
    local cele = E.cele(lista)
    local wrogowie = E.wrogowie(lista)
    local najm = E.najemnikZListy(lista)
    local ja = E.jaZListy(lista)
    T.wiersz("cele tutaj", #cele == 0 and "-" or (#cele .. ": " .. opisListy(cele, 4)),
             #cele > 0 and W.KB.akcent or nil)
    T.wiersz("walczy ze mna", #wrogowie == 0 and "-" or (#wrogowie .. ": " .. opisListy(wrogowie, 3)))
    T.wiersz("ja", ja and (hpTekst(ja) .. "  szereg " .. tostring(ja.szereg or "?")) or "-")
    T.wiersz("najemnik", najm and (najm.desc .. "  " .. hpTekst(najm)
             .. "  szereg " .. tostring(najm.szereg or "?")) or "nie ma go przy mnie")
  end
  local w = E.lokacje[T2.id]
  if w then
    T.wiersz("ta lokacja", string.format("walk %d, zabitych %d, pusto %d razy%s",
             w.walk, w.zabic, w.pusto,
             w.kiedy > 0 and ("; czysta " .. math.floor((teraz() - w.kiedy) / 60) .. " min") or ""))
  end
  T.przegroda()
  local Lc = E.licznik
  T.wiersz("przebieg", string.format("lokacji %d (pustych %d), walk %d, zabic %d, ucieczek %d, rund %d",
           Lc.lokacji, Lc.pustych, Lc.walk, Lc.zabic, Lc.ucieczek, Lc.rund + 1))
  if S.od then T.wiersz("czas", math.floor((teraz() - S.od) / 60) .. " min") end
  if S.aktywny and (S.faza == "walka" or S.faza == "po-walce") then
    local b = S.walka
    T.wiersz("ta walka", string.format("celow %d, zywych %d, zabitych %d, uciekli %d%s",
             b.celow, b.zywych, b.zabitych, b.uciekli,
             E.ust.tryb == "zaslona" and (b.zaslonieta and ", zaslonieta" or ", BEZ ZASLONY") or ""))
  end
  T.przegroda()
  T.wiersz("tryb", E.ust.tryb == "zaslona"
           and ("zaslona - na wejsciu '" .. E.KOMENDA_ZASLONY .. "' (ctrl+1)")
           or "sam - bez chowania sie za najemnika")
  T.wiersz("leczenie", E.ust.lecz > 0 and ("najemnik " .. E.ust.lecz .. "/13 i mniej: " .. E.ALIAS_LECZ_NAJM) or "wyl")
  T.wiersz("wsparcie", E.ust.wsparcie and ("po kazdym celu " .. E.ALIAS_WSPARCIE) or "wyl")
  T.wiersz("progi", "walke zaczynam od " .. E.ust.hpWalka .. "/13; stop przy " .. E.ust.hpStop .. "/13"
           .. (E.ust.leczMnie > 0 and ("; lecze siebie przy " .. E.ust.leczMnie .. "/13") or ""))
  T.wiersz("runda", E.ust.odstep > 0 and ("powrot po " .. E.ust.odstep .. " min (respawn)") or "jedno przejscie")
  T.wiersz("granice", (E.ust.obszar and "tylko obszar startu" or "bez zamka na obszar")
           .. (E.ust.zasieg > 0 and ("; " .. E.ust.zasieg .. " krokow od startu") or "")
           .. (E.ust.boss and "; boss = stop" or "; bossow nie sprawdzam"))
  T.pusta()
  T.akapit("lazik exp start [kierunek];  lazik exp stop (F9);  lazik exp tryb sam|zaslona;  "
           .. "lazik exp cele [+gatunek|-gatunek];  lazik exp lecz [n];  lazik exp wsparcie wl|wyl;  "
           .. "lazik exp progi [walka] [stop];  lazik exp odstep [min];  lazik exp zasieg [n];  "
           .. "lazik exp boss wl|wyl;  lazik exp maks [s];  lazik exp mapa;  wl exp;  wl obiekty", 2)
  T.stopka()
end

function E.pokazCele()
  local obszar = L.stan.tutaj.obszar or ""
  local lista, skad = E.bialaLista(obszar)
  T.naglowek("CELE", obszar ~= "" and obszar or "(brak GMCP)")
  T.pusta()
  local gatunki = {}
  for g in pairs(lista) do gatunki[#gatunki + 1] = g end
  table.sort(gatunki)
  if #gatunki == 0 then
    T.srodkiem("nic tu nie wolno bic - nie mam historii z tego obszaru", nil, W.KB.uwaga)
  end
  for _, g in ipairs(gatunki) do
    T.wiersz(g, skad[g] or "", W.KB.dobrze)
  end
  -- co stoi w lokacji i nie jest dopuszczone
  local obecni = E.obiekty()
  if obecni then
    local obce = {}
    for _, o in ipairs(obecni) do
      if E.rola(o) == "mob" and not lista[o.gatunek] then
        obce[o.gatunek] = (obce[o.gatunek] or 0) + 1
      end
    end
    local nazwy = {}
    for g in pairs(obce) do nazwy[#nazwy + 1] = g end
    table.sort(nazwy)
    if #nazwy > 0 then
      T.przegroda()
      T.wiersz("tu stoi, a nie bije", table.concat(nazwy, ", "), W.KB.uwaga)
      for _, g in ipairs(nazwy) do
        T.wiersz("", (E.zakazany(g) and "ZAKAZANY na stale" or ("lazik exp cele +" .. g)),
                 E.zakazany(g) and W.KB.zle or W.KB.komenda)
      end
    end
  end
  T.pusta()
  T.akapit("Gatunek wchodzi na liste sam, gdy w TYM obszarze widzialem co najmniej "
           .. E.ust.okazy .. " roznych okazow (z Twojej bazy zabic). Dzieki temu orkow "
           .. "na Orchii nie bije - nigdy ich tam nie zabijales.", 2)
  T.akapit("lazik exp cele +gatunek - dopusc;  lazik exp cele -gatunek - zabron;  "
           .. "lazik exp okazy [n] - ile okazow wystarczy", 2)
  T.stopka()
end

function E.pokazMape()
  local lista = {}
  local obszar = L.stan.tutaj.obszar or ""
  for _, w in pairs(E.lokacje) do
    if obszar == "" or w.obszar == obszar or w.obszar == "" then lista[#lista + 1] = w end
  end
  table.sort(lista, function(a, b)
    if a.zabic ~= b.zabic then return a.zabic > b.zabic end
    return a.walk > b.walk
  end)
  T.naglowek("EXPOWISKO - MAPA", #lista .. " lokacji" .. (obszar ~= "" and (" w " .. obszar) or ""))
  T.pusta()
  if #lista == 0 then
    T.srodkiem("pusto - zapelnia sie, gdy lazik bije", nil, W.KB.drugoplan)
  end
  for i, w in ipairs(lista) do
    if i > 20 then T.srodkiem("... i " .. (#lista - 20) .. " innych", nil, W.KB.drugoplan); break end
    T.wiersz(W.skroc(w.nazwa ~= "" and w.nazwa or w.id, 16),
             string.format("zabic %d w %d walkach, pusto %d%s", w.zabic, w.walk, w.pusto,
             w.kiedy > 0 and ("; czysta " .. math.floor((teraz() - w.kiedy) / 60) .. " min") or ""),
             w.zabic > 0 and W.KB.dobrze or W.KB.drugoplan)
  end
  T.pusta()
  T.akapit("lazik exp odstep [min] - po ilu minutach wracac do wyczyszczonej lokacji", 2)
  T.stopka()
end

function E.diagnostyka()
  local S = E.stan
  W.naglowek("WL EXP", "diagnostyka expowiska")
  W.pusta()
  W.wiersz("aktywny", tostring(S.aktywny) .. "  faza " .. S.faza
           .. (S.powod ~= "" and ("  powod: " .. S.powod) or ""))
  W.wiersz("lazik", tostring(L.stan.aktywny) .. "  faza " .. L.stan.faza
           .. "  tryb " .. ((L.tryb and L.tryb.nazwa) or "ziola"))
  W.wiersz("obszar", (L.stan.tutaj.obszar ~= "" and L.stan.tutaj.obszar or "-"))
  local lista = E.obiekty()
  W.wiersz("gmcp.Objects", lista and (#lista .. " obiektow") or "BRAK", lista and nil or W.K.zle)
  if lista then
    for _, o in ipairs(lista) do
      W.wiersz("  " .. o.id, string.format("%s | %s | hp %s | szereg %s | bije %s | %s",
               W.skroc(o.desc, 34), E.rola(o), tostring(o.hp), tostring(o.szereg),
               o.atakuje, o.gatunek))
    end
  end
  local b = S.walka
  W.wiersz("ta walka", string.format("celow %d, zywych %d, zabitych %d, uciekli %d, nowych %d, gzabij %d, zaslon %d, leczen %d",
           b.celow, b.zywych, b.zabitych, b.uciekli, b.nowych, b.gzabij, b.zaslon, b.leczen))
  W.wiersz("zaslonieta", tostring(b.zaslonieta) .. "  cel: " .. (b.cel ~= "" and b.cel or "-"))
  W.wiersz("modlitwy", "skupienie " .. tostring(S.skupienie) .. ", leczenie " .. tostring(S.modlitwa))
  W.wiersz("timery", #E.timeryNazwy() > 0 and table.concat(E.timeryNazwy(), ", ") or "-")
  local Lc = E.licznik
  W.wiersz("liczniki", string.format("lok %d pust %d walk %d zab %d ucie %d nowe %d gzab %d zasl %d lecz %d rund %d stop %d",
           Lc.lokacji, Lc.pustych, Lc.walk, Lc.zabic, Lc.ucieczek, Lc.nowych, Lc.gzabij,
           Lc.zaslon, Lc.leczen, Lc.rund, Lc.stopow))
  W.wiersz("lokacje", (function() local n = 0; for _ in pairs(E.lokacje) do n = n + 1 end; return n end)() .. " w bazie")
  W.przegroda()
  local z = S.zdarzenia
  if #z == 0 then W.srodkiem("brak zdarzen", nil, W.K.drugoplan) end
  for i = math.max(1, #z - 11), #z do
    W.linia("  " .. W.k("drugoplan") .. z[i] .. "<reset>", 2 + W.dlugosc(z[i]))
  end
  W.stopka()
end

-- Surowe gmcp.Objects - krok zerowy: bez tego "lokacja czysta" jest zgadywaniem.
function E.pokazObiekty()
  local g = rawget(_G, "gmcp")
  local O = g and g.Objects
  W.naglowek("WL OBIEKTY", "surowe gmcp.Objects z paczki")
  W.pusta()
  if type(O) ~= "table" or type(O.Data) ~= "table" then
    W.srodkiem("gmcp.Objects.Data nie istnieje", nil, W.K.zle)
    W.akapit("Ta tabela przychodzi z serwera i obsluguje ja paczka warlock_scripts "
             .. "(gmcp/gmcp_Objects_Data.lua). Jesli jej nie ma: paczka wylaczona albo "
             .. "serwer nie wysyla Objects w tej sesji.", 2)
    W.stopka()
    return
  end
  local nums = {}
  for _, id in ipairs(type(O.Nums) == "table" and O.Nums or {}) do nums[#nums + 1] = tostring(id) end
  W.wiersz("Nums", #nums > 0 and table.concat(nums, ", ") or "-")
  W.przegroda()
  local ile = 0
  for id, v in pairs(O.Data) do
    ile = ile + 1
    W.wiersz(tostring(id), W.skroc(tostring(type(v) == "table" and v.desc or v), 60))
    if type(v) == "table" then
      local pola = {}
      for k in pairs(v) do pola[#pola + 1] = k end
      table.sort(pola)
      local czesci = {}
      for _, k in ipairs(pola) do
        if k ~= "desc" then czesci[#czesci + 1] = k .. "=" .. tostring(v[k]) end
      end
      W.akapit(table.concat(czesci, "  "), 4, W.K.drugoplan)
    end
  end
  if ile == 0 then W.srodkiem("Data puste", nil, W.K.drugoplan) end
  W.przegroda()
  local lista = E.obiekty() or {}
  W.wiersz("moj odsiew", #lista .. " obiektow")
  for _, o in ipairs(lista) do
    W.wiersz("  " .. E.rola(o), W.skroc(o.desc, 40) .. "   gatunek: " .. o.gatunek
             .. "   hp " .. tostring(o.hp) .. "   bije " .. o.atakuje)
  end
  W.pusta()
  W.akapit("Co tu sprawdzic: czy w Data siedza TYLKO zywe istoty (wejdz w lokacje "
           .. "z trupami i rzeczami na ziemi), jak nazywaja sie pola, czy team_rank "
           .. "pokazuje szereg i co znaczy enemy u moba, ktory jeszcze nie zaatakowal.", 2)
  W.stopka()
end

-- ===========================================================================
-- Komendy
-- ===========================================================================

local function wlwyl(arg)
  arg = txt.norm(arg or "")
  if arg == "wl" or arg == "tak" or arg == "on" then return true end
  if arg == "wyl" or arg == "nie" or arg == "off" then return false end
  return nil
end

function E.komenda(arg)
  arg = txt.clean(arg or "")
  local slowo, reszta = arg:match("^(%S+)%s*(.*)$")
  slowo = txt.norm(slowo or "")
  if slowo == "" or slowo == "status" then return E.pokaz() end
  if slowo == "start" or slowo == "idz" then return E.start(reszta) end
  if slowo == "stop" or slowo == "koniec" then return E.stop() end
  if slowo == "mapa" then return E.pokazMape() end
  if slowo == "cele" then
    if reszta == "" then return E.pokazCele() end
    local znak, gatunek = reszta:match("^([+-])%s*(.+)$")
    if not znak then
      E.blad("lazik exp cele +gatunek (dopusc) albo -gatunek (zabron); samo 'lazik exp cele' pokazuje liste")
      return
    end
    return E.dopusc(gatunek, znak == "+")
  end
  if slowo == "tryb" then
    local t = txt.norm(reszta)
    if t ~= "sam" and t ~= "zaslona" then
      E.blad("lazik exp tryb sam|zaslona  (sam = bije w pierwszej linii; zaslona = '"
             .. E.KOMENDA_ZASLONY .. "' na wejsciu)")
      return
    end
    E.ustaw("tryb", t)
    E.info("tryb: " .. t)
    return
  end
  if slowo == "lecz" then
    local n = tonumber(reszta)
    if not n then E.blad("lazik exp lecz [0..13]  (kondycja najemnika, przy ktorej rzucam "
                         .. E.ALIAS_LECZ_NAJM .. "; 0 = wylaczone)"); return end
    E.ustaw("lecz", math.max(0, math.min(13, math.floor(n))))
    E.info("lecze najemnika przy kondycji " .. E.ust.lecz .. "/13 i nizszej" .. (E.ust.lecz == 0 and " (wylaczone)" or ""))
    return
  end
  if slowo == "leczmnie" then
    local n = tonumber(reszta)
    if not n then E.blad("lazik exp leczmnie [0..13]  (0 = wylaczone)"); return end
    E.ustaw("leczMnie", math.max(0, math.min(13, math.floor(n))))
    E.info("lecze siebie przy kondycji " .. E.ust.leczMnie .. "/13 i nizszej" .. (E.ust.leczMnie == 0 and " (wylaczone)" or ""))
    return
  end
  if slowo == "wsparcie" or slowo == "boss" or slowo == "obszar" then
    local v = wlwyl(reszta)
    if v == nil then E.blad("lazik exp " .. slowo .. " wl|wyl"); return end
    E.ustaw(slowo, v)
    E.info(slowo .. ": " .. (v and "wl" or "wyl"))
    return
  end
  if slowo == "progi" then
    local a, b = reszta:match("^(%d+)%s+(%d+)$")
    if not a then E.blad("lazik exp progi [walka] [stop], np. lazik exp progi 10 5 "
                         .. "(walke zaczynam od 10/13, stop przy 5/13)"); return end
    E.ustaw("hpWalka", tonumber(a)); E.ustaw("hpStop", tonumber(b))
    E.info("progi: walke zaczynam od " .. a .. "/13, stop przy " .. b .. "/13")
    return
  end
  if slowo == "odstep" or slowo == "zasieg" or slowo == "maks" or slowo == "okazy" then
    local n = tonumber(reszta)
    if not n then E.blad("lazik exp " .. slowo .. " [liczba]"); return end
    E.ustaw(slowo, math.max(0, math.floor(n)))
    E.info(slowo .. ": " .. E.ust[slowo])
    return
  end
  E.blad("nie znam: lazik exp " .. arg .. "  -  'lazik exp' pokazuje karte i komendy")
end

wl.komenda{
  komenda = "wl exp", regex = "^wl exp$", sample = "wl exp", grupa = "diagnostyka",
  opis = "diagnostyka expowiska: faza walki, co GMCP mowi o obecnych, timery, liczniki",
  code = function() E.diagnostyka() end,
}
wl.komenda{
  komenda = "wl obiekty", regex = "^wl obiekty$", sample = "wl obiekty", grupa = "diagnostyka",
  opis = "SUROWE gmcp.Objects: kto stoi w lokacji wedlug serwera i jak to odsiewam (nic nie wysyla)",
  code = function() E.pokazObiekty() end,
}

-- Klawisz F10 = wlacz/wylacz expienie (F9 zostaje "stop" calego lazika).
-- F10 i F11 sa wolne: w profilu F1/F2 to pomoc paczki, F5/F6/F8 kondycja
-- i stan, F12 przerwanie speedwalka, F9 stop lazika.
local klawisz = {
  path = "/nowe/exp/klawisz", name = "exp F10 start-stop", active = true,
  keyCode = 0x01000030 + 9, keyModifier = 0,
  code = function()
    if E.stan.aktywny or L.stan.aktywny then E.stop() else E.start("") end
  end,
}
if wl.checkConflicts(klawisz) then wl.key(klawisz) end

-- ===========================================================================
-- Triggery
-- ===========================================================================
-- Wszystkie tylko CZYTAJA linie i notuja stan; komendy wysyla maszyna
-- (E.puls, E.atak, E.zaslon) ze swoich timerow. Dlatego obserwator = true:
-- stary zestaw ma na tych liniach swoje triggery (Twoj "kosztownosci" na
-- "Zabiles" zbiera lup, paczka liczy zgony i rysuje okienka) - i ma tak
-- zostac. Zaden z naszych triggerow nie wysyla nic do gry.

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- Potwierdzenie ataku. "Atakujesz A, B i C." (470) / "Tak, tak." (29).
trigger{
  path = "/nowe/exp/atak-przyjety", name = "exp-atak-przyjety", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Atakujesz ([^.]+)\\." },
    { "regex", "^[> ]*Tak, tak\\.$" },
    { "regex", "^[> ]*Tak, tak, robisz co mozesz\\.$" },
  },
  sample = "Atakujesz wytatuowanego doswiadczonego hobgoblina, przebieglego chudego hobgoblina i okrutnego dojrzalego hobgoblina.",
  code = function() E.atakPrzyjety(matches[2]) end,
}
-- Gra sama wziela nastepny cel po trupie (828 razy).
trigger{
  path = "/nowe/exp/nowy-cel", name = "exp-nowy-cel", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Koncentrujesz sie na walce z ([^.]+)\\." } },
  sample = "Koncentrujesz sie na walce z przebieglym chudym hobgoblinem.",
  code = function() E.nowyCel(matches[2]) end,
}
-- Zabicie: moje (825) i druzyny (250). Te same dwa wzorce, co podpowiedz
-- zbrojowni i dziennik bossow - wszystkie trzy tylko czytaja.
trigger{
  path = "/nowe/exp/zabity", name = "exp-zabity", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Zabiles ([^.]+)\\." } },
  sample = "Zabiles wytatuowanego doswiadczonego hobgoblina.",
  code = function() E.zabity(matches[2], "ja") end,
}
trigger{
  path = "/nowe/exp/zabity-druzyna", name = "exp-zabity-druzyna", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][a-z]+) zabil ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][a-z]+) zabila ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][a-z]+) zabilo ([^.]+)\\." },
  },
  sample = "Gorzom zabil czerwonookiego wychudzonego hobgoblina.",
  code = function() E.zabity(matches[3], matches[2]) end,
}
-- Mob zwial: "X uciekl ci." (134) / "X w panice wybiega na Y." (87, takze
-- o najemniku - dlatego rozdzielone).
trigger{
  path = "/nowe/exp/uciekl", name = "exp-uciekl", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([^.]+) uciekl ci\\." },
    { "regex", "^[> ]*([^.]+) uciekla ci\\." },
    { "regex", "^[> ]*([^.]+) ucieklo ci\\." },
  },
  sample = "Czerwonooki chudy hobgoblin uciekl ci.",
  code = function() E.uciekl(matches[2]) end,
}
trigger{
  path = "/nowe/exp/panika-ucieczka", name = "exp-panika-ucieczka", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][^.!]+) wpada w panike!$" },
    { "regex", "^[> ]*([A-Z][^.]+) w panice wybiega na ([^.]+)\\." },
  },
  sample = "Gorzom wpada w panike!",
  code = function()
    local kto, gdzie = matches[2], matches[3]
    -- E.najemnikPanikuje samo odsiewa moby (maja przymiotniki; najemnik to
    -- jedno slowo, ktore zna bramka najemnika)
    if E.najemnikPanikuje(kto, gdzie) then return end
    -- mob: "wpada w panike" to jeszcze nie ucieczka, dopiero "wybiega na X"
    if gdzie then E.uciekl(kto) else E.liniaWalki(rawget(_G, "line") or "") end
  end,
}
-- Nowy mob w lokacji w trakcie walki (35).
trigger{
  path = "/nowe/exp/przybyl", name = "exp-przybyl", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*([A-Z][^.]+) przybywa z ([^.]+)\\." },
    { "regex", "^[> ]*([A-Z][^.]+) przybywa ze ([^.]+)\\." },
  },
  sample = "Zdecydowany wyniosly hobgobor przybywa z polnocnego-wschodu.",
  code = function() E.przybyl(matches[2]) end,
}
-- Szeregi: odpowiedzi na "przejdz za najemnika".
trigger{
  path = "/nowe/exp/szereg", name = "exp-szereg", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Przechodzisz do (\\S+) szeregu druzyny, chowajac sie za ([^.]+)\\." },
    { "regex", "^[> ]*Przechodzisz do (\\S+) szeregu druzyny\\.$" },
    { "regex", "^[> ]*Przechodzisz do (\\S+) szeregu druzyny, bo z tylu nie ma miejsca\\.$" },
  },
  sample = "Przechodzisz do drugiego szeregu druzyny, chowajac sie za Gorzoma.",
  code = function() E.szeregZmieniony(txt.norm(matches[2]), matches[3]) end,
}
trigger{
  path = "/nowe/exp/zaslona-jest", name = "exp-zaslona-jest", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Alez ([^.]+) stoi przed toba\\.\\.\\." } },
  sample = "Alez Gorzom stoi przed toba...",
  code = function() E.zaslonaJuzJest() end,
}
trigger{
  path = "/nowe/exp/szereg-cooldown", name = "exp-szereg-cooldown", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Musisz sie skupic po ostatniej zmianie szeregow!$" } },
  sample = "Musisz sie skupic po ostatniej zmianie szeregow!",
  code = function() E.szeregCooldown() end,
}
trigger{
  path = "/nowe/exp/brak-najemnika", name = "exp-brak-najemnika", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Przejdz gdzie\\? Do przodu\\? Do tylu\\? Za kogo\\? Przed kogo\\?$" },
    { "regex", "^[> ]*Nie widzisz przy sobie nikogo takiego\\.$" },
  },
  sample = "Przejdz gdzie? Do przodu? Do tylu? Za kogo? Przed kogo?",
  code = function() E.brakNajemnika() end,
}
-- Cooldowny modlitw - do leczenia najemnika.
trigger{
  path = "/nowe/exp/modlitwa-wolna", name = "exp-modlitwa-wolna", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy (.+)\\.$" } },
  sample = "Czujesz, ze Graam zezwoli ci ponownie odwolac sie do modlitwy leczenie ciezkich ran.",
  code = function()
    if txt.norm(matches[2] or ""):find("leczenie", 1, true) then E.modlitwaWolna(true) end
  end,
}
trigger{
  path = "/nowe/exp/modlitwa-czekaj", name = "exp-modlitwa-czekaj", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy\\.$" } },
  sample = "Czujesz, ze Graam nie wyslucha jeszcze tej modlitwy.",
  code = function() E.modlitwaWolna(false) end,
}
trigger{
  path = "/nowe/exp/skupienie-wolne", name = "exp-skupienie-wolne", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa\\.$" },
    { "regex", "^[> ]*Twoj umysl osiagnal juz stan naboznego skupienia niezbednego do modlitwy\\.$" },
  },
  sample = "Czujesz, ze mozesz ponownie oddac sie naboznemu skupieniu przed modlitwa.",
  code = function() E.skupienieWolne(true) end,
}
trigger{
  path = "/nowe/exp/skupienie-czekaj", name = "exp-skupienie-czekaj", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon\\.$" } },
  sample = "W twym umysle pobrzmiewaja jeszcze slowa poprzednich modlitw, ochlon.",
  code = function() E.skupienieWolne(false) end,
}
-- Kazda linia: cisza po ostatnim trupie. "^" lapie wszystko - rejestrowane
-- wprost, jak podajnik blokow i licznik ciszy lazika.
wl.remember("triggers", tempRegexTrigger("^", function() E.liniaGry() end))

-- ===========================================================================
-- GMCP: kazda zmiana obiektow w lokacji przyspiesza decyzje
-- ===========================================================================

local rejestruj = rawget(_G, "registerAnonymousEventHandler")
if type(rejestruj) == "function" then
  wl.remember("handlers", rejestruj("gmcp.Objects.Data", function()
    local S = E.stan
    if not S.aktywny then return end
    S.walka.ostatniaLinia = teraz()
    E.pobudka(0.6)
  end))
end

-- ===========================================================================
-- Start modulu
-- ===========================================================================

E.wczytajLokacje()

end
