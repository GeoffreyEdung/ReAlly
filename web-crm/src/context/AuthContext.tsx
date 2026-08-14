'use client';

import React, { createContext, useContext, useEffect, useState } from 'react';
import { User, onAuthStateChanged, signInWithEmailAndPassword, signOut } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { auth, db } from '@/lib/firebase';
import { useRouter } from 'next/navigation';

const ALLOWED_ADMINS = ['shane@yourreally.com', 'admin@re-ally.com'];

async function setServerCookie(email: string, idToken: string) {
  const res = await fetch('/api/auth', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, idToken }),
  });
  if (!res.ok) {
    const body = await res.json().catch(() => ({}));
    throw new Error(body.error || `Session error (${res.status}). Please try again.`);
  }
}

async function clearServerCookie() {
  await fetch('/api/auth', { method: 'DELETE' });
}

interface AuthContextType {
  user: User | null;
  loading: boolean;
  login: (email: string, password: string) => Promise<void>;
  logout: () => Promise<void>;
}

const AuthContext = createContext<AuthContextType | null>(null);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (u) => {
      if (u) {
        try {
          const userDoc = await getDoc(doc(db, 'users', u.uid));
          const isSuperAdmin = ALLOWED_ADMINS.includes(u.email?.toLowerCase() ?? '');
          const isDocAdmin = userDoc.exists() && userDoc.data().userType === 'admin';

          if (isSuperAdmin || isDocAdmin) {
            setUser(u);
          } else {
            setUser(null);
            await clearServerCookie();
            await signOut(auth);
          }
        } catch {
          setUser(null);
          await signOut(auth);
        }
      } else {
        setUser(null);
      }
      setLoading(false);
    });
    return unsub;
  }, []);

  const login = async (email: string, password: string) => {
    const cred = await signInWithEmailAndPassword(auth, email, password);
    const userDoc = await getDoc(doc(db, 'users', cred.user.uid));
    const isSuperAdmin = ALLOWED_ADMINS.includes(cred.user.email?.toLowerCase() ?? '');
    const isDocAdmin = userDoc.exists() && userDoc.data().userType === 'admin';

    if (!isSuperAdmin && !isDocAdmin) {
      await signOut(auth);
      throw new Error(`Access restricted to administrators only.`);
    }

    // Set session cookie server-side
    try {
      const idToken = await cred.user.getIdToken();
      await setServerCookie(cred.user.email!, idToken);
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
    router.push('/');
  };

  return (
    <AuthContext.Provider value={{ user, loading, login, logout }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used inside AuthProvider');
  return ctx;
}
