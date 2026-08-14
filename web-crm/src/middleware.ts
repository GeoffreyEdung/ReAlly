import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

export function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // Never intercept API routes — they handle their own auth and rate limiting
  if (pathname.startsWith('/api/')) {
    return NextResponse.next();
  }

  const isLoginPage = pathname === '/';
  const sessionCookie = request.cookies.get('really-admin-session');

  if (!isLoginPage && !sessionCookie) {
    return NextResponse.redirect(new URL('/', request.url));
  }
  if (isLoginPage && sessionCookie) {
    return NextResponse.redirect(new URL('/dashboard', request.url));
  }
  return NextResponse.next();
}

export const config = {
  matcher: ['/((?!_next/static|_next/image|favicon.ico).*)'],
};
