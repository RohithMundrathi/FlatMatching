# Fix Matching Algorithm - Deployment Guide

## Problem
The matching algorithm was failing with:
```
ERROR: 42703: column "available" does not exist
QUERY: SELECT * FROM flats WHERE agent_id = p_agent_id AND available = true
```

## Root Cause
The `flats` table does not have an `available` column in your schema. The matching function was trying to filter by this non-existent column.

## Solution
The `013_matching_algorithm.sql` file has been updated to remove the `available = true` filter.

### What Changed
**Before:**
```sql
FOR v_flat IN 
  SELECT * FROM flats 
  WHERE agent_id = p_agent_id AND available = true
LOOP
```

**After:**
```sql
FOR v_flat IN 
  SELECT * FROM flats 
  WHERE agent_id = p_agent_id
LOOP
```

## Deployment Steps

### Step 1: Open Supabase SQL Editor
1. Go to https://app.supabase.com
2. Select your project
3. Click "SQL Editor" in the left sidebar
4. Click "New Query"

### Step 2: Copy the Updated Function
Copy the entire `calculate_tenant_flat_matches` function from `013_matching_algorithm.sql` (lines 8-90)

### Step 3: Paste and Execute
1. Paste the function into the SQL editor
2. Click "Run" button
3. Wait for success message

### Step 4: Verify
Run this test query:
```sql
-- Test the matching function
SELECT * FROM calculate_tenant_flat_matches(
  '11111111-1111-1111-1111-111111111111'::uuid,  -- tenant_id (from seeds)
  '11111111-1111-1111-1111-111111111111'::uuid   -- agent_id (from seeds)
);
```

You should see results without errors.

## Alternative: Full Migration

If you want to deploy the entire matching algorithm from scratch:

1. Open `013_matching_algorithm.sql`
2. Copy the entire file contents
3. Paste into Supabase SQL Editor
4. Click "Run"

This will:
- Drop and recreate `calculate_tenant_flat_matches()` function
- Drop and recreate `generate_all_matches()` function
- Drop and recreate `vw_match_statistics` view

## Testing the Fix

### Test 1: Direct Function Call
```sql
SELECT * FROM calculate_tenant_flat_matches(
  '11111111-1111-1111-1111-111111111111'::uuid,
  '11111111-1111-1111-1111-111111111111'::uuid
);
```

### Test 2: Generate All Matches
```sql
SELECT * FROM generate_all_matches('11111111-1111-1111-1111-111111111111'::uuid);
```

### Test 3: View Match Statistics
```sql
SELECT * FROM vw_match_statistics 
WHERE agent_id = '11111111-1111-1111-1111-111111111111'::uuid;
```

## What This Means

The matching algorithm will now:
- ✅ Match tenants with ALL flats (not just available ones)
- ✅ Calculate compatibility scores for all flats
- ✅ Let the frontend decide which flats to display
- ✅ Work with your current schema

## Files Updated
- `D:\Flatmatching\013_matching_algorithm.sql` - Fixed function

## Status
✅ Code fix applied
⏳ Waiting for SQL deployment to Supabase

## Next Steps
1. Deploy the updated SQL to Supabase
2. Test using the queries above
3. Verify matching dashboard works
4. All done!
