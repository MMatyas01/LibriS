# 28. Community Reviews Screen

## Cél

Az összes nyilvános felhasználó által írt értékelés (review) listázása egy külön képernyőn, a `CommunityScreen` "See all" gombjáról elérve. A privát felhasználók review-jai nem jelennek meg (kivéve a sajátjukat).

## UI Elemek

- **AppBar:** "All reviews" cím.
- **Review kártyák (`_CommunityReviewCard`):**
  - Avatar és szerző neve (vagy "Anonymous Reader").
  - Könyvcím és relatív dátum (pl. "2d ago", "Just now").
  - Csillagok (`_RatingStars`, 1-5).
  - Opcionális cím (ha van `reviewTitle` mező).
  - Szövegrészlet (max. 4 sor, `ellipsis`).
  - Lájkok száma (`likedBy` tömb hossza) és kommentszám (élő `StreamBuilder` a `review_comments` kollekcióra).
- **Kártyára kattintás:** A `ReviewDetailsScreen`-t nyitja meg.

## Működés / Logika

- **Review-k betöltése (`_loadReviews`):**
  1. Lekéri az összes **publikus** felhasználót (`accountVisibility == 'public'`), és eltárolja őket egy map-ben.
  2. Lekéri az összes review-t a `reviews` kollekcióból.
  3. `createdAt` szerint csökkenő sorrendbe rendezi őket.
  4. Minden review-hoz lekéri a `books/{bookId}` címet, és a szerzőt a publikus olvasók közül. Ha a szerző privát, de ő a bejelentkezett felhasználó, a saját adatait használja; egyébként "Anonymous Reader".
- **Relatív dátum formázás (`_formatRelativeDate`):** "Just now", "Xm ago", "Xh ago", "Xd ago", "Xmo ago", "Xy ago".
- **Navigáció:** Kártyára kattintva `ReviewDetailsScreen`, visszatéréskor a lista újratöltődik.
- **Pull-to-refresh:** A lista frissíthető.

## Állapotok

- **Loading:** `CircularProgressIndicator`.
- **Üres lista:** "No reviews yet." szöveg.
- **Hiba:** Piros hibaüzenet a képernyő közepén (pl. "Unable to load reviews.").

## Screenshotok

![Community Reviews Screen](../screenshots/28_community_reviews.png)
