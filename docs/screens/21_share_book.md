# 21. Share Book Screen

## Cél

Egy kiválasztott könyv megosztása más felhasználókkal üzenetben. A felhasználó név szerint kereshet a publikus olvasók között, és egy koppintással elküldheti nekik a könyvet.

## UI Elemek

- **Fejléc (`AppBar`):** Vissza gomb, "Share book" cím.
- **Könyv előnézet:** Egy kártya, ami a megosztandó könyv adatait mutatja (borító `BookCover` widgettel, cím, szerző).
- **Keresőmező:** Egy `TextField`, amibe a felhasználó beírhatja a keresett olvasó nevét. Alatta egy rövid instrukciós szöveg ("Search by username to find a reader.").
- **Találati lista (Dropdown):** Ahogy a felhasználó gépel, a lista élőben frissül a publikus felhasználókkal. Minden találat egy `ListTile`-ben jelenik meg: profilkép (`UserAvatar`, base64), felhasználónév, "Public account" felirat, és egy küldés ikon.
- **Empty state:** Ha nincs találat a keresésre, egy tájékoztató szöveg jelenik meg ("No public reader found with this username.").

## Működés / Logika

- **Élő keresés (Debounce):** A keresőmezőhöz egy `addListener` van rendelve, ami minden gépelésnél meghívja az `_onSearchChanged` metódust. Ez egy 300 ms-os késleltetéssel (debounce) indítja el a keresést, hogy ne terhelje túl a Firestore-t minden leütésnél.
- **Keresési logika:** A `UserSearchService.searchByUsername` metódus az összes publikus felhasználót lekéri (max 100-at), és **kliens oldalon** szűri a felhasználóneveket a `contains` segítségével. Így a lista gépelés közben folyamatosan szűkül.
- **Könyv megosztása:** Amikor a felhasználó kiválaszt egy olvasót, a `MessageService.sendBookMessage` metódus meghívódik. Ez egy új dokumentumot hoz létre a `messages` kollekcióban, ami csak a `bookId`-t tartalmazza (a könyv részleteit a `ChatScreen` a `books` kollekcióból kérdezi le).
- **Visszajelzés:** Sikeres küldés után egy `SnackBar` jelenik meg ("Book shared with [username]."), és a képernyő visszalép az előző oldalra (`Navigator.pop(true)`).
- **Hibakezelés:** Ha a Firestore elutasítja a kérést (pl. `permission-denied`), a hibaüzenet `SnackBar`-ban jelenik meg.

## Állapotok

- **Idle:** A keresőmező üres, a lista üres, az instrukciós szöveg látható.
- **Searching:** A keresés folyamatban van, a keresőmező mellett egy `CircularProgressIndicator` forog.
- **Results:** A találatok listája megjelenik a `ListTile`-ekkel.
- **Sending:** A kiválasztott felhasználó melletti küldés ikon helyett egy `CircularProgressIndicator` jelenik meg.
- **Error:** Hiba esetén `SnackBar`.

## Screenshotok

![Share Book Screen](../screenshots/21_share_book.png)
