# 01. Splash Screen

## Cél

Az alkalmazás indításakor megjelenő animált képernyő. Feladata az `AnimatedLibrisLogo` lejátszása, miközben az `AuthGate` eldönti, hogy a felhasználót a Login vagy a MainNavigation képernyőre kell-e irányítani.

## Navigáció

- **Honnan érhető el:** Az alkalmazás hideg indításakor (`main.dart` -> `AuthGate` -> `SplashScreen`).
- **Hova visz tovább:** A navigációt az `AuthGate` végzi:
  - `MainNavigationScreen`-re, ha a felhasználó be van jelentkezve és a "Remember me" be volt kapcsolva.
  - `LoginScreen`-re minden más esetben (kijelentkezés vagy nincs "Remember me").

## Működés / Logika

1. A `SplashScreen` csak az animációt játssza le (az `AnimatedLibrisLogo` `onCompleted` callbackje üres).
2. Az `AuthGate` az `initState`-ben ellenőrzi a "Remember me" állapotát és a bejelentkezett felhasználót.
3. Az `AuthGate` megvárja az animáció végét (egy `Future.delayed`-vel, ami az animáció hosszához igazodik, kb. 5,2 másodperc), majd beállítja a `_destination`-t.
4. Ha a "Remember me" hamis, de a Firebase-ben mégis van bejelentkezett user, akkor kijelentkezteti (`signOut()`).
5. A `SplashScreen` helyett a `_destination` (Login vagy MainNavigation) jelenik meg.

## Screenshotok

![Splash Screen](../screenshots/01_splash.png)
![Splash Screen](../screenshots/libris_app_icon.png)
![Splash Screen](../screenshots/libris_logo.png)
