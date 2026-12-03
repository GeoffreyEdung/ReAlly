'use client';

import { useState, useEffect } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useAuth } from '@/context/AuthContext';
import {
  LayoutDashboard, Users, CalendarDays, SignpostBig,
  ClipboardList, MapPin, TrendingUp, Settings, LogOut, Menu, X,
} from 'lucide-react';

type NavItem = { href: string; Icon: React.FC<{ size?: number }>; label: string };

const navItems: NavItem[] = [
  { href: '/dashboard',           Icon: LayoutDashboard, label: 'Overview' },
  { href: '/dashboard/users',     Icon: Users,           label: 'User Management' },
  { href: '/dashboard/bookings',  Icon: CalendarDays,    label: 'Bookings' },
  { href: '/dashboard/sign-jobs', Icon: SignpostBig,      label: 'Sign Jobs' },
  { href: '/dashboard/waitlist',  Icon: ClipboardList,   label: 'Applications' },
  { href: '/dashboard/leads',     Icon: MapPin,          label: 'Expansion Leads' },
  { href: '/dashboard/ad-sales',  Icon: TrendingUp,      label: 'Ad Sales' },
  { href: '/dashboard/settings',  Icon: Settings,        label: 'Platform Settings' },
];

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { user, role, loading, logout } = useAuth();
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  const toggleMenu = () => setMobileMenuOpen(!mobileMenuOpen);

  useEffect(() => {
    if (!loading && user && role === 'adSalesRep' && pathname !== '/dashboard/ad-sales') {
      router.replace('/dashboard/ad-sales');
    }
  }, [loading, user, role, pathname, router]);

  const visibleNavItems = role === 'adSalesRep'
    ? navItems.filter(item => item.href === '/dashboard/ad-sales')
    : navItems;

  if (loading) {
    return (
      <div className="crm-shell" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <div className="spinner" style={{ width: 48, height: 48 }} />
      </div>
    );
  }

  if (!user) {
    return null;
  }

  return (
    <div className="crm-shell">
      {/* Mobile Topbar & Hamburger (Only visible on small screens) */}
      <div className="mobile-header">
        <div className="sidebar-logo-text" style={{ fontSize: 16 }}>Re<span style={{ color: 'var(--orange)' }}>Ally</span> CRM</div>
        <button className="hamburger-btn" onClick={toggleMenu} style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          {mobileMenuOpen ? <X size={24} /> : <Menu size={24} />}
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

        <div className="sidebar-section-label">{role === 'adSalesRep' ? 'Ad Sales Portal' : 'Main Menu'}</div>
        {visibleNavItems.map(item => (
          <Link
            key={item.href}
            href={item.href}
            onClick={() => setMobileMenuOpen(false)}
            className={`nav-item ${pathname === item.href ? 'active' : ''}`}
          >
            <span className="nav-icon" style={{ display: 'flex' }}><item.Icon size={18} /></span>
            {item.label}
          </Link>
        ))}

        <div className="sidebar-bottom">
          <button className="nav-item" style={{ width: '100%' }} onClick={logout}>
            <span className="nav-icon" style={{ display: 'flex' }}><LogOut size={18} /></span>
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

