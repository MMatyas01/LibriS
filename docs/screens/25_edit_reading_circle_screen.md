# 25. Edit Reading Circle Screen

## Cél

Egy létező olvasói kör (Reading Circle) adatainak szerkesztése. **Csak a kör tulajdonosa (owner) érheti el** – a belépési pont a `ReadingCircleDetailsScreen` AppBar-jában lévő ceruza ikon, ami csak owner szerepkör esetén jelenik meg.

## UI Elemek

- **AppBar:** "Edit reading circle" cím.
- **Form mezők:**
  - **Circle name:** `TextFormField`, max. 80 karakter, legalább 3 karakter kötelező. Prefix ikon: `Icons.groups_outlined`.
  - **Description:** Többsoros `TextFormField`, max. 500 karakter, 3-5 sor. Prefix ikon: `Icons.notes_outlined`.
  - **Genre:** `DropdownButtonFormField` előre definiált műfajokkal (Fantasy, Romance, Mystery, Science Fiction, Classics, Non-fiction, Historical Fiction, Young Adult, Other).
  - **Currently reading (optional):** `DropdownButtonFormField`, ami a `books` kollekcióból tölti be a könyveket. "No active book" opcióval.
- **Save gomb:** `FilledButton.icon` "Save changes" felirattal. Mentés közben "Saving..." és folyamatjelző.

## Működés / Logika

- **Könyvek betöltése (`_loadBooks`):** A `books` kollekcióból betölti az összes könyvet, cím szerint rendezi, és feltölti a dropdown-t. Hiba esetén SnackBar.
- **Űrlap előtöltése:** Az `initState`-ben a `widget.circle` map-ből előtölti a nevet, leírást, műfajt és az aktív könyv ID-ját.
- **Mentés (`_saveChanges`):** Validálja az űrlapot, majd a `ReadingCircleService.updateCircle`-t hívja. Siker esetén `Navigator.pop(true)`.
- **Hibakezelés:** `_readableError` a `permission-denied` hibát "Only the circle owner can save these changes." üzenetté alakítja.
- **Reszponzivitás:** `LayoutBuilder`-rel portrait/landscape módban eltérő szélesség és padding.

## Állapotok

- **Loading (könyvek):** `CircularProgressIndicator` a dropdown helyén.
- **Saving:** A Save gomb folyamatjelzőt mutat, a mezők letiltva.
- **Hiba:** `SnackBar` (pl. "Unable to load the book list." vagy "Unable to update the reading circle.").

## Screenshotok

![Edit Reading Circle Screen](../screenshots/25_edit_reading_circle.png)
