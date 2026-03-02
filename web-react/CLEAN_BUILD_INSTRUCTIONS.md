# Clean Build Instructions

If your production build is missing new features (like the Intake Links section), follow these steps:

## Quick Fix (Windows)

1. **Delete the build cache files:**
   ```powershell
   # In PowerShell (run from web-react directory)
   Remove-Item -Recurse -Force dist
   Remove-Item -Force tsconfig.tsbuildinfo -ErrorAction SilentlyContinue
   Remove-Item -Recurse -Force node_modules\.vite -ErrorAction SilentlyContinue
   ```

2. **Rebuild:**
   ```bash
   npm run build:prod
   ```

## Alternative: Manual Cleanup

1. **Delete these folders/files manually:**
   - `dist/` folder (entire folder)
   - `tsconfig.tsbuildinfo` file
   - `node_modules/.vite/` folder (if it exists)

2. **Then rebuild:**
   ```bash
   npm run build:prod
   ```

## Why This Happens

Vite and TypeScript cache build artifacts to speed up subsequent builds. Sometimes these caches become stale and don't include your latest code changes. Clearing them forces a fresh build.

## Verify the Build

After rebuilding, check that:
1. The `dist/` folder is recreated
2. The `dist/js/SettingsPage-*.js` file exists and has a recent timestamp
3. Upload the new `dist/` folder contents to Hostinger

## If Still Not Working

1. **Check browser cache:**
   - Hard refresh: `Ctrl + Shift + R` (Windows) or `Cmd + Shift + R` (Mac)
   - Or clear browser cache completely

2. **Verify the source file:**
   - Open `src/pages/SettingsPage.tsx`
   - Confirm line 23 has: `{ id: 'intake-links' as const, icon: Link2, ...`

3. **Check TypeScript compilation:**
   ```bash
   tsc -b --force
   ```

4. **Full clean rebuild:**
   ```bash
   # Delete everything
   Remove-Item -Recurse -Force dist, node_modules\.vite, tsconfig.tsbuildinfo
   
   # Reinstall and rebuild
   npm install
   npm run build:prod
   ```

