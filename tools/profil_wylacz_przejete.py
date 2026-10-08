# -*- coding: utf-8 -*-
"""
Wylaczenie w profilu Mudleta elementow PRZEJETYCH przez moduly w plikach
(isActive="no", BEZ kasowania).

Co i dlaczego
-------------
1. Script "Zielnik nowy" - od 15.09.2026 zielnik to modules/zielnik.lua.
   Stary skrypt przy KAZDYM starcie Mudleta zaklada wlasne triggery na
   "Znajdujesz <ziolo>" i sam wysyla "ocen ziolo" - dwa zielniki naraz to
   dwie oceny kazdego ziola. Modul usypia go przy ladowaniu (Herb.disable()),
   ale to dziala do konca sesji; trwale zalatwia to dopiero flaga w profilu.

2. Script "Pojemniki" - jego /oslo i /owor (sloik, woreczek z nazwami ziol
   ze STAREJ bazy Herb.db) zastepuje modules/plecak.lua, ktory rysuje kazdy
   pojemnik i bierze gatunki z nowego zielnika. Modul zdejmuje jego aliasy
   przy ladowaniu; trwale - tutaj.

3. Trigger "plecaki" (paczka warlock_scripts, triggers/ekwipunek.lua,
   wyswietlZawartoscPlecaka) - jednokolumnowa ramka "P O J E M N I K"
   z klasyfikatorem, ktory wrzucal partyzane z obsydianu do klejnotow,
   a kukri i kolczuge do "inne". Zastepuje ja modules/plecak.lua. Modul wola
   disableTrigger("plecaki") przy ladowaniu; trwale - tutaj. W profilu sa
   DWIE kopie tego triggera (druga w wylaczonym folderze
   /2026-02-21#20-32-00/warlock_scripts) - wylaczamy obie, zeby zadna nie
   ozyla po wlaczeniu folderu.

4a. Triggery "lowca" i "w ciele nie ma" - od 27.09.2026 oprawianie cial robi
   modules/lowiectwo.lua, jedna komenda na raz. "lowca" (substring "Wycinasz",
   komenda /low) po kazdym udanym ciosie wysylal cala serie 25 komend od nowa -
   z modulem byloby to dwa silniki na jedno cialo. "w ciele nie ma" kasowal
   z ekranu (deleteLine) powtorki "W ciele X nie ma niczego takiego." - a to
   wlasnie z tych linii modul dowiaduje sie, czego w gatunku nie ma.
   Trigger "wykonujesz inna czynnosc" ZOSTAJE: pierwsze wystapienie zawsze
   puszcza, a tylko ono jest modulowi potrzebne.

4. Script "Kalendarz najnowszy" - od 17.09.2026 kalendarz to modules/kalendarz.lua
   (zegar liczony z czasu realnego, doba = 2 h). Stary skrypt liczyl czas
   wirtualnym zegarem 5,5 s/min (blad ~10 %, kilkadziesiat minut na cykl
   ksiezyca), trzymal trigger ^(.*)$ na KAZDEJ linii i rysowal wlasny pasek
   KAL_BAR. Modul usypia go przy ladowaniu (WARLOCK_KAL.config.enabled = false,
   kill triggerow/aliasow/timera, hideWindow KAL_BAR); trwale - tutaj.

Wylaczamy, nie kasujemy: pomylke widac od razu i cofa sie ja jednym
przestawieniem flagi. Kod zostaje w profilu nietkniety. Paczki
warlock_scripts NIE forkujemy - to jedna flaga na jednym jej triggerze;
po aktualizacji paczki (/aktualizuj_skrypty) trzeba to sprawdzic ponownie
(modul i tak wylacza trigger przy kazdym ladowaniu).

Oba skrypty "Lazik zielarz 2B" i "Lazik zielarz 2" wylaczamy (20.09.2026):
zastapil je modules/lazik.lua. Mudlet wykonuje kod skryptu niezaleznie od
isActive (obie kopie ladowaly sie w kazdej sesji i pisaly do jednej tabeli
Lazik), wiec flaga sama w sobie nie wystarczy - ale ubija ich event handlery,
a nasz modul dodatkowo usypia tabele Lazik przy kazdym ladowaniu.

5. Kolorowanie walki - od 27.09.2026 robi to modules/walka_kolory.lua, jeden
   malarz na linie. Wygaszamy trzy FOLDERY paczki (bez_obrazen,
   ciosy_obrazenia, spece), trzy jej triggery (zgony, ataki, opis_walki)
   i Twoj trigger "niewielkie rana". Zmierzone na czterech logach: 30% linii
   walki nie kolorowalo nic, 13% malowaly dwa albo trzy triggery po kolei,
   a trzy z czterech osi ("ja bije", "najemnik bije", "wrog bije mnie",
   "wrog bije najemnika") mialy ten sam kolor, bo paczka odroznia tylko "ja"
   od "nie ja". Modul wygasza je przy KAZDYM ladowaniu (paczka ma wlasny
   auto-updater), a ta flaga zalatwia to takze wtedy, gdy zestaw sie nie
   zaladuje. Liczniki /stats def przechodza na modul.

   NIE RUSZAMY: gonienie (wysyla komendy pogoni), kosztownosci (zbiera lup),
   "Magia rzucanie", kondycja, GMCP, mapper.

Uruchomienie
------------
    python tools/profil_wylacz_przejete.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_wylacz_przejete.py zapisz   - wykonuje

MUDLET MUSI BYC ZAMKNIETY. Inaczej nadpisze zmiane wlasnym zapisem przy wyjsciu.

Procedura jak w tools/profil_wylacz.py: kopia zapasowa zrodla, podmiana
SAMYCH BAJTOW atrybutu (bez przepisywania XML-a), zapis jako nowy plik
current/RRRR-MM-DD#GG-MM-SS.xml ORAZ autosave.xml, weryfikacja element po
elemencie (liczba elementow, zmienione atrybuty, zmienione pola tekstowe),
kontrola w druga strone (co mialo zostac wlaczone, jest wlaczone).

Po zapisie odswiez indeks kolizji: python tools/odswiez_kolizje.py zapisz
"""
import io
import os
import sys
import time
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from profil_zielnik import zbuduj_indeks, mudlet_dziala, CURRENT  # noqa: E402

DO_WYLACZENIA = [
    ("Script", "Zielnik nowy", "zastapiony przez modules/zielnik.lua - dublowalby ocene ziol"),
    ("Script", "Pojemniki", "zastapiony przez modules/plecak.lua - /oslo i /owor rysowalyby sie dwa razy"),
    ("Trigger", "plecaki", "paczka: ramka P O J E M N I K - zastapiona przez modules/plecak.lua"),
    ("Script", "Kalendarz najnowszy", "zastapiony przez modules/kalendarz.lua - liczyl czas ze zla skala (5,5 s/min), "
                                      "trigger ^(.*)$ na kazdej linii, drugi pasek KAL_BAR"),
    ("Script", "Lazik zielarz 2B", "zastapiony przez modules/lazik.lua - alias na kazdy kierunek gracza, woreczek, "
                                   "stop na skrzyzowaniach (MIGRACJA-UWAGI B19)"),
    ("Script", "Lazik zielarz 2", "wylaczony w profilu, ale kod i tak sie wykonywal i nadpisywal 2B (jedna tabela Lazik)"),
    ("Trigger", "lowca", "substring 'Wycinasz' -> komenda /low: po kazdym udanym ciosie wysylal cala serie "
                         "25 komend od nowa - zastapione przez modules/lowiectwo.lua (jedna komenda na raz)"),
    ("Trigger", "w ciele nie ma", "deleteLine() na powtorkach 'W ciele X nie ma niczego takiego.' - istnial "
                                  "tylko po to, by ukryc zgielk po /low, a kasuje linie, z ktorych lowiectwo.lua sie uczy"),
    # 27.09.2026 - unifikacja kolorow walki (modules/walka_kolory.lua).
    # Foldery, nie liscie: Mudlet nie wchodzi do wnetrza wylaczonego folderu,
    # a nazwy lisci w paczce sa ogolne ("moje", "unik", "obrazenia").
    ("TriggerGroup", "bez_obrazen", "paczka: uniki, parowania, tarcze, zbroje, pudla - zastapione przez "
                                    "modules/walka_kolory.lua (paczka nie miala wariantu 'ktos paruje cios "
                                    "kogos trzeciego', czyli 2277 sparowan najemnika bez koloru)"),
    ("TriggerGroup", "ciosy_obrazenia", "paczka: ciosy z obrazeniami + prefiks [CIOS n/m] - piec drabin o roznej "
                                        "dlugosci dzielonych przez wlasna liczbe, wiec ten sam cios pokazywal sie "
                                        "raz jako 4/8, raz jako 4/7"),
    ("TriggerGroup", "spece", "paczka: szermierz, Bractwo Switu, druid + prefiks [SZ n/8]; ta sama nazwa nosi "
                              "TWOJ trigger z ikonami, ktory podmienial cala linie (replace) i gasil kolory pod soba"),
    ("Trigger", "zgony", "paczka: 'Zabiles X' / 'X zabil Y' - przejete przez modules/walka_kolory.lua"),
    ("Trigger", "ataki", "paczka: 'Atakujesz X' / 'X atakuje Y' - przejete przez modules/walka_kolory.lua"),
    ("Trigger", "opis_walki", "paczka: 'Walczysz z ...' - przejete przez modules/walka_kolory.lua"),
    ("Trigger", "niewielkie rana", "malowal CALA linie na jeden zielony na kazde wystapienie slow "
                                   "'niewielka rane' - 635 razy w czterech logach, bez wzgledu na to, kto "
                                   "kogo uderzyl (zielony w schemacie paczki znaczy 'moja obrona')"),
    # 07.10.2026 - automatyczny gornik (modules/gornik.lua) przejmuje /gs.
    ("Script", "Gornik", "zastapiony przez modules/gornik.lua - jedna runda i JEDNO 'kuj' (gdy kucie urwalo "
                         "sie przed przebiciem, czekal w nieskonczonosc); jego /gs dublowalby nowe /gs"),
]

# Te maja ZOSTAC wlaczone - kontrola w druga strone po zapisie.
MAJA_ZOSTAC = [("Script", "wl-bootstrap")]


def znajdz_wszystkie(elementy, tag, nazwa):
    """Zwraca liste (indeks, element) - wszystkie kopie o tej nazwie."""
    return [(i, e) for i, e in enumerate(elementy)
            if e.tag == tag and (e.findtext("name") or "").strip() == nazwa]


def znajdz(elementy, tag, nazwa):
    """Zwraca (indeks, element). Musi byc dokladnie jeden."""
    trafienia = znajdz_wszystkie(elementy, tag, nazwa)
    if len(trafienia) != 1:
        raise SystemExit("PRZERYWAM: elementow %s o nazwie %r jest %d, ma byc jeden"
                         % (tag, nazwa, len(trafienia)))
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
    ile_pozycji = 0
    for tag, nazwa, powod in DO_WYLACZENIA:
        kopie = znajdz_wszystkie(elementy, tag, nazwa)
        if tag == "Script" and len(kopie) != 1:
            raise SystemExit("PRZERYWAM: skryptow %r jest %d, ma byc jeden" % (nazwa, len(kopie)))
        if not kopie:
            raise SystemExit("PRZERYWAM: nie ma elementu %s %r" % (tag, nazwa))
        for i, el in kopie:
            ile_pozycji += 1
            skrypt = " ".join((el.findtext("script") or "").split())[:70]
            print("  %-7s %-14s isActive=%-4s  %s" % (tag, nazwa, el.get("isActive"), powod))
            if skrypt:
                print("       skrypt: %r" % skrypt)
            if el.get("isActive") != "yes":
                print("       [JUZ WYLACZONY - pomijam]")
                continue
            start = offsety[i][0]
            koniec_tagu = dane.index(b">", start) + 1
            tag_bajty = dane[start:koniec_tagu]
            if tag_bajty.count(b'isActive="yes"') != 1:
                raise SystemExit("PRZERYWAM: nie umiem jednoznacznie podmienic isActive w %r"
                                 % tag_bajty[:120])
            edycje.append((start, koniec_tagu,
                           tag_bajty.replace(b'isActive="yes"', b'isActive="no"', 1), nazwa))

    for tag, nazwa in MAJA_ZOSTAC:
        _, el = znajdz(elementy, tag, nazwa)
        print("  %-7s %-14s isActive=%-4s  (ma zostac)" % (tag, nazwa, el.get("isActive")))

    print("\nDo wylaczenia: %d z %d" % (len(edycje), ile_pozycji))
    if not edycje:
        print("Nic do roboty.")
        return 0

    if tryb != "zapisz":
        print("\nTryb 'plan' - nic nie zapisano. "
              "Aby wykonac: python tools/profil_wylacz_przejete.py zapisz")
        return 0

    if mudlet_dziala():
        raise SystemExit("PRZERYWAM: Mudlet jest uruchomiony - nadpisze zmiane przy wyjsciu.")

    kopia = os.path.join(r"E:\programy\Warlock-profil-backup",
                         time.strftime("%Y-%m-%d_przed-wylaczeniem-przejetych"))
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
    for tag, nazwa in MAJA_ZOSTAC:
        _, el = znajdz(e2, tag, nazwa)
        if el.get("isActive") != "yes":
            raise SystemExit("PRZERYWAM: %r mial zostac wlaczony, a nie jest" % nazwa)
    print("Kontrola w druga strone: %s nadal wlaczone."
          % ", ".join(repr(n) for _, n in MAJA_ZOSTAC))
    return 0


if __name__ == "__main__":
    sys.exit(main())
