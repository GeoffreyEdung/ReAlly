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

function securedCallable<T extends z.ZodTypeAny>(
  schema: T, 
  handler: (data: z.infer<T>, context: functions.https.CallableContext) => Promise<any>,
  rateLimit: { windowMs: number, maxCalls: number } = { windowMs: 60000, maxCalls: 10 }
) {
  return functions.runWith({ secrets: ["STRIPE_SECRET_KEY"] }).https.onCall(async (data: any, context: functions.https.CallableContext) => {
    if (!context.auth) {
      throw new functions.https.HttpsError("unauthenticated", "Login required.");
    }

    await checkRateLimit(context.auth.uid, context.rawRequest?.ip || null, rateLimit.windowMs, rateLimit.maxCalls);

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
  rateLimit: { windowMs: number, maxCalls: number } = { windowMs: 60000, maxCalls: 5 }
) {
  return functions.https.onCall(async (data: any, context: functions.https.CallableContext) => {
    await checkRateLimit(null, context.rawRequest?.ip || null, rateLimit.windowMs, rateLimit.maxCalls);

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

const PaymentIntentSchema = z.object({
  amount: z.number().int().positive().max(999999),
  currency: z.string().length(3).regex(/^[a-z]{3}$/),
  description: z.string().max(100).optional(),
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

export const createPaymentIntent = securedCallable(
  PaymentIntentSchema,
  async (data, context) => {
    const uid = context.auth!.uid;
    const stripe = getStripe();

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

const SetupIntentSchema = z.any();

export const createSetupIntent = securedCallable(
  SetupIntentSchema,
  async (data, context) => {
    const uid = context.auth!.uid;
    const stripe = getStripe();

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

    const setupIntent = await stripe.setupIntents.create({
      customer: customerId,
      automatic_payment_methods: { enabled: true },
      usage: "off_session",
    });

    return {
      setupIntent: setupIntent.client_secret,
      ephemeralKey: ephemeralKey.secret,
      customer: customerId,
    };
  }
);

export const updateProfile = securedCallable(UpdateProfileSchema, async (data, context) => {
  const uid = context.auth!.uid;
  await admin.firestore().collection("users").doc(uid).set(data, { merge: true });
  return { success: true };
});

export const joinWaitlist = publicCallable(JoinWaitlistSchema, async (data, context) => {
  await admin.firestore().collection("waitlist").add({
    email: data.email.toLowerCase(),
    userType: data.role,
    requestedAt: admin.firestore.FieldValue.serverTimestamp(),
    status: "pending",
    ip: context.rawRequest?.ip || "unknown",
  });
  return { success: true };
}, { windowMs: 3600000, maxCalls: 3 });

export const createStripeCustomer = functions.runWith({ secrets: ["STRIPE_SECRET_KEY"] }).auth.user().onCreate(async (user) => {
  try {
    const stripe = getStripe();
    const customer = await stripe.customers.create({ email: user.email, metadata: { firebaseUID: user.uid } });
    await admin.firestore().collection("users").doc(user.uid).set({ stripeCustomerId: customer.id }, { merge: true });
  } catch (error) {
    console.error("Stripe customer creation failed:", error);
  }
});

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

export const syncUserStats = securedCallable(z.any(), async (data, context) => {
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
}, { windowMs: 300000, maxCalls: 2 });

const ConnectOnboardingSchema = z.any();

export const createConnectOnboardingLink = securedCallable(
  ConnectOnboardingSchema,
  async (data, context) => {
    const uid = context.auth!.uid;
    const stripe = getStripe();

    const userDocRef = admin.firestore().collection("users").doc(uid);
    const userDoc = await userDocRef.get();
    const userData = userDoc.data();

    if (!userData) {
      throw new functions.https.HttpsError("not-found", "User not found");
    }

    let stripeAccountId = userData.stripeAccountId;

    // 1. Create a Stripe Express account if it doesn't exist
    if (!stripeAccountId) {
      const account = await stripe.accounts.create({
        type: "express",
        email: context.auth!.token.email,
        metadata: { firebaseUID: uid },
        capabilities: {
          transfers: { requested: true },
        },
      });
      stripeAccountId = account.id;
      await userDocRef.set({ stripeAccountId }, { merge: true });
    }

    // 2. Create an Account Link for onboarding
    const accountLink = await stripe.accountLinks.create({
      account: stripeAccountId,
      refresh_url: "https://re-ally.app/payouts/refresh",
      return_url: "https://re-ally.app/payouts/return",
      type: "account_onboarding",
    });

    return { url: accountLink.url };
  }
);

export const checkConnectStatus = securedCallable(
  ConnectOnboardingSchema,
  async (data, context) => {
    const uid = context.auth!.uid;
    const stripe = getStripe();

    const userDocRef = admin.firestore().collection("users").doc(uid);
    const userDoc = await userDocRef.get();
    const userData = userDoc.data();

    if (!userData || !userData.stripeAccountId) {
      return { isSetupComplete: false };
    }

    // 3. Retrieve the Stripe Account to check status
    const account = await stripe.accounts.retrieve(userData.stripeAccountId);
    
    // An account is fully onboarded if charges and payouts are enabled
    const isSetupComplete = account.charges_enabled && account.payouts_enabled;

    // Update Firestore so the client knows
    await userDocRef.set({ stripeConnectSetupComplete: isSetupComplete }, { merge: true });

    return { isSetupComplete };
  }
);

// ─────────────────────────────────────────────────────────────
//  PUSH NOTIFICATIONS
// ─────────────────────────────────────────────────────────────

/**
 * Fires whenever an in-app notification document is created.
 * Reads the target user's FCM token from their Firestore profile
 * and delivers a real device push notification.
 */
export const onNotificationCreated = functions.firestore
  .document("notifications/{notificationId}")
  .onCreate(async (snapshot) => {
    const data = snapshot.data();
    if (!data) return;

    const { userId, title, body } = data;
    if (!userId || !title || !body) return;

    try {
      const userDoc = await admin.firestore().collection("users").doc(userId).get();
      const userData = userDoc.data();
      const fcmToken: string | undefined = userData?.fcmToken;

      if (userData?.notificationsEnabled === false) {
        console.log(`Push notifications muted for user ${userId} — skipping push.`);
        return;
      }

      if (!fcmToken) {
        console.log(`No FCM token for user ${userId} — skipping push.`);
        return;
      }

      const message: admin.messaging.Message = {
        token: fcmToken,
        notification: {
          title: title as string,
          body: body as string,
        },
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
            },
          },
        },
        android: {
          priority: "high",
          notification: {
            sound: "default",
          },
        },
      };

      await admin.messaging().send(message);
      console.log(`Push sent to ${userId}`);
    } catch (err) {
      console.error("Push notification error:", err);
    }
  });

/**
 * Fires when a new chat message is created in ANY messages sub-collection
 * (bookings/{id}/messages or signJobs/{id}/messages).
 * Delivers a push notification to the message recipient.
 */
export const onNewMessage = functions.firestore
  .document("{parentCollection}/{parentId}/messages/{messageId}")
  .onCreate(async (snapshot) => {
    const data = snapshot.data();
    if (!data) return;

    const { receiverId, senderName, text } = data;
    if (!receiverId || !text) return;

    try {
      const userDoc = await admin.firestore().collection("users").doc(receiverId).get();
      const userData = userDoc.data();
      const fcmToken: string | undefined = userData?.fcmToken;

      if (userData?.notificationsEnabled === false) {
        console.log(`Push notifications muted for user ${receiverId} — skipping push.`);
        return;
      }

      if (!fcmToken) {
        console.log(`No FCM token for user ${receiverId} — skipping push.`);
        return;
      }

      const message: admin.messaging.Message = {
        token: fcmToken,
        notification: {
          title: `New message from ${senderName ?? "Someone"}`,
          body: (text as string).substring(0, 200),
        },
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
            },
          },
        },
        android: {
          priority: "high",
          notification: {
            sound: "default",
          },
        },
      };

      await admin.messaging().send(message);
      console.log(`Chat push sent to ${receiverId}`);
    } catch (err) {
      console.error("Chat push notification error:", err);
    }
  });
export const sendNotifyOnNewSignJob = functions.firestore
  .document("signJobs/{jobId}")
  .onCreate(async (snap, context) => {
    try {
      const data = snap.data();
      const address = data?.address || "A new location";
      const isInstall = data?.isInstall ?? true;
      const jobType = isInstall ? "Sign Install" : "Sign Removal";

      const message: admin.messaging.Message = {
        topic: "all_wranglers",
        notification: {
          title: `New ${jobType} Job Available!`,
          body: `A new sign job is available at ${address}. Tap to claim it!`,
        },
        apns: {
          payload: {
            aps: {
              sound: "default",
              badge: 1,
            },
          },
        },
        android: {
          priority: "high",
          notification: {
            sound: "default",
          },
        },
      };

      await admin.messaging().send(message);
      console.log(`New sign job push sent to all_wranglers topic`);
    } catch (err) {
      console.error("Sign job push notification error:", err);
    }
  });
