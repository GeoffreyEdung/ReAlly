import * as functions from "firebase-functions/v1";
import { defineSecret } from "firebase-functions/params";
import * as admin from "firebase-admin";
import Stripe from "stripe";
import { z } from "zod";

const STRIPE_SECRET_KEY = defineSecret("STRIPE_SECRET_KEY");

admin.initializeApp();

function getStripe(): Stripe {
  return new Stripe(STRIPE_SECRET_KEY.value() || "", {
    apiVersion: "2023-08-16",
  });
}

/**
 * OWASP-compliant Rate Limiter (UID + IP fallback).
 * Stores call counts in Firestore to prevent automated/bot attacks.
 */
async function checkRateLimit(uid: string | null, ip: string | null, windowMs: number, maxCalls: number) {
  const now = Date.now();
  const identifier = uid || ip || "anonymous";
  const rateLimitRef = admin.firestore().collection("rateLimits").doc(identifier);
  
  const doc = await rateLimitRef.get();
  const data = doc.data();

  if (data) {
    if (now - data.lastCall > windowMs) {
      await rateLimitRef.set({ lastCall: now, callCount: 1 }, { merge: true });
      return;
    }

    if (data.callCount >= maxCalls) {
      const wait = Math.ceil((windowMs - (now - data.lastCall)) / 1000);
      throw new functions.https.HttpsError(
        "resource-exhausted",
        `Too many requests. Please wait ${wait} second(s).`,
        { retryAfterSeconds: wait }
      );
    }
  }

  await rateLimitRef.set(
    { lastCall: now, callCount: admin.firestore.FieldValue.increment(1), ip },
    { merge: true }
  );
}

/**
 * High-Security Callable Wrapper.
 * Automatically enforces: Auth, Rate Limiting, and Zod Schema Validation.
 */
function securedCallable<T extends z.ZodTypeAny>(
  schema: T, 
  handler: (data: z.infer<T>, context: functions.https.CallableContext) => Promise<any>,
  rateLimit: { windowMs: number, maxCalls: number } = { windowMs: 60000, maxCalls: 10 } // Default: 10 calls/min
) {
  return functions.runWith({ secrets: ["STRIPE_SECRET_KEY"] }).https.onCall(async (data: any, context: functions.https.CallableContext) => {
    // 1. Auth Guard
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }

    // 2. Rate Limit
    await checkRateLimit(context.auth.uid, context.rawRequest?.ip || null, rateLimit.windowMs, rateLimit.maxCalls);

    // 3. Schema Validation
    const parsed = schema.safeParse(data);
    if (!parsed.success) {
      throw new functions.https.HttpsError(
        "invalid-argument", 
        `Validation failed: ${parsed.error.errors.map(e => e.message).join(", ")}`
      );
    }

    return handler(parsed.data, context);
  });
}

function publicCallable<T extends z.ZodTypeAny>(
  schema: T,
  handler: (data: z.infer<T>, context: functions.https.CallableContext) => Promise<any>,
  rateLimit: { windowMs: number, maxCalls: number } = { windowMs: 60000, maxCalls: 5 } // Default: 5 calls/min for public
) {
  return functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
    // 1. Rate Limit (IP only for public)
    await checkRateLimit(null, context.rawRequest?.ip || null, rateLimit.windowMs, rateLimit.maxCalls);

    // 2. Schema Validation
    const parsed = schema.safeParse(data);
    if (!parsed.success) {
      throw new functions.https.HttpsError(
        "invalid-argument",
        `Validation failed: ${parsed.error.errors.map(e => e.message).join(", ")}`
      );
    }

    return handler(parsed.data, context);
  });
}

// --- SCHEMAS ---

const PaymentIntentSchema = z.object({
  amount: z.number().int().positive().max(999999),
  currency: z.string().length(3).regex(/^[a-z]{3}$/),
  description: z.string().max(100).optional(),
  // email and metadata are optional — sent by client but resolved via auth context server-side
  email: z.string().email().max(100).optional(),
  metadata: z.record(z.string()).optional(),
}).strict();

const UpdateProfileSchema = z.object({
  fullName: z.string().min(3).max(50).transform(v => v.trim()),
  about: z.string().max(500).optional().transform(v => v?.trim()),
  brokerageName: z.string().max(100).optional().transform(v => v?.trim()),
  licenseNumber: z.string().max(50).optional().transform(v => v?.trim()),
  photoURL: z.string().url(),
}).strict();

const JoinWaitlistSchema = z.object({
  email: z.string().email().max(100),
  role: z.enum(["ally", "signWrangler"]),
}).strict();

// --- FUNCTIONS ---

/**
 * Create Stripe Payment Intent.
 * Secured with Auth, Rate Limiting (Strict), and Payload Sanitization.
 */
export const createPaymentIntent = securedCallable(
  PaymentIntentSchema,
  async (data, context) => {
    const uid = context.auth!.uid;
    const stripe = getStripe(); // Single instance per invocation

    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    let customerId = userDoc.data()?.stripeCustomerId;

    if (!customerId) {
      const customer = await stripe.customers.create({
        email: context.auth!.token.email || "unknown@re-ally.app",
        metadata: { firebaseUID: uid },
      });
      customerId = customer.id;
      await admin.firestore().collection("users").doc(uid).set({ stripeCustomerId: customerId }, { merge: true });
    }

    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customerId },
      { apiVersion: "2023-08-16" }
    );

    const paymentIntent = await stripe.paymentIntents.create({
      amount: data.amount,
      currency: data.currency,
      customer: customerId,
      description: data.description || "ReAlly Service Payment",
      automatic_payment_methods: { enabled: true },
      metadata: { firebaseUID: uid, ...(data.metadata ?? {}) },
    });

    return {
      paymentIntent: paymentIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customer: customerId,
    };
  }
);

/**
 * Update Professional Profile.
 * Ensures that identity data is sanitized and validated on the server.
 */
export const updateProfile = securedCallable(UpdateProfileSchema, async (data, context) => {
  const uid = context.auth!.uid;
  await admin.firestore().collection("users").doc(uid).set(data, { merge: true });
  return { success: true };
});

/**
 * Join the Waitlist (Public Endpoint).
 * Enforces strict rate limiting and schema validation to prevent spam.
 */
export const joinWaitlist = publicCallable(JoinWaitlistSchema, async (data, context) => {
  await admin.firestore().collection("waitlist").add({
    email: data.email.toLowerCase(),
    userType: data.role,
    requestedAt: admin.firestore.FieldValue.serverTimestamp(),
    status: "pending",
    ip: context.rawRequest?.ip || "unknown",
  });
  return { success: true };
}, { windowMs: 3600000, maxCalls: 3 }); // Strict: 3 requests per hour per IP

/**
 * Auth Trigger: Create Stripe Customer on signup.
 */
export const createStripeCustomer = functions.runWith({ secrets: ["STRIPE_SECRET_KEY"] }).auth.user().onCreate(async (user) => {
  try {
    const stripe = getStripe();
    const customer = await stripe.customers.create({ email: user.email, metadata: { firebaseUID: user.uid } });
    await admin.firestore().collection("users").doc(user.uid).set({ stripeCustomerId: customer.id }, { merge: true });
  } catch (error) {
    console.error("Stripe customer creation failed:", error);
  }
});

/**
 * Firestore Trigger: Maintain aggregate user counts for ratio regulation.
 * Increments the role counter when a new user document is created.
 */
export const onUserCreated = functions.firestore
  .document("users/{userId}")
  .onCreate(async (snapshot) => {
    const data = snapshot.data();
    const role = data?.userType;
    if (!role) return;

    const statsRef = admin.firestore().collection("system").doc("stats");
    const increment = admin.firestore.FieldValue.increment(1);

    const update: any = {};
    if (role === "broker") update.brokerCount = increment;
    if (role === "ally") update.allyCount = increment;
    if (role === "signWrangler") update.wranglerCount = increment;

    if (Object.keys(update).length > 0) {
      await statsRef.set(update, { merge: true });
    }
  });

/**
 * Firestore Trigger: Maintain aggregate user counts for ratio regulation.
 * Decrements the role counter when a user document is deleted.
 */
export const onUserDeleted = functions.firestore
  .document("users/{userId}")
  .onDelete(async (snapshot) => {
    const data = snapshot.data();
    const role = data?.userType;
    if (!role) return;

    const statsRef = admin.firestore().collection("system").doc("stats");
    const decrement = admin.firestore.FieldValue.increment(-1);

    const update: any = {};
    if (role === "broker") update.brokerCount = decrement;
    if (role === "ally") update.allyCount = decrement;
    if (role === "signWrangler") update.wranglerCount = decrement;

    if (Object.keys(update).length > 0) {
      await statsRef.set(update, { merge: true });
    }
  });

/**
 * Manual/Admin trigger: Sync all user counts.
 * Useful for initializing or correcting the stats document.
 */
export const syncUserStats = securedCallable(z.any(), async (data, context) => {
  // 1. Double-check Admin role
  const adminDoc = await admin.firestore().collection("users").doc(context.auth!.uid).get();
  if (adminDoc.data()?.userType !== "admin") {
    throw new functions.https.HttpsError("permission-denied", "Access denied.");
  }

  const users = await admin.firestore().collection("users").get();
  let brokers = 0;
  let allies = 0;
  let wranglers = 0;

  users.forEach((doc) => {
    const role = doc.data().userType;
    if (role === "broker") brokers++;
    else if (role === "ally") allies++;
    else if (role === "signWrangler") wranglers++;
  });

  await admin.firestore().collection("system").doc("stats").set({
    brokerCount: brokers,
    allyCount: allies,
    wranglerCount: wranglers,
    lastSynced: admin.firestore.FieldValue.serverTimestamp(),
  });

  return { success: true, counts: { brokers, allies, wranglers } };
}, { windowMs: 300000, maxCalls: 2 }); // Admin only, 2 times / 5 mins
