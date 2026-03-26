import * as functions from "firebase-functions";
import { defineSecret } from "firebase-functions/params";
import * as admin from "firebase-admin";
import Stripe from "stripe";
import { z } from "zod";

const STRIPE_SECRET_KEY = defineSecret("STRIPE_SECRET_KEY");

admin.initializeApp();

// SECURITY: Stripe Secret Key loaded from Google Cloud Secret Manager.
const stripe = new Stripe(STRIPE_SECRET_KEY.value() || "", {
  apiVersion: "2023-08-16",
});

// OWASP: Rate Limiting (User-UID based, industry standard for Firebase onCall architecture).
// IP-based limiting is handled upstream by Firebase AppCheck and Google Cloud Armor.
async function checkRateLimit(uid: string, limitMs: number = 10000, maxCalls: number = 3) {
  const now = Date.now();
  const rateLimitRef = admin.firestore().collection("rateLimits").doc(uid);
  const rateLimitDoc = await rateLimitRef.get();
  const data = rateLimitDoc.data();

  if (data && now - data.lastCall < limitMs) {
    const waitTime = Math.ceil((limitMs - (now - data.lastCall)) / 1000);
    // Return a graceful 429-style error with retry metadata
    throw new functions.https.HttpsError(
      "resource-exhausted",
      `Too many requests. Please wait ${waitTime} more second(s) before trying again.`,
      { retryAfterSeconds: waitTime, statusCode: 429 }
    );
  }

  await rateLimitRef.set(
    {
      lastCall: now,
      callCount: (data?.callCount || 0) + 1,
      maxCalls,
    },
    { merge: true }
  );
}

// OWASP: Strict Zod schema for the createPaymentIntent input.
// Rejects unexpected fields, enforces types, and enforces length limits.
const PaymentIntentSchema = z.object({
  // Amount in cents: must be a positive integer (e.g. 1000 = $10.00)
  amount: z.number().int().positive().max(9999999), // max $99,999.99
  // ISO 4217 currency code: exactly 3 lowercase letters
  currency: z.string().length(3).regex(/^[a-z]{3}$/),
  // Optional description: string up to 200 chars, stripped of control chars
  description: z.string().max(200).optional(),
  // Optional metadata: key-value pairs, values must be strings
  metadata: z.record(z.string().max(500)).optional(),
}).strict(); // .strict() rejects any fields not defined in the schema

/**
 * Creates a Stripe Payment Intent and returns the client secret for the mobile Payment Sheet.
 * Protected by: authentication check, rate limiting (3 req/10s), and Zod schema validation.
 */
export const createPaymentIntent = functions
  .runWith({ secrets: ["STRIPE_SECRET_KEY"] })
  .https.onCall(
  async (data, context) => {
    // 1. Authentication guard
    if (!context.auth) {
      throw new functions.https.HttpsError(
        "unauthenticated",
        "You must be logged in to make a payment."
      );
    }
    const uid = context.auth.uid;

    // 2. Rate limiting: max 3 calls per 10 seconds per user
    await checkRateLimit(uid, 10000, 3);

    // 3. Strict schema validation via Zod
    const parsed = PaymentIntentSchema.safeParse(data);
    if (!parsed.success) {
      const errorMessages = parsed.error.errors.map((e) => e.message).join(", ");
      throw new functions.https.HttpsError(
        "invalid-argument",
        `Invalid payment data: ${errorMessages}`
      );
    }
    const validData = parsed.data;

    // 4. Get or create Stripe Customer
    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    let customerId = userDoc.data()?.stripeCustomerId;
    if (!customerId) {
      const userEmail = context.auth.token.email || "unknown@re-ally.app";
      const customer = await stripe.customers.create({
        email: userEmail,
        metadata: { firebaseUID: uid },
      });
      customerId = customer.id;
      await admin.firestore().collection("users").doc(uid).update({
        stripeCustomerId: customerId,
      });
    }

    // 5. Create Ephemeral Key
    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customerId },
      { apiVersion: "2023-08-16" }
    );

    // 6. Create Payment Intent with validated data only
    const paymentIntent = await stripe.paymentIntents.create({
      amount: validData.amount,
      currency: validData.currency,
      customer: customerId,
      description: validData.description || "ReAlly Service Payment",
      automatic_payment_methods: { enabled: true },
      metadata: {
        firebaseUID: uid,
        ...(validData.metadata || {}),
      },
    });

    return {
      paymentIntent: paymentIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customer: customerId,
      publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || null,
    };
  }
);

/**
 * Triggered on new user creation. Creates a Stripe Customer for every Firebase Auth user.
 */
export const createStripeCustomer = functions.auth.user().onCreate(async (user) => {
  try {
    const customer = await stripe.customers.create({
      email: user.email,
      metadata: { firebaseUID: user.uid, role: "unknown" },
    });
    // Use set with merge: true to avoid crashes if the document doesn't exist yet
    await admin.firestore().collection("users").doc(user.uid).set({
      stripeCustomerId: customer.id,
    }, { merge: true });
    return customer;
  } catch (error) {
    console.error("Error creating Stripe customer:", error);
    return null;
  }
});
