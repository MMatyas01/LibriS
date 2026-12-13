# LibriS - Részletes Fejlesztői Dokumentáció

Üdvözlünk a LibriS projekt dokumentációjában! Ez a gyűjtemény azért készült, hogy átfogó képet adjon az alkalmazás felépítéséről, a felhasználói felületről és a mögötte lévő technológiákról.

## Miért ezeket a technológiákat választottuk?

- **Flutter (Dart):** Azért esett a választás a Flutterre, mert egyetlen kódbázisból kiindulva **több felületen is futtatható** (iOS, Android, Web, asztali gépek), így rendkívül hatékony a fejlesztés.
- **Google Cloud Firestore:** A Firestore használata kiemelten népszerű és hatékony Flutter alkalmazások fejlesztésekor. Mivel mindkét technológiát a Google fejleszti, az első osztályú integráció (a FlutterFire pluginokon keresztül) **minimalizálja a backend-fejlesztési időt**, miközben beépített valós idejű szinkronizációt (real-time sync) és offline támogatást biztosít. Ez ideális egy olyan dinamikus alkalmazáshoz, mint a LibriS.

## Tartalomjegyzék

- [Architektúra és Technológia](architecture.md)
- [Adatbázis és Biztonsági Szabályok](firestore.md)

### Képernyők (Screens)

1. [Splash Screen](screens/01_splash.md)
2. [Login](screens/02_login.md)
3. [Register](screens/03_register.md)
4. [Forgot Password](screens/04_forgot_password.md)
5. [Verify Email](screens/05_verify_email.md)
6. [Main Navigation (Bottom Nav)](screens/06_main_navigation.md)
7. [Home](screens/07_home.md)
8. [Discover](screens/08_discover.md)
9. [My Library](screens/09_my_library.md)
10. [Book Details](screens/10_book_details.md)
11. [Review Details](screens/11_review_details.md)
12. [Book Request](screens/12_book_request.md)
13. [My Requests](screens/13_my_requests.md)
14. [Book Recognition](screens/14_book_recognition.md)
15. [Profile](screens/15_profile.md)
16. [Edit Profile](screens/16_edit_profile.md)
17. [Privacy Settings](screens/17_privacy_settings.md)
18. [Messages](screens/18_messages.md)
19. [Chat](screens/19_chat.md)
20. [My Reviews](screens/20_my_reviews.md)
21. [Share Book](screens/21_share_book.md)
22. [Community](screens/22_community.md)
23. [Reading Circles](screens/23_reading_circles.md)
24. [Reading Circle Details](screens/24_reading_circle_details.md)
25. [Edit Reading Circle](screens/25_edit_reading_circle.md)
26. [Circle Chat](screens/26_circle_chat.md)
27. [Create Reading Circle](screens/27_create_reading_circle.md)
28. [Community Reviews](screens/28_community_reviews.md)
