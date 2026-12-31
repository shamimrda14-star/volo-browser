# Volo Browser — iOS (iPhone) app

## বাংলা সারসংক্ষেপ

বস, iPhone-এর জন্য Volo Browser অ্যাপের **সম্পূর্ণ সোর্স কোড তৈরি** — Swift + SwiftUI দিয়ে বানানো আসল iOS অ্যাপ, ট্যাব/বুকমার্ক/হিস্ট্রি/প্রাইভেট মোড/AI Chat সবসহ, আইকনসহ।

কিন্তু একটা সত্যি কথা পরিষ্কার করে বলি: **এই মুহূর্তে ইনস্টল করার মতো iPhone ফাইল (IPA) এখনো হয়নি।** কারণ Apple-এর নিয়মে iOS অ্যাপ শুধু Mac-এর Xcode দিয়েই কম্পাইল করা যায় — এই Linux কম্পিউটারে Xcode চলে না, কোনো সফটওয়্যার ইনস্টল করলেও না।

তাই দুটো রাস্তা রেডি করে দিয়েছি:

1. **GitHub Actions (Mac ছাড়াই):** এই প্রজেক্টটা `volo-browser` GitHub রেপোতে তুললেই GitHub-এর নিজের Mac সার্ভারে অ্যাপটা বিল্ড হয়ে **unsigned IPA** ফাইল তৈরি হবে। তবে unsigned IPA সাধারণ iPhone-এ সরাসরি ইনস্টল হয় না — AltStore/SideStore দিয়ে নিজের Apple ID দিয়ে সাইন করে ইনস্টল করতে হয় (ফ্রি Apple ID-তে ৭ দিন পর পর আবার সাইন লাগে)।
2. **App Store / TestFlight (আসল রাস্তা):** Apple Developer Program অ্যাকাউন্ট লাগবে — **বছরে $99**। তাহলে অ্যাপটা সাইন করে TestFlight দিয়ে নিজের ফোনে, আর পরে App Store-এ সবার জন্য প্রকাশ করা যাবে।

ওয়েবসাইটে (Google Sites) iPhone ডাউনলোড লিংক এখনই বসানো যাবে না, কারণ ডাউনলোড করার মতো ফাইলই এখনো তৈরি হয়নি — ফাইল তৈরি হলে (GitHub Release-এ IPA উঠলে) তখন লিংক বসবে।

## iPhone-এ ইনস্টল (Sideload) — বাংলা নির্দেশনা

এই IPA ফাইলটা **সাইন-ছাড়া (unsigned)**, তাই iPhone-এ ট্যাপ করলেই ইনস্টল হবে না। AltStore বা SideStore দিয়ে নিজের Apple ID দিয়ে সাইন করে ইনস্টল করতে হবে:

1. কম্পিউটারে **AltServer** ইনস্টল করুন (altstore.io থেকে, Windows/Mac দুটোতেই চলে), অথবা iPhone-এ **SideStore** সেটআপ করুন (sidestore.io)।
2. iPhone কম্পিউটারে কেবল দিয়ে লাগান (AltStore-এর ক্ষেত্রে), AltServer থেকে iPhone-এ **AltStore** অ্যাপ ইনস্টল করুন — নিজের Apple ID দিয়ে সাইন ইন করতে হবে।
3. iPhone-এ Settings → General → VPN & Device Management-এ গিয়ে নিজের Apple ID-কে **Trust** করুন।
4. এই রেপোর Releases থেকে `Volo-Browser-1.1.0-unsigned.ipa` ডাউনলোড করুন।
5. AltStore/SideStore অ্যাপ খুলে **My Apps → +** চেপে IPA ফাইলটা বেছে নিন — অ্যাপ সাইন হয়ে ইনস্টল হবে।

**সীমাবদ্ধতা (সৎ কথা):** ফ্রি Apple ID দিয়ে সাইন করলে অ্যাপ **৭ দিন** চলবে, তারপর আবার AltStore/SideStore দিয়ে Refresh/Re-sign করতে হবে। ফ্রি অ্যাকাউন্টে একসাথে সর্বোচ্চ ৩টা sideload অ্যাপ থাকে। স্থায়ী সমাধান Apple Developer Program ($99/বছর) দিয়ে TestFlight/App Store।

---

## What this is

Native Swift + SwiftUI iOS app (WKWebView), version **1.1.0**, bundle id
`com.volobrowser.app`, deployment target **iOS 16+**. Same product rules as
Android/desktop: no AdSense/AdMob code, no telemetry/analytics, no shipped
API keys (the Gemini key is the user's own, entered in Settings, stored in
the Keychain), sponsored/recommended tiles are plain links only.

### Features

- Multiple tabs (open / close / switch, tab list, non-private tabs restored on relaunch)
- Address bar with URL entry + search (Google default; DuckDuckGo / Bing in Settings)
- Back / forward / reload / stop, loading progress bar, swipe navigation gestures
- Bookmarks + searchable history (add / open / delete / clear), stored locally
- Private tabs using a non-persistent `WKWebsiteDataStore` (no history, cookies discarded)
- Find in page (WKWebView find API, iOS 16+)
- New-tab page with shortcut tiles + recommended plain-link tiles (mirrors desktop `sponsored.json`)
- Settings: search engine, Gemini API key (Keychain), clear history / cookies & site data
- AI Chat screen calling the Gemini API with the user's own key
  (model constant in `AiChatView.swift`: `gemini-3.8-flash`, same as Android)
- App icon generated from the real Volo logo (`icon-1024.png`, no alpha)

Not in v1: downloads manager, ad-blocker, VPN/proxy, extensions
(Apple does not allow Chrome extensions or a non-WebKit engine on iOS).

## Project layout

```
browser-ios/
├── VoloBrowser.xcodeproj/        Xcode project (shared scheme: VoloBrowser)
├── VoloBrowser/                  Swift sources + Assets.xcassets (app icon)
├── .github/workflows/ios-build.yml
└── README.md
```

## Build on a Mac

1. Install Xcode from the Mac App Store (free).
2. Open `VoloBrowser.xcodeproj`.
3. Pick an iPhone simulator and press Run — no developer account needed for the simulator.
4. For a real iPhone / TestFlight / App Store: sign in with an Apple
   Developer Program account ($99/year), set the team under
   Signing & Capabilities, then Product → Archive.

## Build with GitHub Actions (no Mac needed)

Copy this folder's contents into the `volo-browser` repo (either at the repo
root, or keep it as a `browser-ios/` subfolder — the workflow detects both),
including `.github/workflows/ios-build.yml` at the repo root. Then:

- Push, or run **Actions → Build Volo Browser iOS → Run workflow**.
- The `macos-latest` runner builds with code signing disabled and uploads
  `Volo-Browser-1.1.0-unsigned.ipa` as a workflow artifact.
- On manual dispatch you can pass a release tag (e.g. `v1.1.0-ios`) to also
  attach the IPA to a GitHub Release — that release asset is the file the
  Google Sites "iPhone - Download" link should point to.

## Honest distribution limits

- An **unsigned IPA does not install** on a normal iPhone by tapping it.
  iOS only runs apps signed by Apple-issued certificates.
- **Sideloading:** AltStore / SideStore can re-sign the unsigned IPA with a
  free Apple ID; the app then works but must be re-signed every 7 days
  (3-app limit on free accounts).
- **TestFlight / App Store:** needs the Apple Developer Program ($99/year).
  This is the only route for ordinary users to install Volo Browser on iPhone.
- The Google Sites iPhone download line should only be added once a real
  downloadable file exists (GitHub Release IPA, or the App Store link later).
