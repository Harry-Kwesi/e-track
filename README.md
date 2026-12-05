# Daily Expenses: self-hosted with Supabase

One static page (`index.html`) plus a Supabase database. Sign in by email link; your entries sync across devices and only you can see them.

## Files
- `index.html`: the whole app (HTML, CSS, JS). Loads `supabase-js` from jsDelivr.
- `schema.sql`: table, row-level security policies and a monthly-totals view.

## 1. Create the database (about 5 min)
1. Create a project at supabase.com.
2. Open **SQL Editor → New query**, paste all of `schema.sql`, and click **Run**.
3. Open **Project Settings → API Keys** and copy:
   - the **Project URL** (`https://<something>.supabase.co`)
   - the **publishable key** (or the legacy **anon** key; either works)

   Never use the `service_role` / secret key in the page.

## 2. Add your keys to the page
Near the top of the script in `index.html`:

```js
const SUPABASE_URL = 'https://<something>.supabase.co';
const SUPABASE_KEY = '<publishable or anon key>';
```

The key is safe to ship in the browser. Row-level security in `schema.sql` means a signed-in user can only read or change their own rows, and signed-out visitors get nothing.

## 3. Deploy
**Netlify:** drag the `expense-tracker` folder onto app.netlify.com/drop, or connect a Git repo with publish directory `.` and no build command.

**Vercel:** `npx vercel` in this folder (framework: Other, no build command), or import the Git repo.

## 4. Allow the sign-in link to come back to your site
In Supabase go to **Authentication → URL Configuration**:
- **Site URL:** your live address, e.g. `https://my-expenses.netlify.app`
- **Redirect URLs:** add the same address. Add `http://localhost:8080` too if you test locally (`npx serve -l 8080 .`). Opening the file directly from your disk won't work for sign-in.

Then open the site, enter your email and click the link in the email.

## 5. Networks that block supabase.co
Some internet providers block `*.supabase.co`, which shows up as "Could not send: Failed to fetch". To work around it, the deployed page talks to Supabase through its own address: `vercel.json` forwards `/supabase/*` to the project, and `index.html` uses `location.origin + '/supabase'` everywhere except on localhost.

The link in the sign-in email still points at supabase.co, so on such a network it won't open. Two ways round it:

- **No setup:** after sending the link, the sign-in screen shows a "Paste the sign-in link" box. Copy the link from the email (or the address of the page that failed to load), paste it there, and the page signs you in through `/supabase`.
- **Change the email itself:** Supabase only lets you edit email templates once custom SMTP is set up (Authentication → Emails → Set up SMTP). Then, in both the **Magic Link** and **Confirm signup** templates, replace the link with:

```html
<a href="{{ .SiteURL }}?token_hash={{ .TokenHash }}&type=email">Sign in</a>
```

The page reads `token_hash` from the address and finishes sign-in itself. If you move the project, update the address in `vercel.json` as well as in `index.html`.

## Notes
- **Email sending:** Supabase's built-in email sender is rate-limited and meant for testing. It's fine for one person signing in occasionally. For heavier use, add your own SMTP under Authentication → SMTP settings.
- **Signing up:** by default anyone with your URL can create an account. They only ever see their own data, but if you want it to be just you, turn off **Allow new users to sign up** (Authentication → Sign In / Providers) after you've signed in once.
- **How the monthly reset works:** every expense is kept with its date. The page shows the current month and starts fresh on the 1st, and older months stay available under the month buttons at the bottom.
- **Without keys:** the page offers to run in browser-only mode (localStorage), which is handy for trying it out.
- **CSV export:** "Download CSV" exports every entry (date, time, item, amount).
- **Moving entries from the Claude version:** add a CSV export there, then import the CSV in Supabase (Table Editor → expenses → Insert → Import data from CSV), mapping `date → spent_on`, `item → item`, `amount → amount`. Add a `user_id` column to the CSV filled with your user id (Authentication → Users), because imports from the dashboard aren't signed in as you. `spent_at` can be left to its default.
