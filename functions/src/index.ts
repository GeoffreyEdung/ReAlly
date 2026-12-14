import * as functions from "firebase-functions/v1";
import { defineSecret } from "firebase-functions/params";
import * as admin from "firebase-admin";
import Stripe from "stripe";
import { z } from "zod";
import * as crypto from "crypto";

const STRIPE_SECRET_KEY = defineSecret("STRIPE_SECRET_KEY");

admin.initializeApp();

function getStripe(): Stripe {
  return new Stripe((STRIPE_SECRET_KEY.value() || "").trim(), {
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

    const parsed = schema.safeParse(data ?? {});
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

    const parsed = schema.safeParse(data ?? {});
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
  fullName: z.string().min(2).max(100).optional(),
  email: z.string().email().max(100),
  phone: z.string().max(20).optional(),
  address: z.string().max(200).optional(),
  driversLicense: z.string().max(50).optional(),
  portfolioUrl: z.string().url().max(200).optional(),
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
      paymentIntentId: paymentIntent.id,
      ephemeralKey: ephemeralKey.secret,
      customer: customerId,
    };
  }
);

const SetupIntentSchema = z.object({}).strict();

export const createSetupIntent = securedCallable(
  SetupIntentSchema,
  async (data, context) => {
    const uid = context.auth!.uid;
    const stripe = getStripe();

    try {
      const userDoc = await admin.firestore().collection("users").doc(uid).get();
      let customerId = userDoc.data()?.stripeCustomerId;

      if (!customerId) {
        const email = context.auth!.token.email;
        if (!email) {
          throw new functions.https.HttpsError("failed-precondition", "Your account does not have an email address. Please contact support.");
        }
        const customer = await stripe.customers.create({
          email,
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
        payment_method_types: ["card"],
        usage: "off_session",
      });

      return {
        setupIntent: setupIntent.client_secret,
        ephemeralKey: ephemeralKey.secret,
        customer: customerId,
      };
    } catch (err: any) {
      console.error("Stripe setup intent error:", err);
      if (err instanceof functions.https.HttpsError) throw err;
      const stripeMsg = err?.raw?.message || err?.message || "An unexpected error occurred.";
      
      if (stripeMsg.includes("No such customer")) {
        await admin.firestore().collection("users").doc(uid).update({ stripeCustomerId: admin.firestore.FieldValue.delete() });
        
        // Auto-heal: Create a fresh customer and retry the setup intent
        const email = context.auth!.token.email || "unknown@re-ally.app";
        const freshCustomer = await stripe.customers.create({
          email,
          metadata: { firebaseUID: uid },
        });
        await admin.firestore().collection("users").doc(uid).set({ stripeCustomerId: freshCustomer.id }, { merge: true });
        
        const freshEphemeralKey = await stripe.ephemeralKeys.create(
          { customer: freshCustomer.id },
          { apiVersion: "2023-08-16" }
        );

        const freshSetupIntent = await stripe.setupIntents.create({
          customer: freshCustomer.id,
          payment_method_types: ["card"],
          usage: "off_session",
        });

        return {
          setupIntent: freshSetupIntent.client_secret,
          ephemeralKey: freshEphemeralKey.secret,
          customer: freshCustomer.id,
        };
      }

      throw new functions.https.HttpsError("unknown", `Payment setup failed: ${stripeMsg}`);
    }
  }
);

export const updateProfile = securedCallable(UpdateProfileSchema, async (data, context) => {
  const uid = context.auth!.uid;
  await admin.firestore().collection("users").doc(uid).set(data, { merge: true });
  return { success: true };
});

export const joinWaitlist = publicCallable(JoinWaitlistSchema, async (data, context) => {
  const emailLower = data.email.toLowerCase();
  
  const existing = await admin.firestore().collection("waitlist").where("email", "==", emailLower).limit(1).get();
  if (!existing.empty) {
    throw new functions.https.HttpsError("already-exists", "You have already applied with this email address.");
  }

  await admin.firestore().collection("waitlist").add({
    fullName: data.fullName || "Applicant",
    email: emailLower,
    phone: data.phone || null,
    address: data.address || null,
    driversLicense: data.driversLicense || null,
    portfolioUrl: data.portfolioUrl || null,
    userType: data.role,
    requestedAt: admin.firestore.FieldValue.serverTimestamp(),
    status: "pending",
    ip: context.rawRequest?.ip || "unknown",
  });
  return { success: true };
}, { windowMs: 3600000, maxCalls: 3 });

const SubmitLeadSchema = z.object({
  name: z.string().min(2).max(100),
  email: z.string().email().max(100),
  phone: z.string().max(20).optional(),
  zip: z.string().min(2).max(20),
  roles: z.array(z.enum(["broker", "ally", "signWrangler"])).min(1),
}).strict();

export const submitLead = publicCallable(SubmitLeadSchema, async (data, context) => {
  const activePrefixes = ["370", "371", "372"];
  if (activePrefixes.some(prefix => data.zip.trim().startsWith(prefix))) {
    throw new functions.https.HttpsError("already-exists", "active-area");
  }

  await admin.firestore().collection("leads").add({
    name: data.name.trim(),
    email: data.email.trim().toLowerCase(),
    phone: data.phone?.trim() || null,
    zip: data.zip.trim(),
    roles: data.roles,
    source: "yourreally.info",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    ip: context.rawRequest?.ip || "unknown",
  });
  return { success: true };
}, { windowMs: 3600000, maxCalls: 5 }); // Max 5 leads per hour per IP

const UpdateWaitlistStatusSchema = z.object({
  waitlistId: z.string(),
  status: z.enum(["accepted", "declined", "pending", "hired", "in_review"]),
}).strict();

export const updateWaitlistStatus = securedCallable(UpdateWaitlistStatusSchema, async (data, context) => {
  const adminDoc = await admin.firestore().collection("users").doc(context.auth!.uid).get();
  const callerEmail = context.auth?.token?.email?.toLowerCase();
  const isSuperAdminEmail = callerEmail === "admin@re-ally.com" || callerEmail === "shane@yourreally.com" || callerEmail === "geoffrey@re-ally.com";
  if (adminDoc.data()?.userType !== "admin" && !isSuperAdminEmail) {
    throw new functions.https.HttpsError("permission-denied", "Access denied.");
  }

  let docRef = admin.firestore().collection("waitlist").doc(data.waitlistId);
  let doc = await docRef.get();
  let isLead = false;

  if (!doc.exists) {
    docRef = admin.firestore().collection("leads").doc(data.waitlistId);
    doc = await docRef.get();
    isLead = true;
    if (!doc.exists) throw new functions.https.HttpsError("not-found", "Waitlist/Lead entry not found");
  }

  const updates: any = { status: data.status, updatedAt: admin.firestore.FieldValue.serverTimestamp() };

  // If accepted or hired, also activate any registered app user account with this email
  if (data.status === "accepted" || data.status === "hired") {
    const applicantEmail = (doc.data()?.email || "").toLowerCase().trim();
    if (applicantEmail) {
      const userSnap = await admin.firestore()
        .collection("users")
        .where("email", "==", applicantEmail)
        .limit(1)
        .get();
      if (!userSnap.empty) {
        await userSnap.docs[0].ref.update({ isApproved: true });
      }
    }
  }

  // Generate invite code if accepted
  if (data.status === "accepted") {
    const inviteCode = crypto.randomBytes(3).toString("hex").toUpperCase(); // e.g. A4X9B2
    const expiresAt = new Date(Date.now() + 48 * 60 * 60 * 1000); // 48 hours
    
    // Store invite code in a separate collection for easy validation
    await admin.firestore().collection("inviteCodes").doc(inviteCode).set({
      email: doc.data()?.email,
      role: isLead ? (doc.data()?.roles?.[0] || 'ally') : doc.data()?.userType,
      expiresAt: admin.firestore.Timestamp.fromDate(expiresAt),
      used: false,
      waitlistId: data.waitlistId,
      createdAt: admin.firestore.FieldValue.serverTimestamp()
    });

    updates.inviteCode = inviteCode;
    updates.inviteExpiresAt = admin.firestore.Timestamp.fromDate(expiresAt);
  }

  await docRef.update(updates);

  // Sync status to any matching entry in the sibling collection (leads or waitlist)
  const applicantEmail = (doc.data()?.email || "").toLowerCase().trim();
  if (applicantEmail) {
    const siblingCollection = isLead ? "waitlist" : "leads";
    const siblingSnap = await admin.firestore()
      .collection(siblingCollection)
      .where("email", "==", applicantEmail)
      .limit(1)
      .get();
    if (!siblingSnap.empty) {
      await siblingSnap.docs[0].ref.update({
        status: data.status,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }

  return { success: true };
});

const DeleteWaitlistEntrySchema = z.object({
  waitlistId: z.string().min(1),
  appUserId: z.string().optional(),
}).strict();

export const deleteWaitlistEntry = securedCallable(DeleteWaitlistEntrySchema, async (data, context) => {
  const adminDoc = await admin.firestore().collection("users").doc(context.auth!.uid).get();
  const callerEmail = context.auth?.token?.email?.toLowerCase();
  const isSuperAdminEmail = callerEmail === "admin@re-ally.com" || callerEmail === "shane@yourreally.com" || callerEmail === "geoffrey@re-ally.com";
  if (adminDoc.data()?.userType !== "admin" && !isSuperAdminEmail) {
    throw new functions.https.HttpsError("permission-denied", "Access denied.");
  }

  let applicantEmail = "";

  // 1. Check waitlist collection
  let docRef = admin.firestore().collection("waitlist").doc(data.waitlistId);
  let doc = await docRef.get();
  let isLead = false;

  // 2. Check leads collection
  if (!doc.exists) {
    docRef = admin.firestore().collection("leads").doc(data.waitlistId);
    doc = await docRef.get();
    isLead = true;
  }

  if (doc.exists) {
    applicantEmail = (doc.data()?.email || "").toLowerCase().trim();
    await docRef.delete();

    if (applicantEmail) {
      const siblingCollection = isLead ? "waitlist" : "leads";
      const siblingSnap = await admin.firestore()
        .collection(siblingCollection)
        .where("email", "==", applicantEmail)
        .limit(1)
        .get();
      if (!siblingSnap.empty) {
        await siblingSnap.docs[0].ref.delete();
      }
    }
  }

  // 3. Purge user account from 'users' collection if this was a mobile registration
  const userCandidates = new Set<string>();
  if (data.appUserId) userCandidates.add(data.appUserId);
  userCandidates.add(data.waitlistId);

  for (const uid of userCandidates) {
    try {
      const uDoc = await admin.firestore().collection("users").doc(uid).get();
      if (uDoc.exists) {
        if (!applicantEmail) {
          applicantEmail = (uDoc.data()?.email || "").toLowerCase().trim();
        }
        await uDoc.ref.delete();
        try {
          await admin.auth().deleteUser(uid);
        } catch (_e) { /* Auth user may not exist — intentionally suppressed */ }
      }
    } catch (_e) { /* Firestore read may fail transiently — intentionally suppressed */ }
  }

  // 4. If applicant had an email, clean up any orphaned 'users' documents matching that email
  if (applicantEmail) {
    try {
      const matchingUsers = await admin.firestore()
        .collection("users")
        .where("email", "==", applicantEmail)
        .get();
      for (const uDoc of matchingUsers.docs) {
        await uDoc.ref.delete();
        try {
          await admin.auth().deleteUser(uDoc.id);
        } catch (_e) { /* Auth user may not exist — intentionally suppressed */ }
      }
    } catch (_e) { /* Firestore read may fail transiently — intentionally suppressed */ }
  }

  return { success: true };
});

const AdminDeleteUserSchema = z.object({
  userId: z.string().min(1),
}).strict();

export const adminDeleteUser = securedCallable(AdminDeleteUserSchema, async (data, context) => {
  const adminDoc = await admin.firestore().collection("users").doc(context.auth!.uid).get();
  const callerEmail = context.auth?.token?.email?.toLowerCase();
  const isSuperAdminEmail = callerEmail === "admin@re-ally.com" || callerEmail === "shane@yourreally.com" || callerEmail === "geoffrey@re-ally.com";
  if (adminDoc.data()?.userType !== "admin" && !isSuperAdminEmail) {
    throw new functions.https.HttpsError("permission-denied", "Access denied.");
  }

  const targetUid = data.userId;
  const userDocRef = admin.firestore().collection("users").doc(targetUid);
  const userSnap = await userDocRef.get();
  let email = "";

  if (userSnap.exists) {
    email = (userSnap.data()?.email || "").toLowerCase().trim();
    await userDocRef.delete();
  }

  // Also clean up waitlist and leads if matching ID or email
  try {
    await admin.firestore().collection("waitlist").doc(targetUid).delete();
  } catch (_e) { /* Doc may not exist — intentionally suppressed */ }
  try {
    await admin.firestore().collection("leads").doc(targetUid).delete();
  } catch (_e) { /* Doc may not exist — intentionally suppressed */ }

  if (email) {
    try {
      const wSnap = await admin.firestore().collection("waitlist").where("email", "==", email).get();
      for (const d of wSnap.docs) {
        await d.ref.delete();
      }
      const lSnap = await admin.firestore().collection("leads").where("email", "==", email).get();
      for (const d of lSnap.docs) {
        await d.ref.delete();
      }
    } catch (_e) { /* Firestore read may fail transiently — intentionally suppressed */ }
  }

  // Delete from Firebase Auth if exists
  try {
    await admin.auth().deleteUser(targetUid);
  } catch (_e) { /* Auth user may not exist — intentionally suppressed */ }

  return { success: true };
});

const CreateAdSalesRepSchema = z.object({
  email: z.string().email().max(120),
  password: z.string().min(8).max(100),
  fullName: z.string().min(2).max(100),
  phone: z.string().max(30).optional().default(""),
  commissionRate: z.number().min(0).max(0.5).optional().default(0.10),
}).strict();

export const createAdSalesRep = securedCallable(CreateAdSalesRepSchema, async (data, context) => {
  const adminDoc = await admin.firestore().collection("users").doc(context.auth!.uid).get();
  const callerEmail = context.auth?.token?.email?.toLowerCase();
  const isSuperAdminEmail = callerEmail === "admin@re-ally.com" || callerEmail === "shane@yourreally.com" || callerEmail === "geoffrey@re-ally.com";
  if (adminDoc.data()?.userType !== "admin" && !isSuperAdminEmail) {
    throw new functions.https.HttpsError("permission-denied", "Only admins can create Ad Sales Rep accounts.");
  }

  const normalizedEmail = data.email.trim().toLowerCase();
  let userRecord: admin.auth.UserRecord;
  try {
    userRecord = await admin.auth().getUserByEmail(normalizedEmail);
    await admin.auth().updateUser(userRecord.uid, {
      password: data.password,
      displayName: data.fullName.trim(),
      emailVerified: true,
    });
  } catch {
    userRecord = await admin.auth().createUser({
      email: normalizedEmail,
      password: data.password,
      displayName: data.fullName.trim(),
      emailVerified: true,
    });
  }

  await admin.firestore().collection("users").doc(userRecord.uid).set({
    id: userRecord.uid,
    email: normalizedEmail,
    fullName: data.fullName.trim(),
    phone: data.phone.trim(),
    userType: "adSalesRep",
    isApproved: true,
    isEmailVerified: true,
    isOnboardingCompleted: true,
    isProfileCompleted: true,
    isComplianceAccepted: true,
    customFeePercentage: data.commissionRate,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  return { success: true, uid: userRecord.uid, email: normalizedEmail };
});

const ValidateInviteCodeSchema = z.object({
  code: z.string(),
}).strict();

export const validateInviteCode = publicCallable(ValidateInviteCodeSchema, async (data, _context) => {
  const codeDoc = await admin.firestore().collection("inviteCodes").doc(data.code.toUpperCase()).get();
  if (!codeDoc.exists) {
    return { valid: false, message: "Invalid invite code" };
  }
  const codeData = codeDoc.data()!;
  if (codeData.used) {
    return { valid: false, message: "Invite code already used" };
  }
  if (codeData.expiresAt.toDate() < new Date()) {
    return { valid: false, message: "Invite code expired" };
  }
  return { valid: true, role: codeData.role, email: codeData.email };
}, { windowMs: 600000, maxCalls: 3 });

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

    // 1. Update platform stats
    const statsRef = admin.firestore().collection("system").doc("stats");
    const increment = admin.firestore.FieldValue.increment(1);
    const update: any = {};
    if (role === "broker") update.brokerCount = increment;
    if (role === "ally") update.allyCount = increment;
    if (role === "signWrangler") update.wranglerCount = increment;
    if (Object.keys(update).length > 0) {
      await statsRef.set(update, { merge: true });
    }

    if ((role === "ally" || role === "signWrangler") && data?.email) {
      const emailLower = data.email.toLowerCase();

      // 2. Check if this user was pre-accepted via the CRM waitlist.
      //    If yes, auto-approve them and mark waitlist entry as hired.
      const waitlistSnap = await admin.firestore()
        .collection("waitlist")
        .where("email", "==", emailLower)
        .where("status", "==", "accepted")
        .limit(1)
        .get();

      if (!waitlistSnap.empty) {
        const waitlistDoc = waitlistSnap.docs[0];
        await snapshot.ref.update({ isApproved: true });
        await waitlistDoc.ref.update({ status: "hired", hiredAt: admin.firestore.FieldValue.serverTimestamp() });
        return;
      }

      // Check leads collection as a second fallback
      const leadsSnap = await admin.firestore()
        .collection("leads")
        .where("email", "==", emailLower)
        .where("status", "==", "accepted")
        .limit(1)
        .get();

      if (!leadsSnap.empty) {
        const leadDoc = leadsSnap.docs[0];
        await snapshot.ref.update({ isApproved: true });
        await leadDoc.ref.update({ status: "hired", hiredAt: admin.firestore.FieldValue.serverTimestamp() });
        return;
      }

      // 3. Auto-funnel: Check if an entry already exists in waitlist OR leads
      const existingWaitlistSnap = await admin.firestore()
        .collection("waitlist")
        .where("email", "==", emailLower)
        .limit(1)
        .get();

      const existingLeadSnap = await admin.firestore()
        .collection("leads")
        .where("email", "==", emailLower)
        .limit(1)
        .get();

      if (!existingLeadSnap.empty) {
        // Link to existing lead from landing site instead of creating duplicate!
        const leadDoc = existingLeadSnap.docs[0];
        await leadDoc.ref.update({
          firebaseUID: snapshot.id,
          appRegistered: true,
          fullName: data.fullName || data.firstName || leadDoc.data()?.name || "Applicant",
          phone: data.phone || leadDoc.data()?.phone || null,
          userType: role,
        });
      } else if (!existingWaitlistSnap.empty) {
        // Link to existing waitlist doc
        const waitlistDoc = existingWaitlistSnap.docs[0];
        await waitlistDoc.ref.update({
          firebaseUID: snapshot.id,
          appRegistered: true,
          fullName: data.fullName || data.firstName || waitlistDoc.data()?.fullName || "Applicant",
          phone: data.phone || waitlistDoc.data()?.phone || null,
          userType: role,
        });
      }
      // Note: Direct mobile app signups that did not apply through the website
      // or join a capacity waitlist belong exclusively in the users collection
      // and are managed via User Management. No synthetic waitlist entry is created.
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

export const syncUserStats = securedCallable(z.object({}).strict(), async (data, context) => {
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

const ConnectOnboardingSchema = z.record(z.any()).optional().default({});

export const createConnectOnboardingLink = securedCallable(
  ConnectOnboardingSchema,
  async function handleOnboarding(data: z.infer<typeof ConnectOnboardingSchema>, context: functions.https.CallableContext): Promise<{ url: string }> {
    const uid = context.auth!.uid;
    const stripe = getStripe();

    try {
      const userDocRef = admin.firestore().collection("users").doc(uid);
      const userDoc = await userDocRef.get();
      const userData = userDoc.data();

      if (!userData) {
        throw new functions.https.HttpsError("not-found", "User not found");
      }

      let stripeAccountId = userData.stripeAccountId;

      // 1. Create a Stripe Express account if it doesn't exist
      if (!stripeAccountId) {
        const email = context.auth!.token.email || userData.email;
        
        const accountConfig: any = {
          type: "express",
          metadata: { firebaseUID: uid },
          capabilities: {
            transfers: { requested: true },
          },
        };
        
        if (email) {
          accountConfig.email = email;
        }

        const account = await stripe.accounts.create(accountConfig);
        stripeAccountId = account.id;
        await userDocRef.set({ stripeAccountId }, { merge: true });
      }

      // 2. Create an Account Link for onboarding.
      //    return_url uses the really:// deep link scheme by default, or an allowed CRM/landing HTTPS URL.
      const allowedHosts = ["https://really-7cf21-crm.web.app", "https://yourreally.info"];
      const reqReturn = typeof data?.returnUrl === "string" && allowedHosts.some((h) => data.returnUrl.startsWith(h))
        ? data.returnUrl
        : "https://yourreally.info/return.html";
      const reqRefresh = typeof data?.refreshUrl === "string" && allowedHosts.some((h) => data.refreshUrl.startsWith(h))
        ? data.refreshUrl
        : "https://yourreally.info/return.html";

      const accountLink = await stripe.accountLinks.create({
        account: stripeAccountId,
        refresh_url: reqRefresh,
        return_url: reqReturn,
        type: "account_onboarding",
      });

      return { url: accountLink.url };
    } catch (error: any) {
      // Log the full Stripe error for diagnosis in Cloud Functions logs
      const stripeCode = error?.code || "unknown";
      const stripeMsg = error?.raw?.message || error?.message || "Unknown error";
      console.error("Stripe Connect Onboarding Error:", { stripeCode, stripeMsg, rawError: error });
      
      if (stripeMsg.includes("No such account")) {
        // Auto-heal: The account ID is from a stale Stripe environment (e.g. test vs live).
        // Delete it and retry to create a fresh account in the current environment.
        await admin.firestore().collection("users").doc(context.auth!.uid).update({ stripeAccountId: admin.firestore.FieldValue.delete() });
        return await handleOnboarding(data, context);
      }

      if (stripeMsg.includes("This account cannot currently make live charges") ||
          stripeMsg.includes("Your account must be activated in order to create accounts") ||
          stripeMsg.includes("capabilities") ||
          stripeMsg.includes("not enabled")) {
        // The Stripe Connect platform hasn't been approved for live payouts yet.
        // Return a user-friendly message rather than a cryptic INTERNAL error.
        throw new functions.https.HttpsError(
          "failed-precondition",
          "Payout setup is pending Stripe platform approval. Please wait for the admin to activate the Stripe account."
        );
      }

      // For any other error, surface the real Stripe message to the client
      // so you can diagnose it in the app's error dialog instead of a generic INTERNAL.
      throw new functions.https.HttpsError("internal", `Stripe error: ${stripeMsg}`);
    }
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

    try {
      // 3. Retrieve the Stripe Account to check status
      const account = await stripe.accounts.retrieve(userData.stripeAccountId);
      
      // An account is fully onboarded from the user's perspective if they have submitted their details.
      // We use details_submitted instead of charges_enabled because Stripe can take a few minutes
      // to verify identity, leaving charges_enabled as false immediately after the flow.
      const isSetupComplete = account.details_submitted;

      // Update Firestore so the client knows
      await userDocRef.set({ stripeConnectSetupComplete: isSetupComplete }, { merge: true });

      if (isSetupComplete && userData.stripeAccountId) {
        // Auto-release any payouts that were held while the freelancer was setting up Stripe
        processPendingTransfers(uid, userData.stripeAccountId).catch((e: any) => console.error("Pending transfer release error:", e));
      }

      return { isSetupComplete };
    } catch (error: any) {
      const stripeMsg = error?.raw?.message || error?.message || "";
      if (stripeMsg.includes("No such account")) {
        // Auto-heal: Stale test account
        await userDocRef.update({ stripeAccountId: admin.firestore.FieldValue.delete(), stripeConnectSetupComplete: false });
        return { isSetupComplete: false };
      }
      throw new functions.https.HttpsError("internal", error.message || "Failed to check Connect status");
    }
  }
);

export const retryPendingPayouts = securedCallable(
  z.record(z.any()).optional().default({}),
  async (data, context) => {
    const uid = context.auth!.uid;
    const userDoc = await admin.firestore().collection("users").doc(uid).get();
    const userData = userDoc.data();
    if (!userData || !userData.stripeAccountId) {
      throw new functions.https.HttpsError("failed-precondition", "Stripe Connect account not found.");
    }
    await processPendingTransfers(uid, userData.stripeAccountId);
    return { success: true, message: "Pending transfers processed" };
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

    // Deduplicate: Chat messages already trigger onNewMessage below, prevent duplicate push
    if (data.type === "chat_message") {
      return;
    }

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
              "content-available": 1,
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
  .onCreate(async (snapshot, context) => {
    const data = snapshot.data();
    if (!data) return;

    const { senderName, text } = data as { senderName: string; text: string };
    let receiverId: string = (data as { receiverId?: string }).receiverId ?? "";
    const parentCollection = context?.params?.parentCollection;
    const parentId = context?.params?.parentId;

    // Resolve receiverId from parent job/booking doc if missing
    if (!receiverId && parentCollection && parentId) {
      try {
        const parentDoc = await admin.firestore().collection(parentCollection).doc(parentId).get();
        if (parentDoc.exists) {
          const pData = parentDoc.data();
          if (parentCollection === "signJobs") {
            receiverId = (data.senderId === pData?.brokerId) ? pData?.wranglerId : pData?.brokerId;
          } else {
            receiverId = (data.senderId === pData?.agentId) ? pData?.freelancerId : pData?.agentId;
          }
        }
      } catch (err) {
        console.error("Failed to resolve chat receiverId:", err);
      }
    }

    if (!receiverId) return;

    const messageText = (text as string) || (data.imageUrl ? "Sent a photo attachment" : "New message");

    // 1. Dispatch push notification
    try {
      const userDoc = await admin.firestore().collection("users").doc(receiverId).get();
      const userData = userDoc.data();
      const fcmToken: string | undefined = userData?.fcmToken;

      if (userData?.notificationsEnabled !== false && fcmToken) {
        const message: admin.messaging.Message = {
          token: fcmToken,
          notification: {
            title: `New message from ${senderName ?? "Someone"}`,
            body: messageText.substring(0, 200),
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
      }
    } catch (err) {
      console.error("Chat push notification error:", err);
    }

    // 2. Ensure in-app notification doc is created in Firestore
    try {
      await admin.firestore().collection("notifications").add({
        userId: receiverId,
        title: `New message from ${senderName ?? "Someone"}`,
        body: messageText.substring(0, 200),
        type: "chat_message",
        bookingId: parentId || "",
        collection: parentCollection || "bookings",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        isRead: false,
        read: false,
      });
    } catch (notifErr) {
      console.warn("Failed to add notification doc:", notifErr);
    }
  });
export const sendNotifyOnNewSignJob = functions.firestore
  .document("signJobs/{jobId}")
  .onCreate(async (snap, _context) => {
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
              "content-available": 1,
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


export const deleteInactiveUsers = functions.pubsub.schedule("every 24 hours").onRun(async (_context) => {
  // Account deletion must be an explicit, verified user request. This legacy
  // inactivity purge can delete active marketplace accounts and their access;
  // keep the scheduled function inert until a retention workflow is approved.
  console.warn("deleteInactiveUsers is disabled pending an explicit retention workflow.");
  return null;

  /* Legacy purge retained temporarily for review; do not execute.
  const now = Date.now();
  const ninetyDaysMs = 90 * 24 * 60 * 60 * 1000;
  const cutoffTime = now - ninetyDaysMs;

  const usersSnapshot = await admin.firestore().collection("users")
    .where("userType", "in", ["ally", "signWrangler"])
    .get();

  for (const doc of usersSnapshot.docs) {
    const uid = doc.id;
    const userData = doc.data();

    let lastJobDateMs = 0;

    try {
      if (userData.userType === "ally") {
        const allyBookings = await admin.firestore().collection("bookings")
          .where("freelancerId", "==", uid)
          .where("status", "==", "Completed")
          .orderBy("serviceDateTime", "desc")
          .limit(1)
          .get();
        if (!allyBookings.empty) {
          lastJobDateMs = allyBookings.docs[0].data().serviceDateTime?.toMillis() || 0;
        }
      } else {
        const wranglerJobs = await admin.firestore().collection("signJobs")
          .where("wranglerId", "==", uid)
          .where("status", "==", "Completed")
          .orderBy("scheduledDateTime", "desc")
          .limit(1)
          .get();
        if (!wranglerJobs.empty) {
          lastJobDateMs = wranglerJobs.docs[0].data().scheduledDateTime?.toMillis() || 0;
        }
      }

      const userRecord = await admin.auth().getUser(uid);
      const creationTime = new Date(userRecord.metadata.creationTime).getTime();
      
      let isInactive = false;
      if (lastJobDateMs > 0) {
        if (lastJobDateMs < cutoffTime) isInactive = true;
      } else {
        if (creationTime < cutoffTime) isInactive = true;
      }

      if (isInactive) {
        console.log(`Deleting inactive user: ${uid} (${userData.userType})`);
        await admin.auth().deleteUser(uid);
        await doc.ref.delete();
      }
    } catch (e: any) {
      console.error(`Skipping user ${uid}: ${e.message}`);
    }
  }
  */
});

// ─────────────────────────────────────────────────────────────
//  STRIPE PAYOUT TRIGGERS (CONNECT)
// ─────────────────────────────────────────────────────────────

/**
 * Automatically releases pending payouts to a freelancer once they finish Stripe Connect setup.
 */
async function processPendingTransfers(userId: string, stripeAccountId: string): Promise<void> {
  const stripe = getStripe();
  const db = admin.firestore();

  try {
    // 1. Pending / un-transferred Ally bookings
    const bookingsSnap = await db.collection("bookings")
      .where("freelancerId", "==", userId)
      .get();

    for (const doc of bookingsSnap.docs) {
      const data = doc.data();
      const isCompleted = data.status?.toLowerCase() === "completed";
      if (isCompleted && data.payoutStatus !== "Transferred" && data.payoutAmount) {
        try {
          const transfer = await stripe.transfers.create({
            amount: Math.round(data.payoutAmount * 100),
            currency: "usd",
            destination: stripeAccountId,
            metadata: { bookingId: doc.id, type: "regular_booking" }
          }, {
            idempotencyKey: `transfer_booking_${doc.id}`
          });

          await doc.ref.update({
            payoutStatus: "Transferred",
            stripeTransferId: transfer.id,
            payoutError: admin.firestore.FieldValue.delete()
          });
          console.log(`Auto-released pending transfer of $${data.payoutAmount} for booking ${doc.id}`);
        } catch (err: any) {
          console.error(`Failed auto-transfer for booking ${doc.id}:`, err);
        }
      }
    }

    // 2. Pending / un-transferred Sign Jobs
    const signJobsSnap = await db.collection("signJobs")
      .where("wranglerId", "==", userId)
      .get();

    for (const doc of signJobsSnap.docs) {
      const data = doc.data();
      const isCompleted = data.status?.toLowerCase() === "completed";
      if (isCompleted && data.payoutStatus !== "Transferred" && data.wranglerPayout) {
        try {
          const transfer = await stripe.transfers.create({
            amount: Math.round(data.wranglerPayout * 100),
            currency: "usd",
            destination: stripeAccountId,
            metadata: { jobId: doc.id, type: "sign_job" }
          }, {
            idempotencyKey: `transfer_signjob_${doc.id}`
          });

          await doc.ref.update({
            payoutStatus: "Transferred",
            stripeTransferId: transfer.id,
            payoutError: admin.firestore.FieldValue.delete()
          });
          console.log(`Auto-released pending transfer of $${data.wranglerPayout} for signJob ${doc.id}`);
        } catch (err: any) {
          console.error(`Failed auto-transfer for signJob ${doc.id}:`, err);
        }
      }
    }
  } catch (outerErr: any) {
    console.error(`Error in processPendingTransfers for user ${userId}:`, outerErr);
  }
}

/**
 * Triggered when a Broker approves a regular Photographer/Ally booking.
 * Transfers the freelancer's cut to their Stripe Connect account.
 */
export const onBookingCompleted = functions
  .runWith({ secrets: ["STRIPE_SECRET_KEY"] })
  .firestore
  .document("bookings/{bookingId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    const wasCompleted = before.status?.toLowerCase() === "completed";
    const isCompleted = after.status?.toLowerCase() === "completed";

    if (!wasCompleted && isCompleted) {
      const payoutAmount = after.payoutAmount;
      const freelancerId = after.freelancerId;

      if (!payoutAmount || !freelancerId) {
        console.error(`Missing payoutAmount or freelancerId for booking ${context.params.bookingId}`);
        return;
      }

      if (after.payoutStatus === "Transferred") {
        console.log(`Booking ${context.params.bookingId} already paid out. Skipping.`);
        return;
      }

      try {
        const userDoc = await admin.firestore().collection("users").doc(freelancerId).get();
        const userData = userDoc.data();

        if (!userData || !userData.stripeAccountId) {
          console.warn(`Freelancer ${freelancerId} does not have a Stripe Connect account yet. Marking payoutStatus as Pending_Connect.`);
          await change.after.ref.update({
            payoutStatus: "Pending_Connect"
          });
          return;
        }

        const stripe = getStripe();
        const amountInCents = Math.round(payoutAmount * 100);

        const transfer = await stripe.transfers.create({
          amount: amountInCents,
          currency: "usd",
          destination: userData.stripeAccountId,
          metadata: { bookingId: context.params.bookingId, type: "regular_booking" }
        }, {
          idempotencyKey: `transfer_booking_${context.params.bookingId}`
        });

        await change.after.ref.update({
          payoutStatus: "Transferred",
          stripeTransferId: transfer.id
        });

        console.log(`Successfully transferred $${payoutAmount} to ${freelancerId} for booking ${context.params.bookingId}`);
      } catch (err: any) {
        console.error(`Failed to transfer funds for booking ${context.params.bookingId}:`, err);
        await change.after.ref.update({
          payoutStatus: "Failed",
          payoutError: err?.message || "Transfer failed"
        });
      }
    }
  });

/**
 * Triggered when a Broker approves a Sign Wrangler job.
 * Transfers the wrangler's cut to their Stripe Connect account.
 */
export const onSignJobCompleted = functions
  .runWith({ secrets: ["STRIPE_SECRET_KEY"] })
  .firestore
  .document("signJobs/{jobId}")
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();

    const wasCompleted = before.status?.toLowerCase() === "completed";
    const isCompleted = after.status?.toLowerCase() === "completed";

    // 1. Notify broker when job is claimed
    if (before.status !== "claimed" && after.status === "claimed") {
      const brokerId = after.brokerId;
      if (brokerId) {
        try {
          const brokerDoc = await admin.firestore().collection("users").doc(brokerId).get();
          const brokerFCM = brokerDoc.data()?.fcmToken;
          if (brokerFCM) {
            await admin.messaging().send({
              token: brokerFCM,
              notification: {
                title: "Sign Job Claimed!",
                body: `A Sign Wrangler has claimed your sign job at ${after.address || "your property"}.`,
              },
              apns: {
                payload: {
                  aps: {
                    sound: "default",
                    badge: 1,
                    "content-available": 1,
                  },
                },
              },
              android: {
                priority: "high",
                notification: {
                  sound: "default",
                },
              },
            });
          }
        } catch (pushErr) {
          console.error("Failed to send claim push to broker:", pushErr);
        }
      }
    }

    if (!wasCompleted && isCompleted) {
      const wranglerPayout = after.wranglerPayout;
      const wranglerId = after.wranglerId;

      // 2. Notify broker when job is completed
      const brokerId = after.brokerId;
      if (brokerId) {
        try {
          const brokerDoc = await admin.firestore().collection("users").doc(brokerId).get();
          const brokerFCM = brokerDoc.data()?.fcmToken;
          if (brokerFCM) {
            await admin.messaging().send({
              token: brokerFCM,
              notification: {
                title: "Sign Job Completed!",
                body: `Your sign job at ${after.address || "the property"} is complete. Photos are ready for review.`,
              },
              apns: {
                payload: {
                  aps: {
                    sound: "default",
                    badge: 1,
                    "content-available": 1,
                  },
                },
              },
              android: {
                priority: "high",
                notification: {
                  sound: "default",
                },
              },
            });
          }
        } catch (pushErr) {
          console.error("Failed to send completion push to broker:", pushErr);
        }
      }

      if (!wranglerPayout || !wranglerId) {
        console.error(`Missing wranglerPayout or wranglerId for signJob ${context.params.jobId}`);
        return;
      }

      if (after.payoutStatus === "Transferred") {
        console.log(`SignJob ${context.params.jobId} already paid out. Skipping.`);
        return;
      }

      try {
        const userDoc = await admin.firestore().collection("users").doc(wranglerId).get();
        const userData = userDoc.data();

        if (!userData || !userData.stripeAccountId) {
          console.warn(`Wrangler ${wranglerId} does not have a Stripe Connect account yet. Marking payoutStatus as Pending_Connect.`);
          await change.after.ref.update({
            payoutStatus: "Pending_Connect"
          });
          return;
        }

        const stripe = getStripe();
        const amountInCents = Math.round(wranglerPayout * 100);

        const transfer = await stripe.transfers.create({
          amount: amountInCents,
          currency: "usd",
          destination: userData.stripeAccountId,
          metadata: { jobId: context.params.jobId, type: "sign_job" }
        }, {
          idempotencyKey: `transfer_signjob_${context.params.jobId}`
        });

        await change.after.ref.update({
          payoutStatus: "Transferred",
          stripeTransferId: transfer.id
        });

        console.log(`Successfully transferred $${wranglerPayout} to ${wranglerId} for signJob ${context.params.jobId}`);
      } catch (err: any) {
        console.error(`Failed to transfer funds for signJob ${context.params.jobId}:`, err);
        await change.after.ref.update({
          payoutStatus: "Failed",
          payoutError: err?.message || "Transfer failed"
        });
      }
    }
  });

// ─────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────
//  AD SALES SUBSCRIPTIONS (Commented out - Ad Sales inactive)
// ─────────────────────────────────────────────────────────────
/*
const CreateAdSubscriptionSchema = z.object({
  sponsorEmail: z.string().email(),
  sponsorName: z.string().min(2),
  monthlyPrice: z.number().int().positive(), // in cents
  zipCode: z.string().length(5),
  adId: z.string(), // Pre-created Firestore ad document ID
}).strict();

export const createAdSubscription = securedCallable(
  CreateAdSubscriptionSchema,
  async (data, context) => {
    const adSalesEnabled = false;
    if (!adSalesEnabled) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "Ad Sales is currently dormant during platform bootstrapping. It will be activated once the platform reaches 100+ active users."
      );
    }

    const uid = context.auth!.uid; // Ad Rep ID
    const stripe = getStripe();

    // 1. Get Ad Rep's Stripe Connect account ID (for the 10% commission transfer)
    const repDoc = await admin.firestore().collection("users").doc(uid).get();
    const repData = repDoc.data();
    if (!repData || !repData.stripeAccountId) {
      throw new functions.https.HttpsError("failed-precondition", "Ad Rep must complete Stripe Connect onboarding first.");
    }
    const adRepStripeAccountId = repData.stripeAccountId;

    // 2. Look up or create Customer for the Sponsor
    const customers = await stripe.customers.search({
      query: `email:\'${data.sponsorEmail}\'`,
      limit: 1,
    });
    
    let customerId;
    if (customers.data.length > 0) {
      customerId = customers.data[0].id;
    } else {
      const newCustomer = await stripe.customers.create({
        email: data.sponsorEmail,
        name: data.sponsorName,
      });
      customerId = newCustomer.id;
    }

    // 3. Create a dynamic Price for the subscription (we don't pre-create products)
    const product = await stripe.products.create({
      name: `ReAlly Ad Placement - ${data.zipCode}`,
    });
    
    const price = await stripe.prices.create({
      unit_amount: data.monthlyPrice,
      currency: "usd",
      recurring: { interval: "month" },
      product: product.id,
    });

      // Determine the commission percentage (default 10%, or custom override)
      // Note: The web CRM saves customFeePercentage as a decimal (e.g. 0.15 for 15%)
      let commissionPercent = 10;
      if (repData.customFeePercentage !== undefined && repData.customFeePercentage !== null) {
        commissionPercent = Math.round(repData.customFeePercentage * 100);
      }

      // 4. Create the Subscription with auto-transfer to Ad Rep
      const subscription = await stripe.subscriptions.create({
        customer: customerId,
        items: [{ price: price.id }],
        payment_behavior: "default_incomplete",
        expand: ["latest_invoice.payment_intent"],
        transfer_data: {
          destination: adRepStripeAccountId,
          amount_percent: commissionPercent,
        },
      metadata: {
        adId: data.adId,
        zipCode: data.zipCode,
        adRepId: uid,
      },
    });

    // 5. Update the ad document with the pending subscription ID
    await admin.firestore().collection("ads").doc(data.adId).update({
      stripeSubscriptionId: subscription.id,
      monthlyPrice: data.monthlyPrice / 100, // stored in dollars for easy display
      sponsorEmail: data.sponsorEmail,
      sponsorName: data.sponsorName,
      zipCode: data.zipCode,
      status: "pending_payment", // Will switch to active on webhook
    });

    // 6. Return clientSecret so the frontend can collect card details
    const latestInvoice = subscription.latest_invoice as Stripe.Invoice;
    const paymentIntent = latestInvoice.payment_intent as Stripe.PaymentIntent;

    return {
      subscriptionId: subscription.id,
      clientSecret: paymentIntent.client_secret,
      ephemeralKey: "", 
      customer: customerId,
    };
  }
);
*/

const STRIPE_WEBHOOK_SECRET = defineSecret("STRIPE_WEBHOOK_SECRET");

export const stripeWebhookHandler = functions.runWith({ secrets: ["STRIPE_SECRET_KEY", "STRIPE_WEBHOOK_SECRET"] }).https.onRequest(async (req, res) => {
  const stripe = getStripe();
  const signature = req.headers["stripe-signature"];

  if (!signature) {
    res.status(400).send("Missing stripe-signature header");
    return;
  }

  let event: Stripe.Event;

  try {
    event = stripe.webhooks.constructEvent(
      req.rawBody,
      signature,
      STRIPE_WEBHOOK_SECRET.value()
    );
  } catch (err: any) {
    console.error(`Webhook signature verification failed.`, err.message);
    res.status(400).send(`Webhook Error: ${err.message}`);
    return;
  }

  try {
    switch (event.type) {
      case "invoice.payment_succeeded": {
        const invoice = event.data.object as Stripe.Invoice;
        if (invoice.subscription) {
          const subscription = await stripe.subscriptions.retrieve(invoice.subscription as string);
          const adId = subscription.metadata.adId;
          
          if (adId) {
            await admin.firestore().collection("ads").doc(adId).update({
              status: "active",
              active: true,
              wasEverActive: true,
              paymentStatus: "paid",
              lastPaymentDate: admin.firestore.FieldValue.serverTimestamp(),
            });
            console.log(`Ad ${adId} marked as active.`);
          }
        }
        break;
      }

      case "invoice.payment_failed": {
        const invoice = event.data.object as Stripe.Invoice;
        if (invoice.subscription) {
          const subscription = await stripe.subscriptions.retrieve(invoice.subscription as string);
          const adId = subscription.metadata.adId;
          if (adId) {
            await admin.firestore().collection("ads").doc(adId).update({
              status: "waiting_payment",
              active: false,
              paymentStatus: "payment_failed",
            });
            console.log(`Ad ${adId} marked as waiting_payment after failed invoice.`);
          }
        }
        break;
      }
      
      case "customer.subscription.deleted":
      case "customer.subscription.updated": {
        const subscription = event.data.object as Stripe.Subscription;
        const adId = subscription.metadata.adId;

        if (adId) {
          const isActive = subscription.status === "active";
          await admin.firestore().collection("ads").doc(adId).update({
            status: isActive ? "active" : (subscription.status === "past_due" ? "waiting_payment" : "paused"),
            active: isActive,
            ...(isActive ? { wasEverActive: true } : {}),
          });
          console.log(`Ad ${adId} updated to status: ${subscription.status}.`);
        }
        break;
      }
      
      default:
        console.log(`Unhandled event type ${event.type}`);
    }
    res.json({ received: true });
  } catch (err) {
    console.error("Error processing webhook:", err);
    res.status(500).send("Webhook handler failed.");
  }
});

// ─── Scheduled: Daily compliance check for expired/expiring documents ─────────
// Runs every day at midnight CT. Suspends wranglers/allies with expired DL or
// insurance and sends a push notification to warn them.
export const checkDocumentExpiry = functions.pubsub
  .schedule("every 24 hours")
  .onRun(async () => {
    const db = admin.firestore();
    const now = new Date();
    const thirtyDaysFromNow = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);

    const snapshot = await db
      .collection("users")
      .where("userType", "in", ["signWrangler", "ally"])
      .get();

    const batch = db.batch();
    const notifications: Promise<unknown>[] = [];

    snapshot.forEach((doc) => {
      const data = doc.data();
      const dlExpiry: FirebaseFirestore.Timestamp | undefined = data.dlExpiryDate;
      const insExpiry: FirebaseFirestore.Timestamp | undefined = data.insuranceExpiryDate;
      const fcmToken: string | undefined = data.fcmToken;

      const dlDate = dlExpiry?.toDate();
      const insDate = insExpiry?.toDate();

      const dlExpired = dlDate && dlDate < now;
      const insExpired = insDate && insDate < now;
      const dlExpiringSoon = dlDate && !dlExpired && dlDate < thirtyDaysFromNow;
      const insExpiringSoon = insDate && !insExpired && insDate < thirtyDaysFromNow;

      // Suspend the account if any document is expired
      if (dlExpired || insExpired) {
        const reasons: string[] = [];
        if (dlExpired) reasons.push("Driver's License");
        if (insExpired) reasons.push("Liability Insurance");

        batch.update(doc.ref, {
          status: "suspended",
          suspensionReason: `Expired document(s): ${reasons.join(", ")}`,
          suspendedAt: admin.firestore.FieldValue.serverTimestamp(),
        });

        if (fcmToken) {
          notifications.push(
            admin.messaging().send({
              token: fcmToken,
              notification: {
                title: "⚠️ Account Suspended",
                body: `Your ${reasons.join(" and ")} has expired. Please update your documents to regain access.`,
              },
              data: { type: "account_suspended" },
              apns: { payload: { aps: { sound: "default", badge: 1 } } },
            }).catch(console.error)
          );
        }
      } else {
        // Send warning notifications for documents expiring in the next 30 days
        const warnings: string[] = [];
        if (dlExpiringSoon) warnings.push("Driver's License");
        if (insExpiringSoon) warnings.push("Liability Insurance");

        if (warnings.length > 0 && fcmToken) {
          notifications.push(
            admin.messaging().send({
              token: fcmToken,
              notification: {
                title: "📋 Document Expiring Soon",
                body: `Your ${warnings.join(" and ")} is expiring within 30 days. Please renew it to stay active on ReAlly.`,
              },
              data: { type: "document_expiry_warning" },
              apns: { payload: { aps: { sound: "default" } } },
            }).catch(console.error)
          );
        }
      }
    });

    await batch.commit();
    await Promise.allSettled(notifications);
    console.log(`Document expiry check complete. Processed ${snapshot.size} users.`);
  });

// ─────────────────────────────────────────────────────────────
//  CANCEL SIGN JOB & REFUND
// ─────────────────────────────────────────────────────────────

const CancelSignJobSchema = z.object({
  jobId: z.string().min(1),
}).strict();

export const cancelSignJob = securedCallable(CancelSignJobSchema, async (data, context) => {
  const uid = context.auth!.uid;
  const stripe = getStripe();
  const db = admin.firestore();

  const jobRef = db.collection("signJobs").doc(data.jobId);
  const jobDoc = await jobRef.get();

  if (!jobDoc.exists) {
    throw new functions.https.HttpsError("not-found", "Job not found.");
  }

  const jobData = jobDoc.data()!;

  // 1. Ensure the user calling this is the broker who created the job
  if (jobData.brokerId !== uid) {
    throw new functions.https.HttpsError("permission-denied", "You can only cancel your own jobs.");
  }

  // 2. Ensure the job is still open and unassigned
  if (jobData.status !== "open" || (jobData.wranglerId && jobData.wranglerId !== "")) {
    throw new functions.https.HttpsError("failed-precondition", "This job has already been claimed or is no longer open.");
  }

  // 3. Issue Stripe Refund if there is a payment intent (i.e. it was a paid installation)
  const paymentIntentId = jobData.paymentIntentId || jobData.stripePaymentIntent;
  if (paymentIntentId) {
    try {
      await stripe.refunds.create({
        payment_intent: paymentIntentId,
        reason: 'requested_by_customer'
      });
      console.log(`Successfully refunded payment ${paymentIntentId} for canceled job ${data.jobId}`);
    } catch (err: any) {
      console.error(`Failed to refund payment for job ${data.jobId}:`, err);
      // We don't throw here, we still want to let them delete the job, but we should log it.
      // Or maybe we do throw so they know the refund failed? Yes, let's throw.
      throw new functions.https.HttpsError("internal", `Refund failed: ${err.message}`);
    }
  }

  // 4. Delete the job
  await jobRef.delete();

  // 5. Clean up any notifications dispatched for this job
  try {
    const notifsSnap = await db.collection("notifications").where("relatedId", "==", data.jobId).get();
    if (!notifsSnap.empty) {
      const batch = db.batch();
      notifsSnap.docs.forEach((docSnap) => batch.delete(docSnap.ref));
      await batch.commit();
    }
  } catch (cleanErr) {
    console.warn(`Failed to clean notifications for canceled job ${data.jobId}:`, cleanErr);
  }

  return { success: true };
});

// ─── FREELANCER CALENDAR SYNC FEED (iCal / .ics) ─────────────────────────
// Enables freelancers to sync their ReAlly appointments directly into Google Calendar,
// Apple Calendar, or Outlook to prevent double booking.
export const freelancerCalendarFeed = functions.https.onRequest(async (req, res) => {
  const rawUserId = req.query.userId;

  if (!rawUserId || typeof rawUserId !== "string" || !/^[a-zA-Z0-9_-]{20,128}$/.test(rawUserId.trim())) {
    res.status(400).send("Invalid or missing userId parameter");
    return;
  }

  const userId = rawUserId.trim();

  try {
    const userDoc = await admin.firestore().collection("users").doc(userId).get();
    if (!userDoc.exists) {
      res.status(404).send("User not found");
      return;
    }

    // Query active bookings for this freelancer (Allies)
    const bookingsSnap = await admin
      .firestore()
      .collection("bookings")
      .where("freelancerId", "==", userId)
      .where("status", "in", ["pending", "confirmed", "in_progress", "accepted"])
      .get();

    // Query active sign jobs for this user (Sign Wranglers)
    const signJobsSnap = await admin
      .firestore()
      .collection("signJobs")
      .where("wranglerId", "==", userId)
      .where("status", "in", ["Claimed", "In Progress", "In_Progress", "pending"])
      .get();

    // Format iCalendar RFC 5545
    const icsLines = [
      "BEGIN:VCALENDAR",
      "VERSION:2.0",
      "PRODID:-//ReAlly//Freelancer Calendar Sync//EN",
      "CALSCALE:GREGORIAN",
      "METHOD:PUBLISH",
      "X-WR-CALNAME:ReAlly Schedule",
      "X-WR-TIMEZONE:America/Chicago",
    ];

    const pad = (n: number) => (n < 10 ? `0${n}` : `${n}`);
    const formatDT = (d: Date) =>
      `${d.getUTCFullYear()}${pad(d.getUTCMonth() + 1)}${pad(d.getUTCDate())}T${pad(d.getUTCHours())}${pad(d.getUTCMinutes())}${pad(d.getUTCSeconds())}Z`;
    const sanitizeText = (str: string) =>
      (str || "").replace(/\r?\n|\r/g, " ").replace(/,/g, "\\,").replace(/;/g, "\\;");

    bookingsSnap.forEach((doc) => {
      const b = doc.data();
      const serviceDate = b.serviceDate?.toDate ? b.serviceDate.toDate() : new Date();
      const start = formatDT(serviceDate);
      const endDate = new Date(serviceDate.getTime() + 2 * 60 * 60 * 1000); // 2 hour duration default
      const end = formatDT(endDate);

      const title = sanitizeText(b.serviceTitle || "Real Estate Gig");
      const location = sanitizeText(b.propertyAddress || b.serviceAddress || "");
      const desc = sanitizeText(`ReAlly Booking ID: ${doc.id} - Service: ${b.serviceTitle || "Gig"} - Status: ${b.status}`);

      icsLines.push(
        "BEGIN:VEVENT",
        `UID:${doc.id}@yourreally.com`,
        `DTSTAMP:${formatDT(new Date())}`,
        `DTSTART:${start}`,
        `DTEND:${end}`,
        `SUMMARY:ReAlly: ${title}`,
        `DESCRIPTION:${desc}`,
        `LOCATION:${location}`,
        "STATUS:CONFIRMED",
        "END:VEVENT"
      );
    });

    signJobsSnap.forEach((doc) => {
      const s = doc.data();
      const schedDate = s.scheduledDateTime?.toDate ? s.scheduledDateTime.toDate() : (s.createdAt?.toDate ? s.createdAt.toDate() : new Date());
      const start = formatDT(schedDate);
      const endDate = new Date(schedDate.getTime() + 1 * 60 * 60 * 1000); // 1 hour duration default
      const end = formatDT(endDate);

      const title = sanitizeText(`Sign Install: ${s.serviceAddress || 'Property'}`);
      const location = sanitizeText(s.serviceAddress || "");
      const desc = sanitizeText(`ReAlly Sign Job ID: ${doc.id} - Status: ${s.status}`);

      icsLines.push(
        "BEGIN:VEVENT",
        `UID:sign_${doc.id}@yourreally.com`,
        `DTSTAMP:${formatDT(new Date())}`,
        `DTSTART:${start}`,
        `DTEND:${end}`,
        `SUMMARY:ReAlly: ${title}`,
        `DESCRIPTION:${desc}`,
        `LOCATION:${location}`,
        "STATUS:CONFIRMED",
        "END:VEVENT"
      );
    });

    icsLines.push("END:VCALENDAR");

    res.setHeader("Content-Type", "text/calendar; charset=utf-8");
    res.setHeader("Content-Disposition", `attachment; filename="really-schedule-${userId}.ics"`);
    res.setHeader("Cache-Control", "private, max-age=300");
    res.status(200).send(icsLines.join("\r\n"));
  } catch (err: any) {
    console.error("Error generating freelancer calendar feed:", err);
    res.status(500).send("Internal server error generating calendar");
  }
});
