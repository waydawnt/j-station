# Play Console checklist for J-Station 0.5.1 (build 12)

## 1. Before you upload
- [ ] Host the privacy policy on your Google Site. Open `privacy-policy.md`, fill in `[YOUR NAME OR STUDIO NAME]` and `[YOUR CONTACT EMAIL]`, paste it into a new page, and publish the site. Check that the URL opens without signing in.
- [ ] Use the same email in `store-listing.md`.
- [ ] Upload file: `build\app\outputs\bundle\release\app-release.aab` (signed with your upload key in `C:\Users\yugve\KeyStore`). Keep that keystore and its passwords backed up; if you lose them you cannot update the app without Play's key reset process.

## 2. Release
Production → Create new release → upload the .aab. The version code (12) must be higher than your last release (10). Paste "What's new" from `store-listing.md`.

## 3. Store listing
Main store listing → paste the name, short and full description. Upload `icon-512.png`, `feature-graphic-1024x500.png` and the five screenshots in order. Set category to Music & Audio and add your contact email, website and privacy policy URL.

## 4. App content (Policy → App content)
- **Privacy policy:** your Google Site URL.
- **Ads:** Yes, the app contains ads.
- **Target audience:** 13+ (or 18+). Do NOT choose "under 13": that triggers Families policy and restricts ads.
- **Content rating questionnaire:** answer honestly. The app plays third-party radio streams, so say it provides access to user-generated or streamed content that you do not control. Expect an "Everyone" or "Teen" style rating.
- **Foreground service permission:** the app uses `FOREGROUND_SERVICE_MEDIA_PLAYBACK`. When asked, select **Media playback** and describe it as: "Plays live internet radio audio in the background with notification controls, so it continues when the screen is off or the user switches apps." A short screen recording (open the app, play a station, lock the phone, show the notification controls) is accepted as the demo.
- **Data safety:** see below.
- **Advertising ID declaration:** Yes, the app uses it (for advertising, via AdMob).
- **News app / government / financial / health:** No to all.

## 5. Data safety form (suggested answers)
Does your app collect or share user data? **Yes** (through the Google AdMob SDK).
Is all data encrypted in transit? **Yes** (the ads SDK and station directory use HTTPS). Some radio streams are plain HTTP, but those are not data the app sends about you.
Can users request data deletion? Data is not held by you; choose the option that says no data collected by the developer, or "Users can request deletion" if the form insists, pointing to your email.

Data types to declare (collected and shared with Google for **Advertising or marketing** and **Analytics**; not required to use the app):
- **Device or other IDs** (advertising ID)
- **App activity** → *App interactions* (ad interactions)
- **App info and performance** → *Diagnostics* and *Crash logs*
- **Approximate location** is derived from IP by the ads SDK. Declare it if the form's AdMob guide says so.

Google keeps a current list of what AdMob collects at https://support.google.com/admob/answer/10333913. If it differs from the above, follow Google's list: it is the authority.

Not collected by you: name, email, precise location, contacts, photos, files, audio, financial info, health info.

## 6. AdMob side
- [ ] AdMob → Apps → J-Station → link it to the Play Store listing once published.
- [ ] Privacy & messaging → publish the GDPR (UMP) consent message for the app. Without it, ads in the EEA/UK will not load.
- [ ] `app-ads.txt` is optional and needs a domain you control at its root. A Google Site cannot host it, so you can ignore the AdMob warning for now.

## 7. After publishing
- Install from the Play Store on your M15 and check: ads load (don't tap them yourself), playback, lock screen controls.
- Review times for updates are usually a few hours to a couple of days.
