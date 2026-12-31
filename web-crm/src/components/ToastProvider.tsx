'use client';

import React, { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';

export type ToastVariant = 'success' | 'error' | 'warning' | 'info';

export interface ToastItem {
  id: string;
  title: string;
  message?: string;
  variant: ToastVariant;
}

interface ToastContextValue {
  showToast: (title: string, variant?: ToastVariant, message?: string) => void;
  dismissToast: (id: string) => void;
}

const ToastContext = createContext<ToastContextValue | null>(null);

export function useToast() {
  const ctx = useContext(ToastContext);
  if (!ctx) {
    throw new Error('useToast must be used within ToastProvider');
  }
  return ctx;
}

const VARIANT_STYLES: Record<ToastVariant, { border: string; accent: string; bg: string }> = {
  success: {
    border: 'rgba(34, 197, 94, 0.35)',
    accent: '#22c55e',
    bg: 'rgba(18, 24, 22, 0.94)',
  },
  error: {
    border: 'rgba(239, 68, 68, 0.4)',
    accent: '#ef4444',
    bg: 'rgba(26, 18, 20, 0.94)',
  },
  warning: {
    border: 'rgba(234, 179, 8, 0.4)',
    accent: '#eab308',
    bg: 'rgba(26, 24, 18, 0.94)',
  },
  info: {
    border: 'rgba(59, 130, 246, 0.38)',
    accent: '#3b82f6',
    bg: 'rgba(18, 22, 30, 0.94)',
  },
};

export function ToastProvider({ children }: { children: React.ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);
  const timersRef = useRef<Map<string, ReturnType<typeof setTimeout>>>(new Map());

  useEffect(() => {
    const timers = timersRef.current;
    return () => {
      timers.forEach((t) => clearTimeout(t));
      timers.clear();
    };
  }, []);

  const dismissToast = useCallback((id: string) => {
    const existing = timersRef.current.get(id);
    if (existing) {
      clearTimeout(existing);
      timersRef.current.delete(id);
    }
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const showToast = useCallback(
    (title: string, variant: ToastVariant = 'info', message?: string) => {
      const id = `${Date.now()}-${Math.random().toString(36).slice(2, 7)}`;
      setToasts((prev) => [...prev.slice(-3), { id, title, message, variant }]);
      const timer = setTimeout(() => {
        timersRef.current.delete(id);
        dismissToast(id);
      }, 4500);
      timersRef.current.set(id, timer);
    },
    [dismissToast]
  );

  return (
    <ToastContext.Provider value={{ showToast, dismissToast }}>
      {children}
      <div
        aria-live="polite"
        aria-atomic="false"
        style={{
          position: 'fixed',
          bottom: 20,
          right: 20,
          zIndex: 9999,
          display: 'flex',
          flexDirection: 'column',
          gap: 10,
          maxWidth: 380,
          width: 'calc(100vw - 40px)',
          pointerEvents: 'none',
        }}
      >
        {toasts.map((toast) => {
          const style = VARIANT_STYLES[toast.variant];
          return (
            <div
              key={toast.id}
              role={toast.variant === 'error' || toast.variant === 'warning' ? 'alert' : 'status'}
              className="toast-enter"
              style={{
                pointerEvents: 'auto',
                background: style.bg,
                backdropFilter: 'blur(16px)',
                WebkitBackdropFilter: 'blur(16px)',
                border: `1px solid ${style.border}`,
                borderRadius: 12,
                padding: '12px 14px',
                boxShadow: '0 12px 30px rgba(0, 0, 0, 0.45)',
                display: 'flex',
                alignItems: 'flex-start',
                gap: 10,
                color: '#f8fafc',
              }}
            >
              <span
                aria-hidden="true"
                style={{
                  width: 22,
                  height: 22,
                  borderRadius: '50%',
                  background: `${style.accent}22`,
                  color: style.accent,
                  display: 'inline-flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  flexShrink: 0,
                  marginTop: 1,
                }}
              >
                {toast.variant === 'success' ? (
                  <svg width="14" height="14" viewBox="0 0 16 16" fill="none">
                    <path
                      d="M3.5 8.5L6.5 11.5L12.5 4.5"
                      stroke="currentColor"
                      strokeWidth="2"
                      strokeLinecap="round"
                      strokeLinejoin="round"
                      className="checkmark-draw"
                    />
                  </svg>
                ) : toast.variant === 'error' ? (
                  <span style={{ fontSize: 13, fontWeight: 700 }}>!</span>
                ) : toast.variant === 'warning' ? (
                  <span style={{ fontSize: 13, fontWeight: 700 }}>!</span>
                ) : (
                  <span style={{ fontSize: 12, fontWeight: 700 }}>i</span>
                )}
              </span>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontSize: 13, fontWeight: 600, lineHeight: 1.35 }}>
                  {toast.title}
                </div>
                {toast.message && (
                  <div
                    style={{
                      fontSize: 12,
                      color: '#cbd5e1',
                      marginTop: 2,
                      lineHeight: 1.4,
                    }}
                  >
                    {toast.message}
                  </div>
                )}
              </div>
              <button
                type="button"
                onClick={() => dismissToast(toast.id)}
                aria-label="Dismiss notification"
                style={{
                  color: '#94a3b8',
                  fontSize: 16,
                  lineHeight: 1,
                  padding: '2px 4px',
                  borderRadius: 6,
                }}
              >
                ×
              </button>
            </div>
          );
        })}
      </div>
    </ToastContext.Provider>
  );
}
