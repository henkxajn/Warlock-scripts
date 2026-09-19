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
--
-- ADRESOWANIE SLOIKOW. Gra rozroznia sloiki po kolorze ("czerwonawy sloik";
-- w sklepie z ekwipunkiem Aer-morkir: niebieskawy, czerwonawy, zielonkawy,
-- ~8 sr) albo po kolejnosci ("drugi sloik", "trzeci sloik"). Kolejnosc
-- zmienia sie, gdy chowasz sloik do plecaka - kolor jest pewniejszy. Tutaj
-- sloik to: liczba 1-8, slowo "sloik" (= 1) albo przymiotnik koloru.
--
-- Komendy: sloiki, sloiki regula [gatunek] = [sloik], sloiki regula reszta
--   = [sloik], sloiki regula usun [gatunek], sloiki auto wl|wyl, sloiki
--   przesyp [co] z [A] do [B], sloiki wyzeruj [A], sloiki biezacy [A],
--   wl sloiki.
-- NIE SPRAWDZONE W GRZE (19.09.2026): czy "wez czerwonozlote pozwijane
-- kwiaty ze sloika" bierze wszystkie naraz (po analogii z lisciami - tak)
-- i czy "otworz czerwonawy sloik" jest przyjmowane (kolor jest w nazwie).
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
S.PROGI = { 0.8, 0.9 }    -- ostrzezenia o zapelnieniu
S.WAGA_DOMYSLNA_G = 8     -- waga ziola, ktorego zielnik jeszcze nie wazyl

S.PORZADKOWE = { "", "drugi", "trzeci", "czwarty", "piaty", "szosty", "siodmy", "osmy" }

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

S.ust = { auto = ust("auto", "0") == "1" }
S.licznik = { schowane = 0, wysylek = 0, przesypan = 0, wlozone = 0, pelne = 0 }
S.biezacy = ust("biezacy", "1")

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
      if not s:match("^[a-z%-]+$") then return nil, "kolor sloika to jedno slowo, np. czerwonawy" end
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
  local sloikId = S.dokad(wpis)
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
    local s = S.sloik(id)
    if s then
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
  return komendy, opis
end

function S.przesyp(co, zA, doB)
  local komendy, opis = S.planPrzesypu(co, zA, doB)
  if not komendy then blad(opis) return false end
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
      if ile >= 2 then Z.zapamietajMnoga(nazwa) end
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

-- "Wkladasz X, Y i Z do otwartego szklanego niebieskawego sloika."
function S.wlozono(lista, opisSloika)
  local id = S.idZOpisu(opisSloika)
  local s = S.stanSloika(id)
  local przed = tonumber(s.gramy) or 0
  local dodaneG, dodaneN = 0, 0
  for _, r in ipairs(S.rozbierzListe(lista)) do
    local g = wagaZiola(r.nazwa)
    dodaneG = dodaneG + g * r.ile
    dodaneN = dodaneN + r.ile
  end
  s.ile = (tonumber(s.ile) or 0) + dodaneN
  s.gramy = przed + dodaneG
  s.ostatni = teraz()
  stan:zapisz(s)
  S.licznik.wlozone = S.licznik.wlozone + dodaneN
  ostrzezenie(s, przed, s.gramy)
  return s, dodaneN, dodaneG
end

-- "Bierzesz X, Y i Z z otwartego szklanego niebieskawego sloika."
function S.wyjeto(lista, opisSloika)
  local id = S.idZOpisu(opisSloika)
  local s = S.stanSloika(id)
  local n, g = 0, 0
  for _, r in ipairs(S.rozbierzListe(lista)) do
    n = n + r.ile
    g = g + wagaZiola(r.nazwa) * r.ile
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
function S.pelny(coNieWeszlo, opisSloika)
  local id = S.idZOpisu(opisSloika)
  local s = S.stanSloika(id)
  s.pelny = 1
  local g = tonumber(s.gramy) or 0
  local nauczony = nil
  -- uczymy tylko z licznika liczonego od znanego stanu (19.09: sloik zaczety
  -- w polowie dal "441 g", a po kilku wlozeniach "1879 g")
  if (tonumber(s.pewny) or 0) == 1 and g >= S.LIMIT_G_MIN then
    s.limit = math.floor(g)
    ustaw("limit", math.floor(g))
    nauczony = math.floor(g)
  end
  s.ostatni = teraz()
  stan:zapisz(s)
  S.licznik.pelne = S.licznik.pelne + 1
  local sl = S.sloik(id)
  local licznik = (tonumber(s.pewny) or 0) == 1 and string.format("%d ziol, ~%d g", s.ile, g)
                  or string.format("od ostatniego zerowania %d ziol, ~%d g - licznik niepelny", s.ile, g)
  info(W.kz("uwaga") .. (sl and sl.opis or id) .. " PELNY<reset> (" .. licznik .. ")"
       .. (nauczony and (" - pojemnosc zapamietana: " .. nauczony .. " g") or "")
       .. "; " .. W.kz("wartosc") .. txt.clean(coNieWeszlo) .. "<reset> masz w rekach - wloz do innego sloika")
  return s, nauczony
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
    if ile >= 2 then Z.zapamietajMnoga(rz.nazwa) end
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
  S.licznik.przesuniec = (S.licznik.przesuniec or 0) + 1
  info(W.kz("drugoplan") .. "sloik schowany do plecaka - liczniki przesuniete (dawny 2. jest teraz 1.)<reset>")
  return maks
end

-- "Bierzesz dwa zamkniete szklane niebieskawe sloiki z otwartego skorzanego
-- mocnego plecaka." - nowe sloiki w rekach, kolejnosc nieznana.
function S.sloikiWyjete(ile)
  info(W.kz("drugoplan") .. "sloiki wyjete z plecaka - jesli zmienila sie kolejnosc, sprawdz: ob sloik (przelicza licznik) albo sloiki wyzeruj [nr]<reset>")
  return ile
end

-- ===========================================================================
-- Widok
-- ===========================================================================

function S.pokaz()
  local lista = reguly:wszystko()
  table.sort(lista, function(a, b) return (a.gatunek == "*" and "zzz" or a.gatunek) < (b.gatunek == "*" and "zzz" or b.gatunek) end)
  K.naglowek("SLOIKI", (S.ust.auto and "auto: wl" or "auto: wyl") .. ", regul " .. #lista)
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
  K.akapit("sloiki auto wl|wyl - sam chowa znaleziska wg regul;  sloiki przesyp [co] z [A] do [B] - [co]: gatunek, wszystko, reszta;  "
           .. "sloiki wyzeruj [A];  sloiki biezacy [A]", 2)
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

  -- sloiki przesyp [co] z [A] do [B]
  local co, a, b = arg:match("^przesyp%s+(.-)%s+ze?%s+(.-)%s+do%s+(.+)$")
  if co then S.przesyp(co, a, b) return end
  if low:match("^przesyp") then
    blad("sloiki przesyp [co] z [A] do [B]  - np. sloiki przesyp kwiat paproci z 1 do 2")
    return
  end

  -- sloiki wyzeruj [A]
  cel = arg:match("^wyzeruj%s+(.+)$")
  if cel then
    local s, err = S.wyzeruj(cel)
    if not s then blad(err) return end
    info("licznik: " .. s.opis .. " = 0")
    return
  end

  -- sloiki biezacy [A]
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

local function trigger(spec)
  if wl.checkConflicts(spec) then wl.trigger(spec) end
end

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
  patterns = { { "regex", "^[> ]*Bierzesz .*sloiki? z otwartego .+\\.$" } },
  sample = "Bierzesz dwa zamkniete szklane niebieskawe sloiki z otwartego skorzanego mocnego plecaka.",
  code = function() S.sloikiWyjete() end,
}
trigger{
  path = "/nowe/sloiki/pelny", name = "sloiki-pelny", active = true, obserwator = true,
  patterns = { { "regex", "^[> ]*\\t?(.+) jest zbyt ciezk\\w+ i nie wejdzie do otwartego (.+ sloika)\\.$" } },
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
    { "sloiki przesyp [co] z [A] do [B]",  "przeloz [co] (gatunek / wszystko / reszta) ze sloika A do B - jedna komenda" },
    { "sloiki wyzeruj [A]",                "wyzeruj licznik sloika (np. po sprzedazy)" },
    { "sloiki biezacy [A]",                "ktory sloik liczyc, gdy gra pisze tylko 'sloik'" },
  },
  code = function() S.komenda(matches[2]) end,
}
wl.komenda{
  komenda = "wl sloiki", regex = "^wl sloiki$", sample = "wl sloiki",
  grupa = "diagnostyka", opis = "stan modulu sloikow: liczniki sesji, kolejka, limit",
  code = function()
    wl.info(string.format("sloiki: auto %s, regul %d, sloikow w liczniku %d, limit %d g, biezacy %s",
      S.ust.auto and "wl" or "wyl", reguly:ile(), stan:ile(), S.limit(nil), tostring(S.biezacy)))
    cecho(string.format("\n    ta sesja: schowane %d (wysylek %d), przesypan %d, policzone wlozenia %d, pelne sloiki %d, przesuniec numeracji %d, w kolejce %d\n",
      S.licznik.schowane, S.licznik.wysylek, S.licznik.przesypan, S.licznik.wlozone, S.licznik.pelne, S.licznik.przesuniec or 0, #S.kolejka))
  end,
}

end
