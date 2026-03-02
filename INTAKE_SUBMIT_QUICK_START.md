# Intake Submit - Quick Start Guide

**Time to Deploy:** 30 minutes

## 1. Database Migration (5 min)

Run the migration to create staging tables and UPSERT functions:

```bash
# Using psql
psql -U postgres -d flatmatching < 010_staging_intakes_table.sql

# Or copy-paste the SQL from 010_staging_intakes_table.sql into Supabase SQL editor
```

## 2. Deploy Edge Function (10 min)

### Option A: Using Supabase CLI
```bash
# Deploy function
supabase functions deploy intake-submit --project-id YOUR_PROJECT_ID
```

### Option B: Using Supabase Dashboard
1. Go to Supabase Dashboard → Functions
2. Create new function: `intake-submit`
3. Copy contents from `supabase/functions/intake-submit/index.ts`
4. Deploy

## 3. Set Environment Variables (5 min)

In Supabase Dashboard → Settings → Edge Functions:

```
SUPABASE_SERVICE_ROLE_KEY = your-service-role-key
```

**Finding Service Role Key:**
1. Go to Supabase Dashboard → Settings → API
2. Copy "Service Role Secret" value
3. Use as SUPABASE_SERVICE_ROLE_KEY

## 4. Add to Intake Pages (10 min)

### Flat Intake Page Example

```tsx
// app/intake/flats/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { useSubmitFlatForm, useValidateFlatSubmission } from '@/hooks/useIntakeSubmit'
import { FlatSubmissionData } from '@/lib/intake-submit'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import toast from 'react-hot-toast'

export default function IntakeFlatPage() {
  const searchParams = useSearchParams()
  const token = searchParams.get('token')
  const [isValid, setIsValid] = useState(false)
  const [formData, setFormData] = useState<Partial<FlatSubmissionData>>({})
  
  const submitMutation = useSubmitFlatForm()
  const validate = useValidateFlatSubmission()

  useEffect(() => {
    if (token) {
      setIsValid(true)
    }
  }, [token])

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()

    // Validate
    const validation = validate(formData)
    if (!validation.valid) {
      validation.errors?.forEach(err => toast.error(err))
      return
    }

    // Submit
    try {
      await submitMutation.mutateAsync({
        token: token!,
        formData: formData as FlatSubmissionData,
      })
      
      // Success
      setFormData({})
    } catch (error) {
      console.error('Submission error:', error)
    }
  }

  if (!isValid) {
    return <div>Invalid or expired link</div>
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <Input
        placeholder="Flat Number"
        value={formData.flat_no || ''}
        onChange={(e) => setFormData({ ...formData, flat_no: e.target.value })}
        required
      />
      
      <Input
        type="number"
        placeholder="BHK Type"
        value={formData.bhk_type || ''}
        onChange={(e) => setFormData({ ...formData, bhk_type: parseInt(e.target.value) })}
        required
      />
      
      <Input
        type="number"
        placeholder="Rent"
        value={formData.rent || ''}
        onChange={(e) => setFormData({ ...formData, rent: parseFloat(e.target.value) })}
        required
      />
      
      <Button type="submit" disabled={submitMutation.isPending}>
        {submitMutation.isPending ? 'Submitting...' : 'Submit Flat'}
      </Button>
    </form>
  )
}
```

### Tenant Intake Page Example

```tsx
// app/intake/tenants/page.tsx
'use client'

import { useSearchParams } from 'next/navigation'
import { useEffect, useState } from 'react'
import { useSubmitTenantForm, useValidateTenantSubmission } from '@/hooks/useIntakeSubmit'
import { TenantSubmissionData } from '@/lib/intake-submit'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import toast from 'react-hot-toast'

export default function IntakeTenantPage() {
  const searchParams = useSearchParams()
  const token = searchParams.get('token')
  const [isValid, setIsValid] = useState(false)
  const [formData, setFormData] = useState<Partial<TenantSubmissionData>>({})
  
  const submitMutation = useSubmitTenantForm()
  const validate = useValidateTenantSubmission()

  useEffect(() => {
    if (token) {
      setIsValid(true)
    }
  }, [token])

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()

    // Validate
    const validation = validate(formData)
    if (!validation.valid) {
      validation.errors?.forEach(err => toast.error(err))
      return
    }

    // Submit
    try {
      await submitMutation.mutateAsync({
        token: token!,
        formData: formData as TenantSubmissionData,
      })
      
      // Success
      setFormData({})
    } catch (error) {
      console.error('Submission error:', error)
    }
  }

  if (!isValid) {
    return <div>Invalid or expired link</div>
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <Input
        placeholder="Name"
        value={formData.name || ''}
        onChange={(e) => setFormData({ ...formData, name: e.target.value })}
        required
      />
      
      <Input
        type="tel"
        placeholder="Phone"
        value={formData.phone || ''}
        onChange={(e) => setFormData({ ...formData, phone: e.target.value })}
        required
      />
      
      <Input
        type="number"
        placeholder="BHK Preference"
        value={formData.bhk_preference || ''}
        onChange={(e) => setFormData({ ...formData, bhk_preference: parseInt(e.target.value) })}
        required
      />
      
      <Input
        type="number"
        placeholder="Min Budget"
        value={formData.budget_min || ''}
        onChange={(e) => setFormData({ ...formData, budget_min: parseFloat(e.target.value) })}
        required
      />
      
      <Input
        type="number"
        placeholder="Max Budget"
        value={formData.budget_max || ''}
        onChange={(e) => setFormData({ ...formData, budget_max: parseFloat(e.target.value) })}
        required
      />
      
      <Button type="submit" disabled={submitMutation.isPending}>
        {submitMutation.isPending ? 'Submitting...' : 'Submit Application'}
      </Button>
    </form>
  )
}
```

## 5. Test the Flow

### Generate a Link
1. Go to admin dashboard
2. Click "Generate Intake Link"
3. Select "Properties (Flats)"
4. Copy the link

### Submit a Flat
1. Open the link
2. Fill out the flat form
3. Click "Submit Flat"
4. Check database for staging record

### Check Submissions
```sql
-- View all submissions
SELECT * FROM staging_intakes;

-- View pending submissions
SELECT * FROM staging_intakes WHERE status = 'pending';

-- View processed submissions
SELECT * FROM staging_intakes WHERE status = 'processed';

-- View failed submissions
SELECT * FROM staging_intakes WHERE status = 'failed';
```

## 6. Monitor Submissions

### Using Admin Dashboard

```tsx
import { useSubmissionStats } from '@/hooks/useIntakeSubmit'

export function SubmissionStats({ agentId }: { agentId: string }) {
  const stats = useSubmissionStats(agentId)

  return (
    <div className="grid grid-cols-3 gap-4">
      <div>
        <p className="text-sm text-gray-600">Total Submissions</p>
        <p className="text-2xl font-bold">{stats.total}</p>
      </div>
      <div>
        <p className="text-sm text-gray-600">Pending</p>
        <p className="text-2xl font-bold">{stats.pending}</p>
      </div>
      <div>
        <p className="text-sm text-gray-600">Success Rate</p>
        <p className="text-2xl font-bold">{stats.successRate}%</p>
      </div>
    </div>
  )
}
```

## Files Created

```
supabase/
  functions/
    intake-submit/
      index.ts          ← Edge Function
      deno.json         ← Deno config

web/
  lib/
    intake-submit.ts   ← API client
  hooks/
    useIntakeSubmit.ts ← React Query hooks

010_staging_intakes_table.sql    ← Database migration
INTAKE_SUBMIT_ARCHITECTURE.md    ← Full documentation
INTAKE_SUBMIT_QUICK_START.md     ← This file
```

## Troubleshooting

### Edge Function Not Found
- Check function is deployed: `supabase functions list`
- Verify function name is `intake-submit`

### "Invalid or expired token"
- Verify token is valid and not expired
- Check token hasn't been revoked

### Validation Error
- Check all required fields are filled
- Verify data types (numbers, emails, etc.)

### Service Role Key Not Set
- Go to Supabase Dashboard → Settings → Edge Functions
- Add SUPABASE_SERVICE_ROLE_KEY secret

### Submissions Not Appearing
- Check staging_intakes table
- Check Edge Function logs
- Verify database migration ran

## Next Steps

1. ✅ Run database migration
2. ✅ Deploy Edge Function
3. ✅ Set environment variables
4. ✅ Add submission handlers to intake pages
5. ✅ Test end-to-end
6. ✅ Monitor submissions
7. Deploy to production

## API Reference

### Submit Flat
```typescript
const response = await submitFlatForm(token, {
  flat_no: '101',
  bhk_type: 2,
  rent: 50000,
  sft: 1200,
  facing: 'N',
  location: 'Downtown'
})
```

### Submit Tenant
```typescript
const response = await submitTenantForm(token, {
  name: 'John Doe',
  phone: '+919876543210',
  bhk_preference: 2,
  budget_min: 40000,
  budget_max: 60000
})
```

### Get Submissions
```typescript
const intakes = await getAgentStagingIntakes('agent-uuid')
```

### Get Matches
```typescript
const matches = await findTenantMatches('tenant-uuid')
```

## Security Checklist

- [ ] Service Role Key is set in Supabase
- [ ] JWT_SECRET_KEY is set correctly
- [ ] Tokens expire after specified days
- [ ] Revoked tokens don't work
- [ ] Form data is validated
- [ ] Staging table acts as buffer
- [ ] RLS policies are enforced

## Support

See `INTAKE_SUBMIT_ARCHITECTURE.md` for detailed documentation.
