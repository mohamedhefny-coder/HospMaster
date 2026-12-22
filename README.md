# HospMaster

HospMaster is a Flutter/Dart starter application for managing hospitals,
outpatient clinics, appointments, patient records, and waiting lists.

## Included MVP features

- Arabic RTL and English user interface.
- Responsive layout for mobile and web.
- Local role switching: administrator, receptionist, doctor, and patient.
- Operational overview with appointments, waiting patients, beds, and doctors.
- Live local waiting-list management with a "call next" action.
- Appointment scheduling that adds the patient to the waiting list.
- Searchable local patient records.

The dashboard's sample appointments and queue are demonstration data. Clinical
records in connected services are stored in Supabase; configure access and
security policies before using real patient data.

## Supported targets

The project is generated for Android, iOS, and web.

## Running locally

```bash
flutter pub get
flutter run
```

### Surgery department with Supabase

The imported surgery department reads its waiting list from the authorized
Supabase project. Do not store the project URL or public key in source files.
Pass them when running the application:

```bash
flutter run \
  --dart-define=HOSPMASTER_SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=HOSPMASTER_SUPABASE_PUBLISHABLE_KEY=your-publishable-key
```

Alternatively, copy `supabase.env.example.json` to `supabase.env.json` (ignored
by Git), fill in the values, and run
`flutter run --dart-define-from-file=supabase.env.json` or use the
"HospMaster (Supabase)" VS Code launch configuration. Only use the publishable
(anon) key; never put a `sb_secret_`/service_role key in the app.

#### Offline patient entry

Authenticated patient and waiting-list records, follow-up visits, scans,
department schedules, uploaded attachments, custom field options, and the
pediatrics/specialty clinic forms are stored in an AES-256 encrypted local
Hive database and queued for Supabase when a connection returns. A banner at
the top of the app shows when changes are waiting or could not be synchronized.
The app also caches the signed-in user's service access and workspace so they
can reopen approved services offline for up to seven days after the last
successful access refresh.

Sign in and open the relevant service once while online before relying on
offline entry. On the web, use HTTPS and the same browser profile/origin; the
offline database is local to that browser and does not appear on another
device until synchronization succeeds. Keep devices protected with a screen
lock. Guest-mode data and the dashboard's sample appointments/queue are
demonstration data and are not synchronized.

To enable cloud synchronization for pediatric and specialty clinic patient
forms, run
[`20261209_clinic_patients.sql`](supabase/migrations/20261209_clinic_patients.sql)
after `20261203_service_workspaces.sql` and
`20261205_specialty_clinics.sql`. To add the plastic surgery, cardiovascular,
dermatology, and neurosurgery clinics, also run
[`20261209_add_clinic_specialties.sql`](supabase/migrations/20261209_add_clinic_specialties.sql)
after `20261209_clinic_patients.sql`. For the private plastic surgery
before/after image gallery, also run
[`20261209_plastic_surgery_photo_gallery.sql`](supabase/migrations/20261209_plastic_surgery_photo_gallery.sql)
after `20261209_add_clinic_specialties.sql`.

Without these values, the surgery waiting-list card displays an explicit setup
message and does not attempt a connection.

#### OB/GYN patient intake

Run [`20261221_obgyn_contact_height.sql`](supabase/migrations/20261221_obgyn_contact_height.sql)
after the existing OB/GYN patient migrations. The intake form stores a
separate WhatsApp number and height, calculates BMI from current weight and
height, and treats antenatal visits as pregnant while retaining previously
recorded pregnancies. Records without a WhatsApp value use the phone number.
Drug and surgical-history suggestions use the existing workspace-scoped
`custom_field_options` storage. Guest-mode suggestions are temporary.

#### Patient records (general and oncology surgery)

Patients added from the surgery departments are stored in Supabase. Run these
in the Supabase SQL editor, in order:

1. [`20261025_surgery_patients.sql`](supabase/migrations/20261025_surgery_patients.sql)
   creates the `surgery_patients` table.
2. [`20261025_surgery_patient_files.sql`](supabase/migrations/20261025_surgery_patient_files.sql)
   creates the private `surgery_patient_files` bucket for photos and attachments.

#### Accounts, services and the admin panel

Sign-in and sign-up use Supabase Auth (email + password); the app already reads
the project from `supabase.env.json`, so no further code changes are needed.
In the Supabase dashboard, keep **Authentication > Providers > Email** enabled
with "Confirm email" on.

Google sign-in is also available on the subscriber and admin sign-in screens.
Before using it:

1. Enable **Authentication > Providers > Google** in Supabase and enter the
   Google OAuth Web client ID and client secret.
2. In Google Cloud Console, add Supabase's callback URL shown on that provider
   settings page as an authorized redirect URI.
3. In **Authentication > URL Configuration > Redirect URLs**, allow
   `io.supabase.flutter://login-callback/` for Android/iOS, and the exact web
   app base URL (including its path if hosted under a repository subpath).
4. For Android/iOS, Google OAuth returns through the `io.supabase.flutter`
   app-link scheme already declared in the platform configuration.

Google users are created by Supabase Auth. To give a Google account admin
rights, set its `raw_app_meta_data.role` to `admin` as described below, then
sign out and back in so Supabase issues a token with the updated role.

Access is per service (general / oncology / pediatric surgery, OB-GYN and
pediatrics clinics). Users request services after signing in and an admin
approves them. Run, in the SQL editor:

3. [`20261118_service_access.sql`](supabase/migrations/20261118_service_access.sql)
   creates `service_access`, the `is_app_admin()` / `has_service()` helpers and
   replaces the open `anon` policies above with per-service policies.
4. [`20261127_admin_user_directory.sql`](supabase/migrations/20261127_admin_user_directory.sql)
   adds `admin_list_users()` (registered e-mails for the admin's "Add user"
   picker) and `touch_last_seen()` (the "last seen" shown per subscriber in
   each service).
5. [`20261127_custom_field_options.sql`](supabase/migrations/20261127_custom_field_options.sql)
   stores items added to the surgery patient form lists (diagnosis, doctor,
   signs, labs, ...) so they appear for every later patient.
6. [`20261203_service_workspaces.sql`](supabase/migrations/20261203_service_workspaces.sql)
   creates a generated code for each service workspace and scopes patient data,
   lists, custom options and uploaded files to that code. When approving a
   request, choose a new independent code or an existing code to share data.
   Existing subscribers and records stay together in a legacy workspace. Run
   this after all preceding SQL migrations in `supabase/migrations`, and before
   deploying the updated app.
7. [`20261205_named_service_workspaces.sql`](supabase/migrations/20261205_named_service_workspaces.sql)
   adds named workspaces and the admin grant/approval functions.
8. [`20261220_account_controls.sql`](supabase/migrations/20261220_account_controls.sql)
   adds the detailed user directory and account suspension and deletion.
   The admin panel reports an error if its directory cannot be loaded.
9. Run [`20261220_service_request_details.sql`](supabase/migrations/20261220_service_request_details.sql)
   and [`20261215_workspace_member_permissions.sql`](supabase/migrations/20261215_workspace_member_permissions.sql),
   then [`20261221_account_dashboard.sql`](supabase/migrations/20261221_account_dashboard.sql).
   The last migration records workspace ownership and enables account requests.

The admin panel lists registered accounts even without service access and
supports searching by name, email, phone, service, or workspace code. Filter
accounts by status, grant services from a user or service, and review or revoke
access from the service list. Granting access by email pre-approves the
address; it does not create an authentication account. Reassigning an existing
approved service replaces its workspace after confirmation.

The account dashboard shows each approved service, workspace code, approval
date, and subscribers. The first approved member owns a code; existing codes
are assigned to the earliest recorded approval (or request when no approval
date exists). Owners may transfer ownership to another active registered
subscriber and control visibility of the Statistics and Revenue pages.
These controls hide application pages, not the underlying patient records:
anyone allowed to read those records may derive statistics from them.
Permission changes take effect when the recipient next opens the clinic.

Non-owners may cancel their own subscription after syncing pending local
changes; they are signed out afterward to refresh access. Owners submit a
cancellation request to the admin instead. Account deletion always requires
an admin's approval under **Account requests**. Before an owner can leave a
workspace with other subscribers, the owner must transfer ownership. Account
deletion removes the account and its access, but does not delete shared
clinical records. Cached offline access on other devices may remain available
until its existing expiry or a successful access refresh.
Supabase may refuse deletion when the account owns Storage objects or other
dependent records. The request remains pending; an administrator must reassign
the objects through the Storage API or resolve the dependency before retrying.
Do not delete shared files or modify Storage metadata directly.

Create the first admin by flagging an existing account:

```sql
update auth.users
set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || '{"role": "admin"}'
where email = 'admin@example.com';
```

The admin panel opens with five quick taps on the logo on the first screen
(it asks for an admin sign-in). To let admins create accounts with a password
from the panel, deploy the Edge Function:

```bash
supabase functions deploy admin-create-user
```

Without it, the panel can still approve requests and pre-approve e-mails.

To launch a specific target:

```bash
flutter run -d chrome
flutter run -d android
```

## Verification

```bash
flutter analyze
flutter test
flutter build web
```
