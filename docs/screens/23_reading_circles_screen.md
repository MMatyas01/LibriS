# 23. Reading Circles Screen

## Cél

Az összes elérhető olvasói kör (Reading Circle) listázása, saját kör létrehozása, valamint a felhasználó tagsági szerepköreinek (owner/member) megjelenítése.

## UI Elemek

- **AppBar:** "Reading circles" cím.
- **Bevezető szöveg:** "Read together" cím és egy rövid leírás a körök céljáról.
- **Kör kártyák (`_CircleCard`):** Minden körhöz egy kártya, ami tartalmazza:
  - Kör ikon (zöld körben `Icons.groups_outlined`).
  - Kör neve, műfaja.
  - Leírás (max. 3 sor).
  - Címkék: "Currently reading" (ha van aktív könyv), "Owner" (ha a felhasználó a tulajdonos), "Member" (ha tag, de nem tulajdonos).
- **Floating Action Button:** "Create circle" feliratú kiterjesztett FAB, ami a `CreateReadingCircleScreen`-t nyitja meg.
- **Üres állapot:** "No reading circles yet" kártya, ha nincs egyetlen kör sem.

## Működés / Logika

- **Körök betöltése (`_loadCircles`):** Párhuzamosan lekéri az összes kört (`getAllCircles`) és a felhasználó saját körét (`getCurrentUserCircles`). A saját köröknél külön lekéri a tagsági szerepkört (`getCurrentUserMembership`), hogy meg tudja határozni, owner vagy member.
- **Kör megnyitása:** Kártyára kattintva a `ReadingCircleDetailsScreen` nyílik meg. Visszatéréskor a lista újratöltődik.
- **Csatlakozás:** A `_joinCircle` metódus a `ReadingCircleService.joinCircle`-t hívja, majd SnackBar üzenetet mutat és újratölt.
- **Kör létrehozása:** A FAB a `CreateReadingCircleScreen`-t nyitja meg. Ha a létrehozás sikeres (`true` visszatérési érték), a lista újratöltődik.
- **Pull-to-refresh:** A lista frissíthető.

## Állapotok

- **Loading:** `CircularProgressIndicator`.
- **Üres lista:** "No reading circles yet" kártya.
- **Hiba:** `SnackBar` (pl. "You do not have permission to access reading circles.").

## Screenshotok

![Reading Circles Screen](../screenshots/23_reading_circles.png)
