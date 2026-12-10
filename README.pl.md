# Metronom – aplikacja Connect IQ dla zegarków Garmin

Minimalistyczny, precyzyjny metronom: wizualny (błysk), wibracje, dźwięk.

![Ekrany aplikacji](docs/screens.png)

*[English README](README.md)*

## Obsługa (Forerunner 965 i podobne, 5 przycisków)

| Przycisk | Ekran główny | Suwak tempa | Wybijanie tempa | Edytor akcentów |
|---|---|---|---|---|
| START | start / stop | krok ±1 ↔ ±10 | stuknięcie | zmień poziom uderzenia |
| GÓRA | +1 BPM | + krok | stuknięcie | poprzednie uderzenie |
| DÓŁ | −1 BPM | − krok | stuknięcie | następne uderzenie |
| przytrzymaj GÓRA | menu | – | – | – |
| WSTECZ | stop, potem wyjście | zapisz i wróć | zatwierdź | zapisz i wróć |

Ekran dotykowy (ekran główny): stuknięcie w BPM = suwak tempa, w napis „4/4 · Andante” =
wybijanie tempa, w ikonę ≡ przy lewej krawędzi = menu, w inne miejsce = start / stop.
W suwaku tempa przesuwaj palcem po łuku, w edytorze akcentów stuknij kropkę.

**Ikony na dole ekranu:** biała = sygnał na każde uderzenie, pomarańczowa = tylko na akcent,
szara = wyłączony. Ikona nie pojawia się, jeśli zegarek nie ma danej funkcji (np. brak głośnika).

**Akcenty:** każde uderzenie w takcie ma poziom *Akcent / Zwykłe / Cisza*.
Menu „Akcent dodaje” pozwala np. ustawić: zwykłe uderzenia = tylko wibracja, akcent = wibracja + dźwięk.
Akcent zawsze jest wyraźniejszy: dłuższa i mocniejsza wibracja, wyższy ton, pomarańczowy błysk.

## Dokładność

Każde uderzenie ma czas liczony absolutnie od momentu startu (`start + n × interwał`),
a timer jest za każdym razem nastawiany na pozostały czas. Opóźnienia systemu nie kumulują się,
więc metronom nie „odpływa” nawet po godzinie grania. Wibracja i dźwięk są wysyłane przed
odświeżeniem ekranu. Zakres: 20–300 BPM.

## Szybko: gotowy plik

`bin\Metronom.prg` jest już zbudowany dla Forerunnera 965. Podłącz zegarek kablem, skopiuj plik do
`GARMIN\APPS` na zegarku i odłącz go. Ponowne budowanie: uruchom `build.cmd`
(tworzy `.prg` dla FR965 oraz `.iq` do sklepu dla 131 modeli zegarków).

**Klucz dewelopera:** `%USERPROFILE%\.garmin-dev\developer_key.der` (poza repozytorium – nigdy go nie commituj). Zrób jego kopię zapasową.
Każda aktualizacja aplikacji w sklepie musi być podpisana tym samym kluczem.

## Jak zbudować i wgrać kablem

1. Zainstaluj **Connect IQ SDK Manager**: https://developer.garmin.com/connect-iq/sdk/
   – zaloguj się kontem Garmin, pobierz najnowsze SDK oraz urządzenia (co najmniej Forerunner 965).
2. Zainstaluj **VS Code** + rozszerzenie **Monkey C** (Garmin).
3. W VS Code: `Ctrl+Shift+P` → **Monkey C: Generate a Developer Key** (jednorazowo).
4. Otwórz ten folder w VS Code, `Ctrl+Shift+P` → **Monkey C: Build for Device** → wybierz `fr965`.
   Powstanie plik `.prg`.
5. Podłącz zegarek kablem. Skopiuj `.prg` do folderu `GARMIN\APPS` na zegarku
   (na Windows zegarek widać jako urządzenie MTP w „Ten komputer”).
6. Odłącz zegarek – aplikacja pojawi się na liście aplikacji.

Symulator: **Monkey C: Run** (F5) uruchamia aplikację w symulatorze wybranego zegarka.

## Publikacja w Connect IQ Store (za darmo)

1. `Ctrl+Shift+P` → **Monkey C: Export Project** → powstaje plik `.iq` (wszystkie urządzenia z manifestu).
2. https://apps.garmin.com/developer → *Upload an App* → wgraj `.iq`.
3. Ikona sklepu: `store_icon_240.png`, kategoria np. *Tools* / *Music*, cena: bezpłatna.
4. Dodaj zrzuty ekranu z symulatora i opis.

Listę obsługiwanych zegarków zmienisz w `manifest.xml` (lub **Monkey C: Edit Products**).

## Struktura

- `source/Engine.mc` – silnik metronomu (timing, wibracje, dźwięk)
- `source/Prefs.mc` – ustawienia i zapis
- `source/MainView.mc` – ekran główny
- `source/TempoView.mc` – suwak tempa
- `source/TapView.mc` – wybijanie tempa
- `source/AccentView.mc` – edytor akcentów
- `source/Menus.mc` – menu ustawień
- `resources/` (angielski), `resources-pol/` (polski)
