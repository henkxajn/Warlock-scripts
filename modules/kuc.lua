-- ---------------------------------------------------------------------------
-- modules/kuc.lua - KUC I WOZ: oglowie, wodze, prowadzenie i zaprzeganie
-- jedna komenda.
--
-- PO CO
--   Prosba 07.10.2026: "zrob mi jakis sposob na automatyzacje zakladania
--   wodzy, oglowia, przyczepiania kuca, zaprzegania itd." Tego ranka (log
--   2026-10-07#08-30-24, stajnia i warsztat powozniczy w Ereborze) dzialajacej
--   kolejnosci szukales na probe: kilkanascie "Zaloz co?" i "Erm... Slucham?",
--   zanim gra przyjela pierwsza komende. Ten modul pamieta, co dziala.
--
-- KOMENDY GRY
--   Log nie ma echa Twoich komend, wiec ich brzmienie jest odtworzone ze
--   skladni, ktora podaje sama gra: pomoc "kpomoc" ("kzaczep <worek>
--   <koniowi>", "kuspokuj <konia>") i odpowiedzi na niepelna komende
--   ("Zaloz co komu?", "Przyczep co komu?", "Chwyc kogo?", "Zaprzegnij konia
--   do wozu?"). Odpowiedzi na udana komende - doslownie z logu:
--
--   kzaloz oglowie kucowi    Zakladasz skorzane oglowie wlochatemu krepemu kucowi.
--   kprzyczep wodze kucowi   Przyczepiasz rzemienne dlugie wodze wlochatemu krepemu
--                            kucowi do skorzanego oglowia.
--   kchwyc kuca              Chwytasz wlochatego krepego kuca za rzemienne dlugie
--                            wodze.   (potem po kazdym kroku: "Wlochaty krepy kuc
--                            przybywa za toba.")
--   kpusc kuca               Puszczasz wlochatego krepego kuca.
--   zaprzegnij kuca do wozu  Zaprzegasz wlochatego krepego kuca do prostego
--                            drewnianego wozu.
--                            Prowadzonego kuca gra nie zaprzegnie: "Ten kon jest
--                            przez kogos prowadzony." - najpierw kpusc.
--   wejdz na woz             Wchodzisz na prosty drewniany woz.      (Twoj /ww)
--   zejdz z wozu             Schodzisz z prostego drewnianego wozu.  (Twoj /zw)
--
--   "Co takiego chcesz zalozyc?" padlo zaraz po zalozonym oglowiu - albo na
--   "kzaloz wodze" (wodzy sie nie zaklada, tylko PRZYCZEPIA do oglowia), albo
--   na drugie "kzaloz oglowie", gdy oglowie bylo juz na kucu. W obu wypadkach
--   znaczy "tego nie zaloze" - i tak to czytamy.
--
-- CO ROBI
--   kuc zaprzeg   kzaloz oglowie, kprzyczep wodze, zaprzegnij, wejdz na woz.
--                 Gdy gra odpowie "Ten kon jest przez kogos prowadzony." (bo
--                 prowadzisz go za wodze), wstawia kpusc i zaprzega jeszcze raz.
--   kuc prowadz   kzaloz oglowie, kprzyczep wodze, kchwyc - kuc idzie za Toba.
--   kuc pusc      kpusc.
--   Kazda komenda idzie dopiero po odpowiedzi gry na poprzednia (albo po
--   K.CZEKAJ_S ciszy) - nic nie leci na oslep. Odmowa przy oglowiu i wodzach
--   NIE przerywa: zwykle znaczy, ze juz sa na kucu (nie masz ich wtedy przy
--   sobie). Przerywa dopiero to, ze nie ma kuca albo wozu. Na koniec jeden
--   wiersz: co sie udalo, a co gra odrzucila.
--   Przy okazji pamieta, gdzie zostawiles woz (lokacja z GMCP przy
--   zaprzeganiu i przy "Schodzisz z ... wozu") - widac to w karcie "kuc".
--
-- PIERWSZY RAZ W GRZE (log 2026-10-07#20-40-24, fiz. 420-447)
--   "kuc zaprzeg" bez wozu w lokacji: na zaprzeganie i na "wejdz na woz" gra
--   odpowiada "Erm... Slucham?" (tak samo jak na kazda komende bez celu: 88x
--   po "Zamow co?", 63x po "trenuj"). Modul bral to za cisze i pisal
--   "juz zaprzegniety?", a potem i tak wysylal "wejdz na woz". Teraz to
--   odmowa: seria staje z "nie ma tu wozu?".
--   "kuc prowadz" z oglowiem i wodzami juz na kucu: "Zaloz co komu?",
--   "Przyczep co komu?", a potem "Chwytasz ... za rzemienne dlugie wodze."
--   - wszystko poszlo dobrze, a podsumowanie bylo pomaranczowe. Gdy krok,
--   ktory sie liczy (zaprzeganie, chwytanie), sie udal, odmowa przy oglowiu
--   i wodzach znaczy "juz byly na kucu" - podsumowanie jest zielone.
--
-- CZEGO NIE ROBI - nie ma tego w zadnym logu, a komend nie zgaduje:
--   wyprzegania, zdejmowania oglowia i wodzy (w pomocy gry: kzdejmij,
--   kodczep), siodlania (kosiodlaj), oddawania kuca do stajni i wozu do
--   wozowni. Zrob to raz recznie i wklej log - dopisze sie latwo, bo serie
--   to zwykle listy krokow (K.SERIE).
--
-- W grze:  kuc                karta: komendy, stan z linii gry, gdzie woz
--          kuc zaprzeg        jw.
--          kuc prowadz        jw.
--          kuc pusc           jw.
--          kuc stop           przerywa trwajaca serie
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/kuc.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.baza, "modules/kuc.lua wymaga wl.baza (modules/wspolne/baza.lua)")
assert(wl.widok, "modules/kuc.lua wymaga wl.widok (modules/wiedza/widok.lua)")

local K = {}
wl.kuc = K

local txt, W = wl.txt, wl.widok

-- ===========================================================================
-- Stale
-- ===========================================================================

-- Zwierze i woz w formach, ktorych chca komendy i ktore stoja w odpowiedziach.
-- Sprawdzone w grze sa tylko kuc i woz (07.10.2026); inny wierzchowiec albo
-- dwukolka z wozowni = zmiana tutaj (wzorce triggerow biora formy stad).
K.ZWIERZE = { mianownik = "kuc", biernik = "kuca", celownik = "kucowi" }
K.WOZ     = { biernik = "woz", dopelniacz = "wozu" }

K.CZEKAJ_S    = 3     -- tyle czekamy na odpowiedz na jedna komende (gra odpowiada w ulamku sekundy)
K.ODSTEP_S    = 0.3   -- odstep miedzy odpowiedzia a nastepna komenda
K.ZAJETY_S    = 2.5   -- "W tej chwili wykonujesz inna czynnosc" -> ta sama komenda po
K.ZAJETY_PROB = 3     -- tyle razy najwyzej

-- Serie: kroki po kolei. Co wysyla krok - K.komenda, co znaczy odpowiedz - OPIS.
K.SERIE = {
  zaprzeg = { "oglowie", "wodze", "zaprzeg", "woz" },
  prowadz = { "oglowie", "wodze", "chwyc" },
  pusc    = { "pusc" },
}
-- Odmowa tych krokow konczy serie: bez kuca albo wozu nie ma po co dalej.
-- Odmowa przy oglowiu i wodzach zwykle znaczy "juz sa na kucu" - idziemy dalej.
K.PRZERYWA = { zaprzeg = true, chwyc = true, pusc = true }
-- Kroki, ktorych powodzenie dowodzi uprzezy na kucu, i sama uprzaz.
K.GLOWNE = { zaprzeg = true, chwyc = true }
K.UPRZAZ = { oglowie = true, wodze = true }
-- Odpowiedz gry na komende, ktorej celu nie ma ("zaprzegnij kuca do wozu"
-- bez wozu, log 20:40 fiz. 426-428).
K.SLUCHAM = "Erm... Slucham?"
-- Na te kroki "Erm... Slucham?" jest odmowa (pozostale - sa na to za proste).
K.SLUCHAM_KROKI = { zaprzeg = true, woz = true, chwyc = true, pusc = true }

local NAZWY = {
  zaprzeg = "zaprzegam kuca",
  prowadz = "szykuje kuca do prowadzenia",
  pusc    = "puszczam kuca",
}

function K.komenda(krok)
  local z, w = K.ZWIERZE, K.WOZ
  if krok == "oglowie" then return "kzaloz oglowie " .. z.celownik end
  if krok == "wodze"   then return "kprzyczep wodze " .. z.celownik end
  if krok == "chwyc"   then return "kchwyc " .. z.biernik end
  if krok == "pusc"    then return "kpusc " .. z.biernik end
  if krok == "zaprzeg" then return "zaprzegnij " .. z.biernik .. " do " .. w.dopelniacz end
  if krok == "woz"     then return "wejdz na " .. w.biernik end
  return nil
end

-- Odpowiedz gry -> pol zdania do podsumowania. "%s" w "nie" = slowa gry.
local OPIS = {
  oglowie = { ok = "oglowie zalozone",
              juz = "oglowie juz bylo na kucu",
              nie = "oglowie: gra nie przyjela (%s) - pewnie juz je ma",
              cisza = "oglowie: gra nic nie potwierdzila" },
  wodze   = { ok = "wodze przyczepione",
              juz = "wodze juz byly przyczepione",
              nie = "wodze: gra nie przyjela (%s) - pewnie juz je ma",
              cisza = "wodze: gra nic nie potwierdzila" },
  chwyc   = { ok = "prowadzisz kuca - pojdzie za Toba",
              nie = "nie chwycilem kuca (%s) - jest tu?",
              cisza = "chwytanie: gra nic nie potwierdzila" },
  pusc    = { ok = "kuc puszczony",
              nie = "nie puscilem kuca (%s)",
              cisza = "puszczanie: gra nic nie potwierdzila" },
  zaprzeg = { ok = "zaprzegniety do %s",
              nie = "nie zaprzaglem (%s) - stoi tu kuc i woz?",
              slucham = "nie zaprzaglem - gra nie zrozumiala (Erm... Slucham?): nie ma tu wozu?",
              prowadzony = "kuca dalej ktos prowadzi (po kpusc tez) - nie zaprzegne go",
              cisza = "zaprzeganie: gra nic nie potwierdzila (juz zaprzegniety?)" },
  woz     = { ok = "siedzisz na wozie (zejscie: /zw)",
              nie = "nie wsiadlem (%s)",
              slucham = "nie wsiadlem - gra nie zrozumiala (Erm... Slucham?): nie ma tu wozu?",
              cisza = "wsiadanie: gra nic nie potwierdzila (juz siedzisz?)" },
}

-- ===========================================================================
-- Stan: z linii gry w tej sesji + trwale miejsce wozu
-- ===========================================================================

-- oglowie, wodze, prowadzisz, zaprzezony, naWozie: true / false / nil (nie wiem)
-- kuc: pelna nazwa z "X przybywa za toba"; woz: nazwa z "Zaprzegasz ... do X"
K.stan = {}
K.seria = nil      -- trwajaca seria: { nazwa, kolejka, krok, wyniki, prob, puszczony, od }
K.ostatnie = {}    -- { kiedy, nazwa, wynik } - najwyzej 10, najnowsze na koncu
K.licznik = { serii = 0, gotowych = 0, przerwanych = 0 }

function K.teraz() return os.time() end     -- podmieniane w testach

local baza = wl.baza.otworz{
  nazwa = "wlkuc", tabela = "stan",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
K.baza = baza

local function czytaj(klucz)
  local w = baza:jeden{ klucz = klucz }
  if w and w.wartosc ~= "" then return w.wartosc end
  return nil
end

-- Gdzie stoi woz: { nazwa, obszar, id, kiedy } albo nil. Kazdy zapis to
-- commit bazy - ale zapisujemy dwa razy na przejazd, nie na kazda linie.
local function wczytajMiejsce()
  local nazwa = czytaj("woz_nazwa")
  if not nazwa then return nil end
  return { nazwa = nazwa, obszar = czytaj("woz_obszar") or "", id = czytaj("woz_id") or "",
           kiedy = tonumber(czytaj("woz_kiedy") or "") }
end
K.miejsceWozu = wczytajMiejsce()

-- Nazwe lokacji GMCP podaje w Room.GLANCE (tak czyta ja lazik - 2806 nazw
-- w jego mapie), a Room.Info ma id i obszar. Info.nazwa jest puste: przez to
-- kolumna "lokacja" w Database_wlznaleziska.db jest pusta w kazdym wierszu.
local function lokacja()
  local g = rawget(_G, "gmcp")
  local room = type(g) == "table" and type(g.Room) == "table" and g.Room or nil
  if not room then return nil end
  local info = type(room.Info) == "table" and room.Info or {}
  local glance = type(room.Glance) == "table" and room.Glance or {}
  local nazwa = txt.clean(tostring(glance.nazwa or info.nazwa or ""))
  if nazwa == "" then return nil end
  return { nazwa = nazwa, obszar = txt.clean(tostring(info.obszar or "")),
           id = tostring(info.id or glance.id or "") }
end

-- Woz stoi tutaj (zaprzegasz go albo z niego schodzisz). Lokacja z GMCP.
function K.wozTutaj()
  local l = lokacja()
  if not l then return nil end
  l.kiedy = K.teraz()
  K.miejsceWozu = l
  baza:zapisz{ klucz = "woz_nazwa", wartosc = l.nazwa }
  baza:zapisz{ klucz = "woz_obszar", wartosc = l.obszar }
  baza:zapisz{ klucz = "woz_id", wartosc = l.id }
  baza:zapisz{ klucz = "woz_kiedy", wartosc = tostring(l.kiedy) }
  return l
end

-- ===========================================================================
-- Wypisy, wysylka, timery
-- ===========================================================================

local function prefiks() return "\n" .. W.k("ozdoba") .. "(kuc)<reset> " end
local function info(t) cecho(prefiks() .. t .. "\n") end
local function dobrze(t) cecho(prefiks() .. W.k("dobrze") .. t .. "<reset>\n") end
local function uwaga(t) cecho(prefiks() .. W.k("uwaga") .. t .. "<reset>\n") end
local function zle(t) cecho(prefiks() .. W.k("zle") .. t .. "<reset>\n") end

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda, false)
  return true
end
K.wyslij = wyslij     -- podmieniane w testach

-- Jeden timer na nazwe ("odpowiedz", "krok"); stary nigdy nie odpala.
local timery = {}
function K.skasuj(nazwa)
  local id = timery[nazwa]
  if not id then return end
  timery[nazwa] = nil
  local k = rawget(_G, "killTimer")
  if type(k) == "function" then pcall(k, tostring(id)) end
end
function K.zaplanuj(nazwa, sekundy, fn)
  K.skasuj(nazwa)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return nil end
  local id
  id = t(sekundy, function()
    if timery[nazwa] ~= id then return end
    timery[nazwa] = nil
    fn()
  end)
  timery[nazwa] = id
  wl.remember("timers", id)
  return id
end

-- Linie w oknie rozkazu najemnikowi ("Rozkazujesz Gorzomowi: ...") to JEGO
-- odpowiedzi, choc gra pisze je w drugiej osobie (modules/najemnik.lua).
local function najemnika()
  local N = rawget(wl, "najemnik")
  return N ~= nil and type(N.teraz) == "function" and N.teraz() == true
end

local function zapamietaj(nazwa, wynik)
  local o = K.ostatnie
  o[#o + 1] = { kiedy = os.date("%d.%m %H:%M"), nazwa = nazwa, wynik = wynik }
  while #o > 10 do table.remove(o, 1) end
end

-- ===========================================================================
-- Seria komend
-- ===========================================================================

function K.zacznij(nazwa)
  local lista = K.SERIE[nazwa]
  if not lista then return false end
  if K.seria then
    uwaga("juz robie: " .. NAZWY[K.seria.nazwa] .. " - poczekaj albo przerwij: kuc stop")
    return false
  end
  local kolejka, komendy = {}, {}
  for i, krok in ipairs(lista) do
    kolejka[i] = krok
    komendy[i] = K.komenda(krok)
  end
  K.seria = { nazwa = nazwa, kolejka = kolejka, wyniki = {}, prob = 0, od = K.teraz() }
  K.licznik.serii = K.licznik.serii + 1
  info(NAZWY[nazwa] .. ": " .. table.concat(komendy, " -> "))
  return K.dalej()
end

-- Nastepny krok z kolejki albo koniec serii.
function K.dalej()
  local s = K.seria
  if not s then return false end
  local krok = table.remove(s.kolejka, 1)
  if not krok then return K.koniec(false) end
  s.krok = krok
  s.prob = 0
  return K.wyslijKrok()
end

function K.wyslijKrok()
  local s = K.seria
  if not s or not s.krok then return false end
  wyslij(K.komenda(s.krok))
  K.zaplanuj("odpowiedz", K.CZEKAJ_S, K.bezOdpowiedzi)
  return true
end

-- Stan z odpowiedzi - takze bez serii (gdy wpisujesz komendy sam). Odmowy
-- stanu nie zmieniaja: "Ten kon jest przez kogos prowadzony." nie mowi, kto.
function K.zmienStan(krok, wynik, dane)
  local st = K.stan
  if wynik ~= "ok" then return end
  if krok == "oglowie" then
    st.oglowie = true
  elseif krok == "wodze" then
    st.oglowie, st.wodze = true, true
  elseif krok == "chwyc" then
    st.prowadzisz = true
  elseif krok == "pusc" then
    st.prowadzisz = false
  elseif krok == "zaprzeg" then
    st.zaprzezony, st.prowadzisz = true, false
    if dane and dane.do_ then st.woz = txt.clean(dane.do_) end
    K.wozTutaj()
  elseif krok == "woz" then
    st.naWozie = true
  end
end

-- Odpowiedz gry. krok = ktory krok ta linia rozstrzyga, wynik = "ok" / "nie"
-- / "prowadzony", tekst = co dokladnie powiedziala gra (do podsumowania).
-- Linia, ktora nie nalezy do czekajacego kroku (komenda wpisana recznie,
-- odpowiedz spozniona), zmienia tylko stan.
function K.odpowiedz(krok, wynik, tekst, dane)
  if najemnika() then return false end
  K.zmienStan(krok, wynik, dane)
  local s = K.seria
  if not s or s.krok ~= krok then return false end
  K.skasuj("odpowiedz")
  s.krok = nil
  if wynik == "prowadzony" then
    -- Prowadzisz go za wodze: pusc i zaprzegaj jeszcze raz - ale tylko raz.
    -- Drugi raz po "Puszczasz" znaczy, ze prowadzi go ktos inny.
    if not s.puszczony then
      s.puszczony = true
      table.insert(s.kolejka, 1, "zaprzeg")
      table.insert(s.kolejka, 1, "pusc")
      K.zaplanuj("krok", K.ODSTEP_S, K.dalej)
      return true
    end
    s.wyniki[#s.wyniki + 1] = { krok = krok, wynik = "prowadzony", tekst = tekst }
    return K.koniec(true)
  end
  s.wyniki[#s.wyniki + 1] = { krok = krok, wynik = wynik, tekst = tekst, dane = dane }
  if wynik == "nie" and K.PRZERYWA[krok] then return K.koniec(true) end
  K.zaplanuj("krok", K.ODSTEP_S, K.dalej)
  return true
end

-- "Erm... Slucham?" - gra nie znalazla celu komendy (nie ma tu wozu, kuca).
function K.niezrozumiane()
  local s = K.seria
  if not s or not s.krok or not K.SLUCHAM_KROKI[s.krok] then return false end
  return K.odpowiedz(s.krok, "nie", K.SLUCHAM)
end

-- Cisza po komendzie: gra powiedziala cos, czego nie znamy (albo nic). To nie
-- jest odmowa - idziemy dalej, a podsumowanie powie, ze nie bylo potwierdzenia.
function K.bezOdpowiedzi()
  local s = K.seria
  if not s or not s.krok then return false end
  s.wyniki[#s.wyniki + 1] = { krok = s.krok, wynik = "cisza" }
  s.krok = nil
  return K.dalej()
end

-- "W tej chwili wykonujesz inna czynnosc. Przerwij ja..." - ta sama komenda
-- jeszcze raz za chwile. Poza czekaniem na odpowiedz (np. w odstepie miedzy
-- krokami, gdy linia dotyczy cudzej komendy) nic nie robi.
function K.zajety()
  local s = K.seria
  if not s or not s.krok then return false end
  K.skasuj("odpowiedz")
  s.prob = s.prob + 1
  if s.prob > K.ZAJETY_PROB then
    s.wyniki[#s.wyniki + 1] = { krok = s.krok, wynik = "zajety" }
    s.krok = nil
    return K.koniec(true)
  end
  K.zaplanuj("krok", K.ZAJETY_S, K.wyslijKrok)
  return true
end

function K.stop()
  local s = K.seria
  if not s then
    info("nic teraz nie robie")
    return false
  end
  s.wyniki[#s.wyniki + 1] = { krok = s.krok or "?", wynik = "stop" }
  s.krok = nil
  return K.koniec(true)
end

function K.opis(w)
  local o = OPIS[w.krok] or {}
  if w.wynik == "ok" then
    if w.krok == "zaprzeg" then
      return string.format(o.ok, txt.clean((w.dane and w.dane.do_) or K.WOZ.dopelniacz))
    end
    return o.ok
  end
  if w.wynik == "juz" then return o.juz or (tostring(w.krok) .. ": juz bylo") end
  if w.wynik == "nie" and w.tekst == K.SLUCHAM and o.slucham then return o.slucham end
  if w.wynik == "nie" then return string.format(o.nie or "%s", w.tekst or "?") end
  if w.wynik == "prowadzony" then return o.prowadzony end
  if w.wynik == "zajety" then return "gra zajeta inna czynnoscia - sprobuj za chwile" end
  if w.wynik == "stop" then return "przerwane (kuc stop)" end
  return o.cisza or (tostring(w.krok) .. ": gra nic nie potwierdzila")
end

-- Jeden wiersz o tym, jak poszlo.
function K.koniec(przerwana)
  local s = K.seria
  if not s then return false end
  K.seria = nil
  K.skasuj("odpowiedz"); K.skasuj("krok")
  -- Udane zaprzeganie / chwytanie dowodzi, ze oglowie i wodze byly na kucu:
  -- ich odmowa ("Zaloz co komu?") znaczy wtedy "juz bylo" (log 20:40, fiz. 434).
  local glownyOk = false
  for _, w in ipairs(s.wyniki) do
    if K.GLOWNE[w.krok] and w.wynik == "ok" then glownyOk = true end
  end
  local czesci, wszystkoOk = {}, true
  for _, w in ipairs(s.wyniki) do
    if glownyOk and K.UPRZAZ[w.krok] and w.wynik == "nie" then w.wynik = "juz" end
    czesci[#czesci + 1] = K.opis(w)
    if w.wynik ~= "ok" and w.wynik ~= "juz" then wszystkoOk = false end
  end
  local tekst = table.concat(czesci, "; ")
  local wynik
  if przerwana then
    K.licznik.przerwanych = K.licznik.przerwanych + 1
    wynik = "STOP - " .. tekst
    zle(NAZWY[s.nazwa] .. " - STOP: " .. tekst)
  elseif wszystkoOk then
    K.licznik.gotowych = K.licznik.gotowych + 1
    wynik = "gotowe"
    dobrze("gotowe: " .. tekst)
  else
    wynik = "koniec - " .. tekst
    uwaga("koniec: " .. tekst)
  end
  zapamietaj(s.nazwa, wynik)
  return true
end

-- Linie, ktore tylko dopowiadaja stan (zaden krok serii ich nie czeka).
function K.zszedl()
  if najemnika() then return false end
  K.stan.naWozie = false
  K.wozTutaj()
  return true
end

function K.zaToba(kto)
  if najemnika() then return false end
  K.stan.prowadzisz = true
  K.stan.kuc = txt.clean(kto or "")
  return true
end

-- ===========================================================================
-- Triggery
-- ===========================================================================

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

local function linia()
  return (txt.clean(rawget(_G, "line") or ""):gsub("^[>%s]+", ""))
end

-- Odpowiedzi, po ktorych maszyna wysyla nastepna komende serii - dlatego NIE
-- obserwatory. Zaden aktywny element starego zestawu tych linii nie lapie
-- (sprawdzone 07.10.2026 pythonowym re na modules/legacy/conflicts.lua).
trigger{
  path = "/nowe/kuc/oglowie", name = "kuc-oglowie", active = true,
  patterns = { { "regex", "^[> ]*Zakladasz (.+oglowie) (.+)\\.$" } },
  sample = "Zakladasz skorzane oglowie wlochatemu krepemu kucowi.",
  code = function() K.odpowiedz("oglowie", "ok", linia()) end,
}
trigger{
  path = "/nowe/kuc/wodze", name = "kuc-wodze", active = true,
  patterns = { { "regex", "^[> ]*Przyczepiasz (.+wodze) (.+) do (.+)\\.$" } },
  sample = "Przyczepiasz rzemienne dlugie wodze wlochatemu krepemu kucowi do skorzanego oglowia.",
  code = function() K.odpowiedz("wodze", "ok", linia()) end,
}
trigger{
  path = "/nowe/kuc/chwytasz", name = "kuc-chwytasz", active = true,
  patterns = { { "regex", "^[> ]*Chwytasz (.+) za (.+wodze)\\.$" } },
  sample = "Chwytasz wlochatego krepego kuca za rzemienne dlugie wodze.",
  code = function() K.odpowiedz("chwyc", "ok", linia()) end,
}
trigger{
  path = "/nowe/kuc/puszczasz", name = "kuc-puszczasz", active = true,
  -- tylko zwierze: "Puszczasz oko do ..." to mrugniecie, nie kuc
  patterns = { { "regex", "^[> ]*Puszczasz (.*" .. K.ZWIERZE.biernik .. ")\\.$" } },
  sample = "Puszczasz wlochatego krepego kuca.",
  code = function() K.odpowiedz("pusc", "ok", linia()) end,
}
trigger{
  path = "/nowe/kuc/zaprzegasz", name = "kuc-zaprzegasz", active = true,
  patterns = { { "regex", "^[> ]*Zaprzegasz (.+) do (.+)\\.$" } },
  sample = "Zaprzegasz wlochatego krepego kuca do prostego drewnianego wozu.",
  code = function() K.odpowiedz("zaprzeg", "ok", linia(), { do_ = matches[3] }) end,
}
trigger{
  path = "/nowe/kuc/wchodzisz", name = "kuc-wchodzisz", active = true,
  patterns = { { "regex", "^[> ]*Wchodzisz na (.+" .. K.WOZ.biernik .. ")\\.$" } },
  sample = "Wchodzisz na prosty drewniany woz.",
  code = function() K.odpowiedz("woz", "ok", linia()) end,
}
trigger{
  path = "/nowe/kuc/prowadzony", name = "kuc-prowadzony", active = true,
  patterns = { { "regex", "^[> ]*Ten kon jest przez kogos prowadzony\\.$" } },
  sample = "Ten kon jest przez kogos prowadzony.",
  code = function() K.odpowiedz("zaprzeg", "prowadzony", linia()) end,
}
-- Odmowy: gra nie znalazla przedmiotu albo celu. Kazda nalezy do jednego
-- kroku. Osobny trigger na kazda (a nie jedna alternatywa): kazda ma wtedy
-- wlasna probke, a zaslepka PCRE w testach umie je ocenic.
K.ODMOWY = {
  { tekst = "Zaloz co komu?",             krok = "oglowie", slug = "zaloz" },
  { tekst = "Co takiego chcesz zalozyc?", krok = "oglowie", slug = "co-takiego" },
  { tekst = "Przyczep co komu?",          krok = "wodze",   slug = "przyczep" },
  { tekst = "Chwyc kogo?",                krok = "chwyc",   slug = "chwyc" },
  { tekst = "Zaprzegnij konia do wozu?",  krok = "zaprzeg", slug = "zaprzegnij" },
}
for _, o in ipairs(K.ODMOWY) do
  -- "?" -> "\?" w wzorcu (gsub nie zna ucieczek z backslashem w zamienniku)
  local wzorzec = (o.tekst:gsub("%?", "\\?"))
  trigger{
    path = "/nowe/kuc/odmowa-" .. o.slug, name = "kuc-odmowa-" .. o.slug, active = true,
    patterns = { { "regex", "^[> ]*" .. wzorzec .. "$" } },
    sample = o.tekst,
    code = function() K.odpowiedz(o.krok, "nie", o.tekst) end,
  }
end

-- "Erm... Slucham?" w trakcie zaprzegania = nie ma wozu. Odmowa konczy serie
-- (K.PRZERYWA) albo jest ostatnim krokiem - niczego wiecej nie wysyla, ale
-- rozstrzyga krok, wiec jak reszta odpowiedzi: nie obserwator. Zaden element
-- starego zestawu tej linii nie lapie (sprawdzone 07.10 na conflicts.lua).
trigger{
  path = "/nowe/kuc/slucham", name = "kuc-slucham", active = true,
  patterns = { { "regex", "^[> ]*Erm\\.\\.\\. Slucham\\?$" } },
  sample = "Erm... Slucham?",
  code = function() K.niezrozumiane() end,
}

-- Ponizsze nie pchaja serii dalej, tylko dopowiadaja stan - obserwatory.
-- "zajety" ponawia komende z timera serii, jak lazik, sloiki i lowiectwo;
-- legacy "wykonujesz inna czynnosc" tylko kasuje powtorki tej linii z ekranu.
trigger{
  path = "/nowe/kuc/zajety", name = "kuc-zajety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W tej chwili wykonujesz inna czynnosc\\. Przerwij ja by moc zrobic to, co chcesz\\.$" } },
  sample = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.",
  code = function() K.zajety() end,
}
trigger{
  path = "/nowe/kuc/schodzisz", name = "kuc-schodzisz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Schodzisz z (.+" .. K.WOZ.dopelniacz .. ")\\.$" } },
  sample = "Schodzisz z prostego drewnianego wozu.",
  code = function() K.zszedl() end,
}
trigger{
  path = "/nowe/kuc/za-toba", name = "kuc-za-toba", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*(.+" .. K.ZWIERZE.mianownik .. ") przybywa za toba\\.$" } },
  sample = "Wlochaty krepy kuc przybywa za toba.",
  code = function() K.zaToba(matches[2]) end,
}
-- "ob woz" (log 2026-10-07: 08-30-24 fiz. 3594 i 10-32-27 fiz. 1084) i spis
-- lokacji, gdy siedzisz na wozie (10-32-27 fiz. 1198).
trigger{
  path = "/nowe/kuc/woz-zaprzegniety", name = "kuc-woz-zaprzegniety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Woz zaprzegniety jest w (.+)\\.$" } },
  sample = "Woz zaprzegniety jest w wlochatego krepego kuca.",
  code = function() if not najemnika() then K.stan.zaprzezony = true end end,
}
trigger{
  path = "/nowe/kuc/woz-niezaprzegniety", name = "kuc-woz-niezaprzegniety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*(.+" .. K.WOZ.biernik .. ") jest niezaprzegniety\\.$" } },
  sample = "Prosty drewniany woz jest niezaprzegniety.",
  code = function() if not najemnika() then K.stan.zaprzezony = false end end,
}
trigger{
  path = "/nowe/kuc/siedzisz", name = "kuc-siedzisz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*(.+" .. K.WOZ.biernik .. ") na ktorym siedzisz\\.$" } },
  sample = "Prosty drewniany woz na ktorym siedzisz.",
  code = function() if not najemnika() then K.stan.naWozie = true end end,
}

-- ===========================================================================
-- Karta i komendy
-- ===========================================================================

local function takNie(v)
  if v == true then return "tak" end
  if v == false then return "nie" end
  return "nie wiem"
end

local function miejsceTekst()
  if K.stan.naWozie then return "jedziesz nim" end
  local m = K.miejsceWozu
  if not m then return "nie wiem - zapamietam przy zaprzeganiu i zejsciu z wozu" end
  local t = m.nazwa
  if m.obszar ~= "" then t = t .. " (" .. m.obszar .. ")" end
  if m.kiedy then t = t .. ", " .. os.date("%d.%m %H:%M", m.kiedy) end
  return t
end

function K.pokaz()
  local szer = W.WNETRZE - 16
  local function wiersz(etykieta, wartosc) W.wiersz(etykieta, W.skroc(wartosc, szer)) end
  W.naglowek("KUC I WOZ", K.seria and NAZWY[K.seria.nazwa] or "zaprzeganie jedna komenda")
  W.pusta()
  wiersz("kuc zaprzeg", "oglowie, wodze, zaprzegnij do wozu, wejdz na woz")
  wiersz("kuc prowadz", "oglowie, wodze, chwyc za wodze - kuc idzie za Toba")
  wiersz("kuc pusc", "puszczasz prowadzonego kuca")
  wiersz("kuc stop", "przerywa serie")
  W.przegroda()
  wiersz("do gry ida", K.komenda("oglowie") .. ", " .. K.komenda("wodze"))
  wiersz("", K.komenda("zaprzeg") .. ", " .. K.komenda("woz"))
  wiersz("", K.komenda("chwyc") .. " / " .. K.komenda("pusc"))
  W.przegroda()
  local st = K.stan
  wiersz("oglowie, wodze", takNie(st.oglowie) .. ", " .. takNie(st.wodze))
  wiersz("prowadzisz kuca", takNie(st.prowadzisz))
  wiersz("zaprzegniety", takNie(st.zaprzezony) .. (st.woz and (" - do " .. st.woz) or ""))
  wiersz("na wozie", takNie(st.naWozie))
  wiersz("woz stoi", miejsceTekst())
  if #K.ostatnie > 0 then
    W.przegroda()
    for i = #K.ostatnie, math.max(#K.ostatnie - 4, 1), -1 do
      local o = K.ostatnie[i]
      wiersz(o.kiedy, o.nazwa .. ": " .. o.wynik)
    end
  end
  W.przegroda()
  W.akapit("Stan powyzej pochodzi z linii gry od ostatniego reload ('nie wiem' = nic "
           .. "nie widzialem). Wyprzegania, zdejmowania oglowia i wodzy, siodlania "
           .. "i odstawiania kuca do stajni jeszcze nie umiem - tych komend nie ma "
           .. "w logach. Zrob to raz recznie i wklej log.", 2)
  W.stopka()
end

-- Kazda podkomenda to osobny alias na DOKLADNE slowo, a nie "^kuc (.+)$".
-- "kuc" to tez czasownik gry: w kopalni gra pisze "Zaczynasz kuc na zachod."
-- (log 2026-10-07#10-32-27). Komenda jest wprawdzie "kuj na <kierunek>"
-- (tak wysyla Twoj skrypt Gornik), ale "kuc na zachod" wpisane z rozpedu ma
-- trafic do gry, a nie utknac w naszym aliasie (CLAUDE.md: alias nie moze
-- zajmowac slowa, ktore wpisujesz w grze).
K.PODKOMENDY = { zaprzeg = "zaprzeg", zaprzegnij = "zaprzeg", prowadz = "prowadz", pusc = "pusc", stop = "stop" }
function K.komendaGracza(slowo)
  local co = K.PODKOMENDY[slowo or ""]
  if co == "stop" then return K.stop() end
  if co then return K.zacznij(co) end
  return false
end

wl.komenda{
  komenda = "kuc", regex = "^kuc$", sample = "kuc", grupa = "kuc i woz",
  opis = "kuc i woz: co umiem, stan z linii gry, gdzie zostawiles woz",
  podkomendy = {
    { "kuc zaprzeg", "zaklada oglowie, przyczepia wodze, zaprzega kuca do wozu i wsiada na woz" },
    { "kuc prowadz", "zaklada oglowie, przyczepia wodze i chwyta kuca - pojdzie za Toba" },
    { "kuc pusc", "puszcza prowadzonego kuca" },
    { "kuc stop", "przerywa trwajaca serie komend" },
  },
  code = function() K.pokaz() end,
}
for _, slowo in ipairs({ "zaprzeg", "zaprzegnij", "prowadz", "pusc", "stop" }) do
  wl.komenda{
    komenda = "kuc " .. slowo, regex = "^kuc " .. slowo .. "$",
    sample = "kuc " .. slowo, grupa = "kuc i woz", ukryta = true,
    opis = "podkomenda 'kuc' (w spisie pod 'kuc'; 'zaprzegnij' = synonim 'zaprzeg')",
    code = function() K.komendaGracza(slowo) end,
  }
end

end
