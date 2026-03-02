# ✅ Hostinger Deployment Checklist

Quick reference checklist for deploying to Hostinger Web Hosting.

## Pre-Deployment

- [ ] Supabase project is set up and running
- [ ] Supabase credentials obtained (URL + anon key)
- [ ] `.env.production` file created with credentials
- [ ] Local build tested (`npm run build`)
- [ ] `.htaccess` file exists in `dist/` folder

## Build & Upload

- [ ] Run `npm run build` or `npm run build:prod`
- [ ] Verify `dist/` folder contains:
  - [ ] `index.html`
  - [ ] `assets/` folder
  - [ ] `images/` folder (if applicable)
  - [ ] `.htaccess` file
- [ ] Logged into Hostinger hPanel
- [ ] Navigated to File Manager → `public_html`
- [ ] Cleared old files (if updating)
- [ ] Uploaded ALL contents of `dist/` folder
- [ ] Verified `.htaccess` is uploaded (enable "Show Hidden Files")

## Post-Deployment Verification

- [ ] Website loads at your domain
- [ ] No console errors (F12 → Console)
- [ ] Login page appears correctly
- [ ] Can log in successfully
- [ ] Dashboard loads data from Supabase
- [ ] Navigation works (try refreshing on different pages)
- [ ] Images load correctly
- [ ] CSS styles applied correctly
- [ ] Mobile responsive design works

## Supabase Configuration

- [ ] Domain added to Supabase allowed origins
- [ ] Redirect URLs configured in Supabase:
  - [ ] `https://yourdomain.com/**`
  - [ ] `https://www.yourdomain.com/**` (if using www)

## Troubleshooting

If something doesn't work:

1. **Check browser console** (F12) for errors
2. **Verify file uploads** - all files in `public_html`
3. **Check `.htaccess`** - exists and has correct content
4. **Rebuild if needed** - environment variables are embedded at build time
5. **Clear browser cache** - Ctrl+Shift+R (hard refresh)

## Quick Commands

```bash
# Build for production
npm run build:prod

# Preview build locally
npm run preview

# Check dist folder contents
ls dist/  # or dir dist/ on Windows
```

---

**Need help?** See [HOSTINGER_DEPLOYMENT.md](./HOSTINGER_DEPLOYMENT.md) for detailed guide.

