import { NextResponse } from 'next/server';
import type { NextRequest } from 'next/server';

export function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;

  // Never intercept API routes — they handle their own auth and rate limiting
  if (pathname.startsWith('/api/')) {
    return NextResponse.next();
  }

  const isLoginPage = pathname === '/';
  const isPublicSponsorSetup = pathname.startsWith('/sponsor-setup');
  if (isPublicSponsorSetup) {
    return NextResponse.next();
  }

  const sessionCookie = request.cookies.get('__session');
  const roleCookie = request.cookies.get('__role')?.value;

  if (!isLoginPage && !sessionCookie) {
    return NextResponse.redirect(new URL('/', request.url));
  }
  if (isLoginPage && sessionCookie) {
    const dest = roleCookie === 'adSalesRep' ? '/dashboard/ad-sales' : '/dashboard';
    return NextResponse.redirect(new URL(dest, request.url));
  }
  if (sessionCookie && roleCookie === 'adSalesRep' && pathname.startsWith('/dashboard') && !pathname.startsWith('/dashboard/ad-sales')) {
    return NextResponse.redirect(new URL('/dashboard/ad-sales', request.url));
  }
  return NextResponse.next();
}

export const config = {
  matcher: ['/((?!_next/static|_next/image|favicon.ico).*)'],
};
