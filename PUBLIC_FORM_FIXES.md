# Public Form Fixes - Summary

## Issues Fixed

### 1. ✅ 401 Error - Missing Authorization Header

**Problem:** Edge Function was returning 401 error because public forms weren't sending the required `apikey` header.

**Solution:** Added `VITE_SUPABASE_ANON_KEY` to the fetch request headers in both public forms.

**Files Changed:**
- `web-react/src/pages/PublicOwnerForm.tsx`
- `web-react/src/pages/PublicTenantForm.tsx`

**What to do:**
1. Make sure your `.env` file has `VITE_SUPABASE_ANON_KEY` set
2. Get your anon key from: Supabase Dashboard → Settings → API → `anon` `public` key
3. Rebuild the app: `npm run build:prod`

---

### 2. ✅ Furnishing Type Format Consistency

**Problem:** Tenant form was sending `fully`, `semi`, `unfurnished` but PropertiesPage sends `fully_furnished`, `semi_furnished`, `unfurnished`.

**Solution:** Updated Tenant form and LeadsPage to use the same format as PropertiesPage:
- `fully_furnished` (instead of `fully`)
- `semi_furnished` (instead of `semi`)
- `unfurnished` (unchanged)

**Files Changed:**
- `web-react/src/pages/PublicTenantForm.tsx` - Updated furnishing options
- `web-react/src/pages/LeadsPage.tsx` - Updated filter and form options

---

### 3. ✅ Edge Function Service Role Key Fix

**Problem:** Edge Function had duplicate service role key parameters.

**Solution:** Fixed the `createClient` call to use a single service role key.

**Files Changed:**
- `supabase/functions/submit-agent-form/index.ts`

**What to do:**
1. Redeploy the Edge Function:
   ```bash
   supabase functions deploy submit-agent-form
   ```

---

## Environment Variables Required

Make sure your `.env` file has:

```env
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_ANON_KEY=your-anon-key-here
```

**Where to find:**
- Supabase Dashboard → Settings → API
- Copy the `Project URL` and `anon` `public` key

---

## Testing Checklist

After deploying:

1. ✅ Test Owner Form:
   - Visit: `https://yourdomain.com/form/owner/{agent-id}`
   - Fill and submit
   - Should see success message (no 401 error)

2. ✅ Test Tenant Form:
   - Visit: `https://yourdomain.com/form/tenant/{agent-id}`
   - Fill and submit
   - Should see success message (no 401 error)

3. ✅ Verify Data in Database:
   - Check `flats` table - new property should have `submitted_via_public_form = true`
   - Check `tenants` table - new tenant should have `submitted_via_public_form = true`
   - Verify `furnishing_type` values are `fully_furnished`, `semi_furnished`, or `unfurnished`

4. ✅ Verify in Dashboard:
   - New properties appear in Properties page
   - New tenants appear in Leads page
   - Furnishing filters work correctly

---

## Deployment Steps

1. **Update Environment Variables:**
   ```bash
   # Make sure .env has VITE_SUPABASE_ANON_KEY
   ```

2. **Rebuild Frontend:**
   ```bash
   cd web-react
   npm run build:prod
   ```

3. **Redeploy Edge Function:**
   ```bash
   supabase functions deploy submit-agent-form
   ```

4. **Upload dist/ folder to Hostinger**

5. **Test the forms!**

---

## Notes

- The anon key is safe to expose in frontend code (it's public by design)
- The service role key should NEVER be exposed in frontend code
- Both forms now send consistent furnishing type values to match the database schema

