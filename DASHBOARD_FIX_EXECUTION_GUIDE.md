# 🔧 Dashboard Fix Execution Guide

**Issue:** Dashboard view missing and data not loading  
**Status:** ✅ Ready to Execute  

---

## 🚨 **Error You Encountered**
```
ERROR: 42601: syntax error at or near "REATE"
```
This was likely a copy-paste or encoding issue. Use the clean scripts below.

---

## 📋 **Step-by-Step Execution**

### **Step 1: Create Helper Functions**
```sql
-- Run in Supabase SQL Editor:
-- File: 012_create_helper_functions.sql
```
**Purpose:** Creates `current_agent_id()` and `is_admin()` functions needed for RLS policies.

### **Step 2: Create Dashboard View**
```sql
-- Run in Supabase SQL Editor:
-- File: 012_create_dashboard_view_simple.sql
```
**Purpose:** Creates the `vw_agent_dashboard` view with proper RLS policies.

### **Step 3: Verify Data Exists**
```sql
-- Run this quick check:
SELECT 'AGENTS' as table_name, COUNT(*) as count FROM agents
UNION ALL
SELECT 'FLATS', COUNT(*) FROM flats  
UNION ALL
SELECT 'TENANTS', COUNT(*) FROM tenants;
```

### **Step 4: Test Dashboard View**
```sql
-- Test the view:
SELECT * FROM vw_agent_dashboard WHERE agent_email = 'rajesh.kumar@gmail.com';
```

---

## 🧪 **Test API Endpoints**

After running the scripts, these should work:

### **Dashboard API:**
```
GET https://dnokmbhbrozqxizszxdc.supabase.co/rest/v1/vw_agent_dashboard?select=*
```

### **Flats API:**
```
GET https://dnokmbhbrozqxizszxdc.supabase.co/rest/v1/flats?select=*&order=created_at.desc
```

### **Tenants API:**
```
GET https://dnokmbhbrozqxizszxdc.supabase.co/rest/v1/tenants?select=*&order=created_at.desc
```

---

## 🔍 **Troubleshooting**

### **If you get "function not found" errors:**
- Make sure you ran **Step 1** (helper functions) first
- Check that functions exist: `\df public.current_agent_id`

### **If you get "permission denied" errors:**
- Make sure you're logged in as the authenticated user
- Check RLS policies: `\dp vw_agent_dashboard`

### **If data is still empty:**
- Run the seed data: `\i seeds.sql`
- Check agent_id matches JWT claims

---

## 📊 **Expected Results**

After successful execution, you should see:

```sql
-- Dashboard data for Rajesh Kumar
agent_id | agent_name    | agent_email            | total_flats | total_tenants
---------|---------------|------------------------|-------------|--------------
11111111 | Rajesh Kumar  | rajesh.kumar@gmail.com | 8           | 5
```

---

## ✅ **Success Checklist**

- [ ] Helper functions created without errors
- [ ] Dashboard view created successfully  
- [ ] RLS policies applied correctly
- [ ] Test queries return data
- [ ] API endpoints work in browser
- [ ] Dashboard shows data in UI

---

## 🆘 **If Issues Persist**

1. **Check browser console** for JavaScript errors
2. **Verify JWT token** contains `agent_id` and `role`
3. **Run debug query:** `SELECT * FROM public.debug_current_user();`
4. **Contact support** with error messages

The dashboard should now load data correctly! 🎉
