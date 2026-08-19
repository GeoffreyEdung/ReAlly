'use client';

import { useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { useAuth } from '@/context/AuthContext';

const navItems = [
  { href: '/dashboard',          icon: '▦',  label: 'Overview' },
  { href: '/dashboard/users',    icon: '👥', label: 'User Management' },
  { href: '/dashboard/bookings', icon: '📋', label: 'Bookings' },
  { href: '/dashboard/sign-jobs',icon: '🪧', label: 'Sign Jobs' },
  { href: '/dashboard/waitlist', icon: '📝', label: 'Applications' },
  { href: '/dashboard/leads',    icon: '📍', label: 'Expansion Leads' },
  { href: '/dashboard/ad-sales', icon: '📈', label: 'Ad Sales' },
  { href: '/dashboard/settings', icon: '⚙️', label: 'Platform Settings' },
];

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const { logout } = useAuth();
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  const toggleMenu = () => setMobileMenuOpen(!mobileMenuOpen);

  return (
    <div className="crm-shell">
      {/* Mobile Topbar & Hamburger (Only visible on small screens) */}
      <div className="mobile-header">
        <div className="sidebar-logo-text" style={{ fontSize: 16 }}>Re<span style={{ color: 'var(--orange)' }}>Ally</span> CRM</div>
        <button className="hamburger-btn" onClick={toggleMenu}>
          {mobileMenuOpen ? '✕' : '☰'}
        </button>
      </div>

      {/* Backdrop for mobile */}
      {mobileMenuOpen && (
        <div className="sidebar-backdrop" onClick={() => setMobileMenuOpen(false)} />
      )}

      <aside className={`sidebar ${mobileMenuOpen ? 'open' : ''}`}>
        <div className="sidebar-logo">
          <div className="sidebar-logo-mark">R</div>
          <div className="sidebar-logo-text">Re<span>Ally</span> CRM</div>
        </div>

        <div className="sidebar-section-label">Main Menu</div>
        {navItems.map(item => (
          <Link
            key={item.href}
            href={item.href}
            onClick={() => setMobileMenuOpen(false)}
            className={`nav-item ${pathname === item.href ? 'active' : ''}`}
          >
            <span className="nav-icon">{item.icon}</span>
            {item.label}
          </Link>
        ))}

        <div className="sidebar-bottom">
          <button className="nav-item" style={{ width: '100%' }} onClick={logout}>
            <span className="nav-icon">🚪</span>
            Sign Out
          </button>
        </div>
      </aside>

      <div className="main-area">
        {children}
      </div>
    </div>
  );
}

