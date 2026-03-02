# Intake Links - Quick Start Guide

**Time to Deploy:** 30 minutes

## 1. Database Migration (5 min)

Run the migration to create the `intake_tokens` table:

```bash
# Using psql
psql -U postgres -d flatmatching < 009_intake_tokens_table.sql

# Or copy-paste the SQL from 009_intake_tokens_table.sql into Supabase SQL editor
```

## 2. Deploy Edge Function (10 min)

### Option A: Using Supabase CLI
```bash
# Install CLI if not already installed
npm install -g supabase

# Login to Supabase
supabase login

# Deploy function
supabase functions deploy generate-intake-link --project-id your-project-id
```

### Option B: Using Supabase Dashboard
1. Go to Supabase Dashboard → Functions
2. Create new function: `generate-intake-link`
3. Copy contents from `supabase/functions/generate-intake-link/index.ts`
4. Deploy

## 3. Set Environment Variables (5 min)

In Supabase Dashboard → Settings → Edge Functions:

```
JWT_SECRET_KEY = your-jwt-secret-key (same as your auth JWT secret)
FRONTEND_URL = https://app.example.com (or http://localhost:3000 for dev)
```

## 4. Add Component to Admin Dashboard (5 min)

```tsx
// app/admin/agents/page.tsx
import { IntakeLinkGenerator } from '@/components/intake-link-generator'

export default function AgentsPage() {
  return (
    <div>
      <h1>Manage Agents</h1>
      
      {/* For each agent */}
      <IntakeLinkGenerator 
        agentId="agent-uuid"
        agentName="Agent Name"
      />
    </div>
  )
}
```

## 5. Create Intake Pages (5 min)

Create pages for form submission:

```tsx
// app/intake/flats/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { IntakeForm } from '@/components/intake-form'

export default function IntakeFlatPage() {
  const searchParams = useSearchParams()
  const token = searchParams.get('token')
  const [isValid, setIsValid] = useState(false)

  useEffect(() => {
    if (!token) return
    // TODO: Verify token before showing form
    setIsValid(true)
  }, [token])

  if (!isValid) return <div>Invalid or expired link</div>

  return <IntakeForm formType="flats" token={token} />
}
```

```tsx
// app/intake/tenants/page.tsx
// Similar to above, but with formType="tenants"
```

## 6. Test the Flow

### Generate a Link
1. Go to admin dashboard
2. Click "Generate Intake Link"
3. Select form type (flats or tenants)
4. Set expiry (7 days)
5. Click "Generate Link"
6. Copy the link

### Access the Link
1. Open the link in a new browser/incognito window
2. You should see the intake form
3. Fill and submit the form
4. Token should be marked as "used"

### Revoke a Link
1. In admin dashboard, click the trash icon
2. Confirm revocation
3. Link should no longer work

## Files Created

```
supabase/
  functions/
    generate-intake-link/
      index.ts          ← Edge Function
      deno.json         ← Deno config

web/
  lib/
    intake-links.ts    ← API client
  hooks/
    useIntakeLinks.ts  ← React Query hooks
  components/
    intake-link-generator.tsx  ← UI component

009_intake_tokens_table.sql    ← Database migration
INTAKE_LINKS_ARCHITECTURE.md   ← Full documentation
INTAKE_LINKS_QUICK_START.md    ← This file
```

## Troubleshooting

### Edge Function Not Found
- Check function is deployed: `supabase functions list`
- Check function name is exactly `generate-intake-link`
- Check SUPABASE_URL and SUPABASE_ANON_KEY are correct

### "Admin access required" Error
- Verify user has `role = 'admin'` in agents table
- Check auth header is being sent correctly

### "JWT_SECRET_KEY not configured"
- Set JWT_SECRET_KEY in Supabase Edge Function secrets
- Use same key as your auth JWT secret

### Token Not Appearing in Database
- Check RLS policies are correct
- Verify user is authenticated
- Check database migration ran successfully

### Link Not Working
- Verify token hasn't expired
- Check token status is 'active' (not 'revoked' or 'used')
- Verify FRONTEND_URL is set correctly

## Next Steps

1. ✅ Run database migration
2. ✅ Deploy Edge Function
3. ✅ Set environment variables
4. ✅ Add component to admin dashboard
5. ✅ Create intake pages
6. ✅ Test end-to-end
7. Monitor token usage in database
8. Set up email notifications (optional)
9. Create admin analytics dashboard (optional)

## API Reference

### Generate Link
```typescript
const response = await generateIntakeLink({
  agent_id: 'uuid',
  form: 'flats' | 'tenants',
  expiry_days: 7  // optional
})

// Returns:
// {
//   success: true,
//   link: 'https://app.example.com/intake/flats?token=...',
//   agent: { id, name, email },
//   form_type: 'flats',
//   expires_at: '2025-11-20T...',
//   expires_in_days: 7,
//   token_id: 'uuid'
// }
```

### Get Agent Tokens
```typescript
const tokens = await getAgentIntakeTokens('agent-uuid')

// Returns array of IntakeToken objects
```

### Revoke Token
```typescript
await revokeIntakeToken('token-id')
```

### Mark as Used
```typescript
await markIntakeTokenAsUsed('token-id', 'user@example.com')
```

## Security Checklist

- [ ] JWT_SECRET_KEY is set in Supabase
- [ ] FRONTEND_URL is set correctly
- [ ] Only admins can generate links
- [ ] Tokens expire after specified days
- [ ] Revoked tokens don't work
- [ ] Token usage is logged
- [ ] Intake pages validate tokens
- [ ] HTTPS is used in production

## Support

See `INTAKE_LINKS_ARCHITECTURE.md` for detailed documentation.
