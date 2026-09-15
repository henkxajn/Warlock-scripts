-- ---------------------------------------------------------------------------
-- modules/pomoc.lua - komenda "indra-pomoc": spis wszystkiego, co da sie wpisac.
--
-- Po co: komend uzbieralo sie tyle, ze nie da sie ich pamietac, a najczesciej
-- zapomina sie nie samej komendy, tylko jej PODKOMEND - "zb" pamieta kazdy,
-- "zb z [mob]" albo "zb ? [slowo]" juz nie.
--
-- SKAD BIERZE SIE TEN SPIS
-- ------------------------
-- Nie jest pisany recznie. Kazda komenda rejestruje sie przez wl.komenda{...}
-- (modules/core.lua), ktore jednym wywolaniem sprawdza kolizje, zaklada alias
-- i dopisuje go do wl.komendy. Dzieki temu spis nie moze sie rozjechac
-- z rzeczywistoscia: komenda, ktorej nie ma, nie trafi na liste, a komenda,
-- ktora sie nie zarejestrowala (bo kolidowala z czyms aktywnym), tez nie -
-- i wtedy widac to od razu, zamiast szukac po omacku, czemu nie dziala.
--
-- Spis komend, ktory klamie, jest gorszy niz jego brak.
--
-- DLACZEGO "indra-pomoc", A NIE "indra"
-- ------------------------------------
-- Pierwsza wersja nazywala sie po prostu "indra" i uniemozliwila uzytkownikowi
-- ZALOGOWANIE SIE DO GRY: Mudlet wysyla przez aliasy takze to, co wpisujesz
-- na ekranie logowania, a tam podaje sie imie postaci. Zamiast zalogowania
-- wyskakiwal spis komend.
--
-- Zasada ogolna dla kazdego nowego aliasu: **nie zajmuj slowa, ktore gracz
-- wpisuje w grze albo przy logowaniu**. wl.checkConflicts porownuje nas tylko
-- z innymi skryptami - nie wie nic o tym, co rozumie serwer ani ekran
-- logowania. Bezpieczne sa przedrostki ("wl ...") i nazwy z lacznikiem.
--
-- W grze:
--   indra-pomoc            nasze komendy, pogrupowane
--   indra-pomoc stare      Twoje wlasne komendy ze starego zestawu (tylko WLACZONE)
--   indra-pomoc [slowo]    szuka po nazwie i po opisie
-- ---------------------------------------------------------------------------

return function(wl)

assert(wl.txt and wl.widok, "modules/pomoc.lua wymaga wl.txt i wl.widok")

local W = wl.widok

-- Kolejnosc grup w spisie. Grupy spoza tej listy ida na koniec, alfabetycznie -
-- dzieki temu nowy modul pojawia sie w spisie sam, bez ruszania tego pliku.
local KOLEJNOSC = { "podstawy", "zbrojownia", "zielarstwo", "alarmy", "diagnostyka" }

local function grupyPoKolei()
  local widziane, wynik = {}, {}
  for _, g in ipairs(KOLEJNOSC) do widziane[g] = true end
  for _, g in ipairs(KOLEJNOSC) do wynik[#wynik + 1] = g end
  local reszta = {}
  for _, k in ipairs(wl.komendy or {}) do
    if not widziane[k.grupa] then
      widziane[k.grupa] = true
      reszta[#reszta + 1] = k.grupa
    end
  end
  table.sort(reszta)
  for _, g in ipairs(reszta) do wynik[#wynik + 1] = g end
  return wynik
end

local function wKolejnosci()
  local wg = {}
  for _, k in ipairs(wl.komendy or {}) do
    wg[k.grupa] = wg[k.grupa] or {}
    table.insert(wg[k.grupa], k)
  end
  return wg
end

-- Jeden wiersz spisu. Szerokosc liczymy przez W.dlugosc, nie przez #, bo
-- w opisach siedza polskie znaki po dwa bajty.
--
-- UWAGA na cecho: "<cokolwiek>" to dla Mudleta ZNACZNIK KOLORU. Dlatego
-- argumenty komend pisze sie tu w nawiasach KWADRATOWYCH ("zb [slowo]"),
-- nigdy ostrych - te drugie zniknelyby z ekranu bez sladu.
-- Wiersz idzie PRZEZ W.linia, czyli do srodka zwoju - nie obok ramki.
local function wiersz(komenda, opis, kolorKomendy)
  local odstep = math.max(1, 22 - W.dlugosc(komenda))
  opis = W.skroc(opis, W.WNETRZE - 2 - W.dlugosc(komenda) - odstep - 1)
  W.linia(string.format("  %s%s<reset>%s%s%s<reset>",
                        kolorKomendy or W.k("komenda"), komenda,
                        string.rep(" ", odstep + 1), W.k("drugoplan"), opis),
          2 + W.dlugosc(komenda) + odstep + 1 + W.dlugosc(opis))
end

-- Naglowek grupy w spisie: rozstrzelony, w kolorze akcentu.
local function grupaWiersz(nazwa)
  local t = W.rozstrzel(nazwa:upper())
  W.pusta()
  W.linia(W.k("akcent") .. t .. "<reset>", W.dlugosc(t))
end

-- W.linia chce znac SZEROKOSC WIDOCZNA, zeby domknac ramke. Liczenie jej
-- recznie zawsze sie w koncu rozjezdza, wiec podajemy tekst goly obok
-- kolorowego i mierzymy ten pierwszy.
local function liniaRamki(zKolorami, goly)
  W.linia(zKolorami, W.dlugosc(goly))
end

-- ===========================================================================
-- indra-pomoc
-- ===========================================================================

local function spis()
  local komendy = wl.komendy or {}
  W.naglowek("KOMENDY", #komendy .. (#komendy == 1 and " komenda" or " komend"))

  if #komendy == 0 then
    W.pusta()
    liniaRamki(W.k("drugoplan") .. "Nic sie nie zarejestrowalo. Sprawdz " .. W.k("komenda") .. "wl<reset>"
               .. W.k("drugoplan") .. ".<reset>", "Nic sie nie zarejestrowalo. Sprawdz wl.")
    W.stopka()
    return
  end

  local wg = wKolejnosci()
  for _, grupa in ipairs(grupyPoKolei()) do
    local lista = wg[grupa]
    if lista then
      grupaWiersz(grupa)
      for _, k in ipairs(lista) do
        wiersz(k.komenda, k.opis)
        for _, p in ipairs(k.podkomendy or {}) do
          wiersz("  " .. p[1], p[2], W.k("podpis"))
        end
      end
    end
  end

  W.przegroda()
  local d, c = W.k("drugoplan"), W.k("komenda")
  liniaRamki(d .. "Komendy paczki: " .. c .. "/pomoc<reset>" .. d .. "."
             .. "   Twoje wlasne, stare: " .. c .. "indra-pomoc stare<reset>" .. d .. ".<reset>",
             "Komendy paczki: /pomoc.   Twoje wlasne, stare: indra-pomoc stare.")
  W.stopka()
end

-- ===========================================================================
-- indra-pomoc [slowo]
-- ===========================================================================

local function szukaj(slowo)
  local igla = wl.txt.norm(slowo)
  local trafienia = {}
  for _, k in ipairs(wl.komendy or {}) do
    local gdzie = wl.txt.norm(k.komenda .. " " .. k.opis .. " " .. k.grupa)
    if gdzie:find(igla, 1, true) then
      trafienia[#trafienia + 1] = { k.komenda, k.opis, W.k("komenda") }
    end
    for _, p in ipairs(k.podkomendy or {}) do
      if wl.txt.norm(p[1] .. " " .. p[2]):find(igla, 1, true) then
        trafienia[#trafienia + 1] = { p[1], p[2], W.k("podpis") }
      end
    end
  end

  W.naglowek("KOMENDY  " .. W.Z.romb .. "  " .. wl.txt.trim(slowo), #trafienia .. " trafien")
  W.pusta()
  if #trafienia == 0 then
    liniaRamki(W.k("drugoplan") .. "Nic takiego nie znalazlem. " .. W.k("komenda") .. "indra-pomoc<reset>"
               .. W.k("drugoplan") .. " pokaze wszystko.<reset>",
               "Nic takiego nie znalazlem. indra-pomoc pokaze wszystko.")
  else
    for _, t in ipairs(trafienia) do wiersz(t[1], t[2], t[3]) end
  end
  W.stopka()
end

-- ===========================================================================
-- indra-pomoc stare
-- ===========================================================================
-- Stary zestaw nie ma opisow - ma wzorce. Zamiast pokazywac graczowi regexy
-- (ktore nic mu nie mowia), rozbieramy je na postac do wpisania. Pokazujemy
-- TYLKO elementy wlaczone w profilu: komenda wylaczona nie odpali sie, wiec
-- wypisanie jej byloby wprowadzaniem w blad.

-- Regex -> postac, ktora gracz wpisuje. "^/idz (.*)$" -> "/idz [cos]".
--
-- Argument oznaczamy nawiasem KWADRATOWYM, nie ostrym - w cecho "<cos>" jest
-- znacznikiem koloru i zniknelo by z ekranu bez sladu. Ta sama pulapka co
-- w spisie naszych komend.
local function czytelny(regex)
  local s = regex
  s = s:gsub("^%^", ""):gsub("%$$", "")
  s = s:gsub("%(%?:", "("):gsub("\\%s*", "")
  s = s:gsub("%([^()]*[%.%*%+][^()]*%)", "[cos]")
  s = s:gsub("%(", ""):gsub("%)", "")
  s = s:gsub("%?", "")
  return wl.txt.trim(s)
end

-- Aliasy, ktore przyszly z samym Mudletem, a nie od uzytkownika. Mieszanie
-- ich z jego wlasnymi kazaloby mu szukac wsrod nich swoich rzeczy.
local MUDLET = { "/echo/", "/run%-lua%-code/", "/deleteOldProfiles/",
                 "/enable%-accessibility/", "/gui%-drop/" }

local function czyMudlet(sciezka)
  for _, wzor in ipairs(MUDLET) do
    if sciezka:find(wzor) then return true end
  end
  return false
end

local function stare()
  local indeks = wl.legacyIndex and wl.legacyIndex() or nil
  if not indeks or not indeks.aliases then
    wl.warn("nie umiem odczytac indeksu starego zestawu")
    return
  end

  local moje, mudlet = {}, {}
  for _, a in ipairs(indeks.aliases) do
    -- Tylko WLACZONE. Komenda wylaczona w profilu nie odpali sie, wiec
    -- wypisanie jej byloby wprowadzaniem w blad.
    if a.active then
      local sciezka = tostring(a.path or "")
      -- Paczka warlock_scripts ma wlasna pomoc (/pomoc) - nie dublujemy jej.
      if not sciezka:find("warlock_scripts", 1, true) then
        local wpis = { czytelny(a.regex or ""),
                       sciezka:gsub("^/2026%-02%-21#20%-32%-00/", ""):gsub("^/", "") }
        table.insert(czyMudlet(sciezka) and mudlet or moje, wpis)
      end
    end
  end
  local poNazwie = function(x, y) return x[1] < y[1] end
  table.sort(moje, poNazwie)
  table.sort(mudlet, poNazwie)

  W.naglowek("STARY ZESTAW", #moje .. " wlaczonych komend")
  W.pusta()
  local d, c = W.k("drugoplan"), W.k("komenda")
  liniaRamki(d .. "Twoje wlasne komendy sprzed migracji. Opisow nie mam - zestaw<reset>",
             "Twoje wlasne komendy sprzed migracji. Opisow nie mam - zestaw")
  liniaRamki(d .. "ich nie przechowuje, wiec po prawej stoi nazwa z edytora.<reset>",
             "ich nie przechowuje, wiec po prawej stoi nazwa z edytora.")
  W.pusta()
  for _, x in ipairs(moje) do wiersz(x[1], x[2], c) end

  if #mudlet > 0 then
    W.przegroda()
    liniaRamki(d .. "Ponizsze przyszly z samym Mudletem, nie od Ciebie:<reset>",
               "Ponizsze przyszly z samym Mudletem, nie od Ciebie:")
    W.pusta()
    for _, x in ipairs(mudlet) do wiersz(x[1], x[2], d) end
  end

  W.przegroda()
  liniaRamki(d .. "Komendy paczki warlock_scripts: wpisz " .. c .. "/pomoc<reset>" .. d .. ".<reset>",
             "Komendy paczki warlock_scripts: wpisz /pomoc.")
  W.stopka()
end

-- ===========================================================================
-- Rejestracja
-- ===========================================================================

wl.komenda{
  komenda = "indra-pomoc", regex = "^indra-pomoc$", sample = "indra-pomoc",
  grupa = "podstawy", opis = "spis wszystkich komend, ktore dla ciebie zrobilem",
  podkomendy = {
    { "indra-pomoc stare",  "Twoje wlasne komendy ze starego zestawu" },
    { "indra-pomoc [slowo]", "szuka po nazwie i po opisie" },
  },
  code = function() spis() end,
}

-- Ukryta, bo dla gracza to ta sama komenda co wyzej - jej warianty stoja
-- w podkomendach "indra-pomoc". Osobny wiersz w spisie tylko by go zasmiecal.
wl.komenda{
  komenda = "indra-pomoc [slowo]", regex = "^indra-pomoc (.+)$", sample = "indra-pomoc lup",
  grupa = "podstawy", opis = "szuka komendy po nazwie albo po opisie",
  ukryta = true,
  code = function()
    local arg = wl.txt.trim(matches[2] or "")
    if wl.txt.norm(arg) == "stare" then return stare() end
    szukaj(arg)
  end,
}

end
