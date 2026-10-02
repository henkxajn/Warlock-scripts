-- ---------------------------------------------------------------------------
-- modules/sloiki.lua - sloiki na ziola: sortowanie wg gatunku, przesypywanie,
-- licznik zapelnienia (wl.sloiki).
--
-- PO CO. Zbieranie ziol to "otworz sloik; wloz ziola do sloika; zamknij
-- sloik" po kazdym znalezisku (alias /slo), a potem wszystko laduje w jednym
-- sloiku: 19.09.2026 dwa pelne sloiki mialy ~48 kwiatow paproci (22 zl sztuka)
-- wymieszanych z ~80 paprotkami (7 s) i reszta. Rozdzielenie tego recznie to
-- "otworz sloik; wez X ze sloika; zamknij sloik; otworz drugi sloik; wloz X
-- do drugiego sloika; zamknij drugi sloik" - dla kazdego gatunku osobno.
--
-- CO ROBI.
--   1. Reguly "gatunek -> sloik" (sloiki regula kwiat paproci = 2). Gdy
--      zielnik zglosi znalezisko (Znajdujesz X / Nie znajdujesz tego co
--      chciales, lecz... X / linia z kwiatem paproci), modul sam wysyla
--      "otworz S; wloz X do S; zamknij S" do WLASCIWEGO sloika - paprotka
--      i kwiat, ktore przychodza razem, ida do dwoch roznych. Wysylka jest
--      zbierana przez chwile (S.OPOZNIENIE_S), zeby dwa znaleziska do tego
--      samego sloika otworzyly go raz. Wlaczane: sloiki auto wl.
--      Szukanie zostaje reczne - jeden klawisz, jedno "szukaj". Modul
--      reaguje tylko na to, co gra odpisala; zadnych petli bez gracza.
--   2. Przesypywanie na zadanie: sloiki przesyp kwiat paproci z 1 do 2
--      (albo "wszystko", albo "reszta" = wszystko poza gatunkami z regula
--      na sloik zrodlowy). Nazwy ziol bierze z zielnika i odmienia w liczbie
--      mnogiej ("wez czerwonozlote pozwijane kwiaty ze sloika" - jedna
--      komenda bierze wszystkie sztuki; tak dziala stary alias /dosloika:
--      "wez wlosiaste liscie z drugiego woreczka").
--   3. Licznik: co wlozyles (Wkladasz X do otwartego ... sloika) z wagami
--      z zielnika; ostrzega przy 80/90 %, a "X jest zbyt ciezka i nie
--      wejdzie do ... sloika" oznacza sloik jako pelny i UCZY pojemnosci.
--      Zmierzone 19.09.2026: dwa sloiki po ~66 ziol i ~680 g.
--   4. NOWY SLOIK PO PELNYM (uzytkownik 21.09.2026: "jedyne czego mi brakuje
--      to aby sam wyciagal nowy sloik jak obecny bedzie w 100% zapelniony"):
--      po "zbyt ciezki" modul wysyla "wez sloik z plecaka"; gra odpowiada
--      "Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego
--      mocnego plecaka." i NOWY SLOIK STAJE SIE 1. (log 21.09: zaraz potem
--      "otworz sloik" otwieralo nowy, a "Wkladasz X i Y" wchodzilo bez
--      "zbyt ciezki"). Liczniki przesuwaja sie w gore (dawny 1. jest 2.),
--      reguly numerowane tez (ta na pelny sloik -> 1., inne +1), a ziola
--      z rak ida do nowego: "otworz sloik; wloz ziola do sloika; zamknij
--      sloik". Reczna zmiana w logu 21.09 trafiala w srodek szukania
--      ("W tej chwili wykonujesz inna czynnosc") i NIE przesuwala licznika
--      - stad "1. sloik PELNY (143 ziol, ~1396 g)" i zapamietana
--      "pojemnosc" 2101 g (naprawione: LIMIT_G_MAX). Wylaczane: sloiki nowy wyl.
--   5. POJEMNIK DO WYBORU (uzytkownik 21.09.2026: "3 wybory: sloik, woreczek,
--      plecak - w grze jest bug: ziola chowane do plecaka nie wysuszaja sie
--      i nie znikaja"): sloiki pojemnik sloik|woreczek|plecak (to samo:
--      lazik pojemnik ...). Plecak jest u gracza ZAWSZE otwarty ("Skorzany
--      mocny plecak juz jest otwarty." 47x w logach, nigdy zamkniety), wiec
--      idzie samo "wloz X do plecaka" -> "Wkladasz X do otwartego skorzanego
--      mocnego plecaka." (575x). Woreczek: "otworz woreczek; wloz X do
--      woreczka; zamknij woreczek" przez analogie do sloika - gracz woreczka
--      nie mial (stary lazik: 28x "Wloz co do czego?"), NIE SPRAWDZONE.
--      Reguly gatunek -> sloik, liczniki i wymiana po pelnym dzialaja tylko
--      dla sloikow; pelny plecak/woreczek ("zbyt ciezki i nie wejdzie do
--      ... plecaka" - brzmienie przez analogie) zatrzymuje lazika.
--
-- ADRESOWANIE SLOIKOW. Gra rozroznia sloiki po kolorze ("czerwonawy sloik";
-- w sklepie z ekwipunkiem Aer-morkir: niebieskawy, czerwonawy, zielonkawy,
-- ~8 sr) albo po kolejnosci ("drugi sloik", "trzeci sloik"). Kolejnosc
-- zmienia sie, gdy chowasz sloik do plecaka - kolor jest pewniejszy. Tutaj
-- sloik to: liczba 1-8, slowo "sloik" (= 1) albo przymiotnik koloru.
--
-- Komendy: sloiki, sloiki regula [gatunek] = [sloik], sloiki regula reszta
--   = [sloik], sloiki regula usun [gatunek], sloiki auto wl|wyl, sloiki
--   przesyp [co] z [nr] do [nr], sloiki wyzeruj [nr], sloiki biezacy [nr],
--   wl sloiki. W pomocy NIE piszemy "[A]"/"[B]" - gracz wpisal doslownie
--   "z B do A" i do gry poszlo "otworz b sloik" (19.09.2026).
-- SPRAWDZONE W GRZE 19.09.2026 wieczorem: "wez czerwonozlote pozwijane
-- kwiaty ze sloika" bierze wszystkie sztuki naraz ("Bierzesz 50 ..."),
-- "otworz drugi sloik" / "z drugiego sloika" dzialaja. Gdy sloik docelowy
-- nie ma miejsca, gra wklada ile wejdzie ("Wkladasz 13 ...") i MILCZY
-- o reszcie - zostaje w rekach; modul odklada ja do sloika zrodlowego
-- (S.rozliczPrzesyp). Po liczebniku 5+ gra pisze DOPELNIACZ ("50
-- czerwonozlotych pozwijanych kwiatow") - liczby mnogiej uczymy tylko
-- z 2-4 (Z.zapamietajMnoga z liczebnikiem).
-- NIE SPRAWDZONE: "otworz czerwonawy sloik" (oba sloiki gracza sa
-- niebieskawe - adresuje je numerami, jak "ob drugi sloik").
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.baza and wl.widok and wl.zielnik and wl.lup,
       "sloiki wymagaja wl.txt, wl.baza, wl.widok, wl.zielnik i wl.lup")

local S = {}
wl.sloiki = S

local txt, W, Z, lup = wl.txt, wl.widok, wl.zielnik, wl.lup
local K = W.karta

-- ===========================================================================
-- Stale
-- ===========================================================================

S.OPOZNIENIE_S = 0.5      -- ile czekac po znalezisku, zanim wysle komendy (zielnik wysyla "ocen" po 0,1 s)
S.LIMIT_G_DOMYSLNY = 680  -- pojemnosc sloika w gramach (dwa sloiki z 19.09.2026: ~66 ziol / ~680 g)
S.LIMIT_G_MIN = 600       -- nauczona pojemnosc ponizej tego to niedoliczony sloik (19.09: "441 g" z licznika zaczetego w polowie)
S.LIMIT_G_MAX = 1000      -- powyzej tego to licznik z DWOCH sloikow (21.09: 1396 i 2101 g po recznej zmianie bez przesuniecia)
S.WYMIANA_S = 5           -- ile czekac na "Bierzesz ... sloik z ... plecaka" po "wez sloik z plecaka"
S.WYMIANA_ZAJETY_S = 6    -- "W tej chwili wykonujesz inna czynnosc" na "wez sloik" (np. /slo;szukaj - gra juz szuka): ponow po
S.WYMIANA_PROB = 3        -- tyle razy najwyzej
S.KOMENDA_NOWY = "wez sloik z plecaka"                                      -- tak robil to gracz (log 21.09, 3x)
S.KOMENDY_WLOZ = { "otworz sloik", "wloz ziola do sloika", "zamknij sloik" }  -- alias /slo gracza: cale ziola z rak
S.PROGI = { 0.8, 0.9 }    -- ostrzezenia o zapelnieniu
S.WAGA_DOMYSLNA_G = 8     -- waga ziola, ktorego zielnik jeszcze nie wazyl

S.PORZADKOWE = { "", "drugi", "trzeci", "czwarty", "piaty", "szosty", "siodmy", "osmy" }
S.ROZLICZ_PO_S = 8        -- ile czekac na odpowiedzi gry po przesypie, zanim rozliczymy, co wrocilo do rak

-- ===========================================================================
-- Baza
-- ===========================================================================

local reguly = wl.baza.otworz{
  nazwa = "wlsloiki", tabela = "reguly",
  pola = { gatunek = "", sloik = "" },     -- gatunek "*" = reszta
  klucz = { "gatunek" },
}
local stan = wl.baza.otworz{
  nazwa = "wlsloikistan", tabela = "stan",
  -- pewny = 1: licznik liczony od stanu znanego (rysunek "ob sloik", zerowanie);
  -- tylko taki uczy pojemnosci przy "zbyt ciezka"
  pola = { sloik = "", ile = 0, gramy = 0, pelny = 0, limit = 0, pewny = 0, ostatni = "" },
  klucz = { "sloik" },
}
local ustawienia = wl.baza.otworz{
  nazwa = "wlsloikiust", tabela = "ustawienia",
  pola = { klucz = "", wartosc = "" },
  klucz = { "klucz" },
}
S.reguly, S.stan = reguly, stan

local function ust(klucz, domyslna)
  local w = ustawienia:jeden{ klucz = klucz }
  if w and w.wartosc ~= "" then return w.wartosc end
  return domyslna
end
local function ustaw(klucz, wartosc)
  ustawienia:zapisz{ klucz = klucz, wartosc = tostring(wartosc) }
end

S.POJEMNIKI = {
  sloik    = { do_ = "do sloika",    otworz = true,  opis = "sloik (reguly, liczniki, nowy po pelnym)" },
  woreczek = { do_ = "do woreczka",  otworz = true,  opis = "woreczek (otworz / wloz / zamknij)" },
  plecak   = { do_ = "do plecaka",   otworz = false, opis = "plecak (zawsze otwarty; ziola w plecaku nie schna)" },
}
S.ust = { auto = ust("auto", "0") == "1", nowy = ust("nowy", "1") == "1", pojemnik = ust("pojemnik", "sloik") }
if not S.POJEMNIKI[S.ust.pojemnik] then S.ust.pojemnik = "sloik" end
S.licznik = { schowane = 0, wysylek = 0, przesypan = 0, wlozone = 0, pelne = 0, zwroty = 0, wymian = 0, brakSloika = 0 }
S.biezacy = ust("biezacy", "1")
S.wymiana = nil
-- Pojemnosc nauczona z licznika, ktory nie zostal przesuniety przy zmianie
-- sloika (21.09.2026: 2101 g) - wyzej niz S.LIMIT_G_MAX = smiec: wracamy do domyslnej.
do
  local ogolny = tonumber(ust("limit", "")) or 0
  if ogolny > S.LIMIT_G_MAX then
    ustaw("limit", "")
    S.limitOdrzucony = ogolny
  end
  for _, st in ipairs(stan:wszystko()) do
    if (tonumber(st.limit) or 0) > S.LIMIT_G_MAX then st.limit = 0; stan:zapisz(st) end
  end
end     -- { pelnyId, ziolo, od, faza = "biore" | "wkladam" } - trwa branie nowego sloika

local function teraz() return os.date("%Y-%m-%d %H:%M") end

local function prefiks()
  return "\n" .. W.kz("ozdoba") .. "(sloiki)<reset> "
end
local function info(tekst) cecho(prefiks() .. tekst .. "\n") end
local function blad(tekst) cecho(prefiks() .. W.kz("zle") .. tekst .. "<reset>\n") end

local function wyslij(komenda)
  local f = rawget(_G, "send")
  if type(f) ~= "function" then return false end
  f(komenda, false)
  return true
end
S.wyslij = wyslij     -- podmieniane w testach

local function poCzasie(sekundy, fn)
  local t = rawget(_G, "tempTimer")
  if type(t) ~= "function" then fn(); return end
  wl.remember("timers", t(sekundy, fn))
end

-- ===========================================================================
-- Sloik: z tego, co wpisal gracz, do tego, co rozumie gra
-- ===========================================================================

-- Dopelniacz przymiotnika: czerwonawy -> czerwonawego, drugi -> drugiego.
local function dopelniacz(przym)
  if przym == "" then return "" end
  if przym:sub(-1) == "i" then return przym .. "ego" end
  if przym:sub(-1) == "y" then return przym:sub(1, -2) .. "ego" end
  return przym
end

-- Do postaci podstawowej: "czerwonawego" -> "czerwonawy", "drugiego" -> "drugi",
-- "sloika" -> "sloik".
local function podstawa(slowo)
  slowo = txt.norm(slowo)
  if slowo == "sloika" or slowo == "sloiku" or slowo == "sloikiem" then return "sloik" end
  if slowo:sub(-4) == "iego" then return slowo:sub(1, -4) end
  if slowo:sub(-3) == "ego" then return slowo:sub(1, -4) .. "y" end
  return slowo
end

-- S.sloik("2") / S.sloik("czerwonawy") / S.sloik("sloik") ->
--   { id, przym, mianownik = "drugi sloik", dopelniacz = "drugiego sloika",
--     z = "z drugiego sloika", do_ = "do drugiego sloika", opis = "2. sloik" }
-- albo nil + powod.
function S.sloik(spec)
  spec = txt.clean(tostring(spec or ""))
  if spec == "" then return nil, "podaj sloik: numer (1-8) albo kolor (czerwonawy)" end
  local slowa = {}
  for w in spec:gmatch("%S+") do slowa[#slowa + 1] = podstawa(w) end
  -- "drugi sloik" / "czerwonawy sloik" / "sloik" -> zdejmij rzeczownik
  if #slowa >= 2 and slowa[#slowa] == "sloik" then slowa[#slowa] = nil end
  if #slowa ~= 1 then return nil, "nie rozumiem sloika '" .. spec .. "'" end
  local s = slowa[1]
  local n = tonumber(s)
  local id, przym
  if n then
    if n < 1 or n > #S.PORZADKOWE or n ~= math.floor(n) then return nil, "numer sloika to 1-" .. #S.PORZADKOWE end
    id, przym = tostring(n), S.PORZADKOWE[n]
  elseif s == "sloik" or s == "pierwszy" then
    id, przym = "1", ""
  else
    for i, p in ipairs(S.PORZADKOWE) do
      if p == s then id, przym = tostring(i), p end
    end
    if not id then
      -- kolor to przymiotnik: co najmniej 3 litery, konczy sie na -y/-i
      -- (czerwonawy, niebieskawy, zielonkawy). "b" i "a" z pomocy
      -- ("z [A] do [B]") lecialy do gry jako "otworz b sloik" (19.09.2026).
      if not s:match("^[a-z%-]+$") or #s < 3 or not s:match("[yi]$") then
        return nil, "'" .. s .. "' to nie sloik - podaj numer 1-" .. #S.PORZADKOWE
                    .. " (jak w 'ob drugi sloik') albo kolor, np. czerwonawy"
      end
      id, przym = s, s
    end
  end
  local mian = (przym ~= "" and (przym .. " ") or "") .. "sloik"
  local dop = (przym ~= "" and (dopelniacz(przym) .. " ") or "") .. "sloika"
  return {
    id = id, przym = przym, mianownik = mian, dopelniacz = dop,
    z = (przym == "" and "ze " or "z ") .. dop, do_ = "do " .. dop,
    opis = n and (id .. ". sloik") or (przym ~= "" and (przym .. " sloik") or "sloik"),
  }
end

-- Czy to sloik bez zgadywania: numer, porzadkowy albo kolor, ktory juz
-- wystepuje w regulach lub liczniku.
function S.znanySloik(spec)
  local sl = S.sloik(spec)
  if not sl then return nil end
  if tonumber(sl.id) then return sl end
  for _, r in ipairs(reguly:wszystko()) do if r.sloik == sl.id then return sl end end
  for _, st in ipairs(stan:wszystko()) do if st.sloik == sl.id then return sl end end
  return nil
end

-- Id sloika z opisu w linii gry ("otwartego szklanego niebieskawego sloika"):
-- kolor, jesli ktorys sloik z regul/stanu tak sie nazywa; inaczej biezacy.
function S.idZOpisu(opis)
  local n = txt.norm(opis or "")
  local znane = {}
  for _, r in ipairs(reguly:wszystko()) do znane[r.sloik] = true end
  for _, s in ipairs(stan:wszystko()) do znane[s.sloik] = true end
  for slowo in n:gmatch("%S+") do
    local p = podstawa(slowo)
    if znane[p] and not tonumber(p) then return p end
  end
  return S.biezacy or "1"
end

-- ===========================================================================
-- Ile sloikow naprawde niose
-- ===========================================================================
-- 26.09.2026: w bazie stala regula "jemiola -> sloik 23.", a gracz mial przy
-- sobie JEDEN sloik. Kazde "Bierzesz ... sloik z ... plecaka" przesuwalo
-- numery o 1 w gore (S.przesunWGore), a w dol schodzily tylko wtedy, gdy gra
-- powiedziala "Wkladasz ... sloik do ... plecaka" - czyli prawie nigdy, bo
-- sloik zwykle zostaje w rekach. Po kilkunastu takich wyjeciach numer uciekl
-- poza skale. Skutek byl CICHY: S.sloik("23") odmawia (numer sloika to 1-8),
-- a S.komendyDlaKolejki pomijalo wtedy cala grupe - jemiola nie trafialaby do
-- zadnego sloika i nikt by sie o tym nie dowiedzial.
--
-- Lekarstwo jest tam, gdzie prawda: w linii "Masz przy sobie ..." (odpowiedz
-- na "i"). Ona wylicza to, co niesiesz LUZEM - a wlasnie taka jest numeracja
-- sloikow w grze ("drugi sloik"). Sloiki lezace w plecaku to zapas i do
-- numeracji sie nie licza (w rysunku plecaka siedza pod "POJEMNIKI").

S.MAKS_SLOIKOW = #S.PORZADKOWE    -- 8 - tyle nazywa gra ("osmy sloik")

-- Liczebniki gry przy rzeczowniku w liczbie mnogiej.
local ILE_SLOW = { jeden = 1, dwa = 2, trzy = 3, cztery = 4, piec = 5,
                   szesc = 6, siedem = 7, osiem = 8, dziewiec = 9, dziesiec = 10 }

-- "Masz przy sobie dwa zamkniete szklane sloiki, bladoniebieski opal i ..."
-- -> 2. Zwraca liczbe albo nil, gdy linia nie wyglada na wyliczenie.
function S.policzSloiki(wyliczenie)
  local tekst = txt.clean(wyliczenie or "")
  if tekst == "" then return nil end
  local ile = 0
  for _, czesc in ipairs(lup.rozdziel(tekst)) do
    local n = txt.norm(czesc)
    -- rzeczownik jest ostatni: "sloik" / "sloiki" / "sloikow"
    local ostatnie = n:match("(%S+)$") or ""
    if ostatnie == "sloik" or ostatnie == "sloiki" or ostatnie == "sloikow" then
      local pierwsze = n:match("^(%S+)") or ""
      ile = ile + (tonumber(pierwsze) or ILE_SLOW[pierwsze] or 1)
    end
  end
  return ile
end

-- Zapamietuje, ile sloikow niesiemy, i sprowadza numery ponad te liczbe
-- z powrotem na ziemie. Zwraca liczbe sloikow i opis poprawek.
function S.ileSloikow(ile)
  ile = tonumber(ile)
  if ile == nil then return nil end
  S.wReku = ile
  if ile < 1 then return ile, {} end          -- wszystkie w plecaku: nie ma czego przycinac
  return ile, S.przytnijNumery(ile)
end

-- Numer wyzszy niz 'maks' nie wskazuje na zaden sloik. Reguly sciagamy do
-- 'maks' (zamiast kasowac - pomylke widac i cofa sie ja jednym wpisem),
-- liczniki po prostu znikaja, bo nie ma czego liczyc.
function S.przytnijNumery(maks)
  maks = math.max(1, math.min(tonumber(maks) or S.MAKS_SLOIKOW, S.MAKS_SLOIKOW))
  local zmiany = {}
  for _, r in ipairs(reguly:wszystko()) do
    local n = tonumber(r.sloik)
    if n and n > maks then
      reguly:zapisz{ gatunek = r.gatunek, sloik = tostring(maks) }
      zmiany[#zmiany + 1] = (r.gatunek == "*" and "reszta" or S.nazwaGatunku(r.gatunek))
                            .. ": " .. n .. ". -> " .. maks .. "."
    end
  end
  for _, st in ipairs(stan:wszystko()) do
    local n = tonumber(st.sloik)
    if n and n > maks then stan:usun{ sloik = st.sloik } end
  end
  local b = tonumber(S.biezacy)
  if b and b > maks then S.biezacy = tostring(maks); ustaw("biezacy", S.biezacy) end
  if #zmiany > 0 then
    blad("regula wskazywala na sloik, ktorego nie masz (niesiesz ich " .. maks
         .. ") - poprawione: " .. table.concat(zmiany, ", ")
         .. "  Sprawdz, czy to ten sloik: sloiki regula [gatunek] = [nr]")
  end
  return zmiany
end

-- ===========================================================================
-- Reguly: gatunek -> sloik
-- ===========================================================================

-- Pisownia gatunku jak w zielniku ("Kwiat paproci"), gdy zielnik go zna;
-- reguly trzymaja klucz znormalizowany.
function S.nazwaGatunku(klucz)
  local n = txt.norm(klucz or "")
  for _, w in ipairs(Z.ziola:wszystko()) do
    if txt.norm(w.gatunek or "") == n then return w.gatunek end
  end
  return klucz
end

function S.regulaDla(gatunek)
  gatunek = txt.norm(gatunek or "")
  if gatunek == "" then return nil end
  local r = reguly:jeden{ gatunek = gatunek }
  return r and r.sloik or nil
end

function S.reszta()
  local r = reguly:jeden{ gatunek = "*" }
  return r and r.sloik or nil
end

-- Dokad z tym znaleziskiem: regula gatunku, potem "reszta", potem sloik 1.
function S.dokad(wpis)
  local gat = wpis and wpis.gatunek or ""
  return S.regulaDla(gat) or S.reszta() or "1", gat
end

function S.ustawRegule(gatunek, sloikSpec)
  local s, err = S.sloik(sloikSpec)
  if not s then return nil, err end
  local g = txt.norm(gatunek)
  if g == "reszta" or g == "*" or g == "wszystko" then g = "*" end
  if g == "" then return nil, "podaj gatunek (jak w zielniku) albo 'reszta'" end
  reguly:zapisz{ gatunek = g, sloik = s.id }
  return s
end

function S.usunRegule(gatunek)
  local g = txt.norm(gatunek)
  if g == "reszta" then g = "*" end
  local byla = reguly:jeden{ gatunek = g }
  if not byla then return false end
  reguly:usun{ gatunek = g }
  return true
end

-- ===========================================================================
-- Sortowanie w locie
-- ===========================================================================

S.kolejka = {}          -- { { biernik=, sloikId= } ... } - czeka na wysylke
S.czekaWysylka = false

-- Wola zielnik po kazdym znalezisku (Z.znaleziono). Nic nie wysyla od razu:
-- paprotka i kwiat paproci przychodza w jednej chwili, a "ocen" zielnika
-- wychodzi po 0,1 s - zbieramy i wysylamy razem po S.OPOZNIENIE_S.
function S.poZnalezieniu(biernik, wpis)
  if not S.ust.auto then return false end
  biernik = txt.clean(biernik or "")
  if biernik == "" then return false end
  local sloikId = S.ust.pojemnik == "sloik" and S.dokad(wpis) or S.ust.pojemnik
  S.kolejka[#S.kolejka + 1] = { biernik = biernik, sloikId = sloikId, gatunek = wpis and wpis.gatunek or "" }
  if not S.czekaWysylka then
    S.czekaWysylka = true
    poCzasie(S.OPOZNIENIE_S, function() S.oproznijKolejke() end)
  end
  return true
end

-- Komendy dla kolejki: pogrupowane po sloiku, w kolejnosci pierwszego
-- wystapienia; kazdy sloik otwierany i zamykany raz.
function S.komendyDlaKolejki(kolejka)
  local grupy, kolejnosc = {}, {}
  for _, k in ipairs(kolejka) do
    if not grupy[k.sloikId] then grupy[k.sloikId] = {}; kolejnosc[#kolejnosc + 1] = k.sloikId end
    table.insert(grupy[k.sloikId], k.biernik)
  end
  local komendy, opis = {}, {}
  for _, id in ipairs(kolejnosc) do
    local poj = S.POJEMNIKI[id]
    local s = (id ~= "sloik" and poj) and nil or S.sloik(id)
    -- Sloik spoza skali (np. regula sciagnieta z 23. juz po zlozeniu kolejki):
    -- nie wolno go po cichu pominac - ziolo zostaloby w rekach bez slowa.
    if not s and not poj then
      s = S.sloik("1")
      blad("regula wskazywala sloik " .. tostring(id) .. ", ktorego nie ma - wkladam do 1. sloika"
           .. " (popraw: sloiki regula [gatunek] = [nr])")
    end
    if poj and id ~= "sloik" then
      -- woreczek / plecak: jeden pojemnik, bez numeracji
      if poj.otworz then komendy[#komendy + 1] = "otworz " .. id end
      for _, b in ipairs(grupy[id]) do komendy[#komendy + 1] = "wloz " .. b .. " " .. poj.do_ end
      if poj.otworz then komendy[#komendy + 1] = "zamknij " .. id end
      opis[#opis + 1] = table.concat(grupy[id], ", ") .. " -> " .. id
    elseif s then
      komendy[#komendy + 1] = "otworz " .. s.mianownik
      for _, b in ipairs(grupy[id]) do komendy[#komendy + 1] = "wloz " .. b .. " " .. s.do_ end
      komendy[#komendy + 1] = "zamknij " .. s.mianownik
      -- bez "<" w tresci: cecho wzielby "<- dluga" za znacznik koloru
      opis[#opis + 1] = table.concat(grupy[id], ", ") .. " -> " .. s.opis
    end
  end
  return komendy, opis
end

function S.oproznijKolejke()
  S.czekaWysylka = false
  local kolejka = S.kolejka
  S.kolejka = {}
  if #kolejka == 0 then return 0 end
  local komendy, opis = S.komendyDlaKolejki(kolejka)
  for _, k in ipairs(komendy) do wyslij(k) end
  S.biezacy = kolejka[#kolejka].sloikId
  S.licznik.schowane = S.licznik.schowane + #kolejka
  S.licznik.wysylek = S.licznik.wysylek + 1
  info(W.kz("drugoplan") .. table.concat(opis, "; ") .. "<reset>")
  return #komendy
end

-- ===========================================================================
-- Przesypywanie
-- ===========================================================================

-- Nazwy (liczba mnoga) ziol pasujacych do "co": gatunek z zielnika, nazwa
-- z gry albo slowo. Gdy zielnik nic nie zna - "co" idzie do gry doslownie.
function S.nazwyDla(co)
  local n = txt.norm(co)
  local wpisy, widziane = {}, {}
  for _, w in ipairs(Z.ziola:wszystko()) do
    local g = txt.norm(w.gatunek or "")
    local pasuje = (g ~= "" and (g == n or g:find(n, 1, true)))
                   or txt.norm(w.nazwa) == n or txt.norm(w.biernik or "") == n
                   or txt.norm(w.mnoga or "") == n
    if pasuje and not widziane[w.klucz] then widziane[w.klucz] = true; wpisy[#wpisy + 1] = w end
  end
  local nazwy = {}
  for _, w in ipairs(wpisy) do
    local f = Z.formaMnoga(w)
    nazwy[#nazwy + 1] = f
  end
  if #nazwy == 0 then nazwy[1] = txt.clean(co) end
  return nazwy, wpisy
end

-- Plan przesypania: lista komend + opis. co = gatunek | nazwa | "wszystko" | "reszta".
function S.planPrzesypu(co, zA, doB)
  local A, errA = S.sloik(zA)
  if not A then return nil, "sloik zrodlowy: " .. errA end
  local B, errB = S.sloik(doB)
  if not B then return nil, "sloik docelowy: " .. errB end
  if A.id == B.id then return nil, "to ten sam sloik" end
  co = txt.clean(co or "")
  local n = txt.norm(co)
  local komendy, opis = {}, ""
  if n == "wszystko" then
    komendy = {
      "otworz " .. A.mianownik, "wez ziola " .. A.z, "zamknij " .. A.mianownik,
      "otworz " .. B.mianownik, "wloz ziola " .. B.do_, "zamknij " .. B.mianownik,
    }
    opis = "wszystkie ziola: " .. A.opis .. " -> " .. B.opis
  elseif n == "reszta" then
    -- zostaja w A gatunki z regula na A; reszta idzie do B
    local zostaja = {}
    for _, r in ipairs(reguly:wszystko()) do
      if r.sloik == A.id and r.gatunek ~= "*" then
        for _, nazwa in ipairs(S.nazwyDla(r.gatunek)) do zostaja[#zostaja + 1] = nazwa end
      end
    end
    if #zostaja == 0 then
      return nil, "zadna regula nie trzyma niczego w " .. A.opis .. " - najpierw: sloiki regula [gatunek] = " .. A.id
    end
    komendy = { "otworz " .. A.mianownik, "wez ziola " .. A.z }
    for _, nazwa in ipairs(zostaja) do komendy[#komendy + 1] = "wloz " .. nazwa .. " " .. A.do_ end
    komendy[#komendy + 1] = "zamknij " .. A.mianownik
    komendy[#komendy + 1] = "otworz " .. B.mianownik
    komendy[#komendy + 1] = "wloz ziola " .. B.do_
    komendy[#komendy + 1] = "zamknij " .. B.mianownik
    opis = "reszta (poza: " .. table.concat(zostaja, ", ") .. "): " .. A.opis .. " -> " .. B.opis
  else
    if co == "" then return nil, "co przesypac? gatunek, nazwa ziola, 'wszystko' albo 'reszta'" end
    local nazwy, wpisy = S.nazwyDla(co)
    komendy = { "otworz " .. A.mianownik }
    for _, nazwa in ipairs(nazwy) do komendy[#komendy + 1] = "wez " .. nazwa .. " " .. A.z end
    komendy[#komendy + 1] = "zamknij " .. A.mianownik
    komendy[#komendy + 1] = "otworz " .. B.mianownik
    for _, nazwa in ipairs(nazwy) do komendy[#komendy + 1] = "wloz " .. nazwa .. " " .. B.do_ end
    komendy[#komendy + 1] = "zamknij " .. B.mianownik
    opis = table.concat(nazwy, ", ") .. ": " .. A.opis .. " -> " .. B.opis
          .. (#wpisy == 0 and "  (zielnik nie zna - nazwa wyslana doslownie)" or "")
  end
  return komendy, opis, A, B
end

function S.przesyp(co, zA, doB)
  local komendy, opis, A, B = S.planPrzesypu(co, zA, doB)
  if not komendy then blad(opis) return false end
  S.rozpocznijPrzesyp(A, B, komendy)
  for _, k in ipairs(komendy) do wyslij(k) end
  S.licznik.przesypan = S.licznik.przesypan + 1
  info(opis)
  cecho("          " .. W.kz("drugoplan") .. table.concat(komendy, "; ") .. "<reset>\n")
  return true
end

-- ===========================================================================
-- Licznik zapelnienia
-- ===========================================================================

local function wagaZiola(nazwa)
  local w = Z.poBierniku(nazwa)
  if not w then
    local P = rawget(wl, "plecak")
    local pasuje = P and P.taSamaNazwa
    if pasuje then
      for _, z in ipairs(Z.ziola:wszystko()) do
        if pasuje(nazwa, z.nazwa) or (z.biernik ~= "" and pasuje(nazwa, z.biernik)) or (z.mnoga ~= "" and txt.norm(z.mnoga) == txt.norm(nazwa)) then
          w = z; break
        end
      end
    end
  end
  if w and (tonumber(w.waga) or 0) > 0 then return tonumber(w.waga), w end
  return S.WAGA_DOMYSLNA_G, w
end

function S.stanSloika(id)
  local s = stan:jeden{ sloik = id }
  if not s then
    stan:zapisz{ sloik = id, ile = 0, gramy = 0, pelny = 0, limit = 0, ostatni = teraz() }
    s = stan:jeden{ sloik = id }
  end
  return s
end

function S.limit(s)
  if s and (tonumber(s.limit) or 0) >= S.LIMIT_G_MIN then return tonumber(s.limit) end
  local ogolny = tonumber(ust("limit", "")) or 0
  if ogolny >= S.LIMIT_G_MIN then return ogolny end
  return S.LIMIT_G_DOMYSLNY
end

-- "dwa rozowe miesiste kwiaty, lekki rozowawy kwiat" -> { {ile, nazwa} ... };
-- formy mnogie (ile >= 2) trafiaja do zielnika.
function S.rozbierzListe(tekst)
  local out = {}
  for _, kawalek in ipairs(lup.rozdziel(txt.clean(tekst or ""))) do
    local k = txt.trim(kawalek)
    if k ~= "" then
      local ile, nazwa = lup.ilosc(k)
      ile = ile or 1
      out[#out + 1] = { ile = ile, nazwa = txt.trim(nazwa) }
      if ile >= 2 then Z.zapamietajMnoga(nazwa, ile) end   -- 5+ to dopelniacz ("kwiatow") - zielnik odrzuci
    end
  end
  return out
end

local function ostrzezenie(s, przed, po)
  local lim = S.limit(s)
  for _, prog in ipairs(S.PROGI) do
    if przed < lim * prog and po >= lim * prog then
      local sl = S.sloik(s.sloik)
      info(string.format("%s%s ~%d%% (%d/%d g, %d ziol)%s - wez pod reke nastepny",
        W.kz("uwaga"), sl and sl.opis or s.sloik, math.floor(po / lim * 100 + 0.5), po, lim, s.ile, "<reset>"))
      return true
    end
  end
  return false
end

-- ---------------------------------------------------------------------------
-- Przesyp w toku. Gra odpowiada na "wez" liniami "Bierzesz ..." (to sloik A)
-- i na "wloz" liniami "Wkladasz ..." (to sloik B) - oba sloiki nazywaja sie
-- tak samo ("szklany niebieskawy sloik"), wiec bez kontekstu licznik
-- ksiegowalby wszystko na biezacy. A gdy B przyjmie mniej, niz wzieto
-- (19.09.2026: "Bierzesz 50 ... kwiatow", "Wkladasz 13 ..." - 37 zostalo
-- w rekach, bez zadnego komunikatu), reszta wraca do A.
-- ---------------------------------------------------------------------------

local nrPrzesypu = 0
S.wTrakcie = nil

-- Klucz ziola w kontekscie: wpis zielnika (po temacie slow - "Bierzesz 50
-- czerwonozlotych ..." i "Wkladasz 13 czerwonozlotych ..." to ten sam wpis),
-- inaczej znormalizowana nazwa z linii.
local function kluczZiola(nazwa)
  local _, w = wagaZiola(nazwa)
  if w then return w.klucz, w end
  return txt.norm(nazwa), nil
end

-- komendy = plan z S.planPrzesypu; cele = do ktorego sloika idzie kazde
-- "wloz" po kolei (plan "reszta" wklada najpierw do A, potem do B).
function S.rozpocznijPrzesyp(A, B, komendy)
  nrPrzesypu = nrPrzesypu + 1
  local cele = {}
  for _, k in ipairs(komendy or {}) do
    if k:sub(1, 5) == "wloz " then
      cele[#cele + 1] = (k:sub(-(#A.do_ + 1)) == " " .. A.do_) and A.id or B.id
    end
  end
  S.wTrakcie = { nr = nrPrzesypu, A = A, B = B, cele = cele, wloz = #cele, odpowiedzi = 0,
                 wzieto = {}, wlozono = {}, nazwy = {}, wpisy = {}, pelnyLinia = false, bledy = 0 }
  local nr = nrPrzesypu
  poCzasie(S.ROZLICZ_PO_S, function()
    if S.wTrakcie and S.wTrakcie.nr == nr then S.rozliczPrzesyp() end
  end)
  return S.wTrakcie
end

local function oznaczPelny(id)
  local s = S.stanSloika(id)
  s.pelny = 1
  local g = tonumber(s.gramy) or 0
  local nauczony = nil
  -- uczymy tylko z licznika liczonego od znanego stanu (19.09: sloik zaczety
  -- w polowie dal "441 g", a po kilku wlozeniach "1879 g")
  if (tonumber(s.pewny) or 0) == 1 and g >= S.LIMIT_G_MIN and g <= S.LIMIT_G_MAX then
    s.limit = math.floor(g)
    ustaw("limit", math.floor(g))
    nauczony = math.floor(g)
  end
  s.ostatni = teraz()
  stan:zapisz(s)
  S.licznik.pelne = S.licznik.pelne + 1
  return s, nauczony
end

-- Co wzieto z A, a nie weszlo do B (ani nie wrocilo do A w planie "reszta"),
-- odsylamy do A. Wolane, gdy przyszly odpowiedzi na wszystkie "wloz" albo
-- po S.ROZLICZ_PO_S. Zwraca liczbe sztuk odeslanych.
function S.rozliczPrzesyp()
  local k = S.wTrakcie
  if not k then return 0 end
  if k.faza == "zwrot" then S.wTrakcie = nil return 0 end
  local zwroty, nieznane, razem, czesciowo = {}, false, 0, false
  for klucz, n in pairs(k.wzieto) do
    local m = k.wlozono[klucz] or 0
    if n > m then
      local w = k.wpisy[klucz]
      zwroty[#zwroty + 1] = { ile = n - m, wzieto = n, wlozono = m,
                              nazwa = w and Z.formaMnoga(w) or k.nazwy[klucz] }
      razem = razem + (n - m)
      if not w then nieznane = true end
      if m > 0 then czesciowo = true end
    end
  end
  if #zwroty == 0 then S.wTrakcie = nil return 0 end
  table.sort(zwroty, function(a, b) return a.nazwa < b.nazwa end)
  -- B nie przyjal wszystkiego = pelny. Ale gdy NIC nie weszlo i gra nie
  -- powiedziala "zbyt ciezka", to raczej nie zrozumiala "wloz ..." - B
  -- zostaje bez zmian.
  local nauczony
  local pelny = czesciowo or k.pelnyLinia
  if pelny then nauczony = select(2, oznaczPelny(k.B.id)) end
  -- "wloz ziola" (wszystko z rak), gdy zielnik nie zna nazwy albo gdy
  -- nazwa z planu wlasnie nie zadzialala - ta sama poszlaby w blad drugi raz
  local komendy = { "otworz " .. k.A.mianownik }
  if nieznane or not pelny then
    komendy[#komendy + 1] = "wloz ziola " .. k.A.do_
  else
    for _, z in ipairs(zwroty) do komendy[#komendy + 1] = "wloz " .. z.nazwa .. " " .. k.A.do_ end
  end
  komendy[#komendy + 1] = "zamknij " .. k.A.mianownik
  k.faza = "zwrot"
  local nr = k.nr
  poCzasie(S.ROZLICZ_PO_S, function()
    if S.wTrakcie and S.wTrakcie.nr == nr then S.wTrakcie = nil end
  end)
  for _, c in ipairs(komendy) do wyslij(c) end
  S.licznik.zwroty = (S.licznik.zwroty or 0) + 1
  local opis = {}
  for _, z in ipairs(zwroty) do opis[#opis + 1] = string.format("%d z %d %s", z.wlozono, z.wzieto, z.nazwa) end
  local powod = pelny and (W.kz("uwaga") .. k.B.opis .. " PELNY<reset> - przyjal tylko " .. table.concat(opis, ", ")
                           .. (nauczony and (" (pojemnosc zapamietana: " .. nauczony .. " g)") or ""))
                or (W.kz("uwaga") .. k.B.opis .. " nie przyjal niczego<reset> (" .. table.concat(opis, ", ")
                    .. ") - gra nie zrozumiala 'wloz ...'? sprawdz nazwe: zielnik")
  info(powod .. "; " .. W.kz("wartosc") .. razem .. " szt.<reset> wraca do " .. k.A.opis)
  cecho("          " .. W.kz("drugoplan") .. table.concat(komendy, "; ") .. "<reset>\n")
  return razem
end

-- Ktory sloik dostal to "Wkladasz"/"zbyt ciezka": w przesypie kolejne "wloz"
-- z planu, w fazie zwrotu A, poza przesypem - z opisu (kolor) albo biezacy.
local function celWlozenia(opisSloika)
  local k = S.wTrakcie
  if k and k.faza == "zwrot" then return k.A.id end
  if k and k.cele[1] then return table.remove(k.cele, 1) end
  return S.idZOpisu(opisSloika)
end

local function odpowiedzWPrzesypie()
  local k = S.wTrakcie
  if not k or k.faza == "zwrot" then return end
  k.odpowiedzi = k.odpowiedzi + 1
  if k.odpowiedzi >= k.wloz then S.rozliczPrzesyp() end
end

-- "Wez co?", "Wloz co do czego?", "Co chcesz otworzyc?" - poza przesypem
-- nic nie znacza; w przesypie to znak, ze gra nie zrozumiala ktorejs komendy.
function S.niezrozumiane(odpowiedz)
  local w = S.wymiana
  if w and w.faza == "biore" and txt.norm(odpowiedz or ""):find("^wez co") then
    return S.wymianaNieudana("gra: Wez co?")
  end
  local k = S.wTrakcie
  if not k then return false end
  k.bledy = k.bledy + 1
  if k.bledy == 1 then
    info(W.kz("uwaga") .. "gra nie zrozumiala komendy z przesypu<reset> ('" .. txt.clean(odpowiedz)
         .. "') - sprawdz nazwe ziola (zielnik) i numer sloika (ob drugi sloik)")
  end
  return true
end

-- "Wkladasz X, Y i Z do otwartego szklanego niebieskawego sloika."
function S.wlozono(lista, opisSloika)
  local k = S.wTrakcie
  local id = celWlozenia(opisSloika)
  local s = S.stanSloika(id)
  local przed = tonumber(s.gramy) or 0
  local dodaneG, dodaneN = 0, 0
  for _, r in ipairs(S.rozbierzListe(lista)) do
    local g = wagaZiola(r.nazwa)
    dodaneG = dodaneG + g * r.ile
    dodaneN = dodaneN + r.ile
    if k and k.faza ~= "zwrot" then
      local klucz = kluczZiola(r.nazwa)
      k.wlozono[klucz] = (k.wlozono[klucz] or 0) + r.ile
    end
  end
  s.ile = (tonumber(s.ile) or 0) + dodaneN
  s.gramy = przed + dodaneG
  s.ostatni = teraz()
  stan:zapisz(s)
  S.licznik.wlozone = S.licznik.wlozone + dodaneN
  ostrzezenie(s, przed, s.gramy)
  odpowiedzWPrzesypie()
  return s, dodaneN, dodaneG
end

-- "Bierzesz X, Y i Z z otwartego szklanego niebieskawego sloika."
function S.wyjeto(lista, opisSloika)
  local k = S.wTrakcie
  if k and k.faza == "zwrot" then k = nil end
  local id = k and k.A.id or S.idZOpisu(opisSloika)
  local s = S.stanSloika(id)
  local n, g = 0, 0
  for _, r in ipairs(S.rozbierzListe(lista)) do
    n = n + r.ile
    g = g + wagaZiola(r.nazwa) * r.ile
    if k then
      local klucz, w = kluczZiola(r.nazwa)
      k.wzieto[klucz] = (k.wzieto[klucz] or 0) + r.ile
      k.nazwy[klucz] = r.nazwa
      k.wpisy[klucz] = w
    end
  end
  s.ile = math.max((tonumber(s.ile) or 0) - n, 0)
  s.gramy = math.max((tonumber(s.gramy) or 0) - g, 0)
  if s.ile == 0 then s.gramy = 0 end
  s.pelny = 0
  s.ostatni = teraz()
  stan:zapisz(s)
  return s, n
end

-- "Dluga lisciasta roslina jest zbyt ciezka i nie wejdzie do otwartego
-- szklanego niebieskawego sloika." - sloik pelny; to, co nie weszlo, jest
-- w rekach. Pojemnosc uczymy z licznika, jesli wyglada wiarygodnie
-- (>= 60 % domyslnej - inaczej licznik byl zerowany w polowie).
-- "X jest zbyt ciezki i nie wejdzie do otwartego ... plecaka/woreczka" -
-- brzmienie przez analogie do sloika (brak w logach). Bez wymiany: to jedyny
-- taki pojemnik; ziolo zostaje w rekach, lazik staje.
function S.pelnyInny(coNieWeszlo, opisPojemnika)
  local co = txt.norm(opisPojemnika):match("(%a+)$") or "pojemnik"
  S.licznik.pelne = S.licznik.pelne + 1
  blad(co .. " PELNY - " .. txt.clean(coNieWeszlo) .. " zostaje w rekach; oproznij go (sprzedaj ziola) albo: sloiki pojemnik sloik")
  local Lz = rawget(wl, "lazik")
  if Lz and Lz.pojemnikPelny then pcall(Lz.pojemnikPelny, co) end
  return co
end

function S.pelny(coNieWeszlo, opisSloika)
  if not txt.norm(opisSloika or ""):find("sloik", 1, true) then return S.pelnyInny(coNieWeszlo, opisSloika) end
  local k = S.wTrakcie
  local wPrzesypie = k ~= nil and k.faza ~= "zwrot"
  local id = celWlozenia(opisSloika)
  local s, nauczony = oznaczPelny(id)
  local g = tonumber(s.gramy) or 0
  local sl = S.sloik(id)
  local licznik = (tonumber(s.pewny) or 0) == 1 and string.format("%d ziol, ~%d g", s.ile, g)
                  or string.format("od ostatniego zerowania %d ziol, ~%d g - licznik niepelny", s.ile, g)
  info(W.kz("uwaga") .. (sl and sl.opis or id) .. " PELNY<reset> (" .. licznik .. ")"
       .. (nauczony and (" - pojemnosc zapamietana: " .. nauczony .. " g") or "")
       .. "; " .. W.kz("wartosc") .. txt.clean(coNieWeszlo) .. "<reset> masz w rekach - "
       .. (wPrzesypie and ("odkladam do " .. k.A.opis) or "wloz do innego sloika"))
  if wPrzesypie then
    k.pelnyLinia = true
    odpowiedzWPrzesypie()
  else
    S.wezNowy(id, coNieWeszlo)
  end
  return s, nauczony
end

-- ===========================================================================
-- Nowy sloik po pelnym
-- ===========================================================================

-- "Bierzesz DWA zamkniete ... sloiki z ..." - ile sloikow wyjeto.
local LICZEBNIKI = { jeden = 1, dwa = 2, trzy = 3, cztery = 4, piec = 5 }

-- Nowe sloiki wziete z plecaka staja na POCZATKU listy (gra: ostatnio wziety
-- przedmiot jest pierwszy; log 21.09.2026 - patrz naglowek). Dawny n-ty jest
-- teraz (n+ile)-ty; nowe dostaja pusty licznik NIEPEWNY (nie wiemy, czy
-- sloik z plecaka byl pusty - "ob sloik" przelicza). Reguly numerowane:
-- ta na pelny sloik -> 1. (nowy), pozostale +ile. Zwraca opis zmian regul.
-- SUFIT numeracji. Gra nazywa najwyzej osmy sloik, ale prawdziwa granica
-- jest nizsza: tyle sloikow, ile naprawde niesiemy (S.wReku z linii "Masz
-- przy sobie ..."). Bez tego sufitu numery uciekaly w gore bez konca -
-- 26.09.2026 regula jemioly stala na 23. przy JEDNYM sloiku w rekach.
local function sufit()
  local w = tonumber(S.wReku)
  if w and w >= 1 then return math.min(w, S.MAKS_SLOIKOW) end
  return S.MAKS_SLOIKOW
end

function S.przesunWGore(ile, pelnyId)
  ile = ile or 1
  local gora = sufit()
  local numerowane = {}
  for _, st in ipairs(stan:wszystko()) do
    local n = tonumber(st.sloik)
    if n then numerowane[n] = st end
  end
  local maks = 0
  for n in pairs(numerowane) do if n > maks then maks = n end end
  for n = maks, 1, -1 do
    local st = numerowane[n]           -- w numeracji bywaja dziury (skasowany licznik)
    if st then
      if n + ile > gora then
        stan:usun{ sloik = st.sloik }  -- wypchniety poza skale: nie ma takiego sloika
      else
        stan:zapisz{ sloik = tostring(n + ile), ile = st.ile, gramy = st.gramy, pelny = st.pelny,
                     limit = st.limit, pewny = st.pewny, ostatni = teraz() }
      end
    end
  end
  for n = 1, math.min(ile, gora) do
    stan:zapisz{ sloik = tostring(n), ile = 0, gramy = 0, pelny = 0, limit = 0, pewny = 0, ostatni = teraz() }
  end
  local zmiany = {}
  for _, r in ipairs(reguly:wszystko()) do
    local n = tonumber(r.sloik)
    if n then
      local nowy = (pelnyId and tostring(n) == tostring(pelnyId)) and "1"
                   or tostring(math.min(n + ile, gora))
      if nowy ~= r.sloik then
        reguly:zapisz{ gatunek = r.gatunek, sloik = nowy }
        zmiany[#zmiany + 1] = (r.gatunek == "*" and "reszta" or S.nazwaGatunku(r.gatunek)) .. " -> " .. nowy .. "."
      end
    end
  end
  local b = tonumber(S.biezacy)
  if b then
    S.biezacy = (pelnyId and tostring(b) == tostring(pelnyId)) and "1" or tostring(math.min(b + ile, gora))
    ustaw("biezacy", S.biezacy)
  end
  S.licznik.przesuniec = (S.licznik.przesuniec or 0) + 1
  return maks, zmiany
end

-- Po "zbyt ciezki": wez nastepny sloik z plecaka. Gra jest wtedy wolna
-- (odpowiedziala na nasze "wloz"), wiec komenda nie trafi w szukanie.
local function wyslijWezNowy(w, poSekundach)
  poCzasie(poSekundach, function()
    if S.wymiana ~= w or w.faza ~= "biore" then return end
    w.prob = (w.prob or 0) + 1
    w.wyslano = true
    wyslij(S.KOMENDA_NOWY)
    poCzasie(S.WYMIANA_S, function()
      if S.wymiana == w and w.faza == "biore" and not w.czekaPonowka then
        S.wymianaNieudana("plecak nie oddal sloika w " .. S.WYMIANA_S .. " s")
      end
    end)
  end)
end

function S.wezNowy(pelnyId, ziolo)
  if not S.ust.nowy then return false end
  if S.wymiana then return false end
  local w = { pelnyId = pelnyId, ziolo = txt.clean(ziolo or ""), od = os.time(), faza = "biore", prob = 0 }
  S.wymiana = w
  S.licznik.wymian = (S.licznik.wymian or 0) + 1
  info(W.kz("dobrze") .. "biore nowy sloik z plecaka<reset> (" .. S.KOMENDA_NOWY .. ")")
  wyslijWezNowy(w, 0.3)
  return true
end

-- "W tej chwili wykonujesz inna czynnosc" na nasze "wez sloik z plecaka":
-- gra juz szuka (reczne /slo;szukaj) - ponow po chwili, kilka razy.
function S.zajety()
  local w = S.wymiana
  if not w or w.faza ~= "biore" or not w.wyslano then return false end
  if (w.prob or 0) >= S.WYMIANA_PROB then
    return S.wymianaNieudana("gra zajeta " .. w.prob .. " razy")
  end
  w.czekaPonowka = true
  info(W.kz("drugoplan") .. "gra zajeta - 'wez sloik z plecaka' ponowie za " .. S.WYMIANA_ZAJETY_S .. " s<reset>")
  poCzasie(S.WYMIANA_ZAJETY_S, function()
    if S.wymiana ~= w or w.faza ~= "biore" then return end
    w.czekaPonowka = false
    w.prob = w.prob + 1
    wyslij(S.KOMENDA_NOWY)
    poCzasie(S.WYMIANA_S, function()
      if S.wymiana == w and w.faza == "biore" and not w.czekaPonowka then
        S.wymianaNieudana("plecak nie oddal sloika w " .. S.WYMIANA_S .. " s")
      end
    end)
  end)
  return true
end

function S.wymianaNieudana(powod)
  local w = S.wymiana
  S.wymiana = nil
  S.licznik.brakSloika = (S.licznik.brakSloika or 0) + 1
  blad("nie mam nowego sloika (" .. tostring(powod) .. ") - " .. ((w and w.ziolo ~= "") and w.ziolo or "ziolo")
       .. " zostaje w rekach; wloz zapasowe sloiki do plecaka (albo: sloiki nowy wyl)")
  local Lz = rawget(wl, "lazik")
  if Lz and Lz.brakSloika then pcall(Lz.brakSloika, powod) end
  return true
end

-- "Nie ma tu niczego takiego." - po "wez sloik z plecaka" znaczy: brak zapasu.
function S.nieMaTakiego()
  local w = S.wymiana
  if w and w.faza == "biore" then return S.wymianaNieudana("gra: Nie ma tu niczego takiego") end
  return false
end

-- Rysunek pojemnika (plecak.lua) - autorytatywny stan sloika: przelicza
-- licznik i uczy liczby mnogiej z "dwa okragle zielone kwiatki".
function S.zPojemnika(r)
  if not r or r.rodzaj ~= "sloik" then return nil end
  local id = S.idZOpisu(r.pojemnik)
  local s = S.stanSloika(id)
  local n, g = 0, 0
  for _, rz in ipairs(r.rzeczy or {}) do
    local ile = rz.ile or 1
    if ile >= 2 then Z.zapamietajMnoga(rz.nazwa, ile) end
    n = n + ile
    g = g + wagaZiola(rz.nazwa) * ile
  end
  s.ile, s.gramy, s.ostatni, s.pewny = n, g, teraz(), 1
  if n == 0 then s.pelny = 0 end
  stan:zapisz(s)
  S.ostatniRysunek = { id = id, ile = n, gramy = g, rzeczy = r.rzeczy }
  return s
end

function S.wyzeruj(spec)
  local s, err = S.sloik(spec)
  if not s then return nil, err end
  stan:zapisz{ sloik = s.id, ile = 0, gramy = 0, pelny = 0, pewny = 1, ostatni = teraz() }
  return s
end

-- "Wkladasz zamkniety szklany niebieskawy sloik do otwartego skorzanego
-- mocnego plecaka." - schowany sloik to zwykle PIERWSZY (pelny), wiec
-- numeracja sie przesuwa: dawny drugi jest teraz pierwszy itd. Liczniki
-- numerowane przesuwamy w dol; kolorowe zostaja.
function S.sloikSchowany()
  if tonumber(S.wReku) then S.wReku = math.max(0, tonumber(S.wReku) - 1) end
  local numerowane = {}
  for _, s in ipairs(stan:wszystko()) do
    local n = tonumber(s.sloik)
    if n then numerowane[n] = s end
  end
  local maks = 0
  for n in pairs(numerowane) do if n > maks then maks = n end end
  if maks == 0 then return 0 end
  for n = 1, maks do
    local nast = numerowane[n + 1]
    if nast then
      stan:zapisz{ sloik = tostring(n), ile = nast.ile, gramy = nast.gramy, pelny = nast.pelny,
                   limit = nast.limit, pewny = nast.pewny, ostatni = teraz() }
    else
      stan:usun{ sloik = tostring(n) }
    end
  end
  -- reguly numerowane ida w dol razem ze sloikami (21.09.2026: po czterech
  -- wymianach "jemiola -> 6.", a po sprzedazy i schowaniu pustych sloik
  -- jemioly byl juz 2. - regula zostala na 6.). Regula na 1. zostaje na 1.
  -- (schowany sloik znika, jego numer dostaje nastepny).
  local zmiany = {}
  for _, r in ipairs(reguly:wszystko()) do
    local n = tonumber(r.sloik)
    if n and n > 1 then
      reguly:zapisz{ gatunek = r.gatunek, sloik = tostring(n - 1) }
      zmiany[#zmiany + 1] = (r.gatunek == "*" and "reszta" or S.nazwaGatunku(r.gatunek)) .. " -> " .. (n - 1) .. "."
    end
  end
  local b = tonumber(S.biezacy)
  if b and b > 1 then S.biezacy = tostring(b - 1); ustaw("biezacy", S.biezacy) end
  S.licznik.przesuniec = (S.licznik.przesuniec or 0) + 1
  info(W.kz("drugoplan") .. "sloik schowany do plecaka - liczniki przesuniete (dawny 2. jest teraz 1.)"
       .. (#zmiany > 0 and ("; reguly: " .. table.concat(zmiany, ", ")) or "") .. "<reset>")
  return maks
end

-- "Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego
-- mocnego plecaka." (albo "dwa zamkniete ... sloiki") - nowe sloiki sa
-- teraz PIERWSZE: liczniki i reguly w gore; gdy to nasza wymiana po pelnym,
-- ziola z rak ida do nowego.
function S.sloikiWyjete(opis)
  local n = txt.norm(opis or "")
  local ile = 1
  for slowo, liczba in pairs(LICZEBNIKI) do
    if n:find("^" .. slowo .. " ") then ile = liczba end
  end
  local w = S.wymiana
  -- Sloik wyjety z plecaka to sloik WIECEJ w rekach - sufit numeracji musi
  -- urosnac zanim przesuniemy numery, inaczej nowy 1. wypchnalby stary poza skale.
  if tonumber(S.wReku) then S.wReku = tonumber(S.wReku) + ile end
  local maks, zmiany = S.przesunWGore(ile, w and w.pelnyId or nil)
  local tekstZmian = #zmiany > 0 and ("; reguly: " .. table.concat(zmiany, ", ")) or ""
  if w and w.faza == "biore" then
    w.faza = "wkladam"
    for _, k in ipairs(S.KOMENDY_WLOZ) do wyslij(k) end
    info(W.kz("dobrze") .. "nowy sloik jest 1.<reset> (dawny 1. jest teraz " .. (1 + ile) .. ".)"
         .. tekstZmian .. " - wkladam ziola z rak")
    poCzasie(3, function() if S.wymiana == w then S.wymiana = nil end end)
  else
    info(W.kz("drugoplan") .. (ile == 1 and "sloik wyjety" or (ile .. " sloiki wyjete")) .. " z plecaka: nowy jest 1., dawny 1. jest teraz "
         .. (1 + ile) .. "." .. tekstZmian .. " - licznik nowego niepewny (ob sloik przelicza)<reset>")
  end
  return ile
end

-- ===========================================================================
-- Widok
-- ===========================================================================

function S.pokaz()
  local lista = reguly:wszystko()
  table.sort(lista, function(a, b) return (a.gatunek == "*" and "zzz" or a.gatunek) < (b.gatunek == "*" and "zzz" or b.gatunek) end)
  K.naglowek("SLOIKI", "pojemnik: " .. S.ust.pojemnik .. ", auto: " .. (S.ust.auto and "wl" or "wyl") .. ", nowy po pelnym: " .. (S.ust.nowy and "wl" or "wyl") .. ", regul " .. #lista)
  K.pusta()
  if #lista == 0 then
    K.srodkiem("bez regul wszystko idzie do 1. sloika - jak /slo", nil, W.KZ.drugoplan)
    K.akapit("np. sloiki regula kwiat paproci = 2  (albo = czerwonawy)  i  sloiki regula reszta = 1", 2)
  else
    for _, r in ipairs(lista) do
      local s = S.sloik(r.sloik)
      K.wiersz(r.gatunek == "*" and "reszta" or S.nazwaGatunku(r.gatunek), s and s.opis or r.sloik, r.gatunek == "*" and W.KZ.drugoplan or nil)
    end
  end
  K.przegroda()
  local stany = stan:wszystko()
  table.sort(stany, function(a, b) return tostring(a.sloik) < tostring(b.sloik) end)
  if #stany == 0 then
    K.srodkiem("licznik pusty - zapelnia sie z 'Wkladasz ... do sloika' i 'ob sloik'", nil, W.KZ.drugoplan)
  else
    for _, s in ipairs(stany) do
      local sl = S.sloik(s.sloik)
      local lim = S.limit(s)
      local proc = math.floor((tonumber(s.gramy) or 0) / lim * 100 + 0.5)
      local tekst = string.format("%d ziol, ~%d g (%d%% z %d g)%s%s%s", s.ile, s.gramy, proc, lim,
        (tonumber(s.pelny) or 0) == 1 and "  PELNY" or "", s.sloik == S.biezacy and "  (biezacy)" or "",
        (tonumber(s.pewny) or 0) == 1 and "" or "  [od zerowania?]")
      K.wiersz(sl and sl.opis or s.sloik, tekst, proc >= 90 and W.KZ.uwaga or nil)
    end
  end
  K.pusta()
  K.akapit("sloiki auto wl|wyl - sam chowa znaleziska wg regul;  sloiki nowy wl|wyl - po pelnym bierze nastepny z plecaka;  sloiki przesyp [co] z [nr] do [nr] - [co]: gatunek, wszystko, reszta;  "
           .. "sloiki wyzeruj [nr];  sloiki biezacy [nr];  nr sloika: 1-8 jak w 'ob drugi sloik' albo kolor", 2)
  K.stopka()
end

-- ===========================================================================
-- Komendy
-- ===========================================================================

function S.komenda(arg)
  arg = txt.clean(arg or "")
  if arg == "" then S.pokaz() return end
  local low = arg:lower()

  if low == "reguly" then S.pokaz() return end

  -- sloiki regula usun [gatunek]
  local cel = arg:match("^regula%s+usun%s+(.+)$")
  if cel then
    if S.usunRegule(cel) then info("regula dla '" .. cel .. "' usunieta")
    else blad("nie ma reguly dla '" .. cel .. "'") end
    return
  end
  -- sloiki regula [gatunek] = [sloik]
  local gat, sl = arg:match("^regula%s+(.-)%s*=%s*(.+)$")
  if gat then
    local s, err = S.ustawRegule(gat, sl)
    if not s then blad(err) return end
    local g = txt.norm(gat)
    info((g == "reszta" and "reszta" or S.nazwaGatunku(gat)) .. " -> " .. W.kz("gatunek") .. s.opis .. "<reset>  (zapamietane)")
    return
  end
  -- sloiki regula kwiat paproci 2 (bez "=": ostatnie slowo to sloik) - tak
  -- wpisal gracz 19.09.2026 i dostal "nie rozumiem"
  -- Bez "=" ostatnie slowo musi byc numerem, porzadkowym albo kolorem juz
  -- uzywanym - "regula kwiat paproci" nie moze zrobic z "paproci" koloru.
  local reszta = arg:match("^regula%s+(.+)$")
  if reszta then
    local gat2, sl2 = reszta:match("^(.-)%s+(%S+)$")
    if gat2 and gat2 ~= "" and S.znanySloik(sl2) then S.komenda("regula " .. gat2 .. " = " .. sl2) return end
    blad("sloiki regula [gatunek] = [nr]  - np. sloiki regula kwiat paproci = 2")
    return
  end

  -- sloiki auto wl|wyl
  local tryb = low:match("^auto%s*(%a*)$")
  if tryb then
    if tryb == "wl" then S.ust.auto = true; ustaw("auto", "1")
    elseif tryb == "wyl" then S.ust.auto = false; ustaw("auto", "0")
    elseif tryb ~= "" then blad("sloiki auto wl  albo  sloiki auto wyl") return end
    info("auto: " .. (S.ust.auto and (W.kz("dobrze") .. "wlaczone<reset> - po znalezisku sam wysylam otworz/wloz/zamknij wg regul; "
         .. "z makra /slo zostaw samo 'szukaj'") or (W.kz("drugoplan") .. "wylaczone<reset>")))
    return
  end

  -- sloiki pojemnik sloik|woreczek|plecak
  local poj = low:match("^pojemnik%s*(%a*)$")
  if poj then
    if poj == "" then
      info("pojemnik: " .. W.kz("wartosc") .. S.ust.pojemnik .. "<reset> - " .. S.POJEMNIKI[S.ust.pojemnik].opis
           .. "; do wyboru: sloik, woreczek, plecak")
      return
    end
    if not S.POJEMNIKI[poj] then blad("sloiki pojemnik sloik  |  woreczek  |  plecak"); return end
    S.ust.pojemnik = poj; ustaw("pojemnik", poj)
    info("pojemnik na znaleziska: " .. W.kz("dobrze") .. poj .. "<reset> - " .. S.POJEMNIKI[poj].opis
         .. (poj == "woreczek" and "  (komendy przez analogie do sloika - nie sprawdzone w grze)" or "")
         .. (poj == "plecak" and "  (plecak musi byc otwarty - u Ciebie zawsze jest; reguly i liczniki sloikow nie dzialaja)" or ""))
    return
  end

  -- sloiki nowy wl|wyl
  local nowy = low:match("^nowy%s*(%a*)$")
  if nowy then
    if nowy == "wl" then S.ust.nowy = true; ustaw("nowy", "1")
    elseif nowy == "wyl" then S.ust.nowy = false; ustaw("nowy", "0")
    elseif nowy ~= "" then blad("sloiki nowy wl  albo  sloiki nowy wyl") return end
    info("nowy sloik po pelnym: " .. (S.ust.nowy and (W.kz("dobrze") .. "wlaczone<reset> - po 'zbyt ciezki' wysylam '" .. S.KOMENDA_NOWY
         .. "' i wkladam ziola z rak do nowego") or (W.kz("drugoplan") .. "wylaczone<reset>")))
    return
  end

  -- sloiki przesyp [co] z [nr] do [nr]
  local co, a, b = arg:match("^przesyp%s+(.-)%s+ze?%s+(.-)%s+do%s+(.+)$")
  if co then S.przesyp(co, a, b) return end
  if low:match("^przesyp") then
    blad("sloiki przesyp [co] z [nr] do [nr]  - np. sloiki przesyp kwiat paproci z 1 do 2")
    return
  end

  -- sloiki wyzeruj [nr]
  cel = arg:match("^wyzeruj%s+(.+)$")
  if cel then
    local s, err = S.wyzeruj(cel)
    if not s then blad(err) return end
    info("licznik: " .. s.opis .. " = 0")
    return
  end

  -- sloiki biezacy [nr]
  cel = arg:match("^biezacy%s+(.+)$")
  if cel then
    local s, err = S.sloik(cel)
    if not s then blad(err) return end
    S.biezacy = s.id; ustaw("biezacy", s.id)
    info("biezacy sloik (do ktorego licze 'Wkladasz'): " .. s.opis)
    return
  end

  blad("nie rozumiem '" .. arg .. "' - wpisz: sloiki")
end

-- ===========================================================================
-- Rejestracja
-- ===========================================================================

-- Naprawa przy ladowaniu: to, co w bazie wskazuje na sloik spoza skali gry
-- (26.09.2026: "jemiola -> 23."), sciagamy do osmego. Dokladna liczba przyjdzie
-- z pierwszego "i" - wtedy S.ileSloikow przytnie jeszcze raz, juz do prawdy.
S.przytnijNumery(S.MAKS_SLOIKOW)

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

-- "Masz przy sobie ..." - odpowiedz na "i". Mowi, ile sloikow niesiemy LUZEM,
-- czyli dokladnie te, ktore gra numeruje ("drugi sloik"). Po "Rozkazujesz
-- Gorzomowi: inwentarz" ta sama linia jest o NAJEMNIKU - stad bramka.
trigger{
  path = "/nowe/sloiki/przy-sobie", name = "sloiki-przy-sobie", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Masz przy sobie (.+)\\.$" } },
  sample = "Masz przy sobie dwie skorzaste zoltozielone rosliny, otwarta ciemnozielona zdobiona torbe, zamkniety szklany niebieskawy sloik i dwie platynowe monety.",
  code = function()
    local n = rawget(wl, "najemnik")
    if type(n) == "table" and type(n.teraz) == "function" then
      local ok, czy = pcall(n.teraz)
      if ok and czy == true then return end
    end
    S.ileSloikow(S.policzSloiki(matches[2]))
  end,
}

-- Wszystkie trzy tylko czytaja (licznik) - obserwatory. Prompt "> " bywa
-- przyklejony, a przed "jest zbyt ciezka" gra stawia tabulator.
trigger{
  path = "/nowe/sloiki/wkladasz", name = "sloiki-wkladasz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wkladasz (.+) do otwartego (.+ sloika)\\.$" } },
  sample = "Wkladasz czerwonozloty pozwijany kwiat i dluga lisciasta rosline do otwartego szklanego niebieskawego sloika.",
  code = function() S.wlozono(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/sloiki/bierzesz", name = "sloiki-bierzesz", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Bierzesz (.+) z otwartego (.+ sloika)\\.$" } },
  sample = "Bierzesz dluga lisciasta rosline, malego zoltego grzyba, dwa rozowe miesiste kwiaty i dwa poduszkowate pekate grzyby z otwartego szklanego niebieskawego sloika.",
  code = function() S.wyjeto(matches[2], matches[3]) end,
}
trigger{
  path = "/nowe/sloiki/schowany", name = "sloiki-schowany", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Wkladasz (?:zamkniety|otwarty) [^,]*sloik do otwartego .+\\.$" } },
  sample = "Wkladasz zamkniety szklany niebieskawy sloik do otwartego skorzanego mocnego plecaka.",
  code = function() S.sloikSchowany() end,
}
trigger{
  path = "/nowe/sloiki/wyjete", name = "sloiki-wyjete", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Bierzesz (.*sloik[a-z]*) z otwartego (.+)\\.$" } },
  sample = "Bierzesz zamkniety szklany niebieskawy sloik z otwartego skorzanego mocnego plecaka.",
  code = function() S.sloikiWyjete(matches[2]) end,
}
-- Po "wez sloik z plecaka" bez zapasu (brzmienie odpowiedzi gry na brak
-- sloika w plecaku nie wystepuje w logach - lapiemy dwie ogolne odmowy
-- i timeout S.WYMIANA_S).
trigger{
  path = "/nowe/sloiki/zajety", name = "sloiki-zajety", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*W tej chwili wykonujesz inna czynnosc\\. Przerwij ja by moc zrobic to, co chcesz\\.$" } },
  sample = "W tej chwili wykonujesz inna czynnosc. Przerwij ja by moc zrobic to, co chcesz.",
  code = function() S.zajety() end,
}
trigger{
  path = "/nowe/sloiki/nie-ma", name = "sloiki-nie-ma", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*Nie ma tu niczego takiego\\.$" } },
  sample = "Nie ma tu niczego takiego.",
  code = function() S.nieMaTakiego() end,
}
-- Odpowiedzi gry "nie rozumiem" - znacza cos tylko w trakcie przesypu.
-- "[?]" to ten sam znak, co "?" z odwrotnym ukosnikiem, ale bez ucieczki.
trigger{
  path = "/nowe/sloiki/niezrozumiane", name = "sloiki-niezrozumiane", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*(Wez co|Wloz co do czego|Co chcesz otworzyc|Zamknij co)[?]$" } },
  sample = "> Wloz co do czego?",
  code = function() S.niezrozumiane(matches[2]) end,
}
trigger{
  path = "/nowe/sloiki/pelny", name = "sloiki-pelny", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*\\t?(.+) jest zbyt ciezk\\w+ i nie wejdzie do otwartego (.+ (?:sloika|woreczka|plecaka))\\.$" } },
  sample = "Dluga lisciasta roslina jest zbyt ciezka i nie wejdzie do otwartego szklanego niebieskawego sloika.",
  code = function() S.pelny(matches[2], matches[3]) end,
}

wl.komenda{
  komenda = "sloiki", regex = "^sloiki$", sample = "sloiki",
  grupa = "zielarstwo", opis = "sloiki na ziola: reguly gatunek -> sloik, licznik zapelnienia",
  code = function() S.komenda("") end,
}
wl.komenda{
  komenda = "sloiki [co]", regex = "^sloiki (.+)$", sample = "sloiki auto wl",
  grupa = "zielarstwo", opis = "sloiki: reguly, auto-chowanie, przesypywanie",
  podkomendy = {
    { "sloiki regula [gatunek] = [sloik]", "ten gatunek chowaj do tego sloika (sloik: 1-8 albo kolor, np. czerwonawy)" },
    { "sloiki regula reszta = [sloik]",    "wszystko bez wlasnej reguly - do tego sloika" },
    { "sloiki regula usun [gatunek]",      "zdejmij regule" },
    { "sloiki auto wl|wyl",                "po znalezisku sam wysyla otworz/wloz/zamknij do sloika z reguly" },
    { "sloiki nowy wl|wyl",                "po pelnym sloiku sam bierze nastepny z plecaka (wez sloik z plecaka) i wklada ziola z rak" },
    { "sloiki pojemnik sloik|woreczek|plecak", "gdzie chowac znaleziska (to samo: lazik pojemnik ...); plecak - ziola nie schna (bug gry)" },
    { "sloiki przesyp [co] z [nr] do [nr]", "przeloz [co] (gatunek / wszystko / reszta) z jednego sloika do drugiego; nr 1-8 jak w 'ob drugi sloik' albo kolor" },
    { "sloiki wyzeruj [nr]",               "wyzeruj licznik sloika (np. po sprzedazy)" },
    { "sloiki biezacy [nr]",               "ktory sloik liczyc, gdy gra pisze tylko 'sloik'" },
  },
  code = function() S.komenda(matches[2]) end,
}
wl.komenda{
  komenda = "wl sloiki", regex = "^wl sloiki$", sample = "wl sloiki",
  grupa = "diagnostyka", opis = "stan modulu sloikow: liczniki sesji, kolejka, limit",
  code = function()
    wl.info(string.format("sloiki: pojemnik %s, auto %s, nowy po pelnym %s, regul %d, sloikow w liczniku %d, limit %d g, biezacy %s, wymian %d (bez sloika %d)%s",
      S.ust.pojemnik, S.ust.auto and "wl" or "wyl", S.ust.nowy and "wl" or "wyl", reguly:ile(), stan:ile(), S.limit(nil), tostring(S.biezacy),
      S.licznik.wymian or 0, S.licznik.brakSloika or 0, S.wymiana and ("  WYMIANA W TOKU: " .. S.wymiana.faza) or ""))
    cecho("\n    sloikow w rekach: " .. (S.wReku and (tostring(S.wReku) .. " (z linii 'Masz przy sobie ...')")
          or "nie wiem jeszcze - wpisz 'i'") .. ", sufit numeracji " .. S.MAKS_SLOIKOW .. "\n")
    if S.limitOdrzucony then
      cecho("\n    pojemnosc z bazy " .. S.limitOdrzucony .. " g odrzucona przy ladowaniu (ponad " .. S.LIMIT_G_MAX .. " g = licznik dwoch sloikow) - domyslna " .. S.LIMIT_G_DOMYSLNY .. " g\n")
    end
    cecho(string.format("\n    ta sesja: schowane %d (wysylek %d), przesypan %d (zwrotow do sloika zrodlowego %d), policzone wlozenia %d, pelne sloiki %d, przesuniec numeracji %d, w kolejce %d\n",
      S.licznik.schowane, S.licznik.wysylek, S.licznik.przesypan, S.licznik.zwroty or 0, S.licznik.wlozone, S.licznik.pelne, S.licznik.przesuniec or 0, #S.kolejka))
    if S.wTrakcie then
      cecho(string.format("    przesyp w toku: %s -> %s, faza %s, odpowiedzi %d/%d\n",
        S.wTrakcie.A.opis, S.wTrakcie.B.opis, S.wTrakcie.faza or "wez/wloz", S.wTrakcie.odpowiedzi, S.wTrakcie.wloz))
    end
  end,
}

end
