# AGBSN GitHub Pages and Supabase setup

GitHub Pages hosts the public website. Supabase provides the online database,
private photo storage, and staff authentication.

## 1. Configure Supabase

1. Create a Supabase project.
2. Open the SQL Editor and run [`supabase_setup.sql`](./supabase_setup.sql).
3. In Authentication settings, disable public sign-ups. Create staff accounts
   by invitation; do not allow visitors to create staff accounts.
4. For each staff account, copy its user UUID from the Supabase dashboard and
   add it to the staff allowlist:

   ```sql
   insert into public.agbsn_staff (user_id)
   values ('STAFF_USER_UUID');
   ```

5. In [`agbsn-config.js`](./agbsn-config.js), set the project URL and the
   publishable/anon key from the Supabase project settings.

   ```js
   window.AGBSN_CONFIG = {
     url: "https://YOUR_PROJECT.supabase.co",
     anonKey: "YOUR_PUBLIC_ANON_KEY"
   };
   ```

   The anon key is public and is designed to appear in the website. Never put
   the Supabase `service_role` key, database password, or other secret in this
   file or in GitHub. The database policies in the SQL file must remain enabled.

## 2. Publish the site

Push the website files to a GitHub repository. In **Settings → Pages**, publish
from the branch and folder containing `index.html`. The home page redirects to
the Hindi registration page.

Open the published URL and check that the status says **ऑनलाइन बैकएंड तैयार**.
The public registration form can submit applications. The **आवेदन देखें**
screen requires an invited staff account that is also listed in
`public.agbsn_staff`.

## Important before real registrations

- The Supabase project must have the SQL policies applied before the public
  form is enabled. Anonymous visitors may submit applications, but only
  allowlisted staff can read them or access private participant photos.
- Add CAPTCHA/rate limiting and an appropriate privacy notice/consent process
  before announcing the public form. The registration includes contact,
  family, and birth details.
- Test the deployed form with dummy data first. Use Supabase backups and
  retention controls appropriate for the organization.

## Local demo

The SQLite demo remains available separately:

```sh
python3 agbsn_server.py
```

Then open `http://127.0.0.1:8765/`. Its database is local to this computer and
is ignored by Git.
