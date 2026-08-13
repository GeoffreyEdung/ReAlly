import { NextRequest, NextResponse } from 'next/server';

const ALLOWED_ADMINS = ['shane@yourreally.com', 'admin@re-ally.com'];

// POST /api/auth — sets the session cookie server-side after successful Firebase login
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const { email, idToken } = body;

    if (!email || typeof email !== 'string' || !idToken || typeof idToken !== 'string') {
      return NextResponse.json({ error: 'Invalid request.' }, { status: 400 });
    }

    const normalizedEmail = email.trim().toLowerCase();
    const isAllowed = ALLOWED_ADMINS.includes(normalizedEmail);

    if (!isAllowed) {
      return NextResponse.json({ error: 'Access restricted to administrators.' }, { status: 403 });
    }

    // Set cookie server-side — works in all browsers including Brave with Shields up
    const response = NextResponse.json({ success: true });
    response.cookies.set('really-admin-session', 'true', {
      httpOnly: false,        // needs to be readable by middleware
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      maxAge: 86400,          // 24 hours
      path: '/',
    });

    return response;
  } catch {
    return NextResponse.json({ error: 'Server error.' }, { status: 500 });
  }
}

// DELETE /api/auth — clears the session cookie on logout
export async function DELETE() {
  const response = NextResponse.json({ success: true });
  response.cookies.set('really-admin-session', '', {
    httpOnly: false,
    secure: process.env.NODE_ENV === 'production',
    sameSite: 'lax',
    maxAge: 0,
    path: '/',
  });
  return response;
}
