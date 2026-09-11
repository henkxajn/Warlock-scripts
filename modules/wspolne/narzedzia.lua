-- ---------------------------------------------------------------------------
-- modules/wspolne/narzedzia.lua - wspolne narzedzia tekstowe (wl.txt).
--
-- Sam kod, zero triggerow i aliasow. Ladowane jako pierwsze, bo korzystaja
-- z tego pozostale moduly wspolne.
--
-- PO CO TO ISTNIEJE. W starych skryptach te same funkcje sa przepisane po
-- wielekroc i NIE sa identyczne - to zrodlo bledow "u mnie dziala":
--
--   trim            9 kopii. Osiem ma zabezpieczenie 's = s or ""', kopia
--                   w jubiler.lua go nie ma - tam trim(nil) wywala blad,
--                   a w pozostalych zwraca "". Plus dwa trimy pod innymi
--                   nazwami w efekty_new.lua (trim_char, trimWhitespace_item).
--   stripAngleTags  7 kopii, wszystkie identyczne.
--   stripAnsi       2 kopie (laziki) + 2 warianty w efekty_new.lua.
--   cleanLine       3 kopie, DWA rozne zachowania: w pojemniki.lua nie ma
--                   stripAnsi, w lazikach jest.
--   normPL          3 kopie, DWA rozne zachowania: pojemniki.lua dodatkowo
--                   sklei ciagi spacji i przycina brzegi, laziki nie.
--
-- Do tego wszystkie trzy kopie normPL maja ten sam blad: wolaja :lower()
-- PRZED podmiana polskich liter. string.lower w Lua 5.1 dziala bajtowo i nie
-- rusza sekwencji UTF-8, wiec WIELKIE polskie litery przechodza przez caly
-- normPL nietkniete - "Zmija" (przez wielkie Z z kropka) nie znormalizuje sie
-- do "zmija" i porownanie kluczy cicho nie trafia. Tutaj kolejnosc jest
-- odwrotna: najpierw skladanie do ASCII (obie wielkosci), potem :lower().
--
-- Nic tu nie zastepuje starych kopii - one zyja dalej w swoich skryptach.
-- To jest baza dla NOWEGO kodu (krok 2 i dalsze).
-- ---------------------------------------------------------------------------

return function(wl)

local txt = {}
wl.txt = txt

-- ===========================================================================
-- Tablice polskich liter
-- ===========================================================================
-- Wszystkie polskie znaki diakrytyczne to w UTF-8 dwa bajty zaczynajace sie
-- od 0xC3, 0xC4 albo 0xC5, z drugim bajtem w zakresie 0x80-0xBF. Zaden z tych
-- bajtow nie jest magicznym znakiem wzorcow Lua (te sa wszystkie ponizej 0x80),
-- wiec klasa "[\195-\197][\128-\191]" jest bezpieczna i lapie je wszystkie
-- jednym przebiegiem. gsub z tablica zostawia bez zmian to, czego w niej nie ma.

local DO_ASCII = {
  ["\196\133"] = "a", ["\196\135"] = "c", ["\196\153"] = "e",  -- a c e (ogonki)
  ["\197\130"] = "l", ["\197\132"] = "n", ["\195\179"] = "o",  -- l n o
  ["\197\155"] = "s", ["\197\188"] = "z", ["\197\186"] = "z",  -- s z z
  ["\196\132"] = "A", ["\196\134"] = "C", ["\196\152"] = "E",  -- wielkie
  ["\197\129"] = "L", ["\197\131"] = "N", ["\195\147"] = "O",
  ["\197\154"] = "S", ["\197\187"] = "Z", ["\197\185"] = "Z",
}

local NA_MALE = {
  ["\196\132"] = "\196\133", ["\196\134"] = "\196\135", ["\196\152"] = "\196\153",
  ["\197\129"] = "\197\130", ["\197\131"] = "\197\132", ["\195\147"] = "\195\179",
  ["\197\154"] = "\197\155", ["\197\187"] = "\197\188", ["\197\185"] = "\197\186",
}

local DWUBAJTOWE = "[\195-\197][\128-\191]"

-- ===========================================================================
-- Podstawy
-- ===========================================================================

-- Obcina biale znaki z obu koncow. Odporne na nil i na liczby.
function txt.trim(s)
  if s == nil then return "" end
  return (tostring(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Usuwa kody kolorow ANSI (sekwencje SGR, np. ESC[1;32m).
function txt.stripAnsi(s)
  if s == nil then return "" end
  return (tostring(s):gsub("\27%[[0-9;]*m", ""))
end

-- Usuwa znaczniki w ostrych nawiasach - tak Mudlet zapisuje kolory w cecho
-- (np. "<red>"). Uwaga: usunie tez kazdy inny <...> w linii.
function txt.stripTags(s)
  if s == nil then return "" end
  return (tostring(s):gsub("<[^>]+>", ""))
end

-- Twarda spacja (U+00A0 = bajty C2 A0) na zwykla. Warlock wstawia ja
-- w niektorych opisach, a Lua nie uznaje jej za bialy znak - bez tego
-- trim nie obetnie brzegu, a "%s+" nie rozdzieli slow.
function txt.nbsp(s)
  if s == nil then return "" end
  return (tostring(s):gsub("\194\160", " "))
end

-- Sklada ciagi bialych znakow do pojedynczej spacji.
function txt.squeeze(s)
  if s == nil then return "" end
  return (tostring(s):gsub("%s+", " "))
end

-- ===========================================================================
-- Zlozone
-- ===========================================================================

-- Linia gotowa do PARSOWANIA: bez znacznikow, bez ANSI, twarde spacje
-- zamienione, brzegi obciete. Odstepy w srodku ZOSTAJA nietkniete - opisy
-- z "ocen" bywaja wyrownane kolumnami i to sie moze przydac.
function txt.clean(s)
  return txt.trim(txt.nbsp(txt.stripAnsi(txt.stripTags(s))))
end

-- Polskie znaki -> ASCII, obie wielkosci liter.
function txt.ascii(s)
  if s == nil then return "" end
  return (tostring(s):gsub(DWUBAJTOWE, DO_ASCII))
end

-- Male litery z zachowaniem polskich znakow (do wyswietlania).
function txt.male(s)
  if s == nil then return "" end
  return (tostring(s):gsub(DWUBAJTOWE, NA_MALE):lower())
end

-- Klucz do POROWNYWANIA: clean + ASCII + male litery + pojedyncze spacje.
-- Tego uzywamy jako klucza w bazie i przy szukaniu, nigdy do wyswietlania.
function txt.norm(s)
  return txt.trim(txt.squeeze(txt.ascii(txt.clean(s)):lower()))
end

-- Czy linia jest pusta (po oczyszczeniu)? Przydatne jako koniec bloku -
-- Warlock oddziela sekcje pusta linia.
function txt.pusta(s)
  return txt.clean(s) == ""
end

-- Skleja liste linii w jeden tekst, po jednej spacji miedzy nimi.
-- Puste linie pomija. Zakres 'od'/'do' opcjonalny (indeksy w liscie).
--
-- PO CO. Warlock zawija kazda wiadomosc na okolo 100 znakach - zdanie
-- "Oceniasz, ze X wazy 57 kilogramow, zas jego objetosc wynosi 72 litry."
-- potrafi przyjsc jako dwie linie. Wzorzec zalozony na jednej linii nie
-- zlapie takiego zdania i nikt tego nie zauwazy, dopoki nie trafi sie
-- dluzsza nazwa.
--
-- Sklejania NIE da sie zrobic automatycznie: to word wrap, wiec dlugosci
-- linii rozkladaja sie od ~92 do 101 znakow, a konczaca spacja jest tylko
-- na czesci zawinietych linii (w zmierzonym logu: 197 z 1815). Kazda
-- heurystyka "to jest ciag dalszy" bylaby zgadywaniem. Dlatego sklejamy
-- CALY blok w jeden tekst i puszczamy po nim wzorzec - wtedy zawijanie
-- przestaje mie znaczenie.
function txt.zlacz(linie, od, do_)
  if type(linie) ~= "table" then return txt.clean(linie) end
  local czesci = {}
  for i = (od or 1), (do_ or #linie) do
    local l = txt.trim(linie[i])
    if l ~= "" then czesci[#czesci + 1] = l end
  end
  return table.concat(czesci, " ")
end

-- Dzieli po DOSLOWNYM separatorze. Kazdy kawalek przez trim, puste pomijane.
function txt.split(s, sep)
  if s == nil then return {} end
  s = tostring(s)
  sep = tostring(sep or ",")
  if sep == "" then
    local caly = txt.trim(s)
    return caly == "" and {} or { caly }
  end
  local out, pos = {}, 1
  while true do
    local a, b = string.find(s, sep, pos, true)
    local kawalek = txt.trim(a and s:sub(pos, a - 1) or s:sub(pos))
    if kawalek ~= "" then out[#out + 1] = kawalek end
    if not a then break end
    pos = b + 1
  end
  return out
end

end
