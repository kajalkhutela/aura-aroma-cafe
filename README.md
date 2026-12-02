# Aura & Aroma Cafe

This is a static, responsive cafe website with a Vercel serverless configuration endpoint and Supabase-backed live menu, cafe details, offers, and private contact inbox.

## 1. Create the Supabase backend

1. Create a Supabase project.
2. In **SQL Editor**, run [`supabase/schema.sql`](./supabase/schema.sql). It creates the menu, cafe settings, offers, and contact-request tables, policies, realtime publication entries, and the initial cafe menu and Royal Combo offer.
3. In **Authentication → Users**, create the owner's sign-in user. Disable public sign-ups; the dashboard is for manually created cafe accounts only.
4. Give that user the cafe-admin role by running the following in SQL Editor after replacing the email:

   ```sql
   update auth.users
   set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
       || '{"role":"cafe_admin"}'::jsonb
   where email = 'owner@example.com';
   ```

   The role must be in `raw_app_meta_data` (app metadata), never user-editable metadata. If the owner is already signed in, sign out and back in after changing the role.
5. In **Project Settings → API**, copy the project URL and the public anon/publishable key. Do not use a `service_role` or secret key in this website.

## 2. Deploy to Vercel

1. Install Node.js LTS if it is not installed.
2. From this folder, install and authenticate the Vercel CLI:

   ```powershell
   npm install --global vercel
   vercel login
   vercel link
   ```

3. Add the two environment variables to the Vercel project. Use the Supabase project URL and public anon/publishable key from step 5:

   ```powershell
   vercel env add SUPABASE_URL production
   vercel env add SUPABASE_ANON_KEY production
   ```

   Vercel prompts for each value. The public key is safe to send to browsers because Supabase Row Level Security protects the data. Never add a Supabase service-role/secret key to Vercel frontend variables.
4. Deploy:

   ```powershell
   vercel --prod
   ```

5. Open the production URL and test the public menu, category filters, contact form, and WhatsApp link. Sign in through **Special Offers → Cafe owner dashboard** to edit the live menu/offer and read contact requests. Add a custom domain in the Vercel project settings if needed.

The project is static HTML plus [`api/config.js`](./api/config.js); the serverless endpoint supplies the public Supabase configuration at runtime. No local `.env` file or API secret is required.

## Local preview

For local development, add the same two variables for the Vercel `development` environment, then pull them into the ignored local env file:

```powershell
vercel env add SUPABASE_URL development
vercel env add SUPABASE_ANON_KEY development
vercel env pull .env.local
vercel dev
```

Opening the HTML directly with `file://` only shows the sample menu. Live data requires the Vercel API endpoint and a configured Supabase project.

## Cafe contact configuration

- The WhatsApp link is configured with the supplied `8295357959` number, using India's `+91` country code (`918295357959` in the WhatsApp URL). Confirm the country code and that this number can receive WhatsApp messages before publishing.
- Instagram is intentionally not linked because no official URL was provided.
- Contact-form requests are stored in the Supabase owner inbox; this setup does not send email or push notifications.
- The form has database-side input validation, but no CAPTCHA or abuse-rate limiting. Add bot protection before promoting it widely.

## Owner updates and data

- Edit prices, descriptions, categories, display order, images, and visibility in the owner dashboard. A blank price stays undisclosed on the public menu.
- Update the cafe address, opening hours, phone, WhatsApp number, and Instagram URL from the same dashboard.
- Edit the Royal Combo copy, prices, terms, active state, and optional expiry in the owner dashboard. The expiry appears only when configured.
- The website uses externally hosted Unsplash images as temporary editorial assets. Replace image URLs with cafe-owned, optimized images when available.
- Contact submissions are private to accounts with the `cafe_admin` app-metadata role. Review retention and delete messages from Supabase according to the cafe's privacy practices.
