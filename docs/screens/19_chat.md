# 19. Chat Screen

## Cél

Két felhasználó közötti privát beszélgetés megjelenítése és új üzenetek küldése. A képernyő támogatja a szöveges üzeneteket és a könyvek megosztását is.

## UI Elemek

- **AppBar:** A beszélgetőpartner profilképe (base64), username-je és egy **frissítés ikon**.
- **Üzenetbuborékok:**
  - Saját üzenetek jobb oldalon, sötétzöld háttérrel (`AppColors.forest`).
  - Kapott üzenetek bal oldalon, világos háttérrel (`AppColors.white`), halvány szegéllyel.
  - A buborékok lekerekítettek, a „farkuk” az üzenet irányát mutatja.
- **Szöveges üzenet:** A `content` mező tartalmát jeleníti meg.
- **Könyv üzenet:** A `_SharedBookCard` widget jelenik meg, ami a `bookId` alapján lekérdezi a `books` kollekcióból a könyv címét, szerzőjét és borítóját (base64). Koppintásra megnyílik a `BookDetailsScreen`. A kártyán egy **„Shared a book”** felirat és egy **„View book”** link is látható.
- **Időpont:** Minden üzenetnél megjelenik az óra és perc (pl. `14:35`). Ha a `sentAt` még nem érkezett meg (pl. hálózati késleltetés miatt), a „Sending...” szöveg jelenik meg.
- **Olvasási állapot:** Saját üzenetnél egy vagy kettős pipa (`Icons.done` / `Icons.done_all`), ami az `isRead` mezőt tükrözi.
- **Üzenetíró mező:** Többsoros szövegmező (1-5 sor), maximum 2000 karakter, „Write a message...” placeholderrel.
- **Send gomb:** Elküldi az üzenetet. Küldés közben egy kis `CircularProgressIndicator` jelenik meg a gomb helyén.

## Működés / Logika

- **Beszélgetés lekérése:** A `MessageService.getConversation` mindkét irány üzeneteit lekéri, majd `sentAt` szerint rendezi. A `messages` kollekció csak az alapvető mezőket tartalmazza (pl. `bookId` könyv esetén, de a könyv részleteit nem).
- **Üzenetküldés (szöveges):** Új dokumentum jön létre a `messages` kollekcióban `senderId`, `receiverId`, `content`, `sentAt` (a kliens `Timestamp.now()`-val állítja be) és `isRead` mezőkkel. A `sentAt` kötelezően `Timestamp` típusú, és a Firestore szabályok ellenőrzik, hogy a `request.time`-hoz közeli érték legyen (max. 5 perc eltérés).
- **Könyv megosztása:** A `sendBookMessage` metódus egy új dokumentumot hoz létre a `messages` kollekcióban `senderId`, `receiverId`, `content` (üres), `bookId`, `sentAt` és `isRead` mezőkkel.
- **Olvasottra jelölés:** A képernyő megnyitásakor a kapott, olvasatlan üzenetek `isRead` mezője `true` értékre változik (batch update).
- **Automatikus görgetés:** Betöltés és küldés után a lista az utolsó üzenethez görget (`_scrollToBottom`).
- **Törlés:** A saját üzenet hosszan nyomva törölhető megerősítő dialógus után (`AlertDialog`). Csak a küldő törölheti az üzenetét.
- **Frissítés:** Pull-to-refresh és AppBar frissítés ikon is elérhető.
- **Hibakezelés:** Jogosultsági vagy hálózati hiba esetén `SnackBar` jelenik meg (pl. „You do not have permission to access this conversation.” vagy „Unable to complete the message operation.”).

## Állapotok

- **Loading:** Beszélgetés betöltése alatt `CircularProgressIndicator`.
- **Empty:** „Start the conversation” állapot, ha még nincs üzenet (ikonnal és magyarázó szöveggel).
- **Sending:** Küldés alatt a Send gomb folyamatjelzőt mutat, a szövegmező letiltásra kerül.
- **Error:** Jogosultsági vagy hálózati hiba esetén `SnackBar`.
- **Sending... (időpont):** Ha egy üzenet `sentAt` mezője még `null` (pl. hálózati késleltetés miatt), az időpont helyén „Sending...” jelenik meg. Ez az állapot az új üzeneteknél a `Timestamp.now()` használata miatt csak nagyon rövid ideig tart.

## Screenshotok

![Chat Screen](../screenshots/19_chat.png)
