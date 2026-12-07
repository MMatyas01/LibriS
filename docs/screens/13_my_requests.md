# 13. My Requests Screen

## Cél

A felhasználó saját könyv-kéréseinek áttekintése, szűrése státusz szerint, és az adminisztrátori elbírálás megtekintése. Új elbírálás esetén a Profile screenen a "My Requests" gomb piros ponttal jelzi az értesítést (a `seenByUserAt` mező alapján).

## UI Elemek

- **Fejléc (`AppBar`):** Vissza gomb, "My Requests" cím.
- **Kérés kártya:** A beküldött adatok (cím, szerző), státusz badge (színes), és ha elbírálták, a "Reviewed" dátum, valamint az admin megjegyzés zöld háttéren.
- **"View details →" jelzés:** Csak elbírált kérésnél jelenik meg, a kártya koppinthatóvá válik.
- **Részletes dialógus (`AlertDialog`):** Az összes beküldött adat, a borítókép (base64-ből dekódolva, kisebb méretben), a státusz, az elbírálás dátuma és az admin megjegyzés.

## Működés / Logika

- **Valós idejű lista:** `StreamBuilder` figyeli a `book_requests` kollekciót `userId` szűrővel. A `createdAt` szerinti csökkenő rendezés **kliensoldalon** történik, így nincs szükség composite indexre.
- **"Látott" jelölés (`_markAllAsSeen`):** A képernyő megnyitásakor a `postFrameCallback` minden olyan elbírált kérésre beállítja a `seenByUserAt: FieldValue.serverTimestamp()` értéket, ahol ez még `null` vagy korábbi, mint a `reviewedAt`. Batch művelettel történik, így egyszerre több dokumentum is frissül.
- **Részletes dialógus:** Csak elbírált kérésnél nyílik meg (amikor `reviewedAt != null`). Pending állapotban a kártya nem koppintható.
- **Admin megjegyzés:** Csak akkor jelenik meg, ha az `adminNote` nem üres string. Az admin a Firebase Console-ból tölti ki az elbíráláskor.
- **Borítókép megjelenítése (ÚJ):** A részletes dialógusban a beküldött borítókép mostantól **base64-ként** van tárolva a Firestore-ban, és az `ImageUtils.imageOrFallback` segítségével jelenik meg (kis méretben, 120x180 pixel). Ha nincs kép, egy fallback ikont mutat.
- **Badge logika (`MyRequestsTile`):** A Profile screenre illeszthető `ListTile` egy streamet figyel, ami azon elbírált kérések számát adja vissza, amelyeknél a `seenByUserAt` hiányzik vagy korábbi, mint a `reviewedAt`. Piros számláló badge jelenik meg, ha az érték > 0.

## Állapotok

- **Loading:** A streamek betöltése alatt `CircularProgressIndicator`.
- **Error:** Ha a stream hibát dob, piros szöveggel jelenik meg: "Could not load your requests."
- **Empty:** Ha a felhasználónak egyáltalán nincs kérése: "You haven't requested any books yet."
- **Reviewed:** A kártyán megjelenik a "Reviewed YYYY-MM-DD" dátum, az admin megjegyzés (ha van), és a koppinthatóság jelzése.
- **Pending:** A kártya csak az alapadatokat és a "Pending" narancssárga badge-et mutatja, nem koppintható.

## Screenshotok

![My Requests Screen](../screenshots/13_my_requests1.png)
![My Requests Screen](../screenshots/13_my_requests2.png)
