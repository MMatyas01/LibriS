# 24. Reading Circle Details Screen

## Cél

Egy olvasói kör (Reading Circle) részletes adatainak, tagjainak és aktív könyvének megjelenítése, valamint a csatlakozás/kilépés és a csoportos chat elérése.

## UI Elemek

- **AppBar:** "Reading circle" cím. Ha a felhasználó a tulajdonos (owner), egy **ceruza ikon** is megjelenik, ami az `EditReadingCircleScreen`-t nyitja meg.
- **Fejléc (`_CircleHeader`):** Kör ikon, név, műfaj címke (`_Label`), és egy "Public" / "Private" címke.
- **Leírás:** A kör leírása, vagy "No description provided.".
- **"Currently reading" szekció:** Ha van aktív könyv, egy `_ActiveBookCard` jelenik meg (borító, cím, szerző).
- **Akciógombok:**
  - Ha a felhasználó **nem tag**: "Join reading circle" gomb (csak publikus kör esetén aktív), vagy "Invitation required" (privát kör esetén).
  - Ha **tag**: "Open group chat" gomb (`CircleChatScreen`), és ha nem owner, "Leave circle" gomb megerősítő dialógussal.
- **"Members" szekció:** A tagok száma és listája (`_MemberCard`), minden tag avatarjával, username-jével és szerepkörével (Owner / Moderator / Member).

## Működés / Logika

- **Adatok betöltése (`_loadDetails`):** Lekéri a kört (`getCircle`), a felhasználó tagságát (`getCurrentUserMembership`), a tagokat (`getCircleMembers`), és az aktív könyvet a `books` kollekcióból. Ha a felhasználó owner, de nincs membership dokumentuma, szintetikus membership-et hoz létre.
- **Tagok nézetének építése (`_buildMemberView`):** Minden taghoz lekéri a `users/{userId}` dokumentumból a username-t és profilképet. Hiba esetén "Reader".
- **Csatlakozás (`_joinCircle`):** A `ReadingCircleService.joinCircle`-t hívja, majd SnackBar és újratöltés.
- **Kilépés (`_leaveCircle`):** Megerősítő dialógus után a `ReadingCircleService.leaveCircle`-t hívja.
- **Szerkesztés (`_openEditCircle`):** Csak owner szerepkör esetén elérhető. Az `EditReadingCircleScreen`-t nyitja meg, és visszatéréskor újratölt.
- **Chat megnyitása (`_openChat`):** Csak tagoknak elérhető, a `CircleChatScreen`-t nyitja meg.
- **Pull-to-refresh:** Az adatok frissíthetők.

## Állapotok

- **Loading:** `CircularProgressIndicator`.
- **Nem található:** "Reading circle not found." szöveg.
- **Üres taglista:** "Member information is not available." kártya.
- **Hiba:** `SnackBar` (pl. "You do not have permission to access this reading circle.").

## Screenshotok

![Reading Circle Details Screen](../screenshots/24_reading_circle_details.png)
