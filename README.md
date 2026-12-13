# Family Health Records (Android)

Phase 2: Google sign-in and people saved in your Supabase account. Timeline, medicines and bills fill up in later phases (PDF upload and AI extraction).

## Get the APK with no software on your computer
1. On github.com click **+ > New repository**. Name it `family-health-records`, choose **Private**, click **Create repository**.
2. Click **uploading an existing file**. Open the unzipped project folder on your computer, select everything inside it (including the `.github` folder) and drag it into the browser. Click **Commit changes**.
3. If `.github` did not upload (it is a hidden folder): click **Add file > Create new file**, type `.github/workflows/build-apk.yml` as the name, paste the contents of that file from the zip, click **Commit changes**.
4. Open the **Actions** tab. Wait about 6 to 10 minutes for the green tick. If you see a red cross, open it and send me a screenshot.
5. Click the finished run, scroll to **Artifacts**, download `family-health-apk`, and unzip it.
6. Send `app-release.apk` to your phone, open it and allow "Install unknown apps" when asked.

## Next phases
Supabase setup (`supabase/migrations/001_schema.sql` is ready to paste in the SQL Editor), Google sign-in, PDF upload, AI extraction through a secure Edge Function, and real search.

Never commit API keys, passwords or real patient documents.

## Supabase keys
Open `lib/config.dart`, paste your Supabase Project URL and anon key between the quotes, commit, and the APK builds automatically.
