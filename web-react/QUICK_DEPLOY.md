# 🚀 Quick Deploy Guide - Hostinger

**5-minute deployment guide for Hostinger Web Hosting**

## Step 1: Get Supabase Credentials (2 min)

1. Go to [Supabase Dashboard](https://app.supabase.com)
2. Settings → API
3. Copy:
   - Project URL → `VITE_SUPABASE_URL`
   - anon key → `VITE_SUPABASE_ANON_KEY`

## Step 2: Build Locally (1 min)

```bash
cd web-react

# Create .env.production file
echo "VITE_SUPABASE_URL=https://your-project.supabase.co" > .env.production
echo "VITE_SUPABASE_ANON_KEY=your-key-here" >> .env.production

# Build
npm run build
```

## Step 3: Upload to Hostinger (2 min)

### Via File Manager:
1. Login to [hPanel](https://hpanel.hostinger.com)
2. File Manager → `public_html`
3. Upload ALL contents of `dist/` folder:
   - ✅ `index.html`
   - ✅ `.htaccess` (important!)
   - ✅ `assets/` folder
   - ✅ `images/` folder

### Via FTP:
- Upload entire `dist/` folder contents to `public_html`

## Step 4: Verify (1 min)

Visit your domain - should see login page!

**Troubleshooting:**
- Blank page? → Check `.htaccess` is uploaded
- 404 errors? → Verify all files uploaded
- Auth errors? → Check Supabase credentials in `.env.production`

---

**Full Guide:** [HOSTINGER_DEPLOYMENT.md](./HOSTINGER_DEPLOYMENT.md)

