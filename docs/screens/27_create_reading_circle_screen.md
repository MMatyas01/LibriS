# 27. Create Reading Circle Screen

## Cél

Új olvasói kör (Reading Circle) létrehozása. A létrehozó automatikusan a kör tulajdonosa (owner) lesz.

## UI Elemek

- **AppBar:** "Create reading circle" cím.
- **Bevezető szöveg:** "Bring readers together" cím és egy rövid leírás.
- **Form mezők:**
  - **Circle name:** `TextFormField`, max. 80 karakter, legalább 3 karakter kötelező. Prefix ikon: `Icons.groups_outlined`.
  - **Description:** Többsoros `TextFormField`, max. 500 karakter, 3-5 sor. Prefix ikon: `Icons.notes_outlined`.
  - **Genre:** `DropdownButtonFormField` előre definiált műfajokkal.
  - **Currently reading (optional):** `DropdownButtonFormField`, ami a `books` kollekcióból tölti be a könyveket. "No active book yet" opcióval.
- **Create gomb:** `FilledButton.icon` "Create circle" felirattal. Mentés közben "Creating..." és folyamatjelző.

## Működés / Logika

- **Könyvek betöltése (`_loadBooks`):** A `books` kollekcióból betölti az összes könyvet, cím szerint rendezi, és feltölti a dropdown-t. Hiba esetén SnackBar, de a kör létrehozása így is lehetséges.
- **Létrehozás (`_createCircle`):** Validálja az űrlapot, majd a `ReadingCircleService.createCircle`-t hívja a megadott névvel, leírással, műfajjal és opcionális aktív könyvvel. Siker esetén `Navigator.pop(true)`.
- **Hibakezelés:** `_readableError` a `permission-denied` hibát "You do not have permission to create this reading circle." üzenetté alakítja.
- **Reszponzivitás:** `LayoutBuilder`-rel landscape módban keskenyebb űrlap.

## Állapotok

- **Loading (könyvek):** `CircularProgressIndicator` a dropdown helyén.
- **Saving:** A Create gomb folyamatjelzőt mutat, a mezők letiltva.
- **Hiba:** `SnackBar` (pl. "Unable to load books. You can still create the circle." vagy "Unable to create the reading circle.").

## Screenshotok

![Create Reading Circle Screen](../screenshots/27_create_reading_circle.png)
