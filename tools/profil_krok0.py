# -*- coding: utf-8 -*-
"""
Krok 0 planu prac: wylaczenie zdublowanego zestawu (0a) + piec drobnych
usterek (0b) w profilu Mudleta.

Metoda: chirurgiczna edycja bajtow w XML-u profilu. Elementy lokalizowane sa
przez expat (ktory podaje offsety bajtowe tagow) skorelowany z drzewem
ElementTree w tej samej kolejnosci dokumentu. Dzieki temu zmieniamy WYLACZNIE
wskazane atrybuty - reszta pliku zostaje bajt w bajt.

Nie kasujemy niczego. 0a i B1-B4 to przestawienie isActive na "no",
wl-bootstrap to przestawienie na "yes", B5 to przeniesienie tekstu miedzy
polami <command> i <script> jednego aliasu.

WYKONANE 11.09.2026 08:47 - wynik zapisany jako
current/2026-09-11#08-47-45.xml (oraz autosave.xml). Kopia zapasowa profilu
sprzed zmiany: E:/programy/Warlock-profil-backup/2026-09-11_przed-krokiem-0/

Skrypt zostaje w repo z dwoch powodow: zeby dalo sie te operacje powtorzyc po
ewentualnym przywroceniu kopii, i jako wzor procedury dla kolejnych zmian
w profilu (patrz CLAUDE.md, sekcja "Twarde zasady").

Uruchomienie:
    python tools/profil_krok0.py plan     - tylko wypisuje, co by zrobil
    python tools/profil_krok0.py zapisz   - wykonuje
"""
import sys, io, os, time
import xml.etree.ElementTree as ET
from xml.parsers import expat

PROFIL = r"C:\Users\Komputer\.config\mudlet\profiles\Warlock"
CURRENT = os.path.join(PROFIL, "current")
ZRODLO = os.path.join(CURRENT, "2026-09-10#23-19-01.xml")
DATOWANY_FOLDER = "2026-02-21#20-32-00"


# --------------------------------------------------------------------------
# Indeks: element -> offsety bajtowe
# --------------------------------------------------------------------------

def zbuduj_indeks(dane):
    """Zwraca (root, lista_elementow, offsety) - trzy listy w tej samej
    kolejnosci dokumentu. offsety[i] = (start_tagu, start_tagu_zamykajacego)."""
    starty, konce = [], []
    p = expat.ParserCreate()

    def on_start(nazwa, atrybuty):
        starty.append(p.CurrentByteIndex)

    def on_end(nazwa):
        konce.append(p.CurrentByteIndex)

    p.StartElementHandler = on_start
    p.EndElementHandler = on_end
    p.Parse(dane, True)

    root = ET.fromstring(dane)
    elementy = list(root.iter())

    if not (len(elementy) == len(starty) == len(konce)):
        raise SystemExit("niezgodnosc liczby elementow: ET=%d expat_start=%d expat_end=%d"
                         % (len(elementy), len(starty), len(konce)))

    # expat konczy elementy w kolejnosci ZAMYKANIA, nie otwierania - trzeba
    # je przypisac przez wlasny stos.
    konce_wg_dokumentu = [None] * len(elementy)
    stos = []
    i_start = i_koniec = 0
    p2 = expat.ParserCreate()

    def on_start2(nazwa, atrybuty):
        nonlocal i_start
        stos.append(i_start)
        i_start += 1

    def on_end2(nazwa):
        nonlocal i_koniec
        idx = stos.pop()
        konce_wg_dokumentu[idx] = konce[i_koniec]
        i_koniec += 1

    p2.StartElementHandler = on_start2
    p2.EndElementHandler = on_end2
    p2.Parse(dane, True)

    return root, elementy, list(zip(starty, konce_wg_dokumentu))


def nazwa_elementu(e):
    n = e.find("name")
    return n.text if n is not None and n.text is not None else ""


# --------------------------------------------------------------------------
# Wyszukiwanie celow
# --------------------------------------------------------------------------

def sekcja(root, tag):
    for s in root:
        if s.tag == tag:
            return s
    raise SystemExit("brak sekcji " + tag)


def dziecko(rodzic, nazwa, tagi=None):
    trafienia = [c for c in rodzic
                 if nazwa_elementu(c) == nazwa and (tagi is None or c.tag in tagi)]
    if len(trafienia) != 1:
        raise SystemExit("oczekiwalem 1 elementu %r, znalazlem %d" % (nazwa, len(trafienia)))
    return trafienia[0]


def zbierz_cele(root):
    """Zwraca liste (element, nowa_wartosc_isActive, opis)."""
    cele = []

    tp = sekcja(root, "TriggerPackage")
    ap = sekcja(root, "AliasPackage")
    kp = sekcja(root, "KeyPackage")
    sp = sekcja(root, "ScriptPackage")

    tp_data = dziecko(tp, DATOWANY_FOLDER, ("TriggerGroup",))
    ap_data = dziecko(ap, DATOWANY_FOLDER, ("AliasGroup",))
    kp_data = dziecko(kp, DATOWANY_FOLDER, ("KeyGroup",))

    # --- 0a: siedem zdublowanych folderow wewnatrz folderu z data --------
    cele.append((dziecko(tp_data, "warlock_scripts", ("TriggerGroup",)), "no",
                 "0a  Triggers / %s / warlock_scripts (folder, 170 elementow)" % DATOWANY_FOLDER))
    for n in ("echo", "run-lua-code", "enable-accessibility",
              "deleteOldProfiles", "warlock_scripts"):
        cele.append((dziecko(ap_data, n, ("AliasGroup",)), "no",
                     "0a  Aliases / %s / %s (folder)" % (DATOWANY_FOLDER, n)))
    cele.append((dziecko(kp_data, "warlock_scripts", ("KeyGroup",)), "no",
                 "0a  Keys / %s / warlock_scripts (folder, 39 elementow)" % DATOWANY_FOLDER))

    # --- B1: drugi /wor, ten w srodku aliasu dob -------------------------
    dob = dziecko(ap_data, "dob", ("Alias",))
    cele.append((dziecko(dob, "wor", ("Alias",)), "no",
                 "B1  Aliases / %s / dob / wor  (^/wor$ - duplikat)" % DATOWANY_FOLDER))

    # --- B2: z1 i z2 (zostaje zaslona) -----------------------------------
    for n in ("z1", "z2"):
        cele.append((dziecko(kp_data, n, ("Key",)), "no",
                     "B2  Keys / %s / %s  (Ctrl+%s -> /z %s)"
                     % (DATOWANY_FOLDER, n, n[1], n[1])))

    # --- B3: krotszy trigger kosztownosci, ten na gorze listy ------------
    cele.append((dziecko(tp, "kosztownosci", ("Trigger",)), "no",
                 "B3  Triggers / kosztownosci  (ten z gory listy, krotsza sekwencja)"))

    # --- B4: sfera czar (kopia modlitwy gotowej) -------------------------
    cele.append((dziecko(tp_data, "sfera czar", ("Trigger",)), "no",
                 "B4  Triggers / %s / sfera czar  (kopia 'modlitwa gotowa')" % DATOWANY_FOLDER))

    # --- wl-bootstrap: WLACZAMY ------------------------------------------
    cele.append((dziecko(sp, "wl-bootstrap", ("Script",)), "yes",
                 "--  Scripts / wl-bootstrap  -> WLACZAMY (mial isActive=no)"))

    return cele


def znajdz_b5(root):
    """Alias 'zsk reset': zwraca (element_script, element_command, tresc)."""
    ap = sekcja(root, "AliasPackage")
    ap_data = dziecko(ap, DATOWANY_FOLDER, ("AliasGroup",))
    a = dziecko(ap_data, "zsk reset", ("Alias",))
    s = a.find("script")
    c = a.find("command")
    if s is None or c is None:
        raise SystemExit("B5: brak <script> albo <command>")
    if (s.text or "") != "":
        raise SystemExit("B5: pole <script> nie jest puste (%r) - przerywam" % s.text)
    tresc = c.text or ""
    if tresc.strip() != "alias_reset_ritual()":
        raise SystemExit("B5: <command> ma nieoczekiwana tresc: %r" % tresc)
    return s, c, tresc


# --------------------------------------------------------------------------
# Edycje
# --------------------------------------------------------------------------

def edycje_isactive(dane, elementy, offsety, cele):
    """Zwraca liste (poczatek, koniec, nowe_bajty, opis)."""
    idx = {id(e): i for i, e in enumerate(elementy)}
    out = []
    for el, nowa, opis in cele:
        i = idx[id(el)]
        start = offsety[i][0]
        koniec_tagu = dane.index(b">", start) + 1
        tag = dane[start:koniec_tagu]
        stara = el.get("isActive")
        if stara == nowa:
            out.append((start, koniec_tagu, tag, opis + "   [JUZ USTAWIONE - pomijam]"))
            continue
        szukane = b'isActive="%s"' % stara.encode()
        if tag.count(szukane) != 1:
            raise SystemExit("nie umiem jednoznacznie podmienic isActive w: %r" % tag[:120])
        nowy_tag = tag.replace(szukane, b'isActive="%s"' % nowa.encode(), 1)
        out.append((start, koniec_tagu, nowy_tag, opis))
    return out


def edycje_b5(dane, elementy, offsety, root):
    s, c, tresc = znajdz_b5(root)
    idx = {id(e): i for i, e in enumerate(elementy)}
    out = []
    for el, nowa_tresc, opis in ((s, tresc, "B5  <script>  pusty -> %s" % tresc),
                                 (c, "", "B5  <command> %s -> pusty" % tresc)):
        i = idx[id(el)]
        start, koniec = offsety[i]
        koniec_tagu_zamykajacego = dane.index(b">", koniec) + 1
        stary = dane[start:koniec_tagu_zamykajacego]
        nowy = b"<%s>%s</%s>" % (el.tag.encode(), nowa_tresc.encode("utf-8"), el.tag.encode())
        out.append((start, koniec_tagu_zamykajacego, nowy, opis))
    return out


def zastosuj(dane, edycje):
    for start, koniec, nowe, _ in sorted(edycje, key=lambda x: -x[0]):
        dane = dane[:start] + nowe + dane[koniec:]
    return dane


# --------------------------------------------------------------------------

def main():
    tryb = sys.argv[1] if len(sys.argv) > 1 else "plan"
    dane = open(ZRODLO, "rb").read()
    root, elementy, offsety = zbuduj_indeks(dane)

    cele = zbierz_cele(root)
    edycje = edycje_isactive(dane, elementy, offsety, cele)
    edycje += edycje_b5(dane, elementy, offsety, root)

    print("Zrodlo: %s  (%d bajtow, %d elementow)" % (ZRODLO, len(dane), len(elementy)))
    print("Zmian do wykonania: %d\n" % len([e for e in edycje if "[JUZ" not in e[3]]))
    for start, koniec, nowe, opis in edycje:
        stare = dane[start:koniec]
        print("  %s" % opis)
        if stare != nowe:
            linia = dane[:start].count(b"\n") + 1
            print("      linia %-6d  -  %s" % (linia, skroc(stare)))
            print("      %14s +  %s" % ("", skroc(nowe)))
    print()

    if tryb != "zapisz":
        print("(tryb 'plan' - nic nie zapisano)")
        return

    nowe_dane = zastosuj(dane, edycje)
    ET.fromstring(nowe_dane)   # kontrola: nadal poprawny XML

    # Mudlet nazywa zapisy profilu wg schematu RRRR-MM-DD#GG-MM-SS.xml
    stempel = time.strftime("%Y-%m-%d#%H-%M-%S")
    cel = os.path.join(CURRENT, stempel + ".xml")
    open(cel, "wb").write(nowe_dane)
    open(os.path.join(CURRENT, "autosave.xml"), "wb").write(nowe_dane)
    print("Zapisano:")
    print("   %s  (%d bajtow, roznica %+d)" % (cel, len(nowe_dane), len(nowe_dane) - len(dane)))
    print("   %s  (ta sama tresc)" % os.path.join(CURRENT, "autosave.xml"))


def skroc(b, n=110):
    t = b.decode("utf-8", "replace").replace("\n", "\\n")
    return t if len(t) <= n else t[:n] + " ..."


if __name__ == "__main__":
    main()
