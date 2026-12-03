import { NextRequest, NextResponse } from 'next/server';
import { z } from 'zod';

const FIREBASE_PROJECT_ID = process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID ?? 'really-7cf21';
const ALLOWED_ADMINS = ['shane@yourreally.com', 'admin@re-ally.com', 'geoffrey@re-ally.com'];

// Firebase public key endpoint for ID token verification
const FIREBASE_JWKS_URL =
  'https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com';

// In-memory key cache — avoids a network round-trip on every login attempt
let cachedKeys: Record<string, string> | null = null;
let cacheExpiry = 0;

async function getFirebasePublicKeys(): Promise<Record<string, string>> {
  const now = Date.now();
  if (cachedKeys && now < cacheExpiry) return cachedKeys;

  const res = await fetch(FIREBASE_JWKS_URL, { cache: 'no-store' });
  if (!res.ok) throw new Error('Failed to fetch Firebase public keys');

  // Respect Cache-Control max-age for key rotation
  const cacheControl = res.headers.get('Cache-Control') ?? '';
  const maxAgeMatch = cacheControl.match(/max-age=(\d+)/);
  const maxAge = maxAgeMatch ? parseInt(maxAgeMatch[1], 10) * 1000 : 3_600_000; // default 1 h

  cachedKeys = await res.json();
  cacheExpiry = now + maxAge;
  return cachedKeys!;
}

/** Verify a Firebase ID token using the public RSA keys — no firebase-admin dependency. */
async function verifyFirebaseIdToken(idToken: string): Promise<{
  uid: string;
  email: string;
  emailVerified: boolean;
}> {
  // 1. Decode header to find key ID (kid)
  const parts = idToken.split('.');
  if (parts.length !== 3) throw new Error('Malformed JWT');

  const header = JSON.parse(Buffer.from(parts[0], 'base64url').toString('utf8'));
  if (header.alg !== 'RS256') throw new Error('Unexpected JWT algorithm');

  const keys = await getFirebasePublicKeys();
  const cert = keys[header.kid];
  if (!cert) throw new Error('Unknown JWT key ID');

  // 2. Verify signature using Node crypto (available in Next.js Edge + Node runtimes)
  const { createVerify } = await import('crypto');
  const verifier = createVerify('RSA-SHA256');
  verifier.update(`${parts[0]}.${parts[1]}`);
  const signatureValid = verifier.verify(cert, parts[2], 'base64url');
  if (!signatureValid) throw new Error('JWT signature invalid');

  // 3. Decode and validate payload claims
  const payload = JSON.parse(Buffer.from(parts[1], 'base64url').toString('utf8'));
  const nowSec = Math.floor(Date.now() / 1000);

  if (payload.iss !== `https://securetoken.google.com/${FIREBASE_PROJECT_ID}`) {
    throw new Error('JWT issuer mismatch');
  }
  if (payload.aud !== FIREBASE_PROJECT_ID) throw new Error('JWT audience mismatch');
  if (payload.exp < nowSec) throw new Error('JWT expired');
  if (payload.iat > nowSec + 300) throw new Error('JWT issued in the future');
  if (!payload.sub) throw new Error('JWT missing subject');

  return {
    uid: payload.sub as string,
    email: ((payload.email as string) ?? '').toLowerCase().trim(),
    emailVerified: Boolean(payload.email_verified),
  };
}

// Simple in-memory rate limiter for serverless instances
const rateLimitMap = new Map<string, { count: number; timestamp: number }>();
const RATE_LIMIT_WINDOW_MS = 15 * 60 * 1000; // 15 minutes
const MAX_ATTEMPTS = 20;

const AuthSchema = z.object({
  email: z.string().email().max(100).transform(e => e.trim().toLowerCase()),
  idToken: z.string().min(10).max(4000),
}).strict();

/** POST /api/auth — cryptographically verifies Firebase ID token then sets session cookie */
export async function POST(request: NextRequest) {
  try {
    // 1. Rate Limiting
    const ip = request.headers.get('x-forwarded-for') ?? 'unknown';
    const now = Date.now();
    const rateLimitInfo = rateLimitMap.get(ip) ?? { count: 0, timestamp: now };

    if (now - rateLimitInfo.timestamp > RATE_LIMIT_WINDOW_MS) {
      rateLimitInfo.count = 1;
      rateLimitInfo.timestamp = now;
    } else {
      rateLimitInfo.count++;
      if (rateLimitInfo.count > MAX_ATTEMPTS) {
        return NextResponse.json(
          { error: 'Too many login attempts. Please try again later.' },
          { status: 429 }
        );
      }
    }
    rateLimitMap.set(ip, rateLimitInfo);

    // 2. Input Validation
    const body = await request.json();
    const parsed = AuthSchema.safeParse(body);
    if (!parsed.success) {
      return NextResponse.json(
        { error: 'Invalid request format.', details: parsed.error.issues },
        { status: 400 }
      );
    }

    // 3. Cryptographic token verification — rejects tampered or expired tokens
    let verified: Awaited<ReturnType<typeof verifyFirebaseIdToken>>;
    try {
      verified = await verifyFirebaseIdToken(parsed.data.idToken);
    } catch (err) {
      console.warn('Firebase ID token verification failed:', err instanceof Error ? err.message : err);
      return NextResponse.json({ error: 'Token verification failed.' }, { status: 401 });
    }

    // 4. Email must match what Firebase Auth says (prevents email field tampering)
    if (verified.email !== parsed.data.email) {
      return NextResponse.json({ error: 'Email mismatch.' }, { status: 403 });
    }

    // 5. Role check: Super Admin allowlist OR Firestore user doc (admin / approved adSalesRep)
    let role: 'admin' | 'adSalesRep' | null = ALLOWED_ADMINS.includes(verified.email) ? 'admin' : null;
    if (!role) {
      try {
        const fsRes = await fetch(
          `https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/users/${verified.uid}`,
          { headers: { Authorization: `Bearer ${parsed.data.idToken}` }, cache: 'no-store' }
        );
        if (fsRes.ok) {
          const fsDoc = await fsRes.json();
          const fields = fsDoc?.fields ?? {};
          const userType = fields.userType?.stringValue;
          const isApproved = fields.isApproved?.booleanValue ?? true;
          if (userType === 'admin') role = 'admin';
          else if (userType === 'adSalesRep' && isApproved) role = 'adSalesRep';
        }
      } catch (e) {
        console.warn('Firestore role check failed:', e);
      }
    }

    if (!role) {
      return NextResponse.json({ error: 'Access restricted to administrators and approved Ad Sales Reps.' }, { status: 403 });
    }

    // 6. Set session cookies — Firebase Hosting only forwards the __session cookie
    const response = NextResponse.json({ success: true, role });
    response.cookies.set('__session', 'true', {
      httpOnly: false,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      maxAge: 86400,
      path: '/',
    });
    response.cookies.set('__role', role, {
      httpOnly: false,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      maxAge: 86400,
      path: '/',
    });

    return response;
  } catch (error) {
    console.error('Auth route error:', error);
    return NextResponse.json({ error: 'Server error.' }, { status: 500 });
  }
}

/** DELETE /api/auth — clears the session cookie on logout */
export async function DELETE() {
  const response = NextResponse.json({ success: true });
  response.cookies.set('__session', '', {
    httpOnly: false,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    maxAge: 0,
    path: '/',
  });
  response.cookies.set('__role', '', {
    httpOnly: false,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    maxAge: 0,
    path: '/',
  });
  return response;
}
