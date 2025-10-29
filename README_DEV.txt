========================================================================
OPENMETEO-PROXY | Dokumentacja techniczna i procedura współpracy z GIT
Autor: A360 | Robert K. | 2025
Cel: proxy JSON dla Open-Meteo (Warszawa) do integracji z Power BI / MDDAi
========================================================================

1. CEL PROJEKTU
-----------------------------------------------------------------------
Repozytorium openmeteo-proxy służy jako publiczny punkt dostępu (proxy)
dla przetworzonych danych pogodowych Open-Meteo. Dane są pobierane co
godzinę przez GitHub Actions, zapisywane w formacie JSON i publikowane
automatycznie przez GitHub Pages.

Dzięki temu możliwe jest stabilne wykorzystanie tych danych w Power BI,
systemach MDDAi oraz w aplikacjach analitycznych A360 / Swobodna.


2. STRUKTURA KATALOGÓW
-----------------------------------------------------------------------
C:\Users\Robert\OneDrive\Dokumenty\GitHub\openmeteo-proxy
│
├── warszawa.json                ← aktualny plik danych (publikowany online)
├── README_DEV.txt               ← niniejszy podręcznik
├── update.ps1                   ← lokalny skrypt do ręcznego odświeżenia
│
└── .github\
    └── workflows\
        └── update.yml           ← automatyczne odświeżanie co godzinę (GitHub Actions)


3. ZASADA DZIAŁANIA
-----------------------------------------------------------------------
1) GitHub Actions (plik update.yml) uruchamia się co godzinę (cron: "0 * * * *")
2) Pobiera dane z API Open-Meteo (Warszawa)
3) Zapisuje plik warszawa.json w repozytorium
4) Tworzy commit z opisem „Auto-update OpenMeteo data <data i godzina>”
5) GitHub Pages automatycznie publikuje plik jako statyczny zasób pod adresem:

   https://robertkokoc.github.io/openmeteo-proxy/warszawa.json


4. RĘCZNA AKTUALIZACJA (PowerShell)
-----------------------------------------------------------------------
Jeżeli zachodzi potrzeba ręcznego odświeżenia danych (np. test),
można użyć skryptu lokalnego:

   PS> & "C:\Users\Robert\OneDrive\Dokumenty\GitHub\openmeteo-proxy\update.ps1"

Skrypt pobierze najnowsze dane, zapisze je jako warszawa.json i wykona git push.


5. SCHEMAT GIT / GITHUB
-----------------------------------------------------------------------
Repozytorium:   https://github.com/RobertKokoc/openmeteo-proxy
Gałąź główna:   main (publikowana automatycznie przez GitHub Pages)

Podstawowe polecenia GIT:

   git status                         → sprawdzenie zmian
   git pull                           → pobranie najnowszej wersji z GitHub
   git add warszawa.json              → dodanie zmian do commitu
   git commit -m "Aktualizacja danych"→ zapis zmian w historii
   git push                           → wysłanie do GitHub (i publikacja)


6. KONFIGURACJA GITHUB PAGES
-----------------------------------------------------------------------
Repozytorium:  Settings → Pages
Source:        Deploy from branch
Branch:        main / root
Adres publikacji: 
               https://robertkokoc.github.io/openmeteo-proxy/


7. INTEGRACJA Z POWER BI / MDDAi
-----------------------------------------------------------------------
Źródło danych:
   https://robertkokoc.github.io/openmeteo-proxy/warszawa.json

Kod Power Query:

   let
       Source = Json.Document(Web.Contents("https://robertkokoc.github.io/openmeteo-proxy/warszawa.json")),
       Hourly = Source[hourly],
       Table = Table.FromColumns(
           {
               Hourly[time],
               Hourly[temperature_2m],
               Hourly[relative_humidity_2m],
               Hourly[precipitation],
               Hourly[wind_speed_10m],
               Hourly[wind_gusts_10m],
               Hourly[wind_direction_10m]
           },
           {"Time","Temp","Humidity","Precip","WindSpeed","WindGust","WindDir"}
       )
   in
       Table

Dane można łączyć z innymi tabelami (IMGW, Airly, GIOŚ) przy użyciu
funkcji „Append Queries” lub jako źródło do MDDAi – Data Layer Meteo.


8. NAJCZĘSTSZE BŁĘDY I ROZWIĄZANIA
-----------------------------------------------------------------------
● Błąd "Długość bloku nie jest zgodna z jego dopełnieniem" w Power BI:
  → Wynikał z kompresji Brotli w Web.Contents. 
    Rozwiązano poprzez proxy JSON bez kompresji (GitHub Pages).

● Git nie rozpoznany:
  → Należy zainstalować Git for Windows i dodać do PATH.

● GitHub Pages nie działa:
  → Sprawdzić Settings → Pages → Source = "Deploy from branch" (main/root).

● Workflow nie aktualizuje:
  → Sprawdzić Actions → Auto-update OpenMeteo JSON → Run workflow ręcznie.


9. ROZBUDOWA PROJEKTU
-----------------------------------------------------------------------
Możliwe rozszerzenia:
   - Dodanie walidatora JSON (validate.yml)
   - Dodanie API cache dla innych miast (np. Kraków, Gdańsk)
   - Integracja z MDDAi (Data Fusion Layer)
   - Dodanie pliku manifestu (.metadata.json) z timestampem aktualizacji


10. KONTAKT I AUTORSTWO
-----------------------------------------------------------------------
Projekt:       openmeteo-proxy
Autor:         Robert Kokoć (A360 / MDDAi)
Kontakt:       [adres e-mail firmowy lub GitHub]
Repozytorium:  https://github.com/RobertKokoc/openmeteo-proxy
Wersja pliku:  README_DEV.txt – v1.0 / 2025-10-28
========================================================================
