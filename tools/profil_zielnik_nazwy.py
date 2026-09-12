# -*- coding: utf-8 -*-
"""
Naprawa rozpoznawania nazw ziol w skrypcie "Zielnik nowy" - DRUGIE PODEJSCIE.

CO SIE STALO
------------
12.09.2026 rano podmienilem w zielniku funkcje parseTrueName. Zalozylem, ze gra
podaje gatunek jednym zdaniem ("Rozpoznajesz, iz jest to X czyli 'Y'"), bo taka
forme mialem w logu. Przy okazji USUNALEM istniejaca galaz "rozpoznajesz, ze to",
ktora akurat dzialala.

To byla REGRESJA, nie postep. Uzytkownik zglosil: "zielnik przestal wychwytywac
i zapisywac nazwy odkrytych ziol, kiedys 80-90% potrafil wychwycic".

DLACZEGO POPRZEDNIE PODEJSCIE BYLO ZLE
--------------------------------------
Gra uzywa CO NAJMNIEJ OSMIU roznych zdan. Zebrane ze wszystkich logow i z bazy
zielnika (zielnik_db.json, pola versions[].text):

  Bez trudu rozpoznajesz, ze jest to smiertelnie trujacy grzyb znany jako
      Muchomor sromotnikowy, czyli 'Amanita phalloides'.
  Jest lekko podluzny w ksztalcie, rozpoznajesz, ze to Poziomka pospolita,
      czyli 'Fragaria vesca'.
  Jest to Ciemiernik zielony, czyli 'Helleborus viridis', roslina znana...
  Jest to Twardzioszek czosnaczek, czyli 'Marasmius scorodonius', czesto...
  Jest to trujaca Naparstnica zwyczajna, czyli 'Digitalis grandiflora'.
  Niewielki zoltawy grzybek, znany jako Opienka miodowa, czyli 'Armillariella mellea'.
  Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', znany...
  Ten charakterystyczny wyglad posiadac moze jedynie Storczyk kukawka,
      czyli 'Orchis militaris'.

Wyliczanie szykow zdania to droga donikad - za kazdym razem znajdzie sie dziewiaty.

JAK JEST TERAZ
--------------
Kotwica na tym, co NIEZMIENNE: lacina w apostrofach. We wszystkich osmiu formach
polska nazwa stoi BEZPOSREDNIO przed "czyli '<lacina>'" i zaczyna sie wielka
litera. Wiec czytamy WSTECZ: bierzemy slowa od laciny w lewo, dopoki nie trafimy
na slowo z wielkiej litery - i to jest poczatek nazwy.

Sprawdzone na wszystkich osmiu zdaniach: 8/8 rozpoznanych poprawnie, wraz
z lacina. Kontrola w druga strone (opisy bez gatunku, zdanie o cenie, zdanie
z myslnikiem, linia z przyklejonym promptem): 0 falszywych trafien.

Bezpiecznik: nazwa dluzsza niz cztery slowa oznacza, ze cos poszlo nie tak -
wtedy zwracamy nil, czyli uczciwe "???" zamiast zmyslonej nazwy.

WYKONANE 12.09.2026 22:48 (Mudlet zamkniety). Wynik: current/2026-09-12#22-48-23.xml
oraz autosave.xml. Kopia zapasowa: E:/programy/Warlock-profil-backup/
2026-09-12_przed-naprawa-nazw-ziol/ - md5 potwierdzone dla 32 plikow XML i 7 baz.

Weryfikacja: elementow 10 625 (bez zmian), zmienionych atrybutow 0, zmienionych
pol tekstowych dokladnie 1 (<script> Zielnika). Funkcja wyciagnieta z JUZ
ZAPISANEGO profilu i uruchomiona na osmiu prawdziwych zdaniach: 8/8 poprawnych
nazw wraz z lacina, 0 falszywych trafien na opisach bez gatunku.

Uruchomienie:
    python tools/profil_zielnik_nazwy.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_zielnik_nazwy.py zapisz   - wykonuje

MUDLET MUSI BYC ZAMKNIETY.
"""
import io
import os
import sys
import time
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from profil_zielnik import (zbuduj_indeks, znajdz_skrypt, sprawdz_skladnie,  # noqa: E402
                            mudlet_dziala, CURRENT)

STARE = '''  -- Gra podaje gatunek WPROST, w srodku akapitu opisu:
  --   "... Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', ..."
  -- Bez kotwicy na poczatku linii: to zdanie stoi w SRODKU akapitu, a trigger
  -- dostaje caly akapit jako jedna linie.
  --
  -- Poprzednie trzy proby szukaly innych slow ("Jest to" z wielkiej litery,
  -- "rozpoznajesz, ze to") i zadna nie trafiala - stad "???" w bazie.
  -- Trzecia brala cokolwiek po myslniku i wpisywala do bazy urywki zdan jako
  -- nazwy gatunkow (stad wpis "dlugi prosty lisc - Porastaja pobocza...").
  -- Lepiej uczciwe "???", ktore da sie pozniej poprawic, niz nazwa zmyslona.
  local gatunek = text:match("[Rr]ozpoznajesz,%s*iz jest to%s+(.-)%s+czyli%s+'")
  if gatunek then
    gatunek = trim(gatunek)
    if gatunek ~= "" then return gatunek end
  end

  return nil'''

NOWE = '''  -- Gra podaje gatunek na CO NAJMNIEJ OSIEM roznych sposobow:
  --
  --   "Jest to Ciemiernik zielony, czyli 'Helleborus viridis', ..."
  --   "Jest to trujaca Naparstnica zwyczajna, czyli 'Digitalis grandiflora'."
  --   "Rozpoznajesz, iz jest to Borowik szatanski czyli 'Boletus satanas', ..."
  --   "Bez trudu rozpoznajesz, ze jest to smiertelnie trujacy grzyb znany jako
  --    Muchomor sromotnikowy, czyli 'Amanita phalloides'."
  --   "..., rozpoznajesz, ze to Poziomka pospolita, czyli 'Fragaria vesca'."
  --   "Niewielki zoltawy grzybek, znany jako Opienka miodowa, czyli '...'."
  --   "Ten charakterystyczny wyglad posiadac moze jedynie Storczyk kukawka,
  --    czyli 'Orchis militaris'."
  --
  -- Wyliczanie szykow zdania to droga donikad - zawsze znajdzie sie dziewiaty.
  -- Dlatego kotwiczymy sie na tym, co NIEZMIENNE: lacinie w apostrofach.
  -- We wszystkich formach polska nazwa stoi BEZPOSREDNIO przed "czyli '...'"
  -- i zaczyna sie wielka litera - wiec czytamy WSTECZ, od laciny w lewo,
  -- dopoki nie trafimy na slowo z wielkiej litery.
  --
  -- Sprawdzone na wszystkich osmiu zdaniach: 8/8, zero falszywych trafien
  -- na opisach bez gatunku.
  local przed, lacina = text:match("(.-)%s*czyli%s*'([^']+)'")
  if przed then
    local slowa = {}
    for w in przed:gmatch("%S+") do slowa[#slowa + 1] = w end
    local nazwa = {}
    for i = #slowa, 1, -1 do
      local w = slowa[i]:gsub("[,;:%.]+$", "")
      if w == "" then break end
      table.insert(nazwa, 1, w)
      if w:match("^%u") then
        return table.concat(nazwa, " "), trim(lacina)
      end
      -- Bezpiecznik: gatunek nie ma pieciu slow. Lepiej uczciwe "???",
      -- ktore da sie pozniej poprawic, niz nazwa zmyslona - raz zapisany
      -- smiec potrafi zostac w bazie na zawsze.
      if #nazwa >= 4 then break end
    end
  end

  return nil'''


def main():
    tryb = sys.argv[1] if len(sys.argv) > 1 else "plan"

    zrodlo = sorted((os.path.join(CURRENT, f) for f in os.listdir(CURRENT)
                     if f.endswith(".xml") and f != "autosave.xml"),
                    key=os.path.getmtime)[-1]
    dane = open(zrodlo, "rb").read()
    root, elementy, offsety = zbuduj_indeks(dane)
    poczatek, koniec, cialo = znajdz_skrypt(root, elementy, offsety, dane)

    print("Zrodlo : %s" % zrodlo)
    print("Skrypt : Zielnik nowy  (%d bajtow ciala)\n" % len(cialo))

    b_stare = STARE.encode("utf-8")
    ile = cialo.count(b_stare)
    if ile != 1:
        raise SystemExit(
            "PRZERYWAM: fragment do podmiany wystepuje %d razy (ma raz).\n"
            "Skrypt w profilu rozni sie od tego, na czym ta latka byla pisana." % ile)
    nowe = cialo.replace(b_stare, NOWE.encode("utf-8"), 1)
    print("  ok  parseTrueName: jedno zdanie -> kotwica na lacinie, nazwa czytana wstecz")
    print("\nCialo skryptu: %d -> %d bajtow (%+d)"
          % (len(cialo), len(nowe), len(nowe) - len(cialo)))

    if sprawdz_skladnie(nowe):
        print("Kontrola skladni: wynikowy kod przechodzi luac5.1 -p")

    if tryb != "zapisz":
        print("\nTryb 'plan' - nic nie zapisano. "
              "Aby wykonac: python tools/profil_zielnik_nazwy.py zapisz")
        return 0

    if mudlet_dziala():
        raise SystemExit("PRZERYWAM: Mudlet jest uruchomiony - nadpisze zmiane przy wyjsciu.")

    kopia = os.path.join(r"E:\programy\Warlock-profil-backup",
                         time.strftime("%Y-%m-%d_przed-naprawa-nazw-ziol"))
    if not os.path.isdir(kopia):
        os.makedirs(kopia)
    io.open(os.path.join(kopia, os.path.basename(zrodlo)), "wb").write(dane)
    print("\nKopia zapasowa zrodla: %s" % kopia)

    wynik = dane[:poczatek] + nowe + dane[koniec:]
    docelowy = os.path.join(CURRENT, time.strftime("%Y-%m-%d#%H-%M-%S.xml"))
    open(docelowy, "wb").write(wynik)
    open(os.path.join(CURRENT, "autosave.xml"), "wb").write(wynik)
    print("Zapisano:\n   %s\n   %s  (ta sama tresc)"
          % (docelowy, os.path.join(CURRENT, "autosave.xml")))

    e2 = list(ET.fromstring(open(docelowy, "rb").read()).iter())
    if len(e2) != len(elementy):
        raise SystemExit("PRZERYWAM: po zapisie zmienila sie liczba elementow")
    zmienioneAtr = sum(1 for a, b in zip(elementy, e2) if a.attrib != b.attrib)
    zmienionyTekst = [a.tag for a, b in zip(elementy, e2) if (a.text or "") != (b.text or "")]
    print("Weryfikacja: elementow %d (bez zmian), zmienionych atrybutow %d, "
          "zmienionych pol tekstowych %d %s"
          % (len(e2), zmienioneAtr, len(zmienionyTekst), zmienionyTekst))
    if zmienioneAtr != 0 or zmienionyTekst != ["script"]:
        raise SystemExit("PRZERYWAM: zmieniono cos poza cialem jednego skryptu")
    return 0


if __name__ == "__main__":
    sys.exit(main())
