# -*- coding: utf-8 -*-
"""
Wylaczanie triggerow w profilu Mudleta (isActive="no", BEZ kasowania).

Kazdy wpis ma powod zapisany obok - zeby za pol roku dalo sie odtworzyc, czemu
cos zgaslo, i zeby dalo sie to cofnac jednym przestawieniem flagi.

1. "Znalazles" - send("ocen ziolo") na wzorzec ^Znajdujesz (.+)\\.$

   Robi dzis dwie szkody naraz. STRZELA W OPISY LOKACJI, bo wzorzec lapie takze
   "Znajdujesz SIE w przestronnym wnetrzu karczmy..." - wtedy leci "ocen ziolo"
   bez powodu, a gra odpowiada "Co chcesz ocenic?". I DUBLUJE OCENE ZIOL, bo po
   naprawie skryptu "Zielnik nowy" (tools/profil_zielnik.py) jego wlasna
   auto-ocena wreszcie dziala. Rachunek z logu 2026-09-12#20-49-48:

       znalezionych ziol ("Znajdujesz <ziolo>.")      16
       "[ZIELNIK] AUTO: wysylam 'ocen ziolo'"         16
       opisy lokacji ("Znajdujesz sie w ...")          2
       echo komendy "ocen ziolo"                      34   = 16 + 16 + 2

   Zielnik jest lepszym miejscem na te ocene, bo WIE, czego dotyczy: pamieta
   nazwe znalezionego ziola, ma okno czasowe i blokade antyspamowa.

2. "swietlista lanca" - przemalowuje CALA linie jednym kolorem

   selectCurrentLine() + setFgColor(): wszystkie 182 trafienia lancy, od
   drasniecia po zabicie, dostaja dzis identyczny roz. Dopoki ten trigger
   dziala, gradient z modules/magia.lua NIE MA SZANS byc widoczny - nie
   "pobija sie" z nim, tylko zostaje zamalowany.

   Przy okazji: polowa tego triggera od dawna nic nie robi - cztery martwe
   galezie, kazda z 0 wystapien na 14 437 liniach (MIGRACJA-UWAGI.md B12, B17).
   Modul magii przejmuje jego role i doklada to, czego mu brakowalo, m.in. 205
   linii "Delikatnym gestem rak posylasz", dzis zupelnie bezbarwnych.

3. "modlitwa gotowa" - uspiona mina

   Czeka na fraze "modlitwy leczenie LEKKICH ran" - 0 wystapien w obu logach,
   bo takiego zaklecia nie rzucasz (gra mowi "ciezkich", 40 razy). W dniu,
   w ktorym je rzucisz, pomaluje linie na fiolet i pobije sie z naszym alarmem
   "modlitwa-gotowa". Patrz MIGRACJA-UWAGI.md B16. Blizniak "sfera czar" ma ten
   sam wzorzec i tez sie do tego nadaje - ale to osobna decyzja uzytkownika,
   bo jego nazwa sugeruje, ze mial robic cos innego.

WYKONANE 12.09.2026 22:33 (Mudlet zamkniety). Wynik: current/2026-09-12#22-33-45.xml
oraz autosave.xml. Kopia zapasowa profilu sprzed zmiany (bez zagniezdzonego
Warlock/): E:/programy/Warlock-profil-backup/2026-09-12_przed-wylaczeniem-triggerow/
- md5 potwierdzone dla 30 plikow XML i 7 plikow baz.

Weryfikacja element po elemencie wzgledem stanu sprzed zmiany: liczba elementow
identyczna (10 625), zmienionych atrybutow 3 (dokladnie te trzy flagi),
zmienionych pol tekstowych 0. Kontrola w druga strone: "Zielnik nowy",
"wl-bootstrap", "pogrzebki", dluzsze "kosztownosci" i "Lazik zielarz 2B"
nadal maja isActive="yes".

Po zmianie odswiezony indeks kolizji (python tools/odswiez_kolizje.py zapisz):
9 wpisow przestawionych na nieaktywne.

Uruchomienie:
    python tools/profil_wylacz.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_wylacz.py zapisz   - wykonuje

MUDLET MUSI BYC ZAMKNIETY. Inaczej nadpisze zmiane wlasnym zapisem przy wyjsciu.

Do uzycia od reki, bez zamykania gry (dziala do konca sesji Mudleta):
    lua disableTrigger("Znalazles")
    lua disableTrigger("swietlista lanca")
    lua disableTrigger("modlitwa gotowa")
"""
import io
import os
import sys
import time
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from profil_zielnik import zbuduj_indeks, mudlet_dziala, CURRENT  # noqa: E402

DO_WYLACZENIA = [
    ("Znalazles",        "dubluje ocene ziol i strzela w opisy lokacji"),
    ("swietlista lanca", "przemalowuje cala linie - zamalowuje gradient magii"),
    ("modlitwa gotowa",  "czeka na fraze o 0 wystapieniach; pobije sie z alarmem"),
]


def znajdz(elementy, nazwa):
    """Zwraca (indeks, element) triggera o danej nazwie. Musi byc dokladnie jeden."""
    trafienia = [(i, e) for i, e in enumerate(elementy)
                 if e.tag == "Trigger" and (e.findtext("name") or "").strip() == nazwa]
    if len(trafienia) != 1:
        raise SystemExit("PRZERYWAM: triggerow o nazwie %r jest %d, ma byc jeden"
                         % (nazwa, len(trafienia)))
    return trafienia[0]


def main():
    tryb = sys.argv[1] if len(sys.argv) > 1 else "plan"

    zrodlo = sorted((os.path.join(CURRENT, f) for f in os.listdir(CURRENT)
                     if f.endswith(".xml") and f != "autosave.xml"),
                    key=os.path.getmtime)[-1]
    dane = open(zrodlo, "rb").read()
    root, elementy, offsety = zbuduj_indeks(dane)
    print("Zrodlo : %s\n" % zrodlo)

    edycje = []
    for nazwa, powod in DO_WYLACZENIA:
        i, el = znajdz(elementy, nazwa)
        lista = el.find("regexCodeList")
        wzorce = [x.text for x in lista] if lista is not None else []
        skrypt = " ".join((el.findtext("script") or "").split())[:70]
        print("  %-18s isActive=%-4s  %s" % (nazwa, el.get("isActive"), powod))
        print("       wzorce: %s" % wzorce)
        if skrypt:
            print("       skrypt: %r" % skrypt)
        if el.get("isActive") != "yes":
            print("       [JUZ WYLACZONY - pomijam]")
            continue
        start = offsety[i][0]
        koniec_tagu = dane.index(b">", start) + 1
        tag = dane[start:koniec_tagu]
        if tag.count(b'isActive="yes"') != 1:
            raise SystemExit("PRZERYWAM: nie umiem jednoznacznie podmienic isActive w %r"
                             % tag[:120])
        edycje.append((start, koniec_tagu,
                       tag.replace(b'isActive="yes"', b'isActive="no"', 1), nazwa))

    print("\nDo wylaczenia: %d z %d" % (len(edycje), len(DO_WYLACZENIA)))
    if not edycje:
        print("Nic do roboty.")
        return 0

    if tryb != "zapisz":
        print("\nTryb 'plan' - nic nie zapisano. "
              "Aby wykonac: python tools/profil_wylacz.py zapisz")
        return 0

    if mudlet_dziala():
        raise SystemExit("PRZERYWAM: Mudlet jest uruchomiony - nadpisze zmiane przy wyjsciu.")

    kopia = os.path.join(r"E:\programy\Warlock-profil-backup",
                         time.strftime("%Y-%m-%d_przed-wylaczeniem-triggerow"))
    if not os.path.isdir(kopia):
        os.makedirs(kopia)
    io.open(os.path.join(kopia, os.path.basename(zrodlo)), "wb").write(dane)
    print("\nKopia zapasowa zrodla: %s" % kopia)

    wynik = dane
    for start, koniec, nowy, _ in sorted(edycje, key=lambda x: -x[0]):
        wynik = wynik[:start] + nowy + wynik[koniec:]
    # Kazda podmiana skraca plik o jeden bajt ("yes" -> "no").
    if len(wynik) != len(dane) - len(edycje):
        raise SystemExit("PRZERYWAM: zmiana dlugosci pliku inna niz oczekiwana")

    docelowy = os.path.join(CURRENT, time.strftime("%Y-%m-%d#%H-%M-%S.xml"))
    open(docelowy, "wb").write(wynik)
    open(os.path.join(CURRENT, "autosave.xml"), "wb").write(wynik)
    print("Zapisano:\n   %s\n   %s  (ta sama tresc)"
          % (docelowy, os.path.join(CURRENT, "autosave.xml")))

    e2 = list(ET.fromstring(open(docelowy, "rb").read()).iter())
    if len(e2) != len(elementy):
        raise SystemExit("PRZERYWAM: po zapisie zmienila sie liczba elementow")
    zmienione = [(a.findtext("name"), a.attrib.get("isActive"), b.attrib.get("isActive"))
                 for a, b in zip(elementy, e2) if a.attrib != b.attrib]
    tekst = [a.tag for a, b in zip(elementy, e2) if (a.text or "") != (b.text or "")]
    print("Weryfikacja: elementow %d (bez zmian), zmienionych atrybutow %d, "
          "zmienionych pol tekstowych %d" % (len(e2), len(zmienione), len(tekst)))
    for z in zmienione:
        print("   %s: isActive %s -> %s" % z)
    if len(zmienione) != len(edycje) or len(tekst) != 0:
        raise SystemExit("PRZERYWAM: zmieniono cos poza flagami isActive")
    return 0


if __name__ == "__main__":
    sys.exit(main())
