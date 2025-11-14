# Integration Checklist - Astra Finance

Complete step-by-step guide for deploying Astra Finance to production.

---

## Phase 1: App Store Connect - In-App Purchases Setup

### Step 1.1: Create In-App Purchase Products

1. **Navigate to App Store Connect**
   - Go to: https://appstoreconnect.apple.com
   - Sign in with your Apple Developer account
   - Select your app: **Astra Finance**

2. **Access In-App Purchases**
   - Click **Features** in the left sidebar
   - Click **In-App Purchases**
   - Click the **+** button (top left) to create a new IAP

3. **Create Monthly Subscription**
   - **Type**: Select **Auto-Renewable Subscription**
   - **Reference Name**: `Premium Monthly`
   - **Product ID**: `com.suryasv1432.astrafinance.premium.month`
   - Click **Create**
   
   **Subscription Group**:
   - Create new group: `Premium Subscriptions`
   - Set as **Primary Subscription** (first subscription in group)
   
   **Subscription Information**:
   - **Subscription Duration**: 1 Month
   - **Price**: $4.99 USD
   - **Display Name**: `Premium Monthly`
   - **Description**: `Unlimited AI insights, budgets, premium themes, and cloud backup.`
   
   **Review Information**:
   - **Screenshot**: Upload paywall screenshot (see Phase 2)
   - **Review Notes**: `Monthly premium subscription with full feature access.`
   
   - Click **Save**

4. **Create Yearly Subscription (with Free Trial)**
   - Click **+** to create another IAP
   - **Type**: **Auto-Renewable Subscription**
   - **Reference Name**: `Premium Yearly`
   - **Product ID**: `com.suryasv1432.astrafinance.premium.year`
   - Click **Create**
   
   **Subscription Group**:
   - Select existing: `Premium Subscriptions`
   
   **Subscription Information**:
   - **Subscription Duration**: 1 Year
   - **Price**: $29.99 USD
   - **Display Name**: `Premium Yearly`
   - **Description**: `Best value! Unlimited AI insights, budgets, premium themes, and cloud backup.`
   
   **Introductory Offer**:
   - Click **+** next to Introductory Offers
   - **Type**: **Free Trial**
   - **Duration**: 3 Days
   - **Start Date**: Set to today's date
   - **End Date**: Leave blank (ongoing)
   - Click **Save**
   
   **Review Information**:
   - **Screenshot**: Upload paywall screenshot
   - **Review Notes**: `Yearly premium subscription with 3-day free trial.`
   
   - Click **Save**

5. **Create Lifetime Purchase**
   - Click **+** to create another IAP
   - **Type**: **Non-Consumable**
   - **Reference Name**: `Premium Lifetime`
   - **Product ID**: `com.suryasv1432.astrafinance.premium.lifetime`
   - Click **Create**
   
   **Product Information**:
   - **Price**: $49.99 USD
   - **Display Name**: `Premium Lifetime`
   - **Description**: `One-time purchase for lifetime premium access. Unlimited AI insights, budgets, premium themes, and cloud backup forever.`
   
   **Review Information**:
   - **Screenshot**: Upload paywall screenshot
   - **Review Notes**: `Lifetime premium purchase - one-time payment.`
   
   - Click **Save**

6. **Submit for Review**
   - For each IAP product, click **Submit for Review**
   - Wait for Apple's approval (typically 24-48 hours)

---

## Phase 2: App Store Listing - Screenshots & Copy

### Step 2.1: Upload Screenshots

1. **Navigate to App Store Listing**
   - In App Store Connect, go to **App Store** → **App Information**
   - Scroll to **App Store Screenshots**

2. **Prepare Screenshots** (5 required)
   - Use screenshots from `PaywallAssets.md` suggestions:
     - Screenshot 1: Dashboard Overview
     - Screenshot 2: AI Insights
     - Screenshot 3: Budget Management
     - Screenshot 4: Premium Themes
     - Screenshot 5: Cloud Backup & Export
   
   **Requirements**:
   - iPhone 6.7" (iPhone 14 Pro Max): 1290 x 2796 pixels
   - iPhone 6.5" (iPhone 11 Pro Max): 1242 x 2688 pixels
   - iPhone 5.5" (iPhone 8 Plus): 1242 x 2208 pixels

3. **Upload Screenshots**
   - Drag and drop screenshots into appropriate device size sections
   - Ensure all required sizes are filled

### Step 2.2: Upload App Store Copy

1. **Navigate to App Store Listing**
   - Go to **App Store** → **App Information**

2. **Fill in Description Fields**
   - **Name**: `Astra Finance`
   - **Subtitle**: `AI-Powered Finance Tracker`
   - **Promotional Text**: Copy from `PaywallAssets.md`:
     ```
     Try 3 days free! Get unlimited AI insights, budgets, premium themes, and cloud backup. Start your free trial today.
     ```
   - **Description**: Copy full description from `PaywallAssets.md`
   - **Keywords**: Use keywords from `PaywallAssets.md` (comma-separated, 100 chars max)
   - **Support URL**: Your support website
   - **Marketing URL**: (Optional) Your marketing website

3. **Privacy Information**
   - **Privacy Policy URL**: Required
   - Include privacy notes from `PaywallAssets.md`:
     - AI Usage (OpenAI)
     - Cloud Backup (Supabase)
     - General Privacy Statement

4. **App Preview Video** (Optional)
   - Upload a 30-second preview video showcasing premium features

---

## Phase 3: CodeMagic CI/CD Setup

### Step 3.1: Connect Repository

1. **Sign in to CodeMagic**
   - Go to: https://codemagic.io
   - Sign in with GitHub/GitLab/Bitbucket

2. **Add Application**
   - Click **Add application**
   - Select your repository: `AstraFinanceApp`
   - Select **iOS** as platform
   - Click **Finish**

### Step 3.2: Configure Environment Variables

1. **Navigate to Environment Variables**
   - In your app settings, go to **Environment variables** tab
   - Click **+ Add variable**

2. **Add Required Variables**
   
   **Supabase Configuration**:
   - **Variable name**: `SUPABASE_URL`
   - **Value**: Your Supabase project URL (e.g., `https://xxxxx.supabase.co`)
   - **Secure**: ✅ Checked
   - Click **Add**
   
   - **Variable name**: `SUPABASE_ANON_KEY`
   - **Value**: Your Supabase anon/public key
   - **Secure**: ✅ Checked
   - Click **Add**
   
   **OpenAI Configuration**:
   - **Variable name**: `OPENAI_API_KEY`
   - **Value**: Your OpenAI API key (starts with `sk-`)
   - **Secure**: ✅ Checked
   - Click **Add**

3. **Verify Variables**
   - Ensure all three variables are listed
   - Status should show as **Secure** (locked icon)

### Step 3.3: Configure Build Settings

1. **Navigate to Build Configuration**
   - Go to **Build settings** tab
   - Select **iOS** configuration

2. **Project Settings**
   - **Xcode project path**: `AstraFinance.xcodeproj`
   - **Xcode scheme**: `AstraFinance`
   - **Xcode workspace**: Leave empty (if using .xcodeproj)

3. **Code Signing**
   - **Code signing identity**: Select your distribution certificate
   - **Provisioning profile**: Select your App Store provisioning profile
   - **Automatic code signing**: ❌ Unchecked (manual signing for production)

4. **Build Configuration**
   - **Build mode**: `Release`
   - **iOS version**: `17.0` (or your minimum deployment target)

5. **Build Script** (if needed)
   - Add pre-build script to inject environment variables:
   ```bash
   #!/usr/bin/env bash
   set -e
   
   # Create Info.plist entries for environment variables
   /usr/libexec/PlistBuddy -c "Add :SUPABASE_URL string ${SUPABASE_URL}" "${INFOPLIST_PATH}" 2>/dev/null || \
   /usr/libexec/PlistBuddy -c "Set :SUPABASE_URL ${SUPABASE_URL}" "${INFOPLIST_PATH}"
   
   /usr/libexec/PlistBuddy -c "Add :SUPABASE_ANON_KEY string ${SUPABASE_ANON_KEY}" "${INFOPLIST_PATH}" 2>/dev/null || \
   /usr/libexec/PlistBuddy -c "Set :SUPABASE_ANON_KEY ${SUPABASE_ANON_KEY}" "${INFOPLIST_PATH}"
   
   /usr/libexec/PlistBuddy -c "Add :OPENAI_API_KEY string ${OPENAI_API_KEY}" "${INFOPLIST_PATH}" 2>/dev/null || \
   /usr/libexec/PlistBuddy -c "Set :OPENAI_API_KEY ${OPENAI_API_KEY}" "${INFOPLIST_PATH}"
   ```

### Step 3.4: Configure Distribution

1. **Navigate to Distribution**
   - Go to **Distribution** tab

2. **App Store Connect**
   - **Distribution method**: `App Store Connect`
   - **App Store Connect API key**: Upload your API key (.p8 file)
   - **Key ID**: Enter your Key ID
   - **Issuer ID**: Enter your Issuer ID

3. **TestFlight**
   - **Enable TestFlight distribution**: ✅ Checked
   - **Groups**: Select your TestFlight groups

4. **Save Configuration**
   - Click **Save** at the bottom

---

## Phase 4: Build & Code Signing Verification

### Step 4.1: Verify Entitlements

1. **Check Xcode Project**
   - Open `AstraFinance.xcodeproj` in Xcode
   - Select project target: **AstraFinance**
   - Go to **Signing & Capabilities** tab

2. **Required Capabilities**
   - ✅ **In-App Purchase** (should be automatically added)
   - ✅ **Push Notifications** (if using)
   - ✅ **Background Modes** (if using)

3. **Verify Bundle Identifier**
   - **Bundle ID**: `com.suryasv1432.astrafinance` (must match App Store Connect)

### Step 4.2: Run Build in CodeMagic

1. **Start Build**
   - In CodeMagic, go to your app
   - Click **Start new build**
   - Select branch: `main` (or your production branch)
   - Click **Start build**

2. **Monitor Build**
   - Watch build logs in real-time
   - Check for any errors or warnings
   - Verify environment variables are injected correctly

3. **Build Artifacts**
   - After successful build, download `.ipa` file
   - Verify file size is reasonable (typically 20-50 MB)

### Step 4.3: Verify Code Signing

1. **Check IPA Signature**
   - Use command line tool:
   ```bash
   codesign -dv --verbose=4 AstraFinance.ipa
   ```
   - Verify signature is valid
   - Check entitlements are included

2. **Verify Provisioning Profile**
   - Ensure profile includes:
     - In-App Purchase capability
     - App Store distribution
     - Correct bundle identifier

---

## Phase 5: TestFlight Testing

### Step 5.1: Create Sandbox Testers

1. **Navigate to Users and Access**
   - In App Store Connect, go to **Users and Access**
   - Click **Sandbox Testers** tab

2. **Add Testers**
   - Click **+** to add tester
   - **Email**: Use test email (e.g., `test1@example.com`)
   - **Password**: Create secure password
   - **First Name**: `Test`
   - **Last Name**: `User`
   - **Country/Region**: Select your region
   - Click **Invite**

3. **Create Multiple Testers**
   - Create at least 3-5 testers for different scenarios
   - Note: Use different Apple IDs for each tester

### Step 5.2: Upload Build to TestFlight

1. **Automatic Upload** (via CodeMagic)
   - If configured, build will auto-upload to TestFlight
   - Check **TestFlight** tab in App Store Connect

2. **Manual Upload** (if needed)
   - Use Transporter app or `altool`:
   ```bash
   xcrun altool --upload-app \
     --type ios \
     --file AstraFinance.ipa \
     --apiKey YOUR_API_KEY \
     --apiIssuer YOUR_ISSUER_ID
   ```

3. **Process Build**
   - Wait for Apple to process (5-30 minutes)
   - Check **TestFlight** → **iOS Builds** for status

### Step 5.3: Test Purchase Flow

1. **Install TestFlight Build**
   - Invite testers to TestFlight
   - Testers install app via TestFlight app

2. **Sign in as Sandbox Tester**
   - In iOS Settings → App Store
   - Sign out of production Apple ID
   - Sign in with sandbox tester account
   - **Important**: Must use sandbox account for IAP testing

3. **Test Purchase Scenarios**
   
   **Monthly Subscription**:
   - Open app → Navigate to paywall
   - Tap "Subscribe monthly for $4.99"
   - Complete purchase flow
   - Verify subscription activates
   - Check premium features unlock
   
   **Yearly with Trial**:
   - Sign out and sign in with different sandbox tester
   - Open app → Navigate to paywall
   - Tap "Try 3 days free — then $29.99/year"
   - Complete purchase flow
   - Verify trial starts (check FeatureGate)
   - Verify premium features unlock during trial
   - Wait 3 days (or adjust system date) to test trial expiration
   
   **Lifetime Purchase**:
   - Sign out and sign in with different sandbox tester
   - Open app → Navigate to paywall
   - Tap "One-time lifetime $49.99"
   - Complete purchase flow
   - Verify lifetime purchase activates
   - Verify no expiration date

4. **Test Restore Purchases**
   - Delete app
   - Reinstall from TestFlight
   - Tap "Restore Purchase" button
   - Verify previous purchases restore
   - Verify premium features unlock

---

## Phase 6: Supabase Verification

### Step 6.1: Verify Database Schema

1. **Connect to Supabase**
   - Go to: https://supabase.com
   - Sign in to your project
   - Navigate to **SQL Editor**

2. **Check Subscriptions Table**
   - Run query:
   ```sql
   SELECT column_name, data_type, is_nullable
   FROM information_schema.columns
   WHERE table_name = 'subscriptions'
   ORDER BY ordinal_position;
   ```
   
   **Required Columns**:
   - `id` (uuid)
   - `user_id` (uuid)
   - `product_id` (text)
   - `purchase_id` (text)
   - `purchase_date` (timestamptz)
   - `expires_at` (timestamptz, nullable)
   - `raw_receipt` (text, nullable)
   - `trial_start` (timestamptz, nullable)
   - `trial_expires` (timestamptz, nullable)
   - `created_at` (timestamptz)

3. **Add Missing Columns** (if needed)
   ```sql
   ALTER TABLE subscriptions
   ADD COLUMN IF NOT EXISTS trial_start timestamptz,
   ADD COLUMN IF NOT EXISTS trial_expires timestamptz;
   ```

### Step 6.2: Test ServerSubscriptionService

1. **Make Test Purchase**
   - Complete purchase flow in TestFlight app
   - Ensure user is authenticated (logged in)

2. **Verify Record Creation**
   - In Supabase, go to **Table Editor** → `subscriptions`
   - Filter by your test user's `user_id`
   - Verify record exists with:
     - Correct `product_id`
     - Valid `purchase_id` (transaction ID)
     - `purchase_date` set
     - `expires_at` set (for subscriptions)
     - `trial_start` and `trial_expires` set (for yearly with trial)

3. **Test Trial Flags**
   - For yearly subscription purchase:
   - Verify `trial_start` is set to purchase date
   - Verify `trial_expires` is set to 3 days after purchase
   - Verify `expires_at` is set to 1 year after purchase

4. **Test Restore Sync**
   - Restore purchases in app
   - Verify server status matches client status
   - Check `verifySubscriptionRecord()` returns correct status

---

## Phase 7: QA Checklist

### 7.1: Trial Behavior

- [ ] **Trial Start**
  - Purchase yearly subscription
  - Verify trial starts immediately
  - Verify `FeatureGate.currentTier == .premium` during trial
  - Verify premium features unlock

- [ ] **Trial Expiration**
  - Wait 3 days (or adjust system date)
  - Verify trial expires correctly
  - Verify subscription continues (if not cancelled)
  - Verify `FeatureGate` still shows premium (active subscription)

- [ ] **Trial UI**
  - Verify paywall shows "3-day free trial" for yearly
  - Verify trial countdown (if implemented)
  - Verify trial expiration warning (if implemented)

### 7.2: Restore Purchases

- [ ] **Restore Active Subscription**
  - Delete app
  - Reinstall
  - Tap "Restore Purchase"
  - Verify subscription restores
  - Verify premium features unlock

- [ ] **Restore Lifetime Purchase**
  - Delete app
  - Reinstall
  - Tap "Restore Purchase"
  - Verify lifetime purchase restores
  - Verify no expiration date

- [ ] **Restore Multiple Products**
  - Test restoring when user has multiple purchases
  - Verify most recent/active subscription is used

### 7.3: Export Functionality

- [ ] **CSV Export (Premium)**
  - As premium user, export transactions
  - Verify CSV file downloads
  - Verify CSV format matches expected structure:
    - Headers: Date,Type,Amount,Category,Note
    - Date format: yyyy-MM-dd
    - Amount format: decimal (e.g., 4.99)
    - Commas in notes replaced with semicolons

- [ ] **PDF Export (Premium)**
  - As premium user, export transactions
  - Verify PDF file downloads
  - Verify PDF contains:
    - Title
    - Date range
    - Transaction table
    - Proper formatting

- [ ] **Export Gate (Free User)**
  - As free user, attempt export
  - Verify error message shown
  - Verify paywall prompt appears

### 7.4: Backup/Restore

- [ ] **Cloud Backup (Premium)**
  - As premium user, go to Settings
  - Tap "Backup to Cloud"
  - Verify backup completes
  - Verify backup appears in Supabase Storage:
    - Path: `backups/{userId}/backup-{timestamp}.json`
    - File contains transactions, budgets, categories

- [ ] **Cloud Restore (Premium)**
  - Delete some local data
  - Tap "Restore from Backup"
  - Verify restore completes
  - Verify data is restored correctly

- [ ] **Backup Gate (Free User)**
  - As free user, attempt backup
  - Verify error message shown
  - Verify paywall prompt appears

### 7.5: Theme Unlocks

- [ ] **Free Themes**
  - As free user, go to Settings → Appearance
  - Verify only System, Light, Dark themes available
  - Verify "Upgrade" button shown for premium themes

- [ ] **Premium Themes**
  - As premium user, go to Settings → Appearance
  - Verify premium themes available:
    - Emerald
    - Midnight
    - Sunset
  - Select each theme
  - Verify theme applies correctly
  - Verify theme persists after app restart

- [ ] **Theme Persistence**
  - Select premium theme
  - Close app
  - Reopen app
  - Verify theme is still selected

### 7.6: Feature Limits

- [ ] **AI Message Limit (Free)**
  - As free user, send 10 AI messages
  - Verify 11th message shows paywall prompt
  - Verify counter resets at month boundary

- [ ] **Transaction Limit (Free)**
  - As free user, create 200 transactions
  - Verify 201st transaction shows error
  - Verify paywall prompt appears

- [ ] **Unlimited Premium**
  - As premium user, verify:
    - Unlimited AI messages
    - Unlimited transactions
    - No limits on any features

### 7.7: Edge Cases

- [ ] **Network Errors**
  - Disable network during purchase
  - Verify error handling
  - Verify user-friendly error message

- [ ] **Purchase Cancellation**
  - Start purchase flow
  - Cancel at payment prompt
  - Verify app handles cancellation gracefully

- [ ] **Subscription Expiration**
  - Wait for subscription to expire (or use sandbox)
  - Verify user downgrades to free tier
  - Verify premium features lock
  - Verify counters reset

- [ ] **Multiple Devices**
  - Purchase on device A
  - Sign in on device B
  - Verify subscription syncs
  - Verify premium features unlock on device B

---

## Phase 8: Pre-Launch Checklist

### 8.1: Final Verification

- [ ] All IAP products approved by Apple
- [ ] All screenshots uploaded and approved
- [ ] App Store copy matches `PaywallAssets.md`
- [ ] Privacy policy includes AI and backup disclosures
- [ ] CodeMagic build successful
- [ ] TestFlight testing complete
- [ ] All QA checklist items verified
- [ ] Supabase records verified
- [ ] No console errors or warnings
- [ ] App Store Connect metadata complete

### 8.2: Submit for Review

1. **Navigate to App Store Connect**
   - Go to **App Store** → **iOS App**

2. **Select Build**
   - Click **+ Version or Platform**
   - Enter version number (e.g., 1.0.0)
   - Select build from TestFlight

3. **Complete App Information**
   - Verify all required fields filled
   - Upload screenshots if not done
   - Add app description
   - Add keywords
   - Add support URL

4. **Submit for Review**
   - Click **Submit for Review**
   - Answer export compliance questions
   - Submit

5. **Monitor Review Status**
   - Check review status daily
   - Respond to any reviewer questions
   - Typical review time: 24-48 hours

---

## Troubleshooting

### Common Issues

**Issue**: IAP products not appearing in app
- **Solution**: Verify product IDs match exactly (case-sensitive)
- **Solution**: Ensure products are approved in App Store Connect
- **Solution**: Wait 24 hours after creating products

**Issue**: Sandbox purchases not working
- **Solution**: Ensure signed in with sandbox tester account in Settings
- **Solution**: Verify sandbox tester is active in App Store Connect
- **Solution**: Clear app data and reinstall

**Issue**: Environment variables not loading
- **Solution**: Verify variables are marked as "Secure" in CodeMagic
- **Solution**: Check build script is running
- **Solution**: Verify Info.plist keys match variable names

**Issue**: Supabase records not creating
- **Solution**: Verify user is authenticated
- **Solution**: Check RLS policies allow inserts
- **Solution**: Verify `ServerSubscriptionService` is called after purchase

**Issue**: Trial not detected
- **Solution**: Verify intro offer is configured in App Store Connect
- **Solution**: Check `PurchaseManager` is detecting `introOffer`
- **Solution**: Verify trial dates are calculated correctly

---

## Support Resources

- **App Store Connect Help**: https://help.apple.com/app-store-connect/
- **CodeMagic Documentation**: https://docs.codemagic.io/
- **Supabase Documentation**: https://supabase.com/docs
- **StoreKit 2 Guide**: https://developer.apple.com/documentation/storekit

---

*Last Updated: [Date]*
*Version: 1.0*

