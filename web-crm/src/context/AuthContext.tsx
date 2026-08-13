'use client';

import React, { createContext, useContext, useEffect, useState } from 'react';
import { User, onAuthStateChanged, signInWithEmailAndPassword, signOut } from 'firebase/auth';
import { doc, getDoc } from 'firebase/firestore';
import { auth, db } from '@/lib/firebase';
import { useRouter } from 'next/navigation';

const ALLOWED_ADMINS = ['shane@yourreally.com', 'admin@re-ally.com'];

async function setServerCookie(email: string, idToken: string) {
  await fetch('/api/auth', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, idToken }),
  });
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
      throw new Error(`Access restricted to administrators only. (Found: ${userDoc.exists() ? userDoc.data().userType : 'No Document'})`);
    }

    // Set session cookie server-side — works in all browsers including Brave with Shields up
    const idToken = await cred.user.getIdToken();
    await setServerCookie(cred.user.email!, idToken);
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
