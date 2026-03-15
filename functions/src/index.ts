import * as functions from "firebase-functions";
import * as admin from "firebase-admin";
import Stripe from "stripe";

admin.initializeApp();

// Initialize Stripe with Secret Key from environment variables
// Make sure to set this using: firebase functions:config:set stripe.secret="sk_live_..."
const stripe = new Stripe(process.env.STRIPE_SECRET_KEY || "", {
  apiVersion: "2023-08-16",
});

// Rate Limiting Utility
async function checkRateLimit(uid: string, limitMs: number = 5000) {
  const now = Date.now();
  const rateLimitDoc = await admin.firestore().collection("rateLimits").doc(uid).get();
  const rateLimitData = rateLimitDoc.data();

  if (rateLimitData && now - rateLimitData.lastCall < limitMs) {
    const waitTime = Math.ceil((limitMs - (now - rateLimitData.lastCall)) / 1000);
    throw new functions.https.HttpsError(
      "resource-exhausted",
      `Rate limit exceeded. Please wait ${waitTime} more seconds.`,
    );
  }

  await admin.firestore().collection("rateLimits").doc(uid).set(
    {
      lastCall: now,
      callCount: (rateLimitData?.callCount || 0) + 1,
    },
    { merge: true },
  );
}

// Simple Backend Sanitizer
function sanitizeInput(input: any): any {
  if (typeof input === "string") {
    return input.replace(/[\x00-\x1F\x7F]/g, "").trim();
  }
  if (Array.isArray(input)) {
    return input.map(sanitizeInput);
  }
  if (typeof input === "object" && input !== null) {
    const sanitized: any = {};
    for (const key in input) {
      if (Object.prototype.hasOwnProperty.call(input, key)) {
        sanitized[key] = sanitizeInput(input[key]);
      }
    }
    return sanitized;
  }
  return input;
}

/**
 * Creates a Stripe Customer when a new user signs up via Firebase Auth.
 */
export const createStripeCustomer = functions.auth
  .user()
  .onCreate(async (user) => {
    try {
      const customer = await stripe.customers.create({
        email: user.email,
        metadata: {
          firebaseUID: user.uid,
          role: "unknown",
        },
      });

      await admin.firestore().collection("users").doc(user.uid).update({
        stripeCustomerId: customer.id,
      });

      return customer;
    } catch (error) {
      console.error("Error creating stripe customer:", error);
      return null;
    }
  });

/**
 * Creates a Payment Intent and returns specific parameters for the mobile Payment Sheet.
 */
export const createPaymentIntent = functions.https.onCall(
  async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "The function must be called while authenticated.",
      );
    }
    const uid = context.auth.uid;

    // Apply Rate Limiting
    await checkRateLimit(uid, 10000); // 10 second cooldown

    // Sanitize Data
    const sanitizedData = sanitizeInput(data);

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

    // 2. Create Ephemeral Key
    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customerId },
      { apiVersion: "2023-08-16" },
    );

    // 3. Create Payment Intent
    const amount = sanitizedData.amount || 1000;
    const currency = sanitizedData.currency || "usd";

    const paymentIntent = await stripe.paymentIntents.create({
      amount: amount,
      currency: currency,
      customer: customerId,
      description: sanitizedData.description || "ReAlly Service Payment",
      automatic_payment_methods: {
        enabled: true,
      },
      metadata: {
        firebaseUID: uid,
        ...sanitizedData.metadata,
      },
    });

    return {
      paymentIntent: paymentIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customer: customerId,
      // Do not return publishable key if it can be avoided, or ensure it is the correct environment one
      publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || null,
    };
  },
);
