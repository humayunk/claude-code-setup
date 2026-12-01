### Step 4b: Scaffold Clerk Auth (Local projects only, if auth selected)

Skip this step if auth was not selected, or if this is a Replit project.

When Clerk auth is selected, scaffold the following files in the project. These templates are derived from the pattern used across my own shipped apps — minimal, production-ready, and consistent.

**1. `src/proxy.ts`** (Next.js 16; `src/middleware.ts` on earlier versions) — Route protection:
```typescript
import { clerkMiddleware, createRouteMatcher } from "@clerk/nextjs/server";

const isPublicRoute = createRouteMatcher([
  "/sign-in(.*)",
  "/sign-up(.*)",
]);

export default clerkMiddleware(async (auth, req) => {
  if (!isPublicRoute(req)) {
    await auth.protect();
  }
});

export const config = {
  matcher: [
    "/((?!_next|[^?]*\\.(?:html?|css|js(?!on)|jpe?g|webp|png|gif|svg|ttf|woff2?|ico|csv|docx?|xlsx?|zip|webmanifest)).*)",
    "/(api|trpc)(.*)",
  ],
};
```

If the project has additional public routes (landing page, marketing, etc.), add them to the `createRouteMatcher` array.

**2. `src/lib/auth.ts`** — Server-side userId helper:
```typescript
import { auth } from "@clerk/nextjs/server";

export async function getUserId(): Promise<string> {
  const { userId } = await auth();
  return userId || "default";
}
```

This is the single source of truth for getting the current user. Every API route calls `getUserId()` and filters/attaches userId to all queries. The `"default"` fallback supports the personal→product transition.

**3. `src/app/sign-in/[[...sign-in]]/page.tsx`** — Sign-in page:
```tsx
import { SignIn } from "@clerk/nextjs";

export default function SignInPage() {
  return (
    <div className="flex min-h-screen items-center justify-center">
      <SignIn />
    </div>
  );
}
```

**4. `src/app/sign-up/[[...sign-up]]/page.tsx`** — Sign-up page:
```tsx
import { SignUp } from "@clerk/nextjs";

export default function SignUpPage() {
  return (
    <div className="flex min-h-screen items-center justify-center">
      <SignUp />
    </div>
  );
}
```

**5. Update `src/app/layout.tsx`** — Wrap app in ClerkProvider:

Add `import { ClerkProvider } from "@clerk/nextjs";` and wrap the `<body>` children (or the top-level content) with `<ClerkProvider>`. If the project uses dark mode, add appearance config:

```tsx
<ClerkProvider
  appearance={{
    variables: { colorPrimary: "#a78bfa" },  // adjust to project's primary color
  }}
>
  {children}
</ClerkProvider>
```

For dark-themed projects, optionally add `@clerk/themes`:
```tsx
import { dark } from "@clerk/themes";
// ...
<ClerkProvider appearance={{ baseTheme: dark }}>
```

**6. Update `.env.example` and `.env`** — Add Clerk env vars:

`.env.example` (empty values for the template):
```
# Clerk Auth
NEXT_PUBLIC_CLERK_PUBLISHABLE_KEY=""
CLERK_SECRET_KEY=""
NEXT_PUBLIC_CLERK_SIGN_IN_URL="/sign-in"
NEXT_PUBLIC_CLERK_SIGN_UP_URL="/sign-up"
```

`.env`: fill in your Clerk development instance keys. Keep them in a password manager or a gitignored local file, never in this skill or any committed file.

**7. Add UserButton to sidebar/nav** — Show user avatar + sign-out:
```tsx
import { UserButton } from "@clerk/nextjs";
// In the sidebar or nav component:
<UserButton appearance={{ elements: { avatarBox: "w-8 h-8" } }} />
```

**8. Install Clerk package:**
Tell the user you need to install `@clerk/nextjs` and get confirmation before running:
```bash
npm install @clerk/nextjs
```

If dark theme is needed, also install `@clerk/themes`.

**API route pattern reminder:**
With Clerk scaffolded, all API routes should follow this pattern:
```typescript
import { getUserId } from "@/lib/auth";

export async function GET() {
  const userId = await getUserId();
  const items = await prisma.item.findMany({ where: { userId } });
  return NextResponse.json(items);
}

export async function POST(req: NextRequest) {
  const userId = await getUserId();
  const body = await req.json();
  const item = await prisma.item.create({ data: { userId, ...body } });
  return NextResponse.json(item, { status: 201 });
}
```
