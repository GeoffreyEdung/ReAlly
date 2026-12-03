/* eslint-disable */
'use client';

import React, { createContext, useContext, useEffect, useState } from 'react';
import { User, onAuthStateChanged, signInWithEmailAndPassword, signOut } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { auth, db } from '@/lib/firebase';
import { useRouter } from 'next/navigation';

const ALLOWED_ADMINS = ['shane@yourreally.com', 'admin@re-ally.com', 'geoffrey@re-ally.com'];

async function setServerCookie(email: string, idToken: string) {
  // Add a cache-busting query parameter to force the browser to bypass any cached 405 redirects
  const res = await fetch(`/api/auth?t=${Date.now()}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, idToken }),
    cache: 'no-store'
  });
  if (!res.ok) {
    const body = await res.json().catch(() => ({}));
    throw new Error(body.error || `Session error (${res.status}). Please try again.`);
  }
}

async function clearServerCookie() {
  await fetch('/api/auth', { method: 'DELETE' });
}

export type CrmRole = 'admin' | 'adSalesRep';

interface AuthContextType {
  user: User | null;
  role: CrmRole | null;
  loading: boolean;
  login: (email: string, password: string) => Promise<void>;
  logout: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [role, setRole] = useState<CrmRole | null>(null);
  const [loading, setLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (u) => {
      if (u) {
        try {
          const isSuperAdmin = ALLOWED_ADMINS.includes(u.email?.toLowerCase() ?? '');
          let detectedRole: CrmRole | null = isSuperAdmin ? 'admin' : null;

          if (!detectedRole) {
            const userDoc = await Promise.race([
              getDoc(doc(db, 'users', u.uid)),
              new Promise<never>((_, reject) => setTimeout(() => reject(new Error('Firestore timeout')), 5000))
            ]);
            if (userDoc.exists()) {
              const data = userDoc.data();
              if (data.userType === 'admin') detectedRole = 'admin';
              else if (data.userType === 'adSalesRep' && data.isApproved !== false) detectedRole = 'adSalesRep';
            }
          }

          if (detectedRole) {
            setUser(u);
            setRole(detectedRole);
          } else {
            setUser(null);
            setRole(null);
            await clearServerCookie();
            await signOut(auth);
          }
        } catch {
          setUser(null);
          setRole(null);
          await signOut(auth);
        }
      } else {
        setUser(null);
        setRole(null);
      }
      setLoading(false);
    });
    return unsub;
  }, []);

  const login = async (email: string, password: string) => {
    const cred = await signInWithEmailAndPassword(auth, email, password);
    const isSuperAdmin = ALLOWED_ADMINS.includes(cred.user.email?.toLowerCase() ?? '');
    let detectedRole: CrmRole | null = isSuperAdmin ? 'admin' : null;

    if (!detectedRole) {
      const userDoc = await Promise.race([
        getDoc(doc(db, 'users', cred.user.uid)),
        new Promise<never>((_, reject) => setTimeout(() => reject(new Error('Firestore timeout')), 5000))
      ]);
      if (userDoc.exists()) {
        const data = userDoc.data();
        if (data.userType === 'admin') detectedRole = 'admin';
        else if (data.userType === 'adSalesRep' && data.isApproved !== false) detectedRole = 'adSalesRep';
      }
    }

    if (!detectedRole) {
      await signOut(auth);
      throw new Error(`Access restricted to administrators and approved Ad Sales Reps.`);
    }

    // Set session cookie server-side
    try {
      const idToken = await cred.user.getIdToken();
      await setServerCookie(cred.user.email!, idToken);
      setRole(detectedRole);
    } catch (cookieErr: unknown) {
      // Sign out and surface the error clearly so the button unlocks
      await signOut(auth);
      const msg = cookieErr instanceof Error ? cookieErr.message : 'Session setup failed. Please try again.';
      throw new Error(msg);
    }
  };

  const logout = async () => {
    await clearServerCookie();
    await signOut(auth);
    window.location.href = '/';
  };

  return (
    <AuthContext.Provider value={{ user, role, loading, login, logout }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}
