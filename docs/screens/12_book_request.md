# 12. Book Request Screen

## Cél

Új könyv kérése a központi katalógusba. A felhasználó megadhatja a hiányzó könyv adatait, amit egy adminisztrátor manuálisan bírál el. A beküldött kérés még **nem** kerül be automatikusan a `books` kollekcióba; jóváhagyás után válik elérhetővé a közös könyvtárban (Discover).

## UI Elemek

- **Fejléc (`AppBar`):** Vissza gomb, "Request a book" cím, és egy Bezárás (X) ikon.
- **Cím és leírás:** "Help our catalogue grow." és egy rövid magyarázó szöveg, ami kiemeli, hogy a jóváhagyás után a **közös könyvtárba** kerül a könyv.
- **Képfeltöltő terület:** Egy nagy, kattintható terület, ami galériából választott képet tölt fel. A kép **base64** formátumban kerül a Firestore-ba. A kiválasztott kép előnézete itt jelenik meg.
- **Form mezők (mind kötelező):**
  - **Book title:** maximum 200 karakter.
  - **Author:** maximum 200 karakter.
  - **ISBN:** csak számjegyek, kötőjel és X engedélyezett; 10 vagy 13 jegyű validáció.
  - **Publication year:** 4 jegyű szám, 1000–2100 közötti tartomány.
  - **Publisher:** maximum 200 karakter.
- **Info banner:** Zöld háttérrel jelzi, hogy a beküldött kérés még nem kerül be a közös könyvtárba, csak jóváhagyás után.
- **"Submit request for review" gomb:** Teljes szélességű `FilledButton`, beküldés közben `CircularProgressIndicator`.

## Működés / Logika

- **Auto-scroll:** Ha a felhasználó kihagy egy mezőt és a "Submit" gombra kattint, a validáció lefut, és a képernyő **odagördül a legfelső hibás mezőhöz**. A képfeltöltés hiánya külön SnackBar üzenetet kap.
- **Képfeltöltés:** Az `ImageUtils.pickAndEncode` segítségével a galériából kiválasztott kép maximum 600px szélesre és 70%-os minőségre van konvertálva, majd base64-re kódolva. A rendszer ellenőrzi, hogy a base64 string belefér-e a Firestore 1 MB-os limitjébe.
- **Validáció:** A `Form` és `TextFormField` validátorok minden beküldés előtt lefutnak. Hiba esetén a mező alatt piros hibaüzenet jelenik meg, a kérés nem indul el.
- **Beküldés:** A `_submit()` metódus először ellenőrzi, hogy van-e bejelentkezett felhasználó. Ezután egy új dokumentumot hoz létre a `book_requests` kollekcióban:
  - `userId`, `proposedTitle`, `proposedAuthor`, `isbn`, `publicationYear`, `publisher`, `imageUrl` (base64)
  - `status: 'pending'`
  - `createdAt: FieldValue.serverTimestamp()`
  - `adminNote: ''` (üres string, az admin tölti ki később)
  - `reviewedAt: null`, `seenByUserAt: null`
- **Visszajelzés:** Sikeres beküldés esetén egy SnackBar jelenik meg ("Request submitted! Once approved, it will be added to the shared library..."), majd a képernyő bezárul (`Navigator.pop`).
- **Hibakezelés:** Ha a Firestore elutasítja a kérést (pl. `permission-denied`), a teljes hibaüzenet SnackBar-ban jelenik meg, és a form nyitva marad.
- **Biztonság:** A Firestore szabályok csak akkor engedik a beszúrást, ha a `userId` a bejelentkezett felhasználó UID-ja, az `adminNote` üres string, és a `reviewedAt` / `seenByUserAt` mezők `null` értékűek – így a felhasználó nem tudja megkerülni az adminisztrátori elbírálást. Az `imageUrl` mező limitje 1 300 000 karakter.

## Állapotok

- **Idle:** A form üres, a Submit gomb aktív.
- **Submitting:** A gomb letiltva, `CircularProgressIndicator` jelenik meg a szöveg helyett.
- **Error:** Validációs hiba esetén a mezők alatt piros szöveg (és auto-scroll a hibás mezőhöz); Firestore hiba esetén SnackBar.

## Screenshotok

![Book Request Screen](../screenshots/12_book_request1.png)
![Book Request Screen](../screenshots/12_book_request2.png)
