# Environment Variables Setup Guide

This guide will help you configure Supabase environment variables for the web-react application.

## 📋 Quick Setup

1. **Create `.env` file** in the `web-react` folder:
   ```bash
   cd web-react
   touch .env
   ```

2. **Add your Supabase credentials** to `.env`:
   ```env
   VITE_SUPABASE_URL=https://your-project-id.supabase.co
   VITE_SUPABASE_ANON_KEY=your-anon-key-here
   ```

3. **Restart the dev server** if it's running:
   ```bash
   npm run dev
   ```

## 🔑 Getting Supabase Credentials

### Step 1: Access Supabase Dashboard
- Go to [https://app.supabase.com](https://app.supabase.com)
- Sign in or create an account

### Step 2: Create or Select Project
- Create a new project or select an existing one
- Wait for the project to finish provisioning (takes ~2 minutes)

### Step 3: Get API Credentials
1. Click on **Settings** (gear icon) in the left sidebar
2. Click on **API** under Project Settings
3. You'll see two important values:

   **Project URL** (use for `VITE_SUPABASE_URL`):
   ```
   https://xxxxxxxxxxxxx.supabase.co
   ```

   **anon public key** (use for `VITE_SUPABASE_ANON_KEY`):
   ```
   eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlvdXJwcm9qZWN0aWQiLCJyb2xlIjoiYW5vbiIsImlhdCI6MTYzMDAwMDAwMCwiZXhwIjoxOTQ1NTc2MDAwfQ.xxxxxxxxxxxxx
   ```

### Step 4: Copy to `.env` File
```env
VITE_SUPABASE_URL=https://xxxxxxxxxxxxx.supabase.co
VITE_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlvdXJwcm9qZWN0aWQiLCJyb2xlIjoiYW5vbiIsImlhdCI6MTYzMDAwMDAwMCwiZXhwIjoxOTQ1NTc2MDAwfQ.xxxxxxxxxxxxx
```

## ✅ Verify Setup

After setting up your `.env` file:

1. **Start the dev server:**
   ```bash
   npm run dev
   ```

2. **Check the browser console** - you should NOT see any Supabase connection errors

3. **Try logging in** - if you see authentication errors, verify:
   - Your Supabase project has the database tables set up
   - Your user has an `agent_id` in user metadata
   - RLS (Row Level Security) policies are configured

## 🔒 Security Notes

- ✅ **DO**: Keep your `.env` file local and never commit it
- ✅ **DO**: Use the `anon` key (safe for client-side)
- ❌ **DON'T**: Commit `.env` to git (already in `.gitignore`)
- ❌ **DON'T**: Share your `.env` file publicly
- ❌ **DON'T**: Use the `service_role` key in frontend code

## 🌐 Environment Variable Priority

Vite loads environment variables in this order (later overrides earlier):

1. `.env` - Default for all environments
2. `.env.local` - Local overrides (gitignored)
3. `.env.[mode]` - Mode-specific (e.g., `.env.production`)
4. `.env.[mode].local` - Mode-specific local overrides

## 🚀 Production Deployment

For production builds, environment variables are **embedded at build time**.

### Option 1: Build with Environment Variables
```bash
VITE_SUPABASE_URL=https://your-project.supabase.co \
VITE_SUPABASE_ANON_KEY=your-key \
npm run build
```

### Option 2: Use `.env.production`
Create `.env.production`:
```env
VITE_SUPABASE_URL=https://your-project.supabase.co
VITE_SUPABASE_ANON_KEY=your-key
```

Then build:
```bash
npm run build
```

## 🐛 Troubleshooting

### Error: "Missing VITE_SUPABASE_URL or VITE_SUPABASE_ANON_KEY"
- ✅ Check that `.env` file exists in `web-react/` folder
- ✅ Verify variable names start with `VITE_` prefix
- ✅ Make sure there are no spaces around `=`
- ✅ Restart the dev server after creating `.env`

### Error: "Invalid Supabase URL"
- ✅ Ensure URL starts with `https://`
- ✅ Check for typos in the project ID
- ✅ Verify the URL ends with `.supabase.co`

### Connection Errors
- ✅ Check your internet connection
- ✅ Verify Supabase project is active (not paused)
- ✅ Check browser console for detailed error messages
- ✅ Verify RLS policies allow your user to access data

## 📚 Additional Resources

- [Supabase Documentation](https://supabase.com/docs)
- [Vite Environment Variables](https://vitejs.dev/guide/env-and-mode.html)
- [Supabase Auth Setup](https://supabase.com/docs/guides/auth)

---

**Need Help?** Check the main [README.md](./README.md) or open an issue.

