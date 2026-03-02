# 🔐 Supabase Key Security - Complete Guide

## TL;DR: Is Anon Key Safe?

**✅ YES - The anon key is DESIGNED to be public and is safe to expose in frontend code.**

**❌ NO - The service_role key should NEVER be exposed (this is the dangerous one).**

---

## 🔑 Two Types of Keys

### 1. **Anon Key** (Public - Safe to Expose) ✅

**What it is:**
- Public/anonymous key
- Designed to be used in frontend applications
- **Meant to be exposed** in client-side code

**Where you find it:**
- Supabase Dashboard → Settings → API → `anon` `public` key

**Security:**
- ✅ Protected by **RLS (Row Level Security)** policies
- ✅ Can only access data that RLS allows
- ✅ Cannot bypass database security
- ✅ Limited permissions

**Example:**
```javascript
// ✅ SAFE - This is how it's meant to be used
const supabase = createClient(url, anonKey) // In frontend code
```

---

### 2. **Service Role Key** (Private - NEVER Expose) ❌

**What it is:**
- Admin/backend key
- **Bypasses ALL RLS policies**
- Full database access
- **NEVER expose in frontend**

**Where you find it:**
- Supabase Dashboard → Settings → API → `service_role` `secret` key

**Security:**
- ❌ **Bypasses all security**
- ❌ Can read/write/delete ANY data
- ❌ Can modify database structure
- ❌ **If exposed = complete database compromise**

**Example:**
```javascript
// ❌ DANGEROUS - Never do this in frontend!
const supabase = createClient(url, serviceRoleKey) // NEVER!
```

---

## 🛡️ How RLS Protects Your Data

### What is RLS (Row Level Security)?

RLS is a PostgreSQL feature that **automatically filters data** based on policies you define.

### How It Works:

```
1. User makes request with anon key
   ↓
2. Supabase checks RLS policies
   ↓
3. Only returns data that policies allow
   ↓
4. User never sees unauthorized data
```

### Example RLS Policy:

```sql
-- Only agents can see their own properties
CREATE POLICY "Agents view own properties"
ON flats FOR SELECT
TO authenticated
USING (agent_id = current_agent_id());
```

**What this means:**
- Even with the anon key, users can ONLY see properties where `agent_id` matches their JWT
- They **cannot** see other agents' properties
- They **cannot** bypass this policy (even if they try)

---

## 🔒 Your Current Security Setup

### ✅ What's Protected:

1. **RLS Enabled on All Tables:**
   - `flats` - Agents only see their own properties
   - `tenants` - Agents only see their own tenants
   - `agents` - Agents only see their own profile
   - `match_results` - Filtered by ownership

2. **Edge Function Security:**
   - Validates `agent_id` exists before inserting
   - Uses service role key **server-side only** (never exposed)
   - Validates all input data

3. **Service Role Key:**
   - ✅ Only used in Edge Functions (server-side)
   - ✅ Stored as Supabase secret (not in code)
   - ✅ Never sent to frontend

### ⚠️ What to Watch:

1. **Rate Limiting:**
   - Consider adding rate limiting to prevent abuse
   - Supabase has built-in rate limits, but you can add more

2. **Input Validation:**
   - Always validate data in Edge Functions
   - Your function already does this ✅

3. **Monitoring:**
   - Monitor Edge Function logs for suspicious activity
   - Check for unusual patterns

---

## 🎯 Best Practices

### ✅ DO:

1. **Use anon key in frontend:**
   ```javascript
   // ✅ Correct
   const supabase = createClient(url, anonKey)
   ```

2. **Use service role key only server-side:**
   ```javascript
   // ✅ Correct - In Edge Function
   const supabase = createClient(url, serviceRoleKey)
   ```

3. **Enable RLS on all tables:**
   ```sql
   ALTER TABLE your_table ENABLE ROW LEVEL SECURITY;
   ```

4. **Create strict RLS policies:**
   ```sql
   -- ✅ Good policy
   CREATE POLICY "Users see own data"
   ON table FOR SELECT
   USING (user_id = auth.uid());
   ```

### ❌ DON'T:

1. **Never expose service role key:**
   ```javascript
   // ❌ NEVER do this
   const supabase = createClient(url, serviceRoleKey) // In frontend!
   ```

2. **Never disable RLS without policies:**
   ```sql
   -- ❌ Dangerous
   ALTER TABLE sensitive_data DISABLE ROW LEVEL SECURITY;
   ```

3. **Never trust client-side validation alone:**
   ```javascript
   // ❌ Not enough
   if (data.isValid) { // Client can bypass this!
     insert(data)
   }
   ```

---

## 🔍 How to Verify Your Security

### Test 1: Can users see other agents' data?

```javascript
// Try to query another agent's properties
const { data } = await supabase
  .from('flats')
  .select('*')
  .eq('agent_id', 'different-agent-id')

// Should return empty array (RLS blocks it)
console.log(data) // []
```

### Test 2: Can users insert data for other agents?

```javascript
// Try to insert with different agent_id
const { error } = await supabase
  .from('flats')
  .insert({ agent_id: 'different-agent-id', ... })

// Should fail (RLS blocks it)
console.log(error) // RLS policy violation
```

### Test 3: Is service role key exposed?

```bash
# Search your codebase
grep -r "service_role" web-react/src
grep -r "SERVICE_ROLE" web-react/src

# Should return nothing (or only in .env.example with placeholder)
```

---

## 📊 Security Comparison

| Key Type | Location | RLS Protection | Risk Level |
|----------|----------|----------------|------------|
| **Anon Key** | Frontend ✅ | Yes ✅ | **Low** 🟢 |
| **Service Role** | Backend Only ✅ | No (bypasses) | **High** 🔴 |

---

## 🚨 If Service Role Key is Exposed

**IMMEDIATE ACTIONS:**

1. **Rotate the key immediately:**
   - Supabase Dashboard → Settings → API
   - Click "Reset" on service_role key
   - Update all Edge Functions with new key

2. **Check logs:**
   - Review Edge Function logs
   - Check database access logs
   - Look for unauthorized access

3. **Review data:**
   - Check for unauthorized data changes
   - Verify RLS policies are still active

---

## ✅ Your Current Setup is Secure

**What you have:**
- ✅ Anon key in frontend (correct)
- ✅ Service role key only in Edge Functions (correct)
- ✅ RLS enabled on all tables (correct)
- ✅ Strict RLS policies (correct)
- ✅ Input validation in Edge Functions (correct)

**Conclusion:** Your setup follows Supabase security best practices! 🎉

---

## 📚 Additional Resources

- [Supabase RLS Documentation](https://supabase.com/docs/guides/auth/row-level-security)
- [Supabase Security Best Practices](https://supabase.com/docs/guides/platform/security)
- [Understanding Supabase Keys](https://supabase.com/docs/guides/api/api-keys)

---

## 💡 Key Takeaway

**The anon key is like a public API key - it's meant to be exposed, but it's protected by RLS policies. The service role key is like a master password - it should NEVER be exposed.**

Your current implementation is secure! ✅

