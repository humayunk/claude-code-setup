### Step 7b: Deploy to Vercel (Deployed projects only)

For projects with deployment (not local-only), set up Vercel via CLI:

```bash
cd ~/Development/{{repo-name}}

# 1. Link project (auto-detects framework, connects GitHub)
vercel link --yes

# 2. Add all env vars from .env to all environments
# Read each var from .env and add to production, preview, development
for env in production preview development; do
  vercel env add DATABASE_URL $env --value "$DATABASE_URL" --yes
  vercel env add ANTHROPIC_API_KEY $env --value "$ANTHROPIC_API_KEY" --yes
  # ... repeat for all env vars in .env
done

# 3. First production deploy (nothing is live yet, so the QA gate has nothing to protect).
#    After this, production deploys go through /qa-gate and a merge to main.
vercel --prod
```

**Important notes:**
- Use `--yes` flag on `vercel env add` to skip interactive prompts
- Add to all three environments: production, preview, development
- For `preview` environment, `--yes` applies to all preview branches
- Source env values from the project's `.env` file
- Do NOT direct user to the Vercel dashboard — do everything via CLI
- After first deploy, subsequent pushes to main auto-deploy via GitHub integration

**Clerk env vars (if auth is included):**
```
NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY
CLERK_SECRET_KEY
NEXT_PUBLIC_CLERK_SIGN_IN_URL=/sign-in
NEXT_PUBLIC_CLERK_SIGN_UP_URL=/sign-up
```

**Next.js 16 note:** Use `proxy.ts` instead of `middleware.ts` for Clerk middleware. If both exist, the build will fail.
