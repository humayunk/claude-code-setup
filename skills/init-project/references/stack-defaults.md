## Tech Stack Defaults

When the user doesn't specify a detailed stack, use these defaults:

### Web App (Next.js) — Local
- Next.js 16 (App Router, TypeScript, Turbopack)
- Tailwind CSS + shadcn/ui
- SQLite + Prisma (local-only) or Neon + Prisma (deployed)
- SWR for data fetching

### Web App (Next.js) — Deployed
- Same as above, plus:
- Vercel for hosting (free tier)
- Neon for database (free tier, via Vercel Marketplace)

### Universal App (Expo)
- Expo Router (SDK 52, file-based routing, web + iOS + Android)
- NativeWind v4 (Tailwind for React Native)
- Hono (lightweight API, Vercel serverless)
- TanStack Query (data fetching + offline caching)
- Prisma + Neon (database)
- Turborepo (monorepo: apps/mobile, apps/api, packages/db)
- Deployment: Vercel (API + web), EAS Build (mobile)

### Web App (Replit)
- Framework per user preference (Replit supports Next.js, React, etc.)
- Replit DB or external DB
- Replit hosting
