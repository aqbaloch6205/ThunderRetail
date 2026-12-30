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
- Intro: app/lib/features/intro.dart, har start par: streaks, wing upar se, glowing bolt neeche se, flash + rings, cross, naam shine, loading bar.
