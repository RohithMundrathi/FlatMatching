# 🚀 Deploying React App to Hostinger Web Hosting

Complete guide for deploying the **web-react** (Vite + React) application to Hostinger shared web hosting.

## 📋 Prerequisites

- ✅ Hostinger Web Hosting account (shared hosting)
- ✅ Supabase project with database set up
- ✅ Node.js 18+ installed locally (for building)
- ✅ FTP client (FileZilla, WinSCP) or Hostinger File Manager access

---

## 🔑 Step 1: Get Your Supabase Credentials

1. Go to [Supabase Dashboard](https://app.supabase.com)
2. Select your project
3. Navigate to **Settings → API**
4. Copy these values:
   - **Project URL** (e.g., `https://xxxxx.supabase.co`)
   - **anon public** key (starts with `eyJ...`)

**Save these for Step 3!**

---

## 🏗️ Step 2: Build the Application Locally

Since Hostinger shared hosting doesn't support Node.js runtime, we need to build the app locally and upload static files.

### 2.1 Navigate to Project Directory

```bash
cd web-react
```

### 2.2 Create Production Environment File

Create a `.env.production` file:

```bash
# Windows PowerShell
New-Item -Path ".env.production" -ItemType File

# Or manually create .env.production file
```

Add your Supabase credentials:

```env
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_ANON_KEY=your-anon-key-here
```

**⚠️ Important:** Replace with your actual Supabase credentials!

### 2.3 Install Dependencies (if not already done)

```bash
npm install
```

### 2.4 Build for Production

```bash
npm run build
```

This creates a `dist/` folder with all static files ready for deployment.

**Expected output:**
```
✓ built in X.XXs
dist/
  ├── index.html
  ├── assets/
  │   ├── index-xxxxx.js
  │   └── index-xxxxx.css
  └── images/
      └── ...
```

---

## 📁 Step 3: Prepare Files for Upload

### 3.1 Create .htaccess File

Create a `.htaccess` file in the `dist/` folder to handle SPA routing:

**Location:** `web-react/dist/.htaccess`

```apache
<IfModule mod_rewrite.c>
  RewriteEngine On
  RewriteBase /
  
  # Handle Angular and React Router
  RewriteRule ^index\.html$ - [L]
  
  # If requested file doesn't exist, serve index.html
  RewriteCond %{REQUEST_FILENAME} !-f
  RewriteCond %{REQUEST_FILENAME} !-d
  RewriteCond %{REQUEST_FILENAME} !-l
  RewriteRule . /index.html [L]
</IfModule>

# Enable Gzip Compression
<IfModule mod_deflate.c>
  AddOutputFilterByType DEFLATE text/html text/plain text/xml text/css text/javascript application/javascript application/json
</IfModule>

# Browser Caching
<IfModule mod_expires.c>
  ExpiresActive On
  ExpiresByType image/jpg "access plus 1 year"
  ExpiresByType image/jpeg "access plus 1 year"
  ExpiresByType image/gif "access plus 1 year"
  ExpiresByType image/png "access plus 1 year"
  ExpiresByType image/svg+xml "access plus 1 year"
  ExpiresByType text/css "access plus 1 month"
  ExpiresByType application/javascript "access plus 1 month"
  ExpiresByType text/javascript "access plus 1 month"
</IfModule>

# Security Headers
<IfModule mod_headers.c>
  Header set X-Content-Type-Options "nosniff"
  Header set X-Frame-Options "SAMEORIGIN"
  Header set X-XSS-Protection "1; mode=block"
</IfModule>
```

### 3.2 Verify Build Output

Check that your `dist/` folder contains:
- ✅ `index.html`
- ✅ `assets/` folder (with JS and CSS files)
- ✅ `images/` folder (if you have images)
- ✅ `.htaccess` file

---

## 📤 Step 4: Upload to Hostinger

### Option A: Using Hostinger File Manager (Easiest)

1. **Log in to Hostinger hPanel**
   - Go to [hpanel.hostinger.com](https://hpanel.hostinger.com)
   - Enter your credentials

2. **Open File Manager**
   - Click on **File Manager** in the main dashboard
   - Navigate to `public_html` folder

3. **Clear Existing Files (if any)**
   - Select all files in `public_html`
   - Delete them (keep the folder structure)

4. **Upload Files**
   - Click **Upload** button
   - Select **ALL contents** from your `dist/` folder:
     - `index.html`
     - `.htaccess`
     - `assets/` folder (entire folder)
     - `images/` folder (entire folder)
   - Wait for upload to complete

5. **Verify Upload**
   - Check that all files are in `public_html`
   - Ensure `.htaccess` is visible (may need to enable "Show Hidden Files")

### Option B: Using FTP Client (FileZilla)

1. **Get FTP Credentials**
   - In hPanel, go to **FTP Accounts**
   - Note your FTP host, username, and password

2. **Connect via FileZilla**
   - Host: `ftp.yourdomain.com` or IP address
   - Username: Your FTP username
   - Password: Your FTP password
   - Port: `21`

3. **Upload Files**
   - Navigate to `public_html` on remote server
   - Navigate to `dist/` folder locally
   - Select all files and folders
   - Drag and drop to `public_html`
   - Wait for upload to complete

4. **Set Permissions**
   - Right-click `.htaccess` → File Permissions → Set to `644`
   - Right-click folders → File Permissions → Set to `755`

---

## ✅ Step 5: Verify Deployment

### 5.1 Test Your Website

1. Open your browser
2. Visit your domain: `https://yourdomain.com`
3. Check:
   - ✅ Website loads without errors
   - ✅ Login page appears
   - ✅ No console errors (F12 → Console)
   - ✅ Images load correctly
   - ✅ Navigation works (try refreshing on different pages)

### 5.2 Test Authentication

1. Try logging in with test credentials
2. Verify Supabase connection works
3. Check that dashboard loads data

### 5.3 Common Issues & Fixes

**Issue: Blank page / 404 errors**
- ✅ Check `.htaccess` file exists and is uploaded
- ✅ Verify `index.html` is in `public_html`
- ✅ Check file permissions (should be 644 for files, 755 for folders)

**Issue: "Missing VITE_SUPABASE_URL" error**
- ✅ Rebuild with `.env.production` file containing correct values
- ✅ Environment variables are embedded at build time - you must rebuild!

**Issue: CSS/JS files not loading**
- ✅ Check `assets/` folder is uploaded correctly
- ✅ Verify file paths in browser DevTools → Network tab
- ✅ Check `.htaccess` isn't blocking assets

**Issue: Images not loading**
- ✅ Verify `images/` folder is uploaded
- ✅ Check image paths in `index.html` (should be `/images/...`)

---

## 🔄 Step 6: Updating Your Deployment

When you make changes to your app:

1. **Update code locally**
2. **Rebuild with production env vars:**
   ```bash
   npm run build
   ```
3. **Upload new `dist/` contents** to `public_html`
4. **Clear browser cache** or do hard refresh (Ctrl+Shift+R)

---

## 🔐 Step 7: Environment Variables Reference

| Variable | Description | Required | When to Set |
|----------|-------------|----------|-------------|
| `VITE_SUPABASE_URL` | Your Supabase project URL | ✅ Yes | Before building |
| `VITE_SUPABASE_ANON_KEY` | Supabase anonymous/public key | ✅ Yes | Before building |

**⚠️ Important Notes:**
- Environment variables are **embedded at build time** in Vite
- You **must rebuild** the app if you change environment variables
- Use `.env.production` for production builds
- Never commit `.env` files to git

---

## 🌐 Step 8: Setting Up Custom Domain

If you haven't set up your domain yet:

1. **In Hostinger hPanel:**
   - Go to **Domains → Manage**
   - Add your domain or use existing one
   - Point DNS to Hostinger nameservers

2. **In Supabase Dashboard:**
   - Go to **Settings → Authentication → URL Configuration**
   - Add your domain to **Site URL**
   - Add to **Redirect URLs**: `https://yourdomain.com/**`

---

## 📊 Step 9: Performance Optimization

### Already Included in .htaccess:
- ✅ Gzip compression
- ✅ Browser caching
- ✅ Security headers

### Additional Optimizations:

1. **Enable Cloudflare (Free CDN)**
   - Sign up at [cloudflare.com](https://cloudflare.com)
   - Add your domain
   - Update nameservers in Hostinger
   - Enable caching and minification

2. **Optimize Images**
   - Use WebP format where possible
   - Compress images before uploading
   - Use appropriate image sizes

---

## 🐛 Troubleshooting

### Build Errors

**Error: "Cannot find module"**
```bash
# Delete node_modules and reinstall
rm -rf node_modules package-lock.json
npm install
```

**Error: TypeScript errors**
```bash
# Check tsconfig.json
# Or build with: npm run build -- --mode production
```

### Deployment Errors

**404 on all routes except homepage**
- ✅ Verify `.htaccess` is uploaded correctly
- ✅ Check mod_rewrite is enabled (contact Hostinger support)
- ✅ Ensure `.htaccess` has correct RewriteBase

**Environment variables not working**
- ✅ Rebuild with `.env.production` file
- ✅ Check variable names start with `VITE_`
- ✅ Verify no typos in variable names

**CORS errors**
- ✅ Add your domain to Supabase allowed origins
- ✅ Check Supabase project settings → API → CORS

---

## 📞 Support Resources

- **Hostinger Support:** [hostinger.com/support](https://www.hostinger.com/support)
- **Supabase Docs:** [supabase.com/docs](https://supabase.com/docs)
- **Vite Deployment:** [vitejs.dev/guide/static-deploy](https://vitejs.dev/guide/static-deploy)
- **React Router:** [reactrouter.com](https://reactrouter.com)

---

## ✅ Deployment Checklist

Before going live, verify:

- [ ] Supabase credentials are correct in `.env.production`
- [ ] Build completed successfully (`npm run build`)
- [ ] `.htaccess` file is in `dist/` folder
- [ ] All files uploaded to `public_html`
- [ ] Website loads at your domain
- [ ] Login/authentication works
- [ ] No console errors
- [ ] Images and assets load correctly
- [ ] Navigation works (try refreshing on different pages)
- [ ] HTTPS is enabled (if SSL certificate is installed)

---

## 🎉 Deployment Complete!

Your React application should now be live at your Hostinger domain!

**Quick Summary:**
1. ✅ Built app with production environment variables
2. ✅ Created `.htaccess` for SPA routing
3. ✅ Uploaded all files to `public_html`
4. ✅ Verified website works correctly

**Next Steps:**
- Set up SSL certificate (if not already done)
- Configure custom domain (if needed)
- Set up monitoring and analytics
- Optimize performance with CDN

---

*Last Updated: December 2025*

