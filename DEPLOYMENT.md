# Timi_PFT Deployment Guide (Neon + Render)

This guide covers deploying the Django backend (`timi_pft_backend/`) to **Render** with **Neon Postgres**, and connecting the Flutter app (`timi_pft/`).

---

## 1. Push Latest Project Structure to GitHub

Your working tree currently has the renamed `timi_pft/` and `timi_pft_backend/` folders (replacing the older `melo/` and `melo_backend/` directories). Stage, commit, and push them before connecting Render:

```bash
git add -A
git status
git commit -m "Ready Timi_PFT for Neon and Render deployment"
git push origin main
```

---

## 2. Provision Database on Neon

1. Sign in to [Neon](https://console.neon.tech/) and create a new project (e.g., `timi-pft`, PostgreSQL 16).
2. Open **Connection Details** and copy your **Pooled connection** string (contains `-pooler` and `?sslmode=require`):
   ```text
   postgresql://USER:PASSWORD@ep-xxxx-pooler.REGION.aws.neon.tech/neondb?sslmode=require&channel_binding=require
   ```
3. *(Optional, recommended for migrations)* Also copy the **Direct connection** string (the same URI without `-pooler`) to set as `DIRECT_DATABASE_URL` in Render.

---

## 3. Deploy Backend on Render

### Option A: Blueprint (`render.yaml`) — Recommended
1. In the [Render Dashboard](https://dashboard.render.com/), choose **New + -> Blueprint**.
2. Connect your GitHub repository (`abemelekmesfn/Melo`) and branch (`main`).
3. Render automatically reads `render.yaml` (`rootDir: timi_pft_backend`, `buildCommand: bash build.sh`, `healthCheckPath: /api/health/`).
4. When prompted for `DATABASE_URL`, paste your **Neon** connection string and click **Apply**.
5. *(Optional)* In the created service's **Environment** tab, add `DIRECT_DATABASE_URL` with your unpooled Neon URI so `build.sh` runs migrations directly against Neon.

### Option B: Manual Web Service
If creating a Web Service manually instead of using Blueprint:
- **Root Directory:** `timi_pft_backend`
- **Runtime:** Python 3 (reads `timi_pft_backend/.python-version`)
- **Build Command:** `bash build.sh`
- **Start Command:** `gunicorn config.wsgi:application --bind 0.0.0.0:$PORT --workers 2 --threads 4 --timeout 120`
- **Health Check Path:** `/api/health/`
- **Environment Variables:**
  - `SECRET_KEY` = strong random secret
  - `DEBUG` = `False`
  - `ALLOWED_HOSTS` = `.onrender.com` (Render's `RENDER_EXTERNAL_HOSTNAME` is also allowed automatically)
  - `DATABASE_URL` = your Neon Postgres URI
  - `DIRECT_DATABASE_URL` = *(optional)* your direct Neon Postgres URI for migrations
  - `CORS_ALLOWED_ORIGINS` = *(leave empty for mobile apps, or comma-separated web origins)*

`build.sh` automatically runs `collectstatic --no-input`, `migrate --no-input`, and `seed_categories`.

### Creating a Django Admin Superuser (Optional)
Render's free tier does not include an interactive shell. To create an admin user in Neon from your local machine:
```bash
cd timi_pft_backend
DATABASE_URL="<your-neon-direct-url>" ./venv/Scripts/python.exe manage.py createsuperuser
```
*(In PowerShell: `$env:DATABASE_URL="<your-neon-direct-url>"; .\venv\Scripts\python.exe manage.py createsuperuser`)*

---

## 4. Verify the Deployed Backend

Check the health endpoint once Render finishes deploying:
```text
GET https://<your-render-service>.onrender.com/api/health/
```
Expected response (`200 OK`):
```json
{"status": "ok", "database": "ok"}
```

---

## 5. Build / Run Flutter Client Against Production

Pass your Render API URL via `--dart-define=API_BASE_URL=...`:

```bash
cd timi_pft

# Run on device against deployed backend
flutter run --dart-define=API_BASE_URL=https://<your-render-service>.onrender.com/api/

# Build release Android APK
flutter build apk --release --dart-define=API_BASE_URL=https://<your-render-service>.onrender.com/api/

# Build Android App Bundle (Play Store)
flutter build appbundle --release --dart-define=API_BASE_URL=https://<your-render-service>.onrender.com/api/
```

Notes:
- Release Android builds enforce HTTPS for external hosts via `android/app/src/main/res/xml/network_security_config.xml` while still permitting local loopback (`127.0.0.1`, `localhost`, `10.0.2.2`).
- `ApiClient` defaults to a 60-second timeout (`API_TIMEOUT_SECONDS`) so Render free-tier cold starts do not time out prematurely.
