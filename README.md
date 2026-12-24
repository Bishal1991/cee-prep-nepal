# CEE Prep Nepal (Flutter Web PWA + Supabase)

**Live Site:** [cee-prep-nepal.pages.dev](https://cee-prep-nepal.pages.dev/) · [Past Papers](https://cee-prep-nepal.pages.dev/papers/) · [Subjects](https://cee-prep-nepal.pages.dev/subjects/) · [Launch App](https://cee-prep-nepal.pages.dev/app/)

A web-first Flutter **PWA** for Nepal's **MEC Common Entrance Examination (CEE)** featuring:
- **Real CEE Exam Simulator** (timer, question palette, `-0.25` negative marking, LaTeX math, explanations)
- **2-Layer High-Yield Prediction Engine** (Statistical Concept Probability + Verified Predicted Sets)
- **Personal ROI Study Radar** ($\text{Exam Probability} \times (1 - \text{Your Accuracy})$)
- **Community Quality Loop** (in-exam "Report / Suggest Fix" for memory-based questions)

---

## 1. Run Locally (Demo Mode — No Supabase Needed)
1. Install the Flutter SDK (https://docs.flutter.dev/get-started/install/windows) and ensure `flutter` is in your `PATH`.
2. Fetch packages and launch in Chrome:
   ```powershell
   flutter pub get
   flutter run -d chrome
   ```
   Without Supabase keys, the app runs in **Demo Mode** with sample MEC CEE questions and live local ROI Radar updates.

---

## 2. Connect Free-Tier Supabase (No Dollar Card Required)
1. Create a free project at https://supabase.com.
2. Run the SQL files in order inside Supabase **SQL Editor**:
   1. `supabase/migrations/001_initial_schema.sql`
   2. `supabase/migrations/002_rls_policies.sql`
   3. `supabase/migrations/003_prediction_engine.sql`
   4. `supabase/seed.sql`
3. Run Flutter Web with your project URL and anon key:
   ```powershell
   flutter run -d chrome `
     --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
     --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
   ```

---

## 3. Validate & Score Past Papers Offline
```powershell
python scripts/compute_predictions.py scripts/sample_bank.json
```

---

## 4. Deploy Free as a PWA (Cloudflare Pages)
Run the combined site build script, which places the native landing page at `/` and the compiled Flutter Web app at `/app/`:
```powershell
.\scripts\build_site.ps1 -SupabaseUrl "https://YOUR_PROJECT.supabase.co" -SupabaseAnonKey "YOUR_ANON_KEY"
```
Upload the **`build/dist`** directory to **Cloudflare Pages** (or set build command `bash scripts/build_site.sh` and output directory `build/dist`). Students on Android/iOS can tap **"Add to Home Screen"** to install it like a native app.
