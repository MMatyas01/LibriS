# 10. Book Details Screen

## Cél

Egy kiválasztott könyv részletes adatainak, értékeléseinek és véleményeinek megtekintése, valamint a felhasználó könyvtárába való felvétel. Új funkcióként a könyv megosztható más felhasználókkal üzenetben.

## UI Elemek

- **Fejléc (`AppBar`):** Vissza gomb, "Book details" cím, és egy **Megosztás (Share) ikon**.
- **Felső szekció (Row):**
  - **Borító:** `BookCover` widget (rugalmas méretezés, base64 kép).
  - **Adatok:** Műfaj, Cím, Szerző.
  - **Értékelés:** Dinamikus átlag (pl. "4.3"). Ha nincs review, "No ratings yet" szöveg jelenik meg. (A review-k száma már nem jelenik meg itt, mivel egy felhasználó csak egy review-t írhat könyvenként.)
  - **Státusz Badge:** Pl. "In your library · Want to read", vagy "Not in your library".
- **Info sáv:** Vízszintesen görgethető. Tartalmazza az oldalszámot, kiadási évet és a kiadót.
- **Leírás:** A könyv rövid tartalma.
- **Akciógombok:**
  - **"Write or edit your review"** (OutlinedButton): Megnyitja a `WriteReviewScreen`-t. **Csak akkor jelenik meg, ha a felhasználó fiókja publikus** (`accountVisibility != 'private'`).
  - **Privát felhasználóknak figyelmeztetés:** Ha a felhasználó privát fiókkal rendelkezik, egy halványzöld információs sáv jelenik meg: „Switch to a public account to write reviews in the Community.”, mellette egy **Settings** gomb, ami a `PrivacySettingsScreen`-t nyitja meg.
  - **"Add to Library"** (ElevatedButton): Ha még nincs a könyvtárban, elmenti `want_to_read` státusszal. Ha már benne van, egy zöld sáv jelenik meg a státusszal (pl. „In your library · Reading”).
- **Reader reviews:** A legutóbbi 2 review megjelenítése a `ReviewCard` widget segítségével. Ha nincs, "No reviews yet."

## Működés / Logika

- **Dinamikus átlag:** A `reviews` kollekciót figyeli `bookId` alapján, és kiszámolja az átlagot. Az átlag mellett csak a csillag ikon és az érték jelenik meg, a review-k száma nem.
- **Könyvtárhoz adás:** Gombnyomásra létrehoz egy új dokumentumot a `library_entries` kollekcióban `userId`, `bookId`, `status: 'want_to_read'`, `currentPage: 0`, `progressVisibility: 'private'`, `addedAt` és `lastReadAt` mezőkkel. A mentés után a státusz badge azonnal frissül, és egy SnackBar jelenik meg: „Added to your "Want to read" list!”.
- **Könyv megosztása:** A fejlécben található **Megosztás ikonra** kattintva megnyílik a `ShareBookScreen`. Ezen a képernyőn a felhasználó rákereshet egy másik olvasóra (név szerinti élő kereséssel), és elküldheti neki a könyvet egy üzenetben. A megosztás során a `messages` kollekcióba egy új dokumentum kerül, amely csak a `bookId`-t tárolja (a könyv részleteit a `ChatScreen` a `books` kollekcióból kérdezi le).
- **Review írása/szerkesztése:** A gomb megnyitja a `WriteReviewScreen`-t, ami visszatéréskor `true` értéket ad, ha mentés történt. Ekkor a képernyő újratöltődik, és egy SnackBar jelenik meg: „Your review was saved.”.
- **Privát fiók kezelése:** A `_checkUserVisibility` metódus a `users/{uid}` dokumentumból olvassa ki az `accountVisibility` mezőt. Ha az érték `'private'`, akkor a review írása gomb helyett a figyelmeztetés jelenik meg. A Settings gomb megnyitja a `PrivacySettingsScreen`-t, és visszatéréskor újra ellenőrzi a láthatóságot.
- **Kattintható kártyák:** A `ReviewCard`-ra kattintva a `ReviewDetailsScreen`-re navigál.

## Állapotok

- **Loading/Error:** A `StreamBuilder`-ek kezelik a betöltést és a hibákat. Hiba esetén piros hátterű hibaüzenet jelenik meg a review-k szekcióban.
- **Könyvtár állapot:** Ha a könyv már a felhasználó birtokában van, a gomb helyett egy zöld sáv jelenik meg a státusszal.
- **Review lista:** Ha még nincs review, „No reviews yet.” szöveg jelenik meg dőlt betűvel.
- **Megosztás:** A `ShareBookScreen` a saját állapotait kezeli (keresés, küldés, hiba).

## Screenshotok

![Book Details Screen](../screenshots/10_book_details1.png)
![Book Details Screen](../screenshots/10_book_details2.png)
