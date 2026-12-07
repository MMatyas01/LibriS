# 17. Privacy Settings Screen

## Cél

A felhasználói profil láthatóságának kezelése a meglévő Firestore-adatmodell módosítása nélkül.

## UI Elemek

- **AppBar:** "Privacy settings" cím és vissza gomb.
- **Account visibility szekció:**
  - Public account (az alapértelmezett)
  - Private account
- **Információs kártya:** Rövid magyarázat a profil felfedezhetőségéről.
- **Save privacy settings:** Elmenti a kiválasztott láthatóságot, majd visszalép a Profile képernyőre.

## Működés / Logika

- **Betöltés:** A `users/{uid}` dokumentum `accountVisibility` mezőjét olvassa.
- **Mentés:** A meglévő `accountVisibility` mezőt frissíti `public` vagy `private` értékre. Sikeres mentés után a képernyő automatikusan bezárul (`Navigator.pop`), és visszatér a `ProfileScreen`-re.
- **Publikus profil:** Más bejelentkezett felhasználók kereshetik és megnyithatják a publikus profilt.
- **Privát profil:** A profil nem jelenik meg a publikus felhasználókeresésben.

## Állapotok

- **Loading:** Beállítás betöltése alatt `CircularProgressIndicator`.
- **Saving:** A mentés gomb letiltódik és folyamatjelzőt mutat.
- **Success:** Sikeres mentés után a képernyő visszalép a ProfileScreen-re (nincs külön SnackBar, mert a visszalépés jelzi a sikert).
- **Error:** Firebase-hiba esetén hibaüzenet jelenik meg `SnackBar`-ban.

## Screenshotok

![Privacy Settings Screen](../screenshots/17_privacy_settings.png)
