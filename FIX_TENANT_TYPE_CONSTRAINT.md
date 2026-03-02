# Fix for Tenant Type Constraint Violation

## Problem
You're getting this error when submitting a tenant form with "Bachelors" selected:
```
"message": "new row for relation \"tenants\" violates check constraint \"tenants_tenant_type_check\""
```

## Root Cause
The frontend sends `tenant_type` values in **lowercase** (`'bachelors'`, `'family'`), but the database has a CHECK constraint that expects **capitalized** values (`'Bachelors'`, `'Family'`).

## Solution
Run the migration file `024_fix_tenant_type_constraint.sql` to update the database constraint to accept lowercase values.

## Steps to Fix

### Option 1: Using Supabase Dashboard (Recommended)

1. Open your Supabase project dashboard: https://supabase.com/dashboard
2. Navigate to: **SQL Editor** (in the left sidebar)
3. Click **New query**
4. Copy and paste the entire contents of `024_fix_tenant_type_constraint.sql`
5. Click **Run** to execute the migration
6. You should see a success message: "tenant_type constraint successfully updated"

### Option 2: Using Supabase CLI

```powershell
# Navigate to your project directory
cd d:\Flatmatching

# Apply the migration directly
supabase db push
```

Note: If you haven't linked your local project yet, you'll need to:
```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
```

## What the Migration Does

1. **Drops the existing constraint** that expects capitalized values
2. **Adds a new constraint** that accepts lowercase values: `'family'`, `'bachelors'`, `'any'`
3. **Updates existing data** to use lowercase values (if any exists)
4. **Verifies** the constraint was created successfully

## Verification

After running the migration, test your form submission again:
1. Go to the public tenant form
2. Select "Bachelors" from the tenant type dropdown
3. Fill in the other required fields
4. Submit the form
5. It should now succeed without the constraint violation error

## Alternative Quick Fix (Not Recommended)

If you can't access the database right now, you could temporarily modify the frontend to send capitalized values, but this is **not recommended** because:
- It's inconsistent with the rest of your codebase
- The matching algorithm already expects lowercase values
- You'd need to update multiple files

## Files Involved

- **Migration**: `024_fix_tenant_type_constraint.sql`
- **Frontend sending lowercase**: 
  - `web-react/src/pages/PublicTenantForm.tsx` (line 122)
  - `web-react/src/pages/LeadsPage.tsx`
  - `mobile/src/screens/LeadFormScreen.tsx`
- **Matching algorithm** (already handles lowercase correctly):
  - `012_enhanced_matching_algorithm.sql` (lines 225, 228)
  - `015_fix_furnishing_column.sql`

## Next Time

In future migrations, make sure database constraints match the format sent by your frontend to avoid these mismatches.
