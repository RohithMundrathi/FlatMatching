# Fix for calculate_matches Function Not Found Error

## Problem
You're getting a 404 error when attempting to call the matching function:
```
POST https://dnokmbhbrozqxizszxdc.supabase.co/rest/v1/rpc/calculate_matches

{
  "code": "PGRST202",
  "message": "Could not find the function public.calculate_matches(agent_id) in the schema cache"
}
```

## Root Cause
The function `calculate_matches` does not exist in your database. The frontend code in `web-react/src/lib/api.ts` was calling a non-existent function.

## Solution Applied
✅ **Fixed** - Updated `web-react/src/lib/api.ts` line 281

### What Changed
```typescript
// BEFORE (incorrect)
const { error } = await supabase.rpc('calculate_matches', { agent_id: agentId })

// AFTER (correct)
const { error } = await supabase.rpc('generate_all_matches')
```

## Why This Fix Works
1. **Correct Function Name**: `generate_all_matches` is the actual function defined in your database (see `003_fix_view_security.sql` line 378)
2. **No Parameters Needed**: The function uses `auth.uid()` internally to get the current agent ID automatically
3. **Security**: The function is marked as `SECURITY DEFINER` which means it runs with elevated privileges but still respects RLS policies

## Function Details
The `generate_all_matches()` function:
- Takes **no parameters** (uses `auth.uid()` internally)
- Generates matches for all tenants belonging to the current agent
- Deletes old matches and recalculates fresh ones
- Returns statistics: total matches, high/green matches, medium/yellow matches, etc.
- Only stores matches with score >= 70 (good matches)

## Where This Function is Called
The `calculateMatches()` API function is called from:
1. **PropertiesPage** - After creating or updating a flat (lines 578, 607)
2. **LeadsPage** - After creating or updating a tenant (lines 526, 554)

This ensures that whenever you add/update flats or tenants, the matching algorithm automatically recalculates matches.

## Alternative Functions Available
If you need different matching behavior:
- `generate_all_matches_v2()` - Enhanced version with more criteria (in `012_enhanced_matching_algorithm.sql`)
- `calculate_tenant_flat_matches(tenant_id)` - Calculate matches for a specific tenant
- `find_matches_for_tenant(tenant_id)` - Find matches for a newly added tenant

## Testing
1. Go to Properties page
2. Add or edit a flat
3. The matching should now work without errors
4. Check the Matching page to see the generated matches

## No Further Action Needed
The fix has been applied. No database migration required, just a code change.
