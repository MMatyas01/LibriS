# 11. Review Details Screen

## Cél

Egy konkrét vélemény (review) teljes szövegének és a hozzá tartozó összes hozzászólásnak a megtekintése, valamint a vélemény lájkolása. A képernyő a vélemény írójának (ha a bejelentkezett felhasználó az) lehetőséget ad a vélemény törlésére is.

## UI Elemek

- **Fejléc (`AppBar`):** Vissza gomb, "Review" cím.
- **Review fejléc:** A szerző avatarja (`UserAvatar`, base64 profilképpel), neve, és csillagértékelése. Ha a bejelentkezett felhasználó a vélemény írója, itt jelenik meg a **törlés ikon** is (piros kuka ikon).
- **Review tartalom:** A vélemény címe (ha van) és teljes szövege.
- **Lájk és Komment sáv:** Szív ikon a lájkok számával, és a hozzászólások száma.
- **Hozzászólások (Comments):** A `CommentCard` widgetek listája. Ha nincs hozzászólás: "No comments yet.".

## Működés / Logika

- **Valós idejű adatok:** A review-t `StreamBuilder` figyeli ID alapján, a hozzászólásokat pedig egy másik `StreamBuilder` (szűrve `reviewId` alapján, `createdAt` szerint növekvő sorrendben).
- **Privacy (Adatvédelem):**
  - Ha a review írója vagy a hozzászóló profilja privát (`accountVisibility: 'private'`), a nevük helyett "Anonymous Reader" / "Anonymous" jelenik meg. A profilképek base64-ként jelennek meg, ha a profil nyilvános (vagy a bejelentkezett felhasználó saját maga).
  - **Lájk tiltása:** A `_toggleLikeReview` metódus a művelet előtt leellenőrzi a bejelentkezett felhasználó profilját. Ha az privát, egy piros `SnackBar`-ral jelzi: *"You can't use this feature, your account is private."*, és nem küldi el a kérést a Firebase-nek.
- **Lájk logika:** A kiválasztott review `likedBy` tömbjébe beleteszi vagy kiveszi a felhasználó UID-ját.
- **Review törlése:** Ha a bejelentkezett felhasználó a review írója, a fejlécben megjelenik egy törlés ikon. Erre kattintva egy megerősítő dialógus jelenik meg, majd a review és az összes hozzá tartozó komment törlődik a Firestore-ból. A törlés után a képernyő visszalép az előző oldalra.
- **Automatikus görgetés:** Ha a bejelentkezett felhasználó már kommentelt ehhez a review-hoz, a képernyő megnyitásakor automatikusan a kommentek szekcióhoz gördül (`Scrollable.ensureVisible`), így a felhasználó azonnal látja a saját hozzászólását.
- **Értesítések jelölése:** Amikor a bejelentkezett felhasználó (mint a review tulajdonosa) megnyitja a review-t, a `_markCommentsAsSeen` metódus egy `batch` frissítéssel beállítja a `seenByReviewOwnerAt` mezőt a review-hoz tartozó összes olyan kommentnél, amit nem ő írt, és ami még `null` volt. Ez jelzi a rendszernek, hogy a felhasználó látta a hozzászólásokat, így a navbar és a ProfileScreen értesítése eltűnik.

## Screenshotok

![Review Details Screen](../screenshots/11_review_details.png)
