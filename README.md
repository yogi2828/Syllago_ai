# Syllago AI

**One AI. Unlimited Possibilities.**  
*Learn Smarter. Build Faster. Create Anything.*

Syllago AI is a Flutter-based AI learning, coding, and productivity application powered by **Google Gemini** and **Firebase**, featuring a Material 3 glassmorphic UI with Dark and Light theme support.

---

## Features

- **Authentication & Onboarding:** Email/Password sign-up & login, password reset, and Google Sign-In via Firebase Authentication (with non-blocking Firestore profile sync).
- **Open-API Notification Center:** Live unread badge and in-app notification feed powered by open-source **ntfy.sh** (`https://ntfy.sh/<topic>`), the **Hacker News Open API**, **Gemini AI Study Spark** tips, and local Pomodoro focus completion alerts.
- **Home Dashboard:** Quick actions for every tool, smart search bar, **AI Daily Spark** tip card, study progress overview, and AI-regenerable daily coding challenge.
- **AI Chat Assistant:** Multi-turn conversations powered by Gemini (`gemini-3.1-flash-lite`), image upload (Camera/Gallery) for visual Q&A, Markdown & code block rendering, copy-code shortcut, and per-user local chat history.
- **AI Tutor & Courses:** Curated categories (Programming, Flutter & Mobile, Web Development, DSA, Core CS, AI & ML) plus custom topic search that dynamically generates a 5-chapter syllabus, detailed Markdown tutorials, and interactive multiple-choice chapter quizzes.
- **Coding Hub:** Multi-language code workspace (Dart, Python, Java, C++, JavaScript, Kotlin, TypeScript, Go, Rust, Swift) with Explain, Debug, Optimize, Convert, Generate Tests, Document, Flowchart, and UI Design actions.
- **AI Translator:** Text translation across 25+ global and Indian languages using Gemini with automatic fallback to the free **MyMemory Open Translation API**, language swap, and saved translation history.
- **Smart Resume Builder:** 6-step guided resume builder (Personal Info, Education, Experience, Skills, Projects, Preview) with per-section AI content generation, **AI ATS Score & Review**, and clipboard export.
- **Dynamic AI Flashcards:** Preset or custom-topic flashcards with flip animation, **AI Deep Explain** per card, and Known/Review progress tracking.
- **Interview Prep:** Technical, HR, Behavioral, and System Design questions with difficulty filtering, bookmarks, and AI-generated model answers.
- **Study Planner:** Configurable Pomodoro timer (`15m`, `25m`, `45m`, `60m`), open motivational quotes (**DummyJSON Quotes API**), daily task checklist with **AI Suggest**, and AI-generated 30-day study roadmaps.
- **Image AI Studio (Create Art & Vision AI):** Text-to-image studio with aspect ratios (`1:1`, `16:9`, `9:16`, `HD`), art style presets, **AI Prompt Enhancer**, fullscreen zoom, recent creations filmstrip, powered by Cloudflare Workers AI (`@cf/black-forest-labs/flux-1-schnell` & `@cf/leonardo/lucid-origin`) with automatic multi-provider fallbacks (Hugging Face, Pollinations, NVIDIA NIM) — plus **Vision AI** for OCR, diagram explanation, and Markdown Q&A via Gemini Vision.
- **Profile & Preferences:** Dark/Light theme toggle, user account details, Privacy Policy, About dialog, Feedback, and Sign Out.

---

## Tech Stack

- **Frontend:** Flutter, Dart, Material 3, Riverpod, GoRouter, Google Fonts, Flutter Animate, Flutter Markdown
- **Backend & Auth:** Firebase Core, Firebase Auth, Cloud Firestore, Google Sign-In
- **AI & Media:** `google_generative_ai` (Gemini), `flutter_dotenv`, `image_picker`, `cached_network_image`, `shared_preferences`

---

## Complete Setup Guide (From Scratch to Running on Emulator)

Follow every step below in order if you are setting up the development environment for the first time.

### Prerequisites
- **OS:** Windows 10/11 (64-bit), macOS, or Linux
- **RAM:** Minimum 8 GB (16 GB recommended for Android Studio + Emulator)
- **Disk Space:** At least 15–20 GB free (for Android Studio, Android SDK, Emulator system image, Gradle cache, and Flutter)
- **Virtualization:** Ensure hardware virtualization (**Intel VT-x** or **AMD-V / SVM**) is enabled in your BIOS/UEFI so the Android Emulator runs smoothly.

---

### Step 1: Install Git

1. Download Git for your OS from [https://git-scm.com/downloads](https://git-scm.com/downloads).
2. Run the installer with default options (on Windows, keep **"Git from the command line and also from 3rd-party software"** selected).
3. Open a new terminal (PowerShell / Terminal) and verify:
   ```bash
   git --version
   ```

---

### Step 2: Install Android Studio & Configure the Android Emulator

1. Download **Android Studio** from [https://developer.android.com/studio](https://developer.android.com/studio).
2. Run the installer and follow the Setup Wizard (**Standard** installation type). Let it finish downloading the initial Android SDK components.
3. **Install required SDK Platforms & Tools:**
   - Open Android Studio.
   - On the Welcome screen, click **More Actions** → **SDK Manager** (or **Settings** → **Languages & Frameworks** → **Android SDK**).
   - Note the **Android SDK Location** shown at the top (on Windows, usually `C:\Users\<YourUsername>\AppData\Local\Android\sdk`).
   - Open the **SDK Platforms** tab, check **Show Package Details** (bottom right), and ensure at least **Android 14 (API 34)**, **Android 15 (API 35)**, and **Android 16 (API 36)** (or the latest) are checked.
   - Open the **SDK Tools** tab, check **Show Package Details**, and select:
     - **Android SDK Build-Tools** (e.g., `36.0.0`)
     - **NDK (Side by side)** (e.g., `28.2.13676358` or latest)
     - **Android SDK Command-line Tools (latest)**
     - **CMake** (e.g., `3.22.1`)
     - **Android Emulator**
     - **Android SDK Platform-Tools**
   - Click **Apply** → **OK** and accept all license agreements to download and install these packages.
4. **Create an Android Virtual Device (Emulator):**
   - On the Android Studio Welcome screen, click **More Actions** → **Virtual Device Manager** (or click the **Device Manager** icon in the toolbar).
   - Click **+ Create Virtual Device** (or **Create Device**).
   - Choose a phone hardware profile (for example, **Pixel 8** / **Pixel 9** / **Pixel 10a**) and click **Next**.
   - Select a system image (recommended: **API 34**, **API 35**, or **API 36** with **Google APIs** or **Google Play** — click the download icon next to it if not already downloaded).
   - Click **Next**, keep default settings (ensure **Graphics** is set to **Automatic** or **Hardware**), and click **Finish**.
   - Click the **Play (▶)** button next to your new virtual device to verify the emulator boots to the Android home screen.

---

### Step 3: Install Flutter SDK

1. Download the **Flutter SDK** zip for your OS from [https://docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install).
2. Extract the archive to a simple path with no spaces or special characters:
   - Windows example: `C:\src\flutter` or `D:\flutter` (do **not** place it inside `C:\Program Files\`).
   - macOS/Linux example: `~/development/flutter`.
3. **Add Flutter to your System `PATH`:**
   - **Windows:**
     1. Press `Win + S`, search for **"Edit the system environment variables"**, and open it.
     2. Click **Environment Variables...**
     3. Under **User variables** (or **System variables**), select `Path` → **Edit...** → **New**.
     4. Add the path to Flutter's `bin` folder (e.g. `D:\flutter\bin` or `C:\src\flutter\bin`).
     5. Click **OK** on all dialogs, then **restart your terminal/IDE**.
   - **macOS/Linux:** Add `export PATH="$PATH:$HOME/development/flutter/bin"` to `~/.zshrc` or `~/.bashrc` and run `source ~/.zshrc`.
4. **Add Android SDK environment variables (Recommended):**
   - Set `ANDROID_HOME` to your Android SDK path (e.g., `C:\Users\<YourUsername>\AppData\Local\Android\sdk`).
   - Add `%ANDROID_HOME%\platform-tools` to `Path`.
5. **Accept Android SDK Licenses & Verify Setup:**
   Open a new terminal and run:
   ```bash
   flutter doctor --android-licenses
   ```
   Type `y` and press Enter for every license prompt. Then run:
   ```bash
   flutter doctor -v
   ```
   Verify that **Flutter** and **Android toolchain** show green checkmarks (`[✓]`).

---

### Step 4: (Windows Only) Enable Developer Mode for Plugin Symlinks

If you plan to run or build the **Windows desktop** target (or avoid symlink warnings during `flutter pub get`):
1. Open PowerShell or press `Win + R`, run:
   ```cmd
   start ms-settings:developers
   ```
2. Toggle **Developer Mode** to **On**.

---

### Step 5: Clone the Repository

```bash
git clone https://github.com/yogi2828/Syllago_ai.git
cd Syllago_ai
```

---

### Step 6: Configure Environment Variables (`.env`)

`pubspec.yaml` bundles `.env` as an asset, so `.env` **must exist** in the project root before building or running the app.

1. Copy `.env.example` to `.env`:
   - **Windows (PowerShell):**
     ```powershell
     Copy-Item .env.example .env
     ```
   - **macOS/Linux:**
     ```bash
     cp .env.example .env
     ```
2. Open `.env` in a text editor and add your API keys (see the **[API Keys & How to Get Each One](#api-keys--how-to-get-each-one)** section below):
   ```env
   GEMINI_API_KEY=your_gemini_api_key_here

   # Image Generation (Recommended: Cloudflare Workers AI gives 10,000 free Neurons/day)
   CLOUDFLARE_API_TOKEN=your_cloudflare_workers_ai_token
   CLOUDFLARE_ACCOUNT_ID=your_cloudflare_account_id

   # Optional extra image-generation fallbacks
   HUGGINGFACE_API_KEY=your_huggingface_free_token
   POLLINATIONS_API_KEY=your_pollinations_free_key
   NVIDIA_API_KEY=your_nvidia_nim_api_key
   ```
   > **Security Note:** Never commit `.env` to GitHub or share real keys publicly (`.env` is already excluded in `.gitignore`).

---

## API Keys & How to Get Each One

| Environment Variable | Used For | Required? | Where to Get It |
| :--- | :--- | :--- | :--- |
| `GEMINI_API_KEY` | AI Chat, Tutor, Coding Hub, Resume, Flashcards, Translator, Planner AI, Vision AI & Prompt Enhance | **Yes** | [Google AI Studio](https://aistudio.google.com/app/apikey) |
| `CLOUDFLARE_API_TOKEN` & `CLOUDFLARE_ACCOUNT_ID` | Primary fast free AI Image Generation (`FLUX.1-schnell` & `Lucid Origin`, 10,000 Neurons/day free) | **Recommended** | [Cloudflare Dashboard](https://dash.cloudflare.com) |
| `HUGGINGFACE_API_KEY` | Secondary image generation fallback | Optional | [Hugging Face Tokens](https://huggingface.co/settings/tokens) |
| `POLLINATIONS_API_KEY` | Authenticated Pollinations (`gen.pollinations.ai`) image generation | Optional *(keyless fallback built in)* | [Pollinations Portal](https://enter.pollinations.ai) |
| `NVIDIA_API_KEY` | Extra NVIDIA NIM image generation fallback | Optional | [NVIDIA Build](https://build.nvidia.com) |

### Step-by-Step Key Setup

1. **Google Gemini API Key (`GEMINI_API_KEY`) — Required**
   - Visit [https://aistudio.google.com/app/apikey](https://aistudio.google.com/app/apikey) and sign in with your Google account.
   - Click **Create API key**, select or create a Google Cloud project, and copy the key (`AIza...` / `AQ...`).
   - Add `GEMINI_API_KEY=<your_key>` to `.env`.

2. **Cloudflare Workers AI (`CLOUDFLARE_API_TOKEN` & `CLOUDFLARE_ACCOUNT_ID`) — Recommended for Free Unlimited Daily Images**
   - Visit [https://dash.cloudflare.com](https://dash.cloudflare.com) and sign in (no credit card required for the Workers AI 10,000 Neurons/day free tier).
   - Open **AI → Workers AI** in the left sidebar and copy your **Account ID** from the right/overview panel.
   - Open **My Profile → API Tokens → Create Token** (or use the Workers AI **Use REST API → Get an API Token** shortcut) and grant **Workers AI Read/Run** permissions.
   - Add both `CLOUDFLARE_ACCOUNT_ID=<your_account_id>` and `CLOUDFLARE_API_TOKEN=<your_token>` to `.env`.

3. **Hugging Face Token (`HUGGINGFACE_API_KEY`) — Optional Fallback**
   - Visit [https://huggingface.co/settings/tokens](https://huggingface.co/settings/tokens) and sign in.
   - Click **+ Create new token**, select **Read** (or **Inference Providers** permission), name it (e.g., `syllago-ai`), and click **Create token**.
   - Add `HUGGINGFACE_API_KEY=hf_...` to `.env`.

4. **Pollinations API Key (`POLLINATIONS_API_KEY`) — Optional**
   - Visit [https://enter.pollinations.ai](https://enter.pollinations.ai) to generate a key (`sk_...` or `pk_...`).
   - If omitted (or out of credits), Image AI Studio automatically falls back to the free keyless `image.pollinations.ai` endpoint.

5. **NVIDIA NIM Key (`NVIDIA_API_KEY`) — Optional Fallback**
   - Visit [https://build.nvidia.com](https://build.nvidia.com), sign in with an NVIDIA Developer account, open an image model card, and click **Get API Key** (`nvapi-...`).
   - Add `NVIDIA_API_KEY=nvapi-...` to `.env`.

### Built-In Free Open APIs (Zero Key Required)
These open services work automatically with no account or API key:
- **Pollinations Keyless Fallback (`image.pollinations.ai`):** Automatic backup image generation if configured APIs are unavailable.
- **ntfy.sh (`https://ntfy.sh`):** Open-source topic push/pull notification stream inside the Notification Center.
- **Hacker News Firebase API (`https://hacker-news.firebaseio.com/v0`):** Live top developer & tech story alerts.
- **MyMemory Translation API (`https://api.mymemory.translated.net`):** Automatic free fallback if Gemini translation is rate-limited.
- **DummyJSON Quotes API (`https://dummyjson.com/quotes/random`):** Daily study motivation quotes in the Study Planner.

---

### Step 7: Configure Firebase & Google Sign-In

The repository includes `firebase.json`, `lib/firebase_options.dart`, and `android/app/google-services.json`. If you want to connect your **own** Firebase project (recommended for full control over Auth & Firestore):

1. Go to [https://console.firebase.google.com/](https://console.firebase.google.com/) and create a project (e.g., `Syllago AI`).
2. In the Firebase Console, open **Build → Authentication → Sign-in method** and enable:
   - **Email/Password**
   - **Google** (choose a project support email and save)
3. Open **Build → Firestore Database** and create a database (or open the **Rules** tab) and paste the contents of [`firestore.rules`](firestore.rules) into your Firestore Security Rules, then click **Publish** (or deploy via CLI: `firebase deploy --only firestore:rules`).
4. **Add your debug SHA-1 fingerprint** (required for Google Sign-In on Android):
   - Get your debug SHA-1 key by running:
     ```bash
     cd android
     ./gradlew signingReport
     ```
     (On Windows PowerShell: `.\gradlew.bat signingReport`)
   - Copy the `SHA1` (and `SHA-256`) under `Variant: debug` → `Config: debug`.
   - In Firebase Console → **Project Settings** → **Your apps** → Android app (`com.syllagoai.app`) → click **Add fingerprint** and paste the SHA-1 (and SHA-256).
   - Download the updated `google-services.json` and place it at `android/app/google-services.json`.
5. *(Optional)* Regenerate `lib/firebase_options.dart` with the FlutterFire CLI:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

---

### Step 8: Configure Local Android SDK Paths

Open `android/local.properties` (create it if it does not exist; it is ignored by Git) and set the paths for your machine:

```properties
sdk.dir=C:\\Users\\<YourUsername>\\AppData\\Local\\Android\\sdk
flutter.sdk=D:\\flutter
flutter.buildMode=debug
flutter.versionName=1.0.0
flutter.versionCode=1
```
*(Use forward slashes `/` on macOS/Linux, or double backslashes `\\` on Windows.)*

---

### Step 9: Install Dependencies, Check Health, and Run on Emulator

1. **Install Dart/Flutter dependencies:**
   ```bash
   flutter pub get
   ```
2. **Run static analysis and tests:**
   ```bash
   flutter analyze --no-fatal-infos
   flutter test
   ```
3. **Start the Android Emulator:**
   List available emulators:
   ```bash
   flutter emulators
   ```
   Launch an emulator (replace `<emulator_id>` with the ID shown, e.g. `Pixel_10a`):
   ```bash
   flutter emulators --launch <emulator_id>
   ```
   Wait until the emulator finishes booting, then verify it is detected:
   ```bash
   flutter devices
   ```
4. **Run the app:**
   ```bash
   flutter run
   ```
   If multiple devices are connected, target the Android emulator explicitly:
   ```bash
   flutter run -d emulator-5554
   ```

> **Note:** The very first Android Gradle build downloads Gradle, the Android Gradle Plugin, Kotlin, and dependencies (~500 MB–1 GB total) and may take several minutes. Subsequent runs will be fast and support hot reload (`r`) and hot restart (`R`).

---

## Troubleshooting

- **`Error: unable to locate asset entry in pubspec.yaml: ".env"`**  
  Make sure you copied `.env.example` to `.env` in the project root (`d:\Syllago_ai\.env`).

- **`Building with plugins requires symlink support`**  
  Enable **Developer Mode** in Windows Settings (`start ms-settings:developers`) and re-run `flutter pub get`.

- **Google Sign-In fails (`ApiException: 10` / `DEVELOPER_ERROR`)**  
  Your debug `SHA-1` certificate fingerprint is missing in Firebase Console. Run `.\gradlew.bat signingReport` inside `android/`, add the debug `SHA-1` to your Firebase Android app (`com.syllagoai.app`), and download the updated `android/app/google-services.json`.

- **Gradle version / SDK / NDK mismatch errors**  
  Ensure `android/local.properties` points to your local `sdk.dir` and `flutter.sdk`, and run `flutter doctor --android-licenses`.

- **Kotlin incremental cache error on Windows (`Could not close incremental caches ... .tab`)**  
  `android/gradle.properties` already includes `kotlin.incremental=false`. If a previous build left stale lock files, delete the `build/` folder and run `flutter run` again.

---

## Project Structure

```text
lib/
├── main.dart                     # App entry point (Firebase, dotenv, SharedPreferences, Riverpod)
├── firebase_options.dart         # FlutterFire platform configuration
├── core/
│   ├── config/env_config.dart    # Environment key accessors
│   ├── constants/app_constants.dart
│   ├── routes/app_routes.dart    # GoRouter configuration & auth redirect
│   ├── services/
│   │   ├── ai_service.dart           # Gemini model & vision providers
│   │   ├── gemini_service.dart       # Gemini helper with fallback responses
│   │   └── notification_service.dart # Open-API (ntfy.sh, HN) & study alerts
│   ├── theme/
│   │   ├── app_theme.dart            # Dark & Light Material 3 glassmorphic themes
│   │   └── theme_controller.dart     # Persisted theme mode state
│   └── widgets/
│       ├── glass_card.dart
│       ├── studio_widgets.dart       # Shared ScreenHeader, SegmentedTabSwitcher & GradientActionButton
│       └── shell_layout.dart         # AppBar, Drawer, Notification Center, and bottom nav shell
└── features/
    ├── auth/                         # Firebase Email/Password & Google Sign-In
    ├── chat/                         # Multimodal AI Chat with local history
    ├── coding/                       # Coding Hub (Explain, Debug, Optimize, Flowchart, UI Design)
    ├── flashcards/                   # Dynamic AI Flashcards
    ├── home/                         # Dashboard, search bar, and daily challenge
    ├── image_ai/                     # Modular Image AI Studio (provider & UI for Art + Vision)
    ├── interview/                # Interview prep questions, bookmarks & AI answers
    ├── landing/                  # Onboarding landing page
    ├── planner/                  # Pomodoro timer, daily tasks & 30-day AI roadmap
    ├── profile/                  # User profile, theme toggle & logout
    ├── resume/                   # 6-step AI-assisted Resume Builder
    ├── splash/                   # Animated splash screen
    ├── tools/                    # Tools hub grid
    ├── translator/               # 25+ language AI translator & history
    └── tutor/                    # AI Tutor categories, chapter tutorials & quizzes
```

---

## License

This project is open-source under the MIT License.
