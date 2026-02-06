# Mini TaskHub

Mini TaskHub is a small but production‑minded task manager built with **Flutter**, **Riverpod**, **GoRouter**, and **Supabase**.  
You get email/password auth, per‑user tasks, realtime updates, and a clean dark UI inspired by DayTask.

---

## 1. Project setup (Flutter)

1. **Install Flutter (stable)**
   - Follow the official Flutter docs for your OS.
   - Confirm everything is OK:
     ```bash
     flutter doctor
     ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Create platform folders (only if missing)**
   If you don’t see `android/`, `ios/`, etc. in this folder, run:
   ```bash
   flutter create .
   flutter pub get
   ```

4. **Run the app with Supabase keys**
   The app reads Supabase config from `--dart-define` values so nothing is hard‑coded:
   ```bash
   flutter run \
     --dart-define=SUPABASE_URL=YOUR_SUPABASE_PROJECT_URL \
     --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
   ```

   Swap in the real values from your Supabase project (see the next section).

---

## 2. Supabase configuration

### 2.1 Create a project and grab keys

1. In the Supabase dashboard, create a new project.
2. Go to **Project Settings → API** and copy:
   - **Project URL** → use as `SUPABASE_URL`
   - **anon public** key → use as `SUPABASE_ANON_KEY`

These are the exact values you pass to `flutter run` via `--dart-define`.

### 2.2 Enable email/password auth

1. Open **Authentication → Providers**.
2. Enable the **Email** provider.
3. Configure whether email confirmation is required or optional (up to you).

### 2.3 Create the `tasks` table

1. Open **SQL Editor** in the Supabase dashboard.
2. Paste and run the SQL from the `supabase_schema.sql` file in this repo.
3. This script will:
   - Create `public.tasks`:
     - `id` (uuid, primary key)
     - `user_id` (uuid, references `auth.users.id`)
     - `title` (text)
     - `is_completed` (boolean)
     - `created_at` (timestamptz)
   - Turn on row‑level security (RLS).
   - Add policies so a user can only **read/write/delete their own tasks**.

### 2.4 Turn on Realtime for tasks

1. Go to **Database → Replication (Realtime)**.
2. Make sure Realtime is enabled for the `public` schema or at least for the `tasks` table.
3. The app listens to Postgres changes on `public.tasks` filtered by `user_id`, so inserts/updates/deletes are reflected automatically on the dashboard.

### 2.5 Sanity check

Run the app again with your `--dart-define` values.  
Sign up or log in, add a few tasks, and you should see:

- New tasks appear instantly in the list.
- Toggling / editing / deleting tasks updates Supabase and UI stays in sync.

---

## 3. Hot reload vs hot restart (in practice)

Flutter gives you two super‑powerful tools while you’re iterating on Mini TaskHub: **hot reload** and **hot restart**. They sound similar but behave very differently.

### 3.1 Hot reload

- **What it does**
  - Injects your latest code into the running Dart VM.
  - Rebuilds the widget tree while **keeping most in‑memory state**:
    - Riverpod providers (auth/task state)
    - Navigation stack
    - Local variables stored in widgets/controllers
- **When to use it**
  - Tweaking UI (padding, colors, typography, layout).
  - Small logic changes inside widgets or controllers.
- **How to trigger**
  - From IDE: the “hot reload” button (usually a lightning/⟳ icon).
  - From terminal: press `r` in the `flutter run` window.

### 3.2 Hot restart

- **What it does**
  - Completely restarts the Dart VM and reruns `main()`.
  - **Wipes all in‑memory state**, including:
    - Provider state (`AuthController`, `TaskController`, theme provider, etc.).
    - Navigation history.
    - Any singletons kept only in memory.
- **When to use it**
  - You changed initialization code (e.g. `main.dart`, provider defaults, dependency wiring).
  - The app feels “stuck” or hot reload didn’t pick up a structural change.
- **How to trigger**
  - From IDE: the “hot restart” button (⟲ icon).
  - From terminal: press `R` (capital R) in the `flutter run` window.

### 3.3 How this affects Mini TaskHub

- Supabase stores the auth session securely on device, not just in memory.
- After a **hot restart**, Riverpod state is recreated, but Supabase can still restore the logged‑in user from that persisted session.
- Task lists will be re‑loaded from Supabase on the next dashboard build, so the app comes back in a clean, consistent state.


