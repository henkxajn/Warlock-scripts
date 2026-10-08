-- ---------------------------------------------------------------------------
-- modules/medrzec.lua - ALARM NA MEDRCA: test antybotowy gry.
--
-- PO CO
--   Zgloszenie 06.10.2026. W nocy z 5 na 6.10 lazik exp bil hobgobliny
--   w Morii, a gracz spal. O 02:47:56 (licznik zabic paczki, co do sekundy)
--   gra przeniosla postac do medrca. Nikt nie odpowiedzial, wiec medrzec
--   oglosil oblany test i odeslal postac z powrotem z kula u nogi ("Do twej
--   nogi przyczepiona jest ogromna zelazna kula na lancuchu."). Kula zabiera
--   okolo 1/3 expa za zabicie: na jeden "postep" trzeba bylo 10,4 zabicia
--   przed nia i 15,9 po niej (log 2026-10-05#17-48-17, te same hobgobliny).
--   Medrzec czekal mniej wiecej kwadrans - to SZACUNEK z rytmu bebnow Morii,
--   w mgle nie bylo zadnej kotwicy czasu.
--
-- CO MOWI GRA (doslownie z logow 14.09, 21.09 i 06.10.2026)
--   Posrod mgiel.
--   Tajemniczy surowy medrzec.
--   Tajemniczy surowy medrzec mowi: Witaj, Indrze. Jestes tu, by poddac sie
--     probie prawdy? Jesli tak to popros o pytanie.
--       > popros medrca o pytanie        (21.09 zadzialalo tez "popros o pytanie")
--   Tajemniczy surowy medrzec mowi: Jaki kolor ma slonce?
--   Tajemniczy surowy medrzec mowi: Pamietaj ze musisz wypowiedziec odpowiedz.
--       > wypowiedz zolty
--   Tajemniczy surowy medrzec mowi: To byla pierwsza prawidlowa odpowiedz. Oto nastepne pytanie.
--   ... po trzech dobrych odpowiedziach:
--   Tajemniczy surowy medrzec mowi: Pomyslnie przeszedles przez probe. Prawda w
--     tobie jest silna. Zycze ci dalszej drogi bez przeszkod.
--   ... a bez odpowiedzi (06.10):
--   Tajemniczy surowy medrzec mowi: Nie udalo ci sie zdac tej proby. Klamstwo
--     lub niepewnosc skazaly cie na kare. Niech to bedzie dla ciebie nauczka.
--   Odpowiedz liczy sie TYLKO z "wypowiedz". 14.09 "'Liscie zolkna..." dalo
--   samo "Mowisz: ...", a "odpowiedz Zolkna" - "Mozesz odpowiedziec tylko
--   wtedy, gdy ktos ci cos powiedzial." Zla odpowiedz testu nie konczy ("To
--   nie byla prawidlowa odpowiedz. Sproboj jeszcze raz, lub popros o nowe
--   pytanie.").
--
-- CO ROBI MODUL
--   Do gry NIC nie wysyla i za Ciebie nie odpowiada: test sprawdza, czy przy
--   klawiaturze siedzi czlowiek, i tak ma zostac. Modul Cie tylko wola:
--   ramka ze sciagawka, dzwiek, powiadomienie Windows, miganie paska zadan.
--   Dzwiek wraca co M.POWTORZ_S, dopoki medrzec nie zada pierwszego pytania
--   (wtedy wiadomo, ze jestes), albo do M.MAKS_S. Lazik (zielarski i exp)
--   staje od razu, na linii "Tajemniczy surowy medrzec.": zwykle zatrzymalby
--   sie sam na "ruszyles sam", ale w panice albo w odwrocie przybycie bez
--   komendy jest dla niego spodziewane.
--
-- W grze:  medrzec         sciagawka, dzwiek, co bylo w tej sesji
--          medrzec test    alarm na probe - sprawdz, czy slychac dzwiek
--          medrzec cisza   przestan dzwonic (test trwa dalej)
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt, "modules/medrzec.lua wymaga wl.txt (modules/wspolne/narzedzia.lua)")
assert(wl.widok, "modules/medrzec.lua wymaga wl.widok (modules/wiedza/widok.lua)")

local M = {}
wl.medrzec = M

local W = wl.widok
local T = W.tablica

-- ===========================================================================
-- Stale
-- ===========================================================================

-- Pierwszy istniejacy plik. Pelna sciezka dziala: tak samo gra dzwiek paczka
-- warlock_scripts (media/dzwieki.lua). Mudlet na Windows gra tylko WAV.
M.DZWIEKI = {
  "C:/Windows/Media/Alarm01.wav",
  "C:/Windows/Media/Windows Exclamation.wav",
  "C:/Windows/Media/notify.wav",
}
M.GLOSNOSC = 100          -- playSoundFile: 1-100
M.POWTORZ_S = 30          -- co ile dzwonic, dopoki medrzec nie zada pytania
M.POWIADOM_CO_S = 120     -- powiadomienie Windows rzadziej niz dzwiek
M.POWIADOMIENIE_S = 60    -- ile ma wisiec dymek
M.MAKS_S = 20 * 60        -- dluzej medrzec nie czeka (06.10: ok. kwadransa)
M.TYTUL = "Warlock: MEDRZEC - test antybotowy"
M.PROSBA = "popros medrca o pytanie"
M.ODPOWIEDZ = "wypowiedz [odpowiedz]"

-- ===========================================================================
-- Stan i wypisy
-- ===========================================================================

-- Trwajacy test: { od, zaangazowany, pytan, ostatniePowiadomienie, lazik,
-- podpowiedziano, wyciszony, przebrzmial }. nil = medrca nie ma.
M.stan = nil
M.wyniki = {}             -- { kiedy, wynik, pytan, trwal } - najwyzej 10
M.licznik = { wizyt = 0, zdanych = 0, oblanych = 0, dzwonkow = 0, powiadomien = 0,
              bledowDzwieku = 0, prob = 0 }
M.dzwiek = nil            -- wybrany plik; false = zaden nie istnieje

function M.teraz() return os.time() end     -- podmieniane w testach

local function prefiks() return "\n" .. W.kb("ozdoba") .. "(medrzec)<reset> " end
local function info(t) cecho(prefiks() .. t .. "\n") end
local function dobrze(t) cecho(prefiks() .. W.kb("dobrze") .. t .. "<reset>\n") end

-- Czerwien alarmow krytycznych (modules/alarmy.lua), a bez nich zwykla.
local function czerwony()
  local A = rawget(wl, "alarmy")
  return (A and A.znaczniki and A.znaczniki.krytyczne) or "<red>"
end
local function alarm(t) cecho("\n" .. czerwony() .. "(!) " .. t .. "<reset>\n") end

local function mmss(s)
  s = math.max(math.floor(s or 0), 0)
  return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

-- Jeden timer (powtorka dzwonka); stary nigdy nie odpala.
local timerId = nil
local function skasujTimer()
  if timerId then
    local k = rawget(_G, "killTimer")
    if type(k) == "function" then pcall(k, tostring(timerId)) end
    timerId = nil
  end
end
local function zaplanuj(sekundy, fn)
  skasujTimer()
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then return end
  local id
  id = t(sekundy, function()
    if timerId ~= id then return end
    timerId = nil
    fn()
  end)
  timerId = id
  wl.remember("timers", id)
end
M.skasujTimer = skasujTimer

-- ===========================================================================
-- Wolanie: dzwiek, powiadomienie, pasek zadan
-- ===========================================================================

local function istnieje(sciezka)
  local f = io.open(sciezka, "rb")
  if f then f:close() return true end
  return false
end

function M.wybierzDzwiek()
  for _, p in ipairs(M.DZWIEKI) do
    if istnieje(p) then M.dzwiek = p return p end
  end
  M.dzwiek = false
  return nil
end

-- Blad Lua albo odpowiedz "nil, komunikat" = nie zagralo; komunikat zostaje
-- w M.bladDzwieku (pokazuje go "medrzec test").
function M.zadzwon()
  if M.dzwiek == nil then M.wybierzDzwiek() end
  local f = rawget(_G, "playSoundFile")
  if not M.dzwiek or type(f) ~= "function" then return false end
  local ok, wynik, komunikat = pcall(f, M.dzwiek, M.GLOSNOSC)
  if not ok then
    -- Druga proba sama nazwa pliku - tak gra dzwieki paczka warlock_scripts,
    -- wiec ta forma na pewno dziala w tym profilu.
    ok, wynik, komunikat = pcall(f, M.dzwiek)
  end
  if not ok then komunikat = wynik end
  if ok and wynik ~= false and not (wynik == nil and komunikat ~= nil) then
    M.licznik.dzwonkow = M.licznik.dzwonkow + 1
    return true
  end
  M.licznik.bledowDzwieku = M.licznik.bledowDzwieku + 1
  -- bez "<" i ">": cecho wzieloby je za znacznik koloru
  M.bladDzwieku = (tostring(komunikat or "playSoundFile zwrocilo false"):gsub("[<>]", ""))
  return false
end

-- Dymek Windows - widac go takze przy zminimalizowanym Mudlecie.
function M.powiadom(tresc)
  local f = rawget(_G, "showNotification")
  if type(f) ~= "function" then return false end
  local ok = pcall(f, M.TYTUL, tresc, M.POWIADOMIENIE_S)
  if ok then M.licznik.powiadomien = M.licznik.powiadomien + 1 end
  return ok
end

-- alert() bez argumentu: Mudlet miga na pasku zadan, dopoki nie wejdziesz
-- do jego okna (QApplication::alert z czasem 0).
function M.mrugnij()
  local f = rawget(_G, "alert")
  if type(f) ~= "function" then return false end
  return (pcall(f))
end

local function wolaj(tresc)
  M.zadzwon()
  M.powiadom(tresc)
  M.mrugnij()
end

-- ===========================================================================
-- Ramka ze sciagawka
-- ===========================================================================

function M.rysujAlarm(proba, lazikStoi, gornikStoi, drwalStoi)
  local k = W.kb
  T.naglowek("MEDRZEC", proba and "alarm na probe" or "TEST ANTYBOTOWY - ODPOWIEDZ SAM")
  T.pusta()
  T.akapit("Gra przeniosla Cie do medrca (Posrod mgiel) - sprawdza, czy przy klawiaturze "
           .. "siedzi czlowiek. Brak odpowiedzi = kara: 06.10.2026 byla to kula u nogi "
           .. "(okolo 1/3 mniej expa za zabicie).", 2, W.KB.wartosc)
  T.przegroda()
  T.wiersz("1.", M.PROSBA, W.KB.komenda)
  T.wiersz("2.", M.ODPOWIEDZ, W.KB.komenda)
  T.wiersz("", "' (mowienie) ani 'odpowiedz' sie NIE licza")
  T.wiersz("3.", "trzy dobre odpowiedzi = zdane")
  T.wiersz("", "zla odpowiedz: probuj dalej albo popros o nowe pytanie")
  T.przegroda()
  if lazikStoi then T.wiersz("lazik", "zatrzymany - po tescie wznow go sam") end
  if gornikStoi then T.wiersz("gornik", "zatrzymany - po tescie: gornik start") end
  if drwalStoi then T.wiersz("drwal", "zatrzymany - po tescie: drwal tutaj / drwal start") end
  if proba then
    T.wiersz("dzwiek", M.dzwiek and "jeden raz - tak brzmi alarm" or "BRAK pliku - patrz: medrzec")
  else
    T.wiersz("dzwiek", "co " .. M.POWTORZ_S .. " s, az medrzec zada pytanie")
    local pomoc = "medrzec cisza - przestan dzwonic"
    T.linia(k("komenda") .. pomoc .. "<reset>", #pomoc)
  end
  T.stopka()
end

-- ===========================================================================
-- Przebieg testu
-- ===========================================================================

local function zatrzymajLazika()
  local L = rawget(wl, "lazik")
  if type(L) ~= "table" or type(L.stan) ~= "table" or not L.stan.aktywny then return nil end
  if type(L.zatrzymaj) ~= "function" then return nil end
  local tryb = (type(L.tryb) == "table" and L.tryb.nazwa) or "ziola"
  pcall(L.zatrzymaj, "medrzec - test antybotowy, odpowiedz sam")
  return tryb
end

-- Gornik i drwal (modules/gornik.lua, modules/drwal.lua) pracuja sami tak,
-- jak lazik chodzi - test zatrzymuje wszystkie.
local function zatrzymajModul(nazwa)
  local Gm = rawget(wl, nazwa)
  if type(Gm) ~= "table" or type(Gm.stan) ~= "table" or not Gm.stan.aktywny then return nil end
  if type(Gm.zatrzymaj) ~= "function" then return nil end
  pcall(Gm.zatrzymaj, "medrzec - test antybotowy, odpowiedz sam")
  return true
end
local function zatrzymajGornika() return zatrzymajModul("gornik") end
local function zatrzymajDrwala() return zatrzymajModul("drwal") end

local function jakWznowic(tryb)
  if tryb == "exp" then return "lazik exp start (F10)" end
  if tryb == "drwal" then return "drwal start" end
  return "lazik start"
end

local function zapiszWynik(wynik, S)
  local o = M.wyniki
  o[#o + 1] = { kiedy = os.date("%d.%m %H:%M:%S"), wynik = wynik, pytan = S and S.pytan or 0,
                trwal = S and (M.teraz() - S.od) or 0 }
  while #o > 10 do table.remove(o, 1) end
end

-- Start alarmu - raz na wizyte. Woluja go dwa triggery, linia po linii:
--   "Tajemniczy surowy medrzec."  (medrzec stoi w lokacji)  zatrzymac = true
--   "... medrzec mowi: Witaj, ..." (powitanie)               zatrzymac = false
-- Lazika zatrzymuje tylko pierwsza linia: powitanie (jak kazde "X mowi: ...")
-- lapie tez aktywny trigger paczki Mowienie/mowa/mowienie, wiec trigger na
-- nim moze byc wylacznie obserwatorem (wl.checkConflicts, CLAUDE.md).
function M.start(zatrzymac)
  local t = M.teraz()
  local S = M.stan
  if S and (t - S.od) < M.MAKS_S then
    -- Alarm juz jest (powitanie przyszlo pierwsze) - dokladamy tylko lazika.
    if zatrzymac and not S.lazikSprawdzony then
      S.lazikSprawdzony = true
      S.lazik = zatrzymajLazika()
      S.gornik = zatrzymajGornika()
      S.drwal = zatrzymajDrwala()
    end
    return false
  end
  S = { od = t, zaangazowany = false, pytan = 0, ostatniePowiadomienie = t }
  M.stan = S
  M.licznik.wizyt = M.licznik.wizyt + 1
  local A = rawget(wl, "alarmy")
  if A and type(A.podswietl) == "function" then A.podswietl("krytyczne") end
  if zatrzymac then
    S.lazikSprawdzony = true
    S.lazik = zatrzymajLazika()
    S.gornik = zatrzymajGornika()
    S.drwal = zatrzymajDrwala()
  end
  if M.dzwiek == nil then M.wybierzDzwiek() end
  M.rysujAlarm(false, S.lazik ~= nil, S.gornik ~= nil, S.drwal ~= nil)
  wolaj("Odpowiedz sam w Mudlecie: " .. M.PROSBA .. ", potem " .. M.ODPOWIEDZ .. ".")
  zaplanuj(M.POWTORZ_S, M.powtorz)
  return true
end

-- Co M.POWTORZ_S, dopoki nikt nie odpowiada.
function M.powtorz()
  local S = M.stan
  if not S or S.zaangazowany or S.wyciszony then return false end
  local minelo = M.teraz() - S.od
  if minelo >= M.MAKS_S then
    S.przebrzmial = true
    alarm("medrzec czeka od " .. mmss(minelo) .. " bez odzewu - przestaje dzwonic")
    return false
  end
  M.zadzwon()
  M.mrugnij()
  if M.teraz() - S.ostatniePowiadomienie >= M.POWIADOM_CO_S then
    S.ostatniePowiadomienie = M.teraz()
    M.powiadom("Medrzec czeka od " .. mmss(minelo) .. ". Wpisz: " .. M.PROSBA)
  end
  -- Krocej niz 100 znakow (zawijanie Mudleta) - ramka wyzej mowi wiecej.
  alarm("MEDRZEC CZEKA " .. mmss(minelo) .. " - " .. M.PROSBA .. ", potem " .. M.ODPOWIEDZ
        .. "  | medrzec cisza")
  zaplanuj(M.POWTORZ_S, M.powtorz)
  return true
end

-- Jestes przy klawiaturze: koniec dzwonienia.
local function zaangazowany()
  local S = M.stan
  if not S then
    -- Np. "reload" w trakcie testu: alarm juz byl, tylko stan przepadl.
    S = { od = M.teraz(), zaangazowany = true, pytan = 0, ostatniePowiadomienie = M.teraz() }
    M.stan = S
  end
  S.zaangazowany = true
  skasujTimer()
  return S
end

-- Trigger "medrzec-pytanie": "Pamietaj ze musisz wypowiedziec odpowiedz."
-- przychodzi po KAZDYM pytaniu. Przypomnienie o "wypowiedz" - przy pierwszym.
function M.pytanie()
  local S = zaangazowany()
  S.pytan = S.pytan + 1
  if not S.podpowiedziano then
    S.podpowiedziano = true
    info("odpowiadaj tak: " .. W.kb("komenda") .. M.ODPOWIEDZ .. "<reset>   (np. wypowiedz plaszcz)")
  end
  return true
end

-- Trigger "medrzec-zla-forma": "Mowisz: ..." albo "Mozesz odpowiedziec tylko
-- wtedy, ..." - poza testem to zwykle linie, wiec nic nie robimy.
function M.zlaForma()
  if not M.stan then return false end
  zaangazowany()
  info(W.kb("uwaga") .. "to sie nie liczy - odpowiedz tylko tak: " .. M.ODPOWIEDZ .. "<reset>")
  return true
end

-- Trigger "medrzec-koniec": zdany (true) albo oblany (false).
function M.koniec(zdany)
  local S = M.stan
  M.stan = nil
  skasujTimer()
  local wznow = S and S.lazik and ("; lazik stoi - " .. jakWznowic(S.lazik)) or ""
  if zdany then
    M.licznik.zdanych = M.licznik.zdanych + 1
    zapiszWynik("zdany", S)
    dobrze("ZDANE - medrzec Cie puscil" .. wznow)
  else
    M.licznik.oblanych = M.licznik.oblanych + 1
    zapiszWynik("OBLANY", S)
    alarm("OBLANE - medrzec ukaral Cie za brak odpowiedzi. 06.10.2026 byla to kula u nogi"
          .. " - sprawdz: i" .. wznow)
  end
  return true
end

function M.cisza()
  local S = M.stan
  if not S then info("medrca nie ma - nie ma czego wyciszac") return false end
  S.wyciszony = true
  skasujTimer()
  info("wyciszone - test dalej trwa: " .. M.PROSBA .. ", potem " .. M.ODPOWIEDZ)
  return true
end

-- Alarm na probe: ta sama ramka, dzwiek, dymek i pasek - bez lazika i bez
-- powtorek. Pokazuje, czy dzwiek w ogole gra.
function M.test()
  M.licznik.prob = M.licznik.prob + 1
  M.wybierzDzwiek()
  M.rysujAlarm(true, false)
  local zagral = M.zadzwon()
  M.powiadom("Proba alarmu: tak bedzie wygladalo powiadomienie, gdy przyjdzie medrzec.")
  M.mrugnij()
  if zagral then
    info("to byla proba - jesli nic nie bylo slychac, sprawdz glosnosc Mudleta w mikserze Windows")
  else
    info(W.kb("uwaga") .. "dzwiek nie zagral - " .. (M.dzwiek
         and ("Mudlet odrzucil plik " .. M.dzwiek .. ": " .. tostring(M.bladDzwieku))
         or ("nie ma zadnego z plikow: " .. table.concat(M.DZWIEKI, ", "))) .. "<reset>")
  end
end

-- ===========================================================================
-- Triggery
-- ===========================================================================

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- Medrzec stoi w lokacji (spis obecnych w trybie krotkim - we wszystkich
-- trzech wizytach w logach druga linia po przeniesieniu). Zatrzymuje lazika
-- (wspolny stan) - nie jest obserwatorem. Na tej linii nie siedzi zaden
-- aktywny trigger starego zestawu (sprawdzone pelnym PCRE na indeksie kolizji).
trigger{
  path = "/nowe/medrzec/start", name = "medrzec-start", active = true,
  patterns = { { "regex", "^[> ]*Tajemniczy surowy medrzec\\.$" } },
  sample = "Tajemniczy surowy medrzec.",
  code = function() M.start(true) end,
}
-- Ponizsze tylko czytaja i wypisuja (stan tego modulu, dzwiek, dymek) -
-- obserwatorzy. Linie "Tajemniczy surowy medrzec mowi: ..." dziela z paczka:
-- jej trigger Mowienie/mowa/mowienie przepisuje kazda mowe do okna rozmow.
trigger{
  path = "/nowe/medrzec/powitanie", name = "medrzec-powitanie", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Tajemniczy surowy medrzec mowi: Witaj, " } },
  sample = "Tajemniczy surowy medrzec mowi: Witaj, Indrze. Jestes tu, by poddac sie probie prawdy? Jesli tak to popros o pytanie.",
  code = function() M.start(false) end,
}
trigger{
  path = "/nowe/medrzec/pytanie", name = "medrzec-pytanie", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Tajemniczy surowy medrzec mowi: Pamietaj ze musisz wypowiedziec odpowiedz" } },
  sample = "Tajemniczy surowy medrzec mowi: Pamietaj ze musisz wypowiedziec odpowiedz.",
  code = function() M.pytanie() end,
}
trigger{
  path = "/nowe/medrzec/koniec", name = "medrzec-koniec", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Tajemniczy surowy medrzec mowi: Pomyslnie przesz" },
    { "regex", "^[> ]*Tajemniczy surowy medrzec mowi: Nie udalo ci sie zdac tej proby" },
  },
  sample = "Tajemniczy surowy medrzec mowi: Nie udalo ci sie zdac tej proby. Klamstwo lub niepewnosc skazaly cie na kare. Niech to bedzie dla ciebie nauczka.",
  code = function()
    M.koniec((rawget(_G, "line") or ""):find("Pomyslnie przesz", 1, true) ~= nil)
  end,
}
-- "Mowisz" dzieli linie z przechwytywaniem rozmow w profilu - nam wystarczy
-- przeczytac, ze w tescie poszlo mowienie zamiast "wypowiedz".
trigger{
  path = "/nowe/medrzec/zla-forma", name = "medrzec-zla-forma", active = true, obserwator = true,
  patterns = {
    { "regex", "^[> ]*Mowisz[ :]" },
    { "regex", "^[> ]*Mozesz odpowiedziec tylko wtedy, gdy ktos ci cos powiedzial\\." },
  },
  sample = "Mozesz odpowiedziec tylko wtedy, gdy ktos ci cos powiedzial.",
  code = function() M.zlaForma() end,
}

-- ===========================================================================
-- Karta i komendy
-- ===========================================================================

function M.pokaz()
  local k = W.kb
  if M.dzwiek == nil then M.wybierzDzwiek() end
  local S = M.stan
  T.naglowek("MEDRZEC", S and "TEST TRWA" or "alarm antybotowy")
  T.pusta()
  T.wiersz("kiedy", "gra przenosi Cie do 'Posrod mgiel' (do medrca)")
  T.wiersz("alarm", "ramka, dzwiek co " .. M.POWTORZ_S .. " s, dymek Windows, pasek")
  T.wiersz("lazik", "staje od razu - po tescie wznawiasz go sam")
  T.przegroda()
  T.wiersz("1.", M.PROSBA, W.KB.komenda)
  T.wiersz("2.", M.ODPOWIEDZ, W.KB.komenda)
  T.wiersz("", "' (mowienie) ani 'odpowiedz' sie NIE licza")
  T.wiersz("3.", "trzy dobre odpowiedzi = zdane")
  T.wiersz("", "zla odpowiedz: probuj dalej albo popros o nowe pytanie")
  T.przegroda()
  T.wiersz("dzwiek", M.dzwiek and W.skroc(M.dzwiek, 59) or "BRAK - zaden plik z listy nie istnieje",
           (not M.dzwiek) and W.KB.zle or nil)
  if S then
    T.wiersz("teraz", "medrzec od " .. mmss(M.teraz() - S.od)
             .. (S.zaangazowany and (", pytan " .. S.pytan) or ", czeka na Ciebie")
             .. (S.wyciszony and ", wyciszony" or ""))
  end
  T.wiersz("ta sesja", "wizyt " .. M.licznik.wizyt .. ", zdanych " .. M.licznik.zdanych
           .. ", oblanych " .. M.licznik.oblanych .. ", dzwonkow " .. M.licznik.dzwonkow)
  for i = #M.wyniki, 1, -1 do
    local o = M.wyniki[i]
    T.wiersz(o.kiedy, o.wynik .. " po " .. mmss(o.trwal) .. ", pytan " .. o.pytan)
  end
  T.pusta()
  local pomoc = "medrzec test - alarm na probe;  medrzec cisza - wycisz"
  T.linia(k("komenda") .. pomoc .. "<reset>", #pomoc)
  T.stopka()
end

wl.komenda{
  komenda = "medrzec", regex = "^medrzec$", sample = "medrzec", grupa = "alarmy",
  opis = "test antybotowy (medrzec): jak go zdac i czym Cie zawola alarm",
  podkomendy = {
    { "medrzec test", "alarm na probe: ramka, dzwiek, dymek Windows - sprawdz, czy slychac" },
    { "medrzec cisza", "przestan dzwonic w trwajacym tescie (test dalej trwa)" },
  },
  code = function() M.pokaz() end,
}
wl.komenda{
  komenda = "medrzec test|cisza", regex = "^medrzec (test|cisza)$", sample = "medrzec test",
  grupa = "alarmy", ukryta = true,
  opis = "drugi alias tej samej komendy (podkomendy w spisie pod 'medrzec')",
  code = function()
    if matches[2] == "test" then M.test() else M.cisza() end
  end,
}

end
