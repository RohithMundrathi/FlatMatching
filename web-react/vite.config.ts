/// <reference types="vitest" />
import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import path from 'path'

export default defineConfig({
  plugins: [react()],
  resolve: {
    alias: {
      '@': path.resolve(__dirname, './src'),
    },
  },
  server: {
    port: 3001,
  },
  build: {
    outDir: 'dist',
    assetsDir: 'assets',
    sourcemap: false,
    minify: 'esbuild',
    cssCodeSplit: true,
    cssMinify: true,
    rollupOptions: {
      output: {
        // Fine-grained chunks for parallel loading
        manualChunks: (id) => {
          if (id.includes('node_modules/react/') && !id.includes('react-dom')) {
            return 'react-core'
          }
          if (id.includes('react-dom')) {
            return 'react-dom'
          }
          if (id.includes('react-router')) {
            return 'router'
          }
          if (id.includes('@supabase')) {
            return 'supabase'
          }
          if (id.includes('lucide-react')) {
            return 'icons'
          }
          if (id.includes('react-hot-toast')) {
            return 'toast'
          }
          if (id.includes('clsx') || id.includes('tailwind-merge')) {
            return 'utils'
          }
          if (id.includes('node_modules')) {
            return 'vendor'
          }
        },
        chunkFileNames: 'js/[name]-[hash].js',
        entryFileNames: 'js/[name]-[hash].js',
        assetFileNames: (info) => {
          const ext = info.name?.split('.').pop() || ''
          if (/png|jpe?g|svg|gif|webp|ico/i.test(ext)) return 'img/[name]-[hash][extname]'
          if (/css/i.test(ext)) return 'css/[name]-[hash][extname]'
          return 'assets/[name]-[hash][extname]'
        },
      },
    },
    target: 'es2020',
    assetsInlineLimit: 2048,
    chunkSizeWarningLimit: 200,
  },
  optimizeDeps: {
    include: ['react', 'react-dom', 'react-router-dom'],
  },
  esbuild: {
    drop: ['console', 'debugger'],
    legalComments: 'none',
    treeShaking: true,
    minifyIdentifiers: true,
    minifySyntax: true,
    minifyWhitespace: true,
  },
  publicDir: 'public',
  // Vitest configuration
  test: {
    globals: true,
    environment: 'jsdom',
    setupFiles: './src/test/setup.ts',
    include: ['src/**/*.{test,spec}.{ts,tsx}'],
    coverage: {
      reporter: ['text', 'json', 'html'],
      exclude: ['node_modules/', 'src/test/'],
    },
  },
})
