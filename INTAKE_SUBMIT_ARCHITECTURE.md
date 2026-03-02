# Intake Submit Architecture - Form Submission & Processing

**Date:** 2025-11-13  
**Status:** ✅ Complete Implementation  
**Time to Implement:** 1-2 hours

## Overview

This architecture handles secure form submissions via intake links, validates data, stores in staging tables, processes into main tables, and triggers matching algorithms for tenant leads.

## Architecture Flow

```
Intake Page (External User)
    ↓
Validate Token + Form Data
    ↓
Call intake-submit Edge Function
    ↓
Verify JWT Token + Check Status
    ↓
Validate Form Data (Zod schemas)
    ↓
Insert into staging_intakes Table
    ↓
Call UPSERT Function (flat or tenant)
    ↓
Update Token Usage Count
    ↓
Trigger Matching Algorithm (if tenant)
    ↓
Assign to Specialist Agent
    ↓
Return Success + Matches
```

## Components

### 1. Supabase Edge Function
**File:** `supabase/functions/intake-submit/index.ts`

**Responsibilities:**
- Verify JWT token validity
- Check token hasn't been revoked
- Validate form data with Zod schemas
- Insert into staging table
- Call UPSERT functions
- Update token usage count
- Trigger matching algorithm
- Return results with matches

**Security:**
- ✅ JWT verification with secret key
- ✅ Token revocation check
- ✅ Form data validation
- ✅ Service role for database operations
- ✅ Error handling & logging

**Request:**
```typescript
{
  token: string              // JWT token from URL
  formData: {
    // Flat or Tenant data
  }
}
```

**Response:**
```typescript
{
  success: boolean
  staging_id: string         // Staging record ID
  record_id: string          // Flat or Tenant ID
  form_type: 'flats' | 'tenants'
  matches?: {
    count: number
    top_matches: Array<{
      flat_id: string
      match_score: number
      flat_no: string
      rent: number
      bhk_type: number
      location: string
    }>
  }
  message: string
}
```

### 2. Database Schema

#### staging_intakes Table
**File:** `010_staging_intakes_table.sql`

```sql
- id (UUID, PK)
- agent_id (UUID, FK) - Agent who will process
- form_type (TEXT) - 'flats' or 'tenants'
- data (JSONB) - Raw form data
- token_id (UUID, FK) - Reference to intake token
- received_at (TIMESTAMP) - When received
- status (TEXT) - 'pending', 'processed', 'failed'
- error_message (TEXT) - Error details if failed
- processed_at (TIMESTAMP) - When processed
- created_at (TIMESTAMP)
- updated_at (TIMESTAMP)
```

**Indexes:**
- agent_id (for agent queries)
- form_type (for form type filtering)
- token_id (for token lookup)
- status (for status filtering)
- created_at (for time-based queries)

**RLS Policies:**
- Admins can view all staging records
- Agents can view their own records
- Service role can insert/update

#### UPSERT Functions

**upsert_flat_from_staging(staging_id)**
- Extracts flat data from staging record
- Upserts into flats table
- Handles duplicates by flat_no + location
- Updates staging status to 'processed'

**upsert_tenant_from_staging(staging_id)**
- Extracts tenant data from staging record
- Upserts into tenants table
- Handles duplicates by phone
- Updates staging status to 'processed'

#### Matching Function

**find_matches_for_tenant(p_tenant_id)**
- Finds flats matching tenant preferences
- Calculates match score (0-100)
- Returns top 10 matches
- Scoring:
  - 30 points: BHK type match
  - 40 points: Budget match
  - 30 points: Location match

### 3. Validation Schemas

**Flats Schema:**
```typescript
{
  flat_no: string (1-20 chars)
  bhk_type: number (1-5)
  rent: number (positive, max 1M)
  sft: number (positive, max 10K)
  facing: enum (N, S, E, W, NE, NW, SE, SW)
  location: string (1-200 chars)
  amenities?: string[]
  floor?: number
  available_from?: datetime
  deposit?: number
  furnishing?: enum (Fully, Semi, Unfurnished)
  photos?: string[] (URLs)
}
```

**Tenants Schema:**
```typescript
{
  name: string (2-100 chars)
  phone: string (valid international format)
  email?: string (valid email)
  bhk_preference: number (1-5)
  budget_min: number (positive)
  budget_max: number (positive, >= budget_min)
  move_in_date?: datetime
  occupation?: string
  family_size?: number (positive)
  preferred_locations?: string[]
  preferences?: {
    pet_friendly?: boolean
    parking_required?: boolean
    furnishing_preference?: enum (Fully, Semi, Unfurnished, Any)
  }
}
```

### 4. Frontend API Client
**File:** `web/lib/intake-submit.ts`

**Functions:**
```typescript
submitFlatForm(token, formData)           // Submit flat
submitTenantForm(token, formData)         // Submit tenant
getAgentStagingIntakes(agentId)           // Get all staging
getStagingIntakesByStatus(agentId, status) // Filter by status
getStagingIntakesByFormType(agentId, form) // Filter by form type
findTenantMatches(tenantId)               // Get matches
validateFlatSubmission(data)              // Client-side validation
validateTenantSubmission(data)            // Client-side validation
```

### 5. React Query Hooks
**File:** `web/hooks/useIntakeSubmit.ts`

**Hooks:**
```typescript
useSubmitFlatForm()                       // Mutation for flat
useSubmitTenantForm()                     // Mutation for tenant
useAgentStagingIntakes(agentId)           // Query all staging
useStagingIntakesByStatus(agentId, status) // Query by status
useStagingIntakesByFormType(agentId, form) // Query by form type
useTenantMatches(tenantId)                // Query matches
useSubmissionStats(agentId)               // Get stats
```

**Features:**
- ✅ Auto cache invalidation
- ✅ Toast notifications
- ✅ Error handling
- ✅ Loading states
- ✅ 5-minute stale time

## Validation Flow

### Client-Side Validation
1. User fills form
2. Client validates with Zod schemas
3. Show validation errors
4. User corrects
5. Submit to Edge Function

### Server-Side Validation
1. Edge Function receives data
2. Zod validates again
3. Return validation errors if invalid
4. Proceed if valid

### Data Processing
1. Insert into staging_intakes
2. Call UPSERT function
3. Update token usage
4. Trigger matching (if tenant)
5. Return results

## Matching Algorithm

### Score Calculation
```
Total Score = BHK Match + Budget Match + Location Match

BHK Match (30 points):
  - Tenant BHK preference == Flat BHK type: 30 points
  - Otherwise: 0 points

Budget Match (40 points):
  - Flat rent between budget_min and budget_max: 40 points
  - Otherwise: 0 points

Location Match (30 points):
  - Flat location in tenant's preferred_locations: 30 points
  - No preferred_locations specified: 30 points
  - Otherwise: 0 points

Total: 0-100 points
```

### Agent Assignment
```
If best_match_score >= 80:
  - Find specialist agent for location
  - Assign tenant to specialist
  - Set priority to 'high'
Else:
  - Find agent with lowest workload
  - Assign tenant to agent
  - Set priority to 'normal'
```

## Implementation Steps

### Step 1: Database Setup (5 min)
```bash
# Run migration
psql -U postgres -d flatmatching < 010_staging_intakes_table.sql
```

### Step 2: Deploy Edge Function (10 min)
```bash
# Using Supabase CLI
supabase functions deploy intake-submit --project-id YOUR_PROJECT_ID
```

### Step 3: Update Environment Variables (5 min)
```
JWT_SECRET_KEY = your-jwt-secret (already set)
SUPABASE_SERVICE_ROLE_KEY = your-service-role-key (set in Supabase)
```

### Step 4: Add to Intake Pages (10 min)
```tsx
import { useSubmitFlatForm } from '@/hooks/useIntakeSubmit'
import { submitFlatForm } from '@/lib/intake-submit'

const handleSubmit = async (formData) => {
  const response = await submitFlatForm(token, formData)
  // Handle response
}
```

### Step 5: Test End-to-End (15 min)
- Generate intake link
- Access link
- Fill form
- Submit
- Verify in staging_intakes table
- Check matches for tenant

## Security Considerations

### ✅ What's Secured
- **Token Verification:** JWT verified before processing
- **Token Revocation:** Revoked tokens rejected
- **Data Validation:** Zod schemas validate all inputs
- **Service Role:** Database operations use service role
- **Error Handling:** Errors logged without exposing details
- **Staging Table:** Acts as buffer before main tables
- **RLS Policies:** Database access controlled

### ⚠️ Important Notes
- **Service Role Key:** Keep secure, never expose in frontend
- **Validation:** Always validate on both client and server
- **Error Messages:** Don't expose database errors to users
- **Rate Limiting:** Consider adding rate limits (optional)
- **Duplicate Prevention:** UPSERT prevents duplicates

## Testing

### Test Scenarios

**1. Valid Flat Submission**
```
Token: valid
Form: flat with all required fields
Expected: Success, record created, staging processed
```

**2. Valid Tenant Submission**
```
Token: valid
Form: tenant with all required fields
Expected: Success, record created, matches found, agent assigned
```

**3. Invalid Token**
```
Token: expired or revoked
Expected: Error 401, "Token invalid or expired"
```

**4. Validation Error**
```
Token: valid
Form: missing required field
Expected: Error 400, validation details
```

**5. Duplicate Flat**
```
Token: valid
Form: flat with same flat_no + location
Expected: Success, flat updated, staging processed
```

**6. Duplicate Tenant**
```
Token: valid
Form: tenant with same phone
Expected: Success, tenant updated, staging processed
```

**7. High-Quality Matches**
```
Token: valid
Form: tenant with exact preferences
Expected: Success, matches found, agent assigned (high priority)
```

**8. No Matches**
```
Token: valid
Form: tenant with no matching flats
Expected: Success, no matches, agent assigned (normal priority)
```

## Files Created

1. **supabase/functions/intake-submit/index.ts** - Edge Function (250 lines)
2. **supabase/functions/intake-submit/deno.json** - Deno config
3. **010_staging_intakes_table.sql** - Database migration (200 lines)
4. **web/lib/intake-submit.ts** - API client (150 lines)
5. **web/hooks/useIntakeSubmit.ts** - React Query hooks (150 lines)

## Environment Setup

### Required Environment Variables
```env
# Supabase (already set)
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key

# Edge Function (set in Supabase dashboard)
JWT_SECRET_KEY=your-jwt-secret
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

### Finding Service Role Key
1. Go to Supabase Dashboard
2. Settings → API
3. Copy "Service Role Secret" value
4. Use as SUPABASE_SERVICE_ROLE_KEY

## Deployment Checklist

- [ ] Run database migration (010_staging_intakes_table.sql)
- [ ] Deploy Edge Function (intake-submit)
- [ ] Set SUPABASE_SERVICE_ROLE_KEY in Supabase
- [ ] Add submission hooks to intake pages
- [ ] Test flat submission
- [ ] Test tenant submission
- [ ] Test matching algorithm
- [ ] Test error handling
- [ ] Monitor staging table
- [ ] Deploy to production

## Next Steps

1. Run database migration
2. Deploy Edge Function
3. Add submission handlers to intake pages
4. Test end-to-end flow
5. Monitor token usage and submissions
6. Gather user feedback
7. Optimize matching algorithm

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                    Intake Page                              │
│  - Validate token                                           │
│  - Display form                                             │
│  - Validate form data                                       │
│  - Submit via Edge Function                                 │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│         Supabase Edge Function (intake-submit)              │
│  1. Verify JWT token                                        │
│  2. Check token not revoked                                 │
│  3. Validate form data (Zod)                                │
│  4. Insert into staging_intakes                             │
│  5. Call UPSERT function                                    │
│  6. Update token usage                                      │
│  7. Trigger matching (if tenant)                            │
│  8. Return results                                          │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│              Database (PostgreSQL)                          │
│  staging_intakes → flats/tenants → matching → assignment    │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│         Admin Dashboard                                     │
│  - View submissions                                         │
│  - View matches                                             │
│  - Manage assignments                                       │
└─────────────────────────────────────────────────────────────┘
```

## Status

✅ **Architecture Complete**
✅ **All Files Created**
✅ **Documentation Complete**
✅ **Ready for Deployment**

**Estimated Deployment Time:** 30-45 minutes
**Estimated Testing Time:** 20-30 minutes
**Total Time to Production:** 1-2 hours
