# RT Thunder Retail: architecture (change se pehle padho)
Target: pharmacy / medical store. Windows + Android.
Flow: Flutter app -> HTTP (shop Wi-Fi) -> FastAPI server (shop PC) -> PostgreSQL.

## Folders
- app/lib/core: API client. app/lib/features: ek screen/feature = ek file.
- server/app: main.py (start, auth), db.py (config, engine), features/ (ek feature = ek router).
- server/migrations: Alembic. server/tests: pytest.

## Rules
1. Sirf server database ko chhuta hai. App me SQL ya DB password store nahi.
2. Stock, price, expiry aur total ke faisle server par. App ke total sirf dikhane ke liye.
3. Schema badle to NAYI migration file. Purani migration kabhi edit nahi.
4. Money NUMERIC / Decimal. SQL me hamesha bound parameters.
5. Bill ek transaction me; `ref` se double bill rukta hai.
6. API badle to app aur server dono saath badlo.
7. Har business rule ka test. CI green hone par hi release.
8. Stack (Flutter, FastAPI, PostgreSQL) owner ki marzi ke bina nahi badalna.

## Abhi baaki
Login/roles, bill print, barcode, return, purchase, udhaar, reports, backup, installer, tax (country tay nahi).

## Brand (owner approved, bina pooche mat badlo)
- Logo F: green wing, safed bolt, chhota medical cross, kaala background. Icons: app/branding (CI lagata hai).
- Intro: app/lib/features/intro.dart, har start par: streaks, wing upar se, glowing bolt neeche se, flash + rings, cross, naam shine, loading bar. Tap se skip. Intro -> setup me logo/naam ki jagah core/brand.dart tay karta hai.

## UI language and forms
- Instructions default to English, with a Roman Urdu option (saved setting). No hard-coded UI text in widgets.
- Every field: label, required mark, help text, inline error. Disable submit while invalid. Show progress, success and failure clearly. Server validates again.
- UI text: always tr(english, romanUrdu) from app/lib/core/ui.dart. Colours and Field validation also live there.
- Windows UI (approved): no title bar (rounded corners), traffic-light buttons top right, vertical dock right, intro without controls.
- Light + dark mode (saved setting). Light = flat, ColorOS 17 style shapes: rounded cards, pill buttons, no glow. Intro/loading always dark. Language and theme switches sit in the top bar only. In light mode the bolt and cross are deep green (no tile). All segmented controls use segmented() in core/ui.dart. Mode colours are getters in core/ui.dart, so never use them inside const.
