# 14. Book Recognition Screen

## Cél

Egy könyv azonosítása a kamerával készített vagy a galériából kiválasztott kép alapján. A képernyő OCR (Optical Character Recognition) segítségével kiolvassa a szöveget, majd a felhasználó által kiválasztott **módtól függően** (Cover, Title Page, ISBN) keres a központi katalógusban (`books` kollekció). Sikeres találat esetén jelzi a felhasználó könyvtárában lévő státuszát, és átirányít a részletek oldalra.

## UI Elemek

- **Kamera előnézet:** Teljes képernyős, élő kamerakép (`CameraPreview`), amely `FittedBox` segítségével tölti ki a rendelkezésre álló teret torzítás nélkül. Sötét overlay (átlátszóság: `withValues(alpha: 0.4)`) biztosítja a jobb olvashatóságot.
- **Felső sáv:**
  - Vissza gomb.
  - Cím ("Recognize a book").
  - Villanófény (Flash) kapcsoló ikon.
- **Módválasztó sáv (ChoiceChip):** A kamera felett elhelyezett választósáv, amivel a felhasználó kiválaszthatja a felismerés módját:
  - **Cover:** A teljes borító alapján próbál keresni (először ISBN-t, majd szöveget).
  - **Title Page:** A belső címlap alapján próbál keresni (csak szöveget).
  - **ISBN:** Kifejezetten a vonalkód/szám alapján próbál keresni.
- **Célkereszt:** Középen elhelyezett, reszponzív fehér keret (`AspectRatio` 3:4), ami segíti a könyv behatárolását.
- **Alsó sáv:**
  - **Instrukciós címke:** A választott módtól függően dinamikusan változik: "KEEP THE WHOLE COVER IN FRAME", "KEEP THE TITLE PAGE IN FRAME", vagy "KEEP THE ISBN IN FRAME".
  - **Állapotszöveg:** Pl. "No book identified yet", "Analyzing...", "Book found!".
  - **Akciógombok:**
    - Bal: Galéria ikon (kép kiválasztása).
    - Közép: Nagy kör alakú Capture gomb (fotózás). Feldolgozás közben `CircularProgressIndicator`-t mutat.
    - Jobb: Kamera csere ikon (első/hátsó kamera).
  - **"Search manually instead" gomb:** Visszalép a Discover képernyőre.
- **Dialógusok:**
  - **"Book found!":** Megjeleníti a címet, szerzőt, a könyvtárban való státuszt (pl. "In your library · Reading"), és egy **"View Details"** gombot.
  - **"Book not found":** Hiba esetén felajánlja az újrapróbálkozást, vagy másik mód kiválasztását.

## Működés / Logika

- **Kamera kezelés:** A `camera` csomag inicializálja a hátlapi kamerát `ResolutionPreset.high` felbontással. Az életciklus (`WidgetsBindingObserver`) figyeli, ha az app háttérbe kerül, ilyenkor felszabadítja a kamerát.
- **Képfeldolgozás (OCR):** A `google_mlkit_text_recognition` csomag (Latin nyelvi modell) olvassa ki a szöveget. A folyamat közös a kamera és a galéria (`image_picker`) által készített képeknél is.
- **Szöveg normalizálása:** A kiolvasott szöveget a rendszer kisbetűsíti, eltávolítja az ékezeteket, kiszűri az írásjeleket, és szavakra bontja.
- **Fuzzy Matching (Levenshtein-algoritmus):** Az OCR hibáinak kiküszöbölésére egy saját fejlesztésű Levenshtein-távolság algoritmus hasonlítja össze az OCR szavait a Firestore-ban lévő könyvek címeivel és szerzőivel. Egy találat akkor érvényes, ha a cím vagy a szerző szavainak legalább **70%-a** egyezik.
- **Módtól függő keresés:**
  - **ISBN mód:** Csak a `_searchByIsbn` metódus fut le. Ez egy robusztus ISBN-kinyerőt használ (kezeli a kötőjeleket, szóközöket, 10/13 jegyű ISBN-eket). A Firestore lekérdezés **hibrid**: először szerverről próbál (`Source.server`), ha nincs net, cache-ből (`Source.cache`).
  - **Title Page mód:** Csak a `_searchByText` metódus fut le (cím/szerző egyezés).
  - **Cover mód:** Először az ISBN keresést próbálja, ha az nem talál, akkor a szöveges keresést.
- **Könyvtár státusz:** Sikeres találat után egy `where` lekérdezéssel ellenőrzi, hogy a `library_entries` kollekcióban van-e bejegyzés a bejelentkezett felhasználóhoz és a könyvhöz.
- **Navigáció:**
  - A **"View Details"** gombra kattintva a dialógus bezárul, és a `BookDetailsScreen`-re navigál (átadva a könyv adatait és a jelenlegi státuszt).
  - A **"Search manually instead"** gomb a `Navigator.pop(context)` segítségével visszadobja a felhasználót a `DiscoverScreen`-re.

## Állapotok

- **Loading (Kamera inicializálás):** Amíg a kamera elindul, egy fehér `CircularProgressIndicator` forog a fekete háttéren.
- **Processing (Feldolgozás):** A Capture gombon belül egy töltőkarika jelenik meg, az állapotszöveg pedig "Analyzing...".
- **Found (Sikeres találat):** Megjelenik a "Book found!" dialógus a könyv adataival.
- **Not Found (Sikertelen találat):** Megjelenik a "Book not found" dialógus, ami felajánlja az újrapróbálkozást vagy másik mód kiválasztását.
- **Error:** Ha a kamera inicializálása vagy a képfeldolgozás hibára fut, az állapotszöveg pirosan jelzi a hibát.

## Screenshotok

![Book Recognition Screen](../screenshots/14_book_recognition1.png)
![Book Recognition Screen](../screenshots/14_book_recognition2.png)
![Book Recognition Screen](../screenshots/14_book_recognition3.png)
![Book Recognition Screen](../screenshots/14_book_recognition4.png)
