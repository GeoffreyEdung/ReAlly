# ReAlly App - Testing Guide for Client

## What's Been Implemented (60% Complete)

### ✅ Frontend & UI

- Complete onboarding flow (Splash, Login, Signup)
- Role selection (Broker, Ally, Sign Wrangler)
- Email verification system
- Broker dashboard and service booking
- Ally profile with service categories
- Sign Wrangler flows
- Navigation between all screens

### ✅ Firebase Integration

- User authentication (signup/login)
- Email verification
- Firestore database for user data
- Firebase Storage for images (profiles, portfolios, compliance docs)
- Role-based access control

### ✅ Key Features

- **Service Categories**: 12 standard categories + custom category support
- **Compliance Agreements**: Different agreements for each user type
- **My Ally Feature**: Save preferred Allies to get 10% fee vs 20%
- **Pricing Display**: Shows platform fees (10% or 20%)
- **Profile Management**: Full profile editing with image uploads

### ⚠️ Still in Development (Backend - 40%)

- Stripe payment processing
- Real-time job tracking
- Revenue calculations and splits
- Admin dashboard accounting
- Notifications system
- Booking history queries
- Photo verification for jobs
- Advanced analytics

## How to Test the APK

### Installation

1. Enable "Install from Unknown Sources" on your Android device
2. Transfer the APK file to your device
3. Tap the APK file and install

### Test Accounts

Create test accounts for each role:

- **Broker** - to book services
- **Ally** - to offer services
- **Sign Wrangler** - for sign jobs

### Testing Checklist

#### 1. Signup & Email Verification

- [ ] Sign up as Broker
- [ ] Verify email works
- [ ] Sign up as Ally
- [ ] Sign up as Sign Wrangler
- [ ] Check document upload (license, insurance)

#### 2. Profile Setup

- [ ] Update broker profile
- [ ] Update ally profile (add services, pricing)
- [ ] Test custom category creation
- [ ] Upload portfolio images

#### 3. Service Booking Flow

- [ ] Browse available services
- [ ] Select an Ally
- [ ] View Ally profile
- [ ] Save as "My Ally"
- [ ] Check fee difference (10% vs 20%)

#### 4. Navigation

- [ ] Test all bottom tabs
- [ ] Test settings screens
- [ ] Test back navigation

## Known Limitations (Normal for Testing Phase)

1. **Hardcoded Data**: Some screens show placeholder stats (e.g., "3 ongoing jobs")

   - This will be connected to real data in backend phase

2. **Limited Service List**: Only shows Installer and Photography

   - Will be expanded to all 12 categories

3. **No Actual Payments**: Stripe integration pending

   - UI shows pricing but won't process payments yet

4. **No Real Bookings**: Booking flow exists but doesn't create actual jobs
   - Booking system will be built in backend phase

## Feedback Needed

Please test and provide feedback on:

### UI/UX

- [ ] Is navigation intuitive?
- [ ] Are colors and fonts appropriate?
- [ ] Is text readable?
- [ ] Are buttons/fields easy to tap?

### Flows

- [ ] Is signup process clear?
- [ ] Is service selection easy?
- [ ] Do screens flow logically?

### Missing Features

- [ ] Any UI elements missing?
- [ ] Any confusing labels?
- [ ] Any features you expected but didn't see?

### Bugs

- [ ] Any crashes?
- [ ] Any screens that don't load?
- [ ] Any buttons that don't work?

## How to Report Issues

For each issue, please note:

1. **Screen name** where issue occurred
2. **User type** you were testing as (Broker/Ally/Sign Wrangler)
3. **What you expected** to happen
4. **What actually happened**
5. **Screenshot** if possible

---

**Next Phase**: Once you approve the frontend and UI, we'll proceed with:

- Complete payment processing
- Job tracking and management
- Revenue calculations
- Admin features
- Real-time notifications
