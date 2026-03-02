# Making Edge Function Public - Step by Step Guide

## Problem
Getting `401: Missing authorization header` error when calling the Edge Function from public forms.

## Solution
Configure the Edge Function to allow anonymous/public access in Supabase Dashboard.

---

## Method 1: Configure in Supabase Dashboard (Recommended)

### Step 1: Go to Edge Functions
1. Open your Supabase Dashboard
2. Navigate to **Edge Functions** in the left sidebar
3. Find `submit-agent-form` in the list

### Step 2: Configure Function Settings
1. Click on `submit-agent-form` function
2. Look for **Settings** or **Configuration** tab
3. Find **"Verify JWT"** or **"Require Authentication"** option
4. **Disable** or **Turn OFF** JWT verification
5. Save the changes

### Step 3: Verify Configuration
The function should now accept requests without authentication.

---

## Method 2: Use Supabase CLI (Alternative)

If you have Supabase CLI configured:

```bash
# Update function configuration
supabase functions update submit-agent-form --no-verify-jwt
```

Or check the current configuration:
```bash
supabase functions list
```

---

## Method 3: Update Function Code (If Dashboard doesn't work)

If the dashboard doesn't have the option, we can modify the function to handle anonymous requests. However, this is less secure and not recommended.

---

## Verification

After configuring, test the function:

```bash
curl -X POST https://your-project.supabase.co/functions/v1/submit-agent-form \
  -H "Content-Type: application/json" \
  -H "apikey: your-anon-key" \
  -H "Authorization: Bearer your-anon-key" \
  -d '{
    "agent_id": "test-agent-id",
    "formType": "owner",
    "formData": {
      "flat_no": "A-101",
      "bhk_type": 2,
      "rent": 25000
    }
  }'
```

Should return `200 OK` instead of `401`.

---

## Important Notes

1. **Security**: Making a function public means anyone can call it. The function should still validate:
   - Agent ID exists
   - Required fields are present
   - Data format is correct

2. **Rate Limiting**: Consider adding rate limiting to prevent abuse

3. **Monitoring**: Monitor function logs for suspicious activity

---

## Current Function Security

The function already has these security measures:
- ✅ Validates agent_id exists
- ✅ Validates required fields
- ✅ Validates formType
- ✅ Uses service role key for database operations (bypasses RLS)
- ✅ Only inserts data, doesn't expose sensitive data

---

## If Still Not Working

1. **Check Environment Variables:**
   - Make sure `VITE_SUPABASE_ANON_KEY` is set in your `.env` file
   - Rebuild the app after adding it

2. **Check Function Logs:**
   - Go to Supabase Dashboard → Edge Functions → submit-agent-form → Logs
   - Look for error messages

3. **Test with curl:**
   - Use the curl command above to test directly
   - This helps isolate if it's a frontend or function issue

4. **Contact Support:**
   - If dashboard doesn't have the option, contact Supabase support
   - They can enable anonymous access for your function

