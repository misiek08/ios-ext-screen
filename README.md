# Multi Screen

Aplikacja na iOS i iPadOS (SwiftUI, iOS 17+), która wyświetla na ekranie zewnętrznym wybraną scenę, a nie kopię ekranu telefonu. Na telefonie lub iPadzie zarządzasz scenami. Każda scena to prosta siatka (do 6×6), a w jej polach można umieścić:

- **Zdjęcie** (wypełnij / dopasuj),
- **Wideo** (zapętlanie, wyciszenie),
- **Serię zdjęć**: pokaz slajdów z przenikaniem, ustawianym czasem i losową kolejnością,
- **Stronę WWW** z podanym URL-em (powiększenie, wersja na komputer, automatyczne odświeżanie, ponowna próba po błędzie sieci).

Element może zajmować kilka pól siatki (szerokość × wysokość). Scena ma też ustawiany kolor tła, odstęp między polami i zaokrąglenie rogów.

## Jak używać

1. Podłącz monitor lub telewizor (USB‑C / HDMI przez przejściówkę) albo włącz AirPlay → *Duplikowanie ekranu*.
2. W aplikacji utwórz scenę (`+`), dotknij pustego pola siatki i wybierz rodzaj treści.
3. Dotknij **▶︎ Wyświetl** przy scenie (na liście, w edytorze albo w pasku narzędzi). Scena pojawi się na ekranie zewnętrznym z przenikaniem.
4. Zmiany w edytorze aktywnej sceny są od razu widoczne na ekranie zewnętrznym.

Na iPadzie z Stage Managerem w trybie rozszerzonego biurka użyj menu `…` → **Otwórz okno prezentacji** i przeciągnij to okno na monitor.

## Uruchomienie

```
open MultiScreen.xcodeproj
```

Projekt jest podpisywany automatycznie zespołem `XMZLXSN434` (Personal Team) z identyfikatorem `eu.misiek08.MultiScreen`. Aby użyć innego konta, zmień zespół w Signing & Capabilities.

## Architektura

| Plik | Rola |
| --- | --- |
| `Rendering/ExternalDisplayAccessory.swift` | iOS 27+: rejestruje `PresentationRootView` jako `ExternalNonInteractiveAccessory` (`.sceneAccessory`). |
| `App/AppDelegate.swift` | iOS 17–26: kieruje sesję `windowExternalDisplayNonInteractive` do własnego delegata sceny. |
| `App/ExternalDisplaySceneDelegate.swift` | iOS 17–26: tworzy okno na ekranie zewnętrznym z `PresentationRootView`. |
| `App/DisplayDiagnostics.swift` | Logi scen i ekranów (`Logger`, subsystem `eu.misiek08.MultiScreen`, kategoria `display`). |
| `Model/DisplayScene.swift` | Model: scena, element siatki, walidacja położenia. |
| `Model/SceneStore.swift` | Wspólny stan (`@Observable`), zapis do `Application Support/MultiScreen/scenes.json`. |
| `Model/ExternalDisplayMonitor.swift` | Stan podłączenia ekranu, proporcje i blokada usypiania telefonu. |
| `Media/*` | Import ze Zdjęć i z Plików, przechowywanie mediów, wczytywanie z downsamplingiem. |
| `Rendering/*` | Renderowanie sceny: obraz, `AVPlayerLayer`, pokaz slajdów, `WKWebView`. |
| `Editor/*` | Interfejs na telefonie: lista scen, edytor siatki, edytor elementu. |

Ten sam widok `SceneRenderView` rysuje ekran zewnętrzny (tryb „live”) oraz miniatury w edytorze (lekki tryb bez odtwarzania). W edytorze można włączyć *Podgląd na żywo*.

## Ekran zewnętrzny w iOS 27

Od iOS 27 system nie przekazuje już każdej aplikacji sceny `windowExternalDisplayNonInteractive`. Bez zgłoszenia monitor pokazuje tylko klon telefonu. Aplikacja musi zarejestrować *scene accessory*: w SwiftUI `.sceneAccessory { ExternalNonInteractiveAccessory { … } }`, w UIKit `UIViewController.registerSceneAccessory(.externalNonInteractive(sceneConfiguration:))`. System prezentuje wtedy tę treść na podłączonym ekranie. Dostępność zgłasza `onAvailabilityChange`. Na iOS 17–26 działa dotychczasowy mechanizm ze sceną i delegatem.

## Ograniczenia iOS

- Ekran zewnętrzny pokazuje treść tylko wtedy, gdy aplikacja jest na pierwszym planie. Po przejściu do innej aplikacji system wraca do duplikowania ekranu. Na czas podłączenia ekranu aplikacja wyłącza automatyczną blokadę telefonu.
- Ekran zewnętrzny nie obsługuje dotyku, więc strony WWW wyświetlają się bez przewijania.
- Info.plist ma `NSAllowsArbitraryLoadsInWebContent`, żeby działały adresy `http://`, np. dashboardy w sieci lokalnej.

## Testowanie bez monitora (tylko DEBUG)

Argumenty uruchomienia (Scheme → Run → Arguments):

- `-seedDemo` tworzy przykładowe sceny, gdy nie ma żadnej; plik `Documents/demo.mp4` trafia do pola wideo,
- `-activateFirst` ustawia pierwszą scenę jako wyświetlaną,
- `-presentationPreview` pokazuje w głównym oknie to, co trafiłoby na ekran zewnętrzny,
- `-openFirstScene` otwiera edytor pierwszej sceny, a `-editItem <n>` dodatkowo edytor n-tego elementu,
- `-resetData` usuwa wszystkie sceny.

W klasycznym Simulator.app ekran zewnętrzny włączysz przez *I/O → External Displays*.
