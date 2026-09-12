# -*- coding: utf-8 -*-
"""Sprawdza wzorce triggerow na PRAWDZIWYM logu z gry.

Po co to jest
------------
Wzorzec jest najslabszym ogniwem calego zestawu. Funkcja pod nim moze byc
otestowana co do joty i i tak nie odpalic sie w grze ani razu - tak bylo
z galezia rytualu pogrzebowego: napisana, otestowana, opisana w commicie,
zero reakcji przy dwunastu rytualach, bo wzorzec triggera lapal tylko linie
zaczynajace sie od "Cialo " albo "Bierzesz ".

`tools/tests/wzorce.lua` sprawdza to po stronie Lua, ale Lua 5.1 poza Mudletem
nie ma PCRE, a `tools/tests/zaslepka_rex.lua` celowo obsluguje tylko waski
podzbior. Ten skrypt jest ta druga, mocniejsza droga: bierze wzorce
**zarejestrowane przez zestaw** i przepuszcza je przez `re` Pythona, ktore
rozumie cale PCRE - lookaheady, leniwe kwantyfikatory, `\\b`, `{n,m}`.

Uzycie
------
    lua5.1 tools/tests/dump_wzorce.lua | python tools/sprawdz_wzorce.py [log.txt]

Bez pliku logu sprawdza tylko samospojnosc: czy KAZDY trigger dopasowuje sie do
wlasnej probki. Probki sa przepisane doslownie z gry, wiec trigger, ktory nie
lapie wlasnej probki, nie zlapie niczego.

Z plikiem logu dodatkowo liczy trafienia na calej sesji. Log jest najpierw
skladany z powrotem w linie logiczne (`tools/rozwin_log.py`), bo Mudlet lamie
go na 100 znakach, a trigger dostaje linie cala.

Kod wyjscia: 1, gdy ktorykolwiek wzorzec sie nie kompiluje albo gdy trigger
nie lapie wlasnej probki.
"""

import io
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rozwin_log  # noqa: E402


def wczytaj_wzorce(strumien):
    """Czyta TSV z dump_wzorce.lua. Zwraca liste (nazwa, typ, wzorzec, probka)."""
    out = []
    for linia in strumien.read().split("\n"):
        linia = linia.rstrip("\r")
        if not linia.strip():
            continue
        czesci = linia.split("\t")
        while len(czesci) < 4:
            czesci.append("")
        out.append(tuple(czesci[:4]))
    return out


def pasuje(typ, wzorzec, tekst):
    """Odwzorowuje wl.pasuje z modules/core.lua - te same cztery typy Mudleta."""
    if typ == "substring":
        return wzorzec in tekst
    if typ == "begin":
        return tekst.startswith(wzorzec)
    if typ == "exact":
        return tekst == wzorzec
    if typ == "regex":
        return re.search(wzorzec, tekst) is not None
    raise ValueError("nieznany typ wzorca: %s" % typ)


def main(argv):
    wzorce = wczytaj_wzorce(io.open(sys.stdin.fileno(), encoding="utf-8"))
    if not wzorce:
        sys.stderr.write("Brak wzorcow na wejsciu. Uzycie:\n"
                         "  lua5.1 tools/tests/dump_wzorce.lua | "
                         "python tools/sprawdz_wzorce.py [log.txt]\n")
        return 2

    linie = None
    if len(argv) > 1:
        surowe = rozwin_log.wczytaj(argv[1])
        linie = [tresc for tresc, _, _ in rozwin_log.rozwin(surowe)]

    bledy = []

    # --- 1. samospojnosc: kazdy trigger lapie wlasna probke -----------------
    # Grupujemy po nazwie: jeden trigger moze miec kilka wzorcow, a probka
    # jest jedna - wystarczy, ze zlapie ja KTORYKOLWIEK z nich.
    grupy = {}
    for nazwa, typ, wzorzec, probka in wzorce:
        grupy.setdefault(nazwa, {"probka": probka, "wzorce": []})
        grupy[nazwa]["wzorce"].append((typ, wzorzec))

    print("== samospojnosc: czy trigger lapie wlasna probke ==")
    for nazwa in sorted(grupy):
        g = grupy[nazwa]
        if not g["probka"]:
            print("  ?  %-26s brak probki - nie da sie sprawdzic" % nazwa)
            continue
        trafil = False
        for typ, wzorzec in g["wzorce"]:
            try:
                if pasuje(typ, wzorzec, g["probka"]):
                    trafil = True
                    break
            except re.error as e:
                bledy.append("%s: wzorzec sie nie kompiluje (%s): %s" % (nazwa, e, wzorzec))
                trafil = None
                break
        if trafil is True:
            print("  ok %-26s" % nazwa)
        elif trafil is False:
            print("  ZLE %-25s NIE lapie wlasnej probki: %s" % (nazwa, g["probka"][:70]))
            bledy.append("%s nie lapie wlasnej probki" % nazwa)

    # --- 2. trafienia na prawdziwym logu -----------------------------------
    if linie is not None:
        print("\n== trafienia na logu (%d linii logicznych) ==" % len(linie))
        for nazwa, typ, wzorzec, _ in wzorce:
            try:
                ile = sum(1 for l in linie if pasuje(typ, wzorzec, l))
            except re.error as e:
                print("  ZLE %-25s wzorzec sie nie kompiluje: %s" % (nazwa, e))
                continue
            uwaga = "  <-- ZERO TRAFIEN" if ile == 0 else ""
            print("  %-26s %5d%s" % (nazwa, ile, uwaga))
        print("\nUwaga: zero trafien nie zawsze znaczy blad - czesc wzorcow dotyczy\n"
              "zdarzen, ktorych w tej konkretnej sesji po prostu nie bylo.")

    if bledy:
        print("\nBLEDY (%d):" % len(bledy))
        for b in bledy:
            print("  - " + b)
        return 1
    print("\nWSZYSTKIE WZORCE LAPIA SWOJE PROBKI")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
