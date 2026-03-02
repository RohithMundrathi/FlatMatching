# Flatmatching - React Web Application

A modern React + Vite web application for tenant-property matching, converted from Next.js.

## 🚀 Features

- **Dashboard** - View tenant-property match statistics and compatibility scores
- **Properties** - Manage property listings with search and pagination
- **Leads** - Track tenant leads and preferences
- **Matching** - Smart matching engine for tenant-property pairing
- **Settings** - User profile and application preferences

## 🛠️ Tech Stack

- **React 18** - UI Framework
- **Vite** - Build tool and dev server
- **TypeScript** - Type safety
- **React Router DOM** - Client-side routing
- **TanStack Query** - Data fetching and caching
- **Supabase** - Backend and authentication
- **Tailwind CSS** - Styling
- **Radix UI** - Accessible UI components
- **Lucide React** - Icons

## 📋 Prerequisites

- Node.js 18+ 
- npm or yarn
- Supabase account with database setup

## 🔧 Installation

1. **Clone and navigate to the project:**
```bash
cd web-react
```

2. **Install dependencies:**
```bash
npm install
```

3. **Create environment file:**
   
   **Quick Setup:**
   ```bash
   # Copy the template file
   cp ENV_TEMPLATE.txt .env
   
   # Then edit .env and add your Supabase credentials
   ```
   
   Or manually create a `.env` file in the `web-react` directory:
   ```env
   VITE_SUPABASE_URL=https://your-project-id.supabase.co
   VITE_SUPABASE_ANON_KEY=your-supabase-anon-key-here
   ```
   
   **How to get your Supabase credentials:**
   1. Go to your [Supabase Dashboard](https://app.supabase.com)
   2. Select your project (or create a new one)
   3. Go to **Settings** → **API**
   4. Copy the **Project URL** → Use as `VITE_SUPABASE_URL`
   5. Copy the **anon/public key** → Use as `VITE_SUPABASE_ANON_KEY`
   
   **Example `.env` file:**
   ```env
   VITE_SUPABASE_URL=https://abcdefghijklmnop.supabase.co
   VITE_SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImFiY2RlZmdoaWprbG1ub3AiLCJyb2xlIjoiYW5vbiIsImlhdCI6MTYzMDAwMDAwMCwiZXhwIjoxOTQ1NTc2MDAwfQ.example
   ```
   
   📖 **Detailed Setup Guide:** See [ENV_SETUP.md](./ENV_SETUP.md) for complete instructions.
   
   ⚠️ **Important:** Never commit your `.env` file to git. It's already in `.gitignore`.

4. **Start development server:**
```bash
npm run dev
```

5. **Open in browser:**
```
http://localhost:3001
```

## 🏗️ Building for Production

```bash
npm run build
```

This creates a `dist/` folder with static files ready for deployment.

## 🌐 Deploying to Hostinger Web Hosting

This React app can be deployed to Hostinger shared web hosting as static files.

### Quick Deployment Steps

1. **Set up environment variables:**
   ```bash
   # Create .env.production file
   VITE_SUPABASE_URL=https://your-project-id.supabase.co
   VITE_SUPABASE_ANON_KEY=your-anon-key-here
   ```

2. **Build for production:**
   ```bash
   npm run build:prod
   # or
   npm run build
   ```

3. **Upload to Hostinger:**
   - Upload all contents of `dist/` folder to `public_html`
   - Make sure `.htaccess` is included (already created in `dist/`)

### 📖 Complete Deployment Guide

For detailed step-by-step instructions, see **[HOSTINGER_DEPLOYMENT.md](./HOSTINGER_DEPLOYMENT.md)**

The guide includes:
- ✅ Complete setup instructions
- ✅ Environment variable configuration
- ✅ File upload methods (File Manager & FTP)
- ✅ Troubleshooting common issues
- ✅ Performance optimization tips
- ✅ Post-deployment verification checklist

## 📁 Project Structure

```
web-react/
├── public/              # Static assets
├── src/
│   ├── components/      # Reusable components
│   │   ├── ui/          # UI primitives (Button, Card, etc.)
│   │   ├── Header.tsx
│   │   ├── Sidebar.tsx
│   │   └── ...
│   ├── contexts/        # React contexts
│   │   └── auth-context.tsx
│   ├── lib/             # Utilities and API
│   │   ├── api.ts
│   │   ├── supabase.ts
│   │   └── utils.ts
│   ├── pages/           # Page components
│   │   ├── DashboardPage.tsx
│   │   ├── LoginPage.tsx
│   │   └── ...
│   ├── App.tsx          # Main app with routing
│   ├── main.tsx         # Entry point
│   └── index.css        # Global styles
├── index.html
├── package.json
├── tailwind.config.js
├── tsconfig.json
└── vite.config.ts
```

## 🔐 Authentication

The app uses Supabase authentication. Users must have an `agent_id` in their user metadata to access the dashboard.

## 🎨 Customization

### Colors
Edit `src/index.css` to modify CSS variables:
```css
:root {
  --primary: 250 84% 35%;
  --background: 0 0% 97%;
  /* ... */
}
```

### Components
UI components are in `src/components/ui/` and follow shadcn/ui patterns.

## 📝 Scripts

| Command | Description |
|---------|-------------|
| `npm run dev` | Start development server |
| `npm run build` | Build for production |
| `npm run preview` | Preview production build |
| `npm run lint` | Run ESLint |

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## 📄 License

This project is private and proprietary.

---

**Deployed with ❤️ using Vite + React**

