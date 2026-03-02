# Intake Links Implementation Checklist

## Pre-Deployment

- [ ] Review `INTAKE_LINKS_ARCHITECTURE.md` for full understanding
- [ ] Review `INTAKE_LINKS_QUICK_START.md` for deployment steps
- [ ] Ensure you have Supabase CLI installed: `npm install -g supabase`
- [ ] Have your Supabase project ID ready
- [ ] Have your JWT secret key available

## Phase 1: Database Setup (5 minutes)

- [ ] Open Supabase SQL Editor
- [ ] Copy contents of `009_intake_tokens_table.sql`
- [ ] Run the migration
- [ ] Verify `intake_tokens` table is created
- [ ] Verify RLS policies are applied
- [ ] Verify indexes are created

**Verification:**
```sql
-- Check table exists
SELECT * FROM intake_tokens LIMIT 0;

-- Check indexes
SELECT * FROM pg_indexes WHERE tablename = 'intake_tokens';

-- Check RLS is enabled
SELECT relname, relrowsecurity FROM pg_class WHERE relname = 'intake_tokens';
```

## Phase 2: Edge Function Deployment (10 minutes)

### Option A: Using Supabase CLI

- [ ] Login to Supabase: `supabase login`
- [ ] Deploy function: `supabase functions deploy generate-intake-link --project-id YOUR_PROJECT_ID`
- [ ] Verify deployment: `supabase functions list --project-id YOUR_PROJECT_ID`

### Option B: Using Supabase Dashboard

- [ ] Go to Supabase Dashboard → Functions
- [ ] Click "Create a new function"
- [ ] Name: `generate-intake-link`
- [ ] Copy contents from `supabase/functions/generate-intake-link/index.ts`
- [ ] Deploy

**Verification:**
```bash
# Test function
curl -X POST https://YOUR_PROJECT.supabase.co/functions/v1/generate-intake-link \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"agent_id":"test","form":"flats"}'
```

## Phase 3: Environment Variables (5 minutes)

- [ ] Go to Supabase Dashboard → Settings → Edge Functions
- [ ] Add secret: `JWT_SECRET_KEY` = (your JWT secret from auth settings)
- [ ] Add secret: `FRONTEND_URL` = `https://app.example.com` (or `http://localhost:3000` for dev)
- [ ] Verify secrets are set

**Finding JWT Secret:**
1. Go to Supabase Dashboard → Settings → API
2. Copy the "JWT Secret" value
3. Use this as JWT_SECRET_KEY

## Phase 4: Frontend Integration (10 minutes)

- [ ] Verify `web/lib/intake-links.ts` exists
- [ ] Verify `web/hooks/useIntakeLinks.ts` exists
- [ ] Verify `web/components/intake-link-generator.tsx` exists
- [ ] Import IntakeLinkGenerator in admin dashboard
- [ ] Add component to admin page:
  ```tsx
  <IntakeLinkGenerator 
    agentId="agent-uuid"
    agentName="Agent Name"
  />
  ```
- [ ] Test component renders without errors

## Phase 5: Create Intake Pages (10 minutes)

- [ ] Create `app/intake/flats/page.tsx`
- [ ] Create `app/intake/tenants/page.tsx`
- [ ] Add token validation logic
- [ ] Add form components
- [ ] Test pages load with valid token
- [ ] Test pages reject invalid token

**Example structure:**
```tsx
// app/intake/[form]/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { IntakeForm } from '@/components/intake-form'

export default function IntakePage({ params }: { params: { form: string } }) {
  const searchParams = useSearchParams()
  const token = searchParams.get('token')
  const [isValid, setIsValid] = useState(false)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    if (!token) {
      setLoading(false)
      return
    }
    // TODO: Verify token
    setIsValid(true)
    setLoading(false)
  }, [token])

  if (loading) return <div>Loading...</div>
  if (!isValid) return <div>Invalid or expired link</div>

  return <IntakeForm formType={params.form} token={token} />
}
```

## Phase 6: Testing (15 minutes)

### Test 1: Generate Link
- [ ] Go to admin dashboard
- [ ] Click "Generate Intake Link"
- [ ] Select form type: "Properties (Flats)"
- [ ] Set expiry: 7 days
- [ ] Click "Generate Link"
- [ ] Verify link is generated
- [ ] Verify link appears in active links list
- [ ] Check database: `SELECT * FROM intake_tokens WHERE status = 'active'`

### Test 2: Copy Link
- [ ] Click copy button on active link
- [ ] Verify toast notification "Link copied to clipboard"
- [ ] Paste link and verify it's correct format

### Test 3: Access Link
- [ ] Open generated link in new browser/incognito
- [ ] Verify intake form loads
- [ ] Verify form is for correct type (flats or tenants)

### Test 4: Revoke Link
- [ ] Go back to admin dashboard
- [ ] Click trash icon on active link
- [ ] Confirm revocation
- [ ] Verify link status changes to "Revoked"
- [ ] Try to access revoked link
- [ ] Verify link no longer works

### Test 5: Expiry
- [ ] Generate link with 1 day expiry
- [ ] Wait for expiry (or manually update in database)
- [ ] Try to access expired link
- [ ] Verify link no longer works

### Test 6: Multiple Forms
- [ ] Generate link for "Leads (Tenants)"
- [ ] Verify different form type loads
- [ ] Verify data goes to correct table

### Test 7: Error Handling
- [ ] Test with invalid token
- [ ] Test with expired token
- [ ] Test with revoked token
- [ ] Verify appropriate error messages

### Test 8: Audit Trail
- [ ] Generate multiple links
- [ ] Check `intake_tokens` table
- [ ] Verify all fields are populated:
  - token_id
  - agent_id
  - form_type
  - generated_by
  - expires_at
  - status
  - created_at

## Phase 7: Security Verification (10 minutes)

- [ ] Verify only admins can generate links
  - [ ] Login as non-admin user
  - [ ] Verify "Generate Intake Link" button is hidden or disabled
  - [ ] Try to call API directly
  - [ ] Verify error: "Admin access required"

- [ ] Verify JWT tokens are signed
  - [ ] Decode token (use jwt.io)
  - [ ] Verify signature is valid
  - [ ] Verify payload contains agent_id and form

- [ ] Verify tokens expire
  - [ ] Generate link with 1 day expiry
  - [ ] Check expires_at in database
  - [ ] Verify expiry time is correct

- [ ] Verify RLS policies
  - [ ] Login as agent
  - [ ] Verify can only see own tokens
  - [ ] Login as admin
  - [ ] Verify can see all tokens

## Phase 8: Production Deployment (5 minutes)

- [ ] Update FRONTEND_URL to production domain
- [ ] Verify all environment variables are set
- [ ] Run database migration on production
- [ ] Deploy Edge Function to production
- [ ] Test end-to-end on production
- [ ] Monitor logs for errors

## Phase 9: Monitoring & Maintenance

- [ ] Set up database monitoring
  - [ ] Monitor intake_tokens table size
  - [ ] Monitor token generation rate
  - [ ] Monitor failed validations

- [ ] Set up alerts
  - [ ] Alert on Edge Function errors
  - [ ] Alert on high token generation rate
  - [ ] Alert on expired tokens

- [ ] Regular maintenance
  - [ ] Clean up expired tokens (optional)
  - [ ] Review audit trail
  - [ ] Monitor token usage patterns

## Troubleshooting Guide

### Edge Function Not Found
```
Error: "Function not found"
Solution:
1. Verify function is deployed: supabase functions list
2. Verify function name is exactly "generate-intake-link"
3. Check SUPABASE_URL and SUPABASE_ANON_KEY
```

### Admin Access Required
```
Error: "Admin access required"
Solution:
1. Check user.role in agents table
2. Verify role = 'admin'
3. Check auth header is being sent
```

### JWT_SECRET_KEY Not Configured
```
Error: "JWT_SECRET_KEY not configured"
Solution:
1. Go to Supabase Dashboard → Settings → Edge Functions
2. Add secret: JWT_SECRET_KEY
3. Use same value as auth JWT secret
```

### Token Not Appearing in Database
```
Error: No tokens in intake_tokens table
Solution:
1. Check RLS policies are correct
2. Verify user is authenticated
3. Check database migration ran successfully
4. Check Edge Function logs for errors
```

### Link Not Working
```
Error: "Invalid or expired link"
Solution:
1. Verify token hasn't expired
2. Check token status is 'active'
3. Verify FRONTEND_URL is correct
4. Check token format in URL
```

## Files to Verify

- [ ] `supabase/functions/generate-intake-link/index.ts` - Edge Function
- [ ] `supabase/functions/generate-intake-link/deno.json` - Deno config
- [ ] `009_intake_tokens_table.sql` - Database migration
- [ ] `web/lib/intake-links.ts` - API client
- [ ] `web/hooks/useIntakeLinks.ts` - React Query hooks
- [ ] `web/components/intake-link-generator.tsx` - UI component
- [ ] `app/intake/flats/page.tsx` - Flats intake page
- [ ] `app/intake/tenants/page.tsx` - Tenants intake page

## Documentation to Review

- [ ] `INTAKE_LINKS_ARCHITECTURE.md` - Full architecture
- [ ] `INTAKE_LINKS_QUICK_START.md` - Quick start guide
- [ ] `INTAKE_LINKS_IMPLEMENTATION_CHECKLIST.md` - This file

## Sign-Off

- [ ] All tests passed
- [ ] Security verified
- [ ] Documentation reviewed
- [ ] Ready for production
- [ ] Monitoring set up

**Deployment Date:** _______________
**Deployed By:** _______________
**Notes:** _______________

## Next Steps

1. Monitor token usage for first week
2. Gather user feedback
3. Optimize based on usage patterns
4. Consider additional features:
   - Email notifications when link is used
   - Admin dashboard with token analytics
   - Bulk link generation
   - Link templates
   - Custom branding for intake pages
