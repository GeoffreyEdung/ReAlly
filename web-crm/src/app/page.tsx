'use client';

import { useState } from 'react';
import { useAuth } from '@/context/AuthContext';
import { useRouter } from 'next/navigation';
import { Lock, ShieldAlert, AlertTriangle } from 'lucide-react';

export default function AdminLoginPage() {
  const { login } = useAuth();
  const router = useRouter();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      await login(email.trim().toLowerCase(), password);
      router.push('/dashboard');
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : 'Authentication failed.';
      console.error('Login error:', err);
      if (msg.includes('restricted')) {
        setError(msg);
      } else {
        setError(`Login failed: ${msg}`);
      }
      setLoading(false);
    }
  };

  return (
    <div className="admin-login-page">
      <div className="admin-login-card">

        {/* Header */}
        <div className="admin-login-header">
          <div className="admin-login-icon" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
            <Lock size={28} color="var(--orange)" />
          </div>
          <div className="admin-login-badge">INTERNAL ACCESS ONLY</div>
          <h1 className="admin-login-title">ReAlly CRM</h1>
          <p className="admin-login-subtitle">
            Authorised personnel only.<br />
            All access is logged and monitored.
          </p>
        </div>

        {/* Warning bar */}
        <div className="admin-security-warning" style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
          <ShieldAlert size={16} style={{ flexShrink: 0 }} />
          <span>This portal is restricted to ReAlly administrators. Unauthorised access attempts are recorded.</span>
        </div>

        {/* Form */}
        {error && (
          <div className="error-msg" style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
            <AlertTriangle size={15} /> {error}
          </div>
        )}

        <form onSubmit={handleSubmit}>
          <div className="form-group">
            <label className="form-label" htmlFor="admin-email">Administrator Email</label>
            <input
              id="admin-email"
              type="email"
              className="form-input admin-input"
              placeholder="Email address"
              value={email}
              onChange={e => setEmail(e.target.value)}
              required
              autoComplete="username"
            />
          </div>
          <div className="form-group">
            <label className="form-label" htmlFor="admin-password">Password</label>
            <input
              id="admin-password"
              type="password"
              className="form-input admin-input"
              placeholder="••••••••••••"
              value={password}
              onChange={e => setPassword(e.target.value)}
              required
              autoComplete="current-password"
            />
          </div>
          <button type="submit" id="admin-login-btn" className="admin-login-btn" disabled={loading}>
            {loading
              ? <span style={{ display: 'flex', alignItems: 'center', gap: 10, justifyContent: 'center' }}>
                  <span className="spinner" style={{ width: 16, height: 16 }} /> Authenticating…
                </span>
              : 'Authenticate & Enter CRM'}
          </button>
        </form>

      </div>

      <p className="admin-page-copyright">© {new Date().getFullYear()} ReAlly · Internal Platform · v1.0</p>
    </div>
  );
}
