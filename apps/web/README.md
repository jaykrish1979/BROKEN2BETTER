# JASP Super Admin PWA

Installable Material 3 console for **Jayan** and **Shinoj** (equal partner super-admins). Manages the **Roavan** shared group, users, catalogs, budgets, settlements, and settings.

Personal expenses stay owner-only. This app never lists either partner’s personal lines.

## Run locally

API first (Postgres + Nest):

```bash
docker compose up -d postgres
cd apps/api && cp .env.example .env && npm install && npm run migration:run && npm run seed && npm run start:dev
```

Then the PWA (proxies `/v1` to `http://127.0.0.1:3000`):

```bash
cd apps/web
npm install
npm test
npm run dev
```

Open http://127.0.0.1:5173 — sign in with PIN `2468` (Jayan) or `1357` (Shinoj). Enter Gmail only if the PIN is shared.

Use the deployed API instead:

```bash
VITE_API_BASE=https://jasp.roavan.in/v1 npm run dev
```

Admin CRUD needs this branch’s `/v1/admin` routes on the API. Login against production works before that deploy; admin pages will 404 until the API is updated.

## Production-style stack

```bash
docker compose up --build
```

- PWA: http://localhost:4173 (HTTPS-ready static files; installable on HTTPS or localhost)
- API: http://localhost:3000/v1
