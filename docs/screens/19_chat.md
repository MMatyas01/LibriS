# 19. Chat Screen

## Cél

Két felhasználó közötti privát beszélgetés megjelenítése és új üzenetek küldése. A képernyő támogatja a szöveges üzeneteket és a könyvek megosztását is.

## UI Elemek

- **AppBar:** A beszélgetőpartner profilképe (base64), username-je és frissítés ikon.
- **Üzenetbuborékok:**
  - Saját üzenetek jobb oldalon, sötétzöld háttérrel.
  - Kapott üzenetek bal oldalon, világos háttérrel.
- **Szöveges üzenet:** A `content` mező tartalmát jeleníti meg.
- **Könyv üzenet:** A `_SharedBookCard` widget jelenik meg, ami a `bookId` alapján lekérdezi a `books` kollekcióból a könyv címét, szerzőjét és borítóját (base64). Koppintásra megnyílik a `BookDetailsScreen`.
- **Időpont:** Minden üzenetnél megjelenik az óra és perc.
- **Olvasási állapot:** Saját üzenetnél egy vagy kettős pipa.
- **Üzenetíró mező:** Többsoros szövegmező, maximum 2000 karakter.
- **Send gomb:** Elküldi az üzenetet.

## Működés / Logika

- **Beszélgetés lekérése:** A `MessageService` mindkét irány üzeneteit lekéri, majd `sentAt` szerint rendezi. A `messages` kollekció most már csak az alapvető mezőket tartalmazza (pl. `bookId` könyv esetén, de a könyv részleteit nem).
- **Üzenetküldés (szöveges):** Új dokumentum jön létre a `messages` kollekcióban `senderId`, `receiverId`, `content`, `sentAt` és `isRead` mezőkkel.
- **Könyv megosztása:** A `sendBookMessage` metódus egy új dokumentumot hoz létre a `messages` kollekcióban `senderId`, `receiverId`, `content` (üres), `bookId`, `sentAt` és `isRead` mezőkkel.
- **Olvasottra jelölés:** A képernyő megnyitásakor a kapott, olvasatlan üzenetek `isRead` mezője `true` értékre változik.
- **Automatikus görgetés:** Betöltés és küldés után a lista az utolsó üzenethez görget.
- **Törlés:** A saját üzenet hosszan nyomva törölhető megerősítő dialógus után.
- **Frissítés:** Pull-to-refresh és AppBar frissítés ikon.

## Állapotok

- **Loading:** Beszélgetés betöltése alatt `CircularProgressIndicator`.
- **Empty:** "Start the conversation" állapot, ha még nincs üzenet.
- **Sending:** Küldés alatt a Send gomb folyamatjelzőt mutat.
- **Error:** Jogosultsági vagy hálózati hiba esetén `SnackBar`.

## Screenshotok

![Chat Screen](../screenshots/19_chat1.jpg)
![Chat Conversation](../screenshots/19_chat2.jpg)
