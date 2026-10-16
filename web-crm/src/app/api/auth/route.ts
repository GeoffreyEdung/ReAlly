/* eslint-disable */
import { NextRequest, NextResponse } from 'next/server';
import { z } from 'zod';

const ALLOWED_ADMINS = ['shane@yourreally.com', 'admin@re-ally.com', 'geoffrey@re-ally.com'];

// Simple in-memory rate limiter for serverless instances
const rateLimitMap = new Map<string, { count: number; timestamp: number }>();
const RATE_LIMIT_WINDOW_MS = 15 * 60 * 1000; // 15 minutes
const MAX_ATTEMPTS = 20; // generous for real admin use, still blocks bots

const AuthSchema = z.object({
  email: z.string().email().max(100).transform(e => e.trim().toLowerCase()),
  idToken: z.string().min(10).max(4000),
}).strict();

// POST /api/auth — sets the session cookie server-side after successful Firebase login
export async function POST(request: NextRequest) {
  try {
    // 1. Rate Limiting
    const ip = request.headers.get('x-forwarded-for') || 'unknown';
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

    const { email } = parsed.data;
    const isAllowed = ALLOWED_ADMINS.includes(email);

    if (!isAllowed) {
      return NextResponse.json({ error: 'Access restricted to administrators.' }, { status: 403 });
    }

    // 3. Set cookie server-side — works in all browsers including Brave with Shields up
    const response = NextResponse.json({ success: true });
    // FIREBASE HOSTING STRICTLY STRIPS ALL COOKIES EXCEPT "__session"
    response.cookies.set('__session', 'true', {
      httpOnly: false,        // needs to be readable by middleware
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      maxAge: 86400,          // 24 hours
      path: '/',
    });

    return response;
  } catch (error) {
    return NextResponse.json({ error: 'Server error.' }, { status: 500 });
  }
}

// DELETE /api/auth — clears the session cookie on logout
export async function DELETE() {
  const response = NextResponse.json({ success: true });
  response.cookies.set('__session', '', {
    httpOnly: false,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    maxAge: 0,
    path: '/',
  });
  return response;
}
