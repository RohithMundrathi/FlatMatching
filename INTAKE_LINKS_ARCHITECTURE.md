# Intake Links Architecture - Form Generation for Agents

**Date:** 2025-11-13  
**Status:** ✅ Complete Implementation  
**Time to Implement:** 1-2 hours

## Overview

This architecture enables admins to generate secure, time-limited intake links for agents. These links allow external users (property owners, tenants) to submit forms without requiring authentication.

## Architecture Flow

```
Admin Dashboard
    ↓
Generate Intake Link (IntakeLinkGenerator Component)
    ↓
Call Edge Function (generate-intake-link)
    ↓
Verify Admin Role + Generate JWT Token
    ↓
Store Token in intake_tokens Table
    ↓
Return Shareable Link
    ↓
External User Accesses Link
    ↓
Validate Token & Show Form
    ↓
Submit Data (Flats or Tenants)
    ↓
Mark Token as Used
```

## Components

### 1. Supabase Edge Function
**File:** `supabase/functions/generate-intake-link/index.ts`

**Responsibilities:**
- Verify admin authentication
- Validate request parameters
- Generate JWT token with expiry
- Store token in database for audit
- Return shareable link

**Security:**
- ✅ Requires admin role
- ✅ JWT signed with secret key
- ✅ Token expiry enforced
- ✅ Unique token ID for tracking
- ✅ Audit logging

**Request:**
```typescript
{
  agent_id: string      // UUID of agent
  form: 'flats' | 'tenants'  // Form type
  expiry_days?: number  // Days until expiry (default: 7)
}
```

**Response:**
```typescript
{
  success: boolean
  link: string          // Full shareable URL
  agent: {
    id: string
    name: string
    email: string
  }
  form_type: 'flats' | 'tenants'
  expires_at: string    // ISO timestamp
  expires_in_days: number
  token_id: string      // UUID for tracking
}
```

### 2. Database Schema
**File:** `009_intake_tokens_table.sql`

**Table: intake_tokens**
```sql
- id (UUID, PK)
- token_id (UUID, UNIQUE) - JWT token identifier
- agent_id (UUID, FK) - Target agent
- form_type (TEXT) - 'flats' or 'tenants'
- generated_by (UUID, FK) - Admin who created it
- expires_at (TIMESTAMP) - Expiry time
- status (TEXT) - 'active', 'used', 'revoked'
- created_at (TIMESTAMP)
- used_at (TIMESTAMP) - When token was used
- used_by_email (TEXT) - Email of person who used it
- updated_at (TIMESTAMP)
```

**Indexes:**
- agent_id (for agent queries)
- token_id (for token lookup)
- expires_at (for expiry checks)
- status (for filtering)
- generated_by (for audit)

**RLS Policies:**
- Admins can view all tokens
- Agents can view their own tokens
- Only admins can create/update/delete

### 3. Frontend API Client
**File:** `lib/intake-links.ts`

**Functions:**
```typescript
generateIntakeLink(request)        // Generate new link
getIntakeTokens()                  // Get all tokens (admin)
getAgentIntakeTokens(agentId)      // Get agent's tokens
getActiveIntakeTokens(agentId)     // Get active tokens only
revokeIntakeToken(tokenId)         // Revoke a token
markIntakeTokenAsUsed(tokenId)     // Mark as used
copyIntakeLinkToClipboard(link)    // Copy to clipboard
```

### 4. React Query Hooks
**File:** `hooks/useIntakeLinks.ts`

**Hooks:**
```typescript
useGenerateIntakeLink()            // Mutation for generating
useIntakeTokens()                  // Query all tokens
useAgentIntakeTokens(agentId)      // Query agent tokens
useActiveIntakeTokens(agentId)     // Query active tokens
useRevokeIntakeToken()             // Mutation for revoking
useMarkIntakeTokenAsUsed()         // Mutation for marking used
useCopyIntakeLinkToClipboard()     // Mutation for copying
```

**Features:**
- ✅ Automatic cache invalidation
- ✅ Toast notifications
- ✅ Error handling
- ✅ Loading states
- ✅ 5-minute stale time

### 5. UI Component
**File:** `components/intake-link-generator.tsx`

**Features:**
- Generate new intake links
- Select form type (flats/tenants)
- Set expiry duration
- View active links
- Copy link to clipboard
- Revoke links
- View link history
- Status badges (Active, Used, Revoked, Expired)

## Implementation Steps

### Step 1: Database Setup
```bash
# Run migration
psql -U postgres -d flatmatching < 009_intake_tokens_table.sql
```

### Step 2: Deploy Edge Function
```bash
# Using Supabase CLI
supabase functions deploy generate-intake-link

# Set environment variables in Supabase dashboard:
# - JWT_SECRET_KEY (same as your JWT secret)
# - FRONTEND_URL (your app URL, e.g., https://app.example.com)
```

### Step 3: Update Environment Variables
```env
# .env.local
NEXT_PUBLIC_SUPABASE_URL=your-url
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-key
```

### Step 4: Add Component to Admin Dashboard
```tsx
import { IntakeLinkGenerator } from '@/components/intake-link-generator'

export function AdminDashboard() {
  return (
    <div>
      <IntakeLinkGenerator 
        agentId="agent-uuid"
        agentName="Agent Name"
      />
    </div>
  )
}
```

## Security Considerations

### ✅ What's Secured
- **Admin-only generation:** Only users with admin role can generate links
- **JWT signing:** Tokens are cryptographically signed
- **Expiry enforcement:** Tokens expire after specified days
- **Audit trail:** All token generation logged
- **RLS policies:** Database access controlled by role
- **Token revocation:** Can revoke links at any time

### ⚠️ Frontend vs Backend
- **Frontend:** Role checks for UX (show/hide buttons)
- **Backend:** Edge Function validates admin role
- **Database:** RLS policies enforce access control
- **Intake page:** Must validate token before showing form

### 🔒 Best Practices
1. Use HTTPS only in production
2. Keep JWT_SECRET_KEY secure (use Supabase secrets)
3. Set reasonable expiry times (7-30 days)
4. Monitor token usage in audit logs
5. Revoke unused links after expiry
6. Validate tokens on intake page before showing form

## Integration with Intake Pages

### Intake Page Structure
```tsx
// app/intake/[form]/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { verifyIntakeToken } from '@/lib/intake-links'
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

    // Verify token before showing form
    verifyIntakeToken(token, params.form).then(valid => {
      setIsValid(valid)
      setLoading(false)
    })
  }, [token, params.form])

  if (loading) return <div>Loading...</div>
  if (!isValid) return <div>Invalid or expired link</div>

  return <IntakeForm formType={params.form} token={token} />
}
```

## Testing

### Test Scenarios

**1. Generate Link**
```typescript
const response = await generateIntakeLink({
  agent_id: 'agent-uuid',
  form: 'flats',
  expiry_days: 7
})
// Should return link with token
```

**2. Access Link**
```
https://app.example.com/intake/flats?token=eyJhbGc...
// Should show form if token valid
```

**3. Revoke Link**
```typescript
await revokeIntakeToken('token-id')
// Link should no longer work
```

**4. Expired Link**
```
// After expiry_days, link should not work
// Token status should be 'expired'
```

**5. Mark as Used**
```typescript
await markIntakeTokenAsUsed('token-id', 'user@example.com')
// Token status should be 'used'
```

## Files Created

1. **supabase/functions/generate-intake-link/index.ts** - Edge Function
2. **supabase/functions/generate-intake-link/deno.json** - Deno config
3. **009_intake_tokens_table.sql** - Database migration
4. **lib/intake-links.ts** - API client
5. **hooks/useIntakeLinks.ts** - React Query hooks
6. **components/intake-link-generator.tsx** - UI component

## Environment Setup

### Required Environment Variables
```env
# Supabase
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key

# Edge Function (set in Supabase dashboard)
JWT_SECRET_KEY=your-jwt-secret
FRONTEND_URL=https://app.example.com
```

## Deployment Checklist

- [ ] Run database migration (009_intake_tokens_table.sql)
- [ ] Deploy Edge Function (generate-intake-link)
- [ ] Set environment variables in Supabase
- [ ] Add IntakeLinkGenerator to admin dashboard
- [ ] Create intake pages (/intake/flats, /intake/tenants)
- [ ] Implement token verification on intake pages
- [ ] Test link generation
- [ ] Test link access
- [ ] Test link revocation
- [ ] Test expiry
- [ ] Monitor audit logs

## Next Steps

1. Run database migration
2. Deploy Edge Function
3. Add component to admin dashboard
4. Create intake pages
5. Test end-to-end flow
6. Monitor token usage

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    Admin Dashboard                          │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  IntakeLinkGenerator Component                       │  │
│  │  - Select agent                                      │  │
│  │  - Select form type (flats/tenants)                 │  │
│  │  - Set expiry days                                  │  │
│  │  - View active links                                │  │
│  │  - Copy/Revoke links                                │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
                           ↓
                    useGenerateIntakeLink()
                           ↓
┌─────────────────────────────────────────────────────────────┐
│              Supabase Edge Function                         │
│  generate-intake-link                                       │
│  1. Verify admin role                                       │
│  2. Validate inputs                                         │
│  3. Generate JWT token                                      │
│  4. Store in intake_tokens                                  │
│  5. Return shareable link                                   │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│              Database (intake_tokens)                       │
│  - token_id (unique)                                        │
│  - agent_id                                                 │
│  - form_type                                                │
│  - status (active/used/revoked)                             │
│  - expires_at                                               │
│  - audit trail                                              │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│         Shareable Link (External User)                      │
│  https://app.example.com/intake/flats?token=...            │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐  │
│  │  Intake Page                                         │  │
│  │  1. Extract token from URL                           │  │
│  │  2. Verify token validity                            │  │
│  │  3. Show form (flats or tenants)                     │  │
│  │  4. Submit data                                      │  │
│  │  5. Mark token as used                               │  │
│  └──────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Status

✅ **Complete Implementation**
- Edge Function created
- Database schema defined
- API client implemented
- React Query hooks created
- UI component built
- Documentation complete
- Ready for deployment

## Support

For issues or questions:
1. Check token status in intake_tokens table
2. Verify admin role in agents table
3. Check Edge Function logs in Supabase dashboard
4. Verify JWT_SECRET_KEY is set correctly
5. Check FRONTEND_URL is correct
