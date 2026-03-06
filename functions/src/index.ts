import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Stripe from "stripe";

admin.initializeApp();

// Initialize Stripe with Secret Key from environment variables
// Make sure to set this using: firebase functions:config:set stripe.secret="sk_live_..."
const stripe = new Stripe(process.env.STRIPE_SECRET_KEY || "", {
  apiVersion: "2023-08-16",
});

/**
 * Creates a Stripe Customer when a new user signs up via Firebase Auth.
 */
export const createStripeCustomer = functions.auth
  .user()
  .onCreate(async (user) => {
    const customer = await stripe.customers.create({
      email: user.email,
      metadata: {
        firebaseUID: user.uid,
        role: "unknown", // can be updated later via profile
      },
    });

    // Save the Stripe DB ID to Firestore
    await admin.firestore().collection("users").doc(user.uid).update({
      stripeCustomerId: customer.id,
    });

    return customer;
  });

/**
 * Creates a Payment Intent and returns specific parameters for the mobile Payment Sheet.
 * Expects: { amount: number, currency: string, description: string }
 */
export const createPaymentIntent = functions.https.onCall(
  async (data, context) => {
    // Basic Rate Limiting Check
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "The function must be called while authenticated.",
      );
    }
    const uid = context.auth.uid;

    const now = Date.now();
    const COOLDOWN_MS = 10000; // 10 second cool down

    const rateLimitDoc = await admin
      .firestore()
      .collection("rateLimits")
      .doc(uid)
      .get();
    const rateLimitData = rateLimitDoc.data();

    if (rateLimitData && now - rateLimitData.lastCall < COOLDOWN_MS) {
      const waitTime = Math.ceil(
        (COOLDOWN_MS - (now - rateLimitData.lastCall)) / 1000,
      );
      throw new functions.https.HttpsError(
        "resource-exhausted",
        `Rate limit exceeded. Please wait ${waitTime} more seconds before retrying.`,
      );
    }

    await admin
      .firestore()
      .collection("rateLimits")
      .doc(uid)
      .set(
        {
          lastCall: now,
          callCount: (rateLimitData?.callCount || 0) + 1,
        },
        { merge: true },
      );

    const userDoc = await admin.firestore().collection("users").doc(uid).get();

    // 1. Get or Create Stripe Customer
    let customerId = userDoc.data()?.stripeCustomerId;
    if (!customerId) {
      const userEmail = context.auth.token.email || "unknown@really.app";
      const customer = await stripe.customers.create({
        email: userEmail,
        metadata: { firebaseUID: uid },
      });
      customerId = customer.id;
      await admin.firestore().collection("users").doc(uid).update({
        stripeCustomerId: customerId,
      });
    }

    // 2. Create Ephemeral Key (Required for Payment Sheet)
    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customerId },
      { apiVersion: "2023-08-16" },
    );

    // 3. Create Payment Intent
    const amount = data.amount || 1000; // default 10.00
    const currency = data.currency || "usd";

    const paymentIntent = await stripe.paymentIntents.create({
      amount: amount,
      currency: currency,
      customer: customerId,
      description: data.description || "ReAlly Service Payment",
      automatic_payment_methods: {
        enabled: true,
      },
      metadata: {
        firebaseUID: uid,
        ...data.metadata, // pass through any booking IDs etc
      },
    });

    return {
      paymentIntent: paymentIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customer: customerId,
      publishableKey: process.env.STRIPE_PUBLISHABLE_KEY, // Optional to return from here
    };
  },
);
