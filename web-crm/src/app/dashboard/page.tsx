'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, where, orderBy, limit, Timestamp } from 'firebase/firestore';
import { format } from 'date-fns';

interface Stats {
  totalUsers: number;
  pendingApprovals: number;
  totalBookings: number;
  totalSignJobs: number;
  totalRevenue: number;
}

interface RecentBooking {
  id: string;
  brokerName?: string;
  allyName?: string;
  freelancerName?: string;
  status?: string;
  amount?: number;
  createdAt?: Timestamp;
}

function StatCard({ label, value, sub, color = 'var(--text-primary)' }: { label: string; value: string; sub?: string; color?: string }) {
  return (
    <div className="stat-card">
      <div className="stat-label">{label}</div>
      <div className="stat-value" style={{ color }}>{value}</div>
      {sub && <div className="stat-sub">{sub}</div>}
    </div>
  );
}

function statusBadge(status: string) {
  const map: Record<string, string> = {
    completed: 'badge-green',
    confirmed: 'badge-blue',
    pending: 'badge-yellow',
    cancelled: 'badge-red',
    inProgress: 'badge-orange',
  };
  return map[status] || 'badge-muted';
}

export default function DashboardPage() {
  const [stats, setStats] = useState<Stats | null>(null);
  const [recentBookings, setRecentBookings] = useState<RecentBooking[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    async function load() {
      try {
        const [usersSnap, pendingSnap, bookingsSnap, signJobsSnap] = await Promise.all([
          getDocs(collection(db, 'users')),
          getDocs(query(collection(db, 'users'), where('isApproved', '==', false), where('userType', 'in', ['ally', 'signWrangler']))),
          getDocs(collection(db, 'bookings')),
          getDocs(collection(db, 'signJobs')),
        ]);

        let revenue = 0;
        bookingsSnap.forEach(d => { revenue += (d.data().amount || d.data().totalAmount || 0); });

        setStats({
          totalUsers: usersSnap.size,
          pendingApprovals: pendingSnap.size,
          totalBookings: bookingsSnap.size,
          totalSignJobs: signJobsSnap.size,
          totalRevenue: revenue,
        });

        const recentQ = query(collection(db, 'bookings'), orderBy('createdAt', 'desc'), limit(8));
        const recentSnap = await getDocs(recentQ);
        const bookings: RecentBooking[] = recentSnap.docs.map(d => ({ id: d.id, ...d.data() } as RecentBooking));
        setRecentBookings(bookings);
      } catch (e) {
        console.error(e);
      } finally {
        setLoading(false);
      }
    }
    load();
  }, []);

  if (loading) return (
    <>
      <div className="topbar"><span className="topbar-title">Overview</span><span className="topbar-pill">● Live</span></div>
      <div className="page-body" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%' }}>
        <div className="spinner" style={{ width: 32, height: 32 }} />
      </div>
    </>
  );

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Overview</span>
        <span className="topbar-pill">● Live</span>
      </div>
      <div className="page-body">
        <div className="stats-grid">
          <StatCard label="Total Users" value={String(stats?.totalUsers ?? 0)} sub="All registered accounts" />
          <StatCard label="Pending Approvals" value={String(stats?.pendingApprovals ?? 0)} sub="Allies & Wranglers awaiting review" color="var(--yellow)" />
          <StatCard label="Total Bookings" value={String(stats?.totalBookings ?? 0)} sub="All-time bookings" color="var(--blue)" />
          <StatCard label="Sign Jobs" value={String(stats?.totalSignJobs ?? 0)} sub="Install & pickup jobs" color="var(--orange)" />
          <StatCard label="Total Revenue" value={`$${(stats?.totalRevenue ?? 0).toFixed(2)}`} sub="Gross platform revenue" color="var(--green)" />
        </div>

        <div className="card">
          <div className="card-header">
            <span className="card-title">Recent Bookings</span>
          </div>
          {recentBookings.length === 0 ? (
            <div className="empty-state">
              <div className="empty-icon">📋</div>
              <p>No bookings yet</p>
            </div>
          ) : (
            <table>
              <thead>
                <tr>
                  <th>Booking ID</th>
                  <th>Broker</th>
                  <th>Ally</th>
                  <th>Amount</th>
                  <th>Status</th>
                  <th>Date</th>
                </tr>
              </thead>
              <tbody>
                {recentBookings.map(b => (
                  <tr key={b.id}>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>{b.id.slice(0, 8)}…</td>
                    <td>{b.brokerName || '—'}</td>
                    <td>{b.allyName || b.freelancerName || '—'}</td>
                    <td style={{ color: 'var(--green)', fontWeight: 600 }}>
                      {b.amount ? `$${Number(b.amount).toFixed(2)}` : '—'}
                    </td>
                    <td>
                      <span className={`badge ${statusBadge(b.status || '')}`}>
                        {b.status || 'unknown'}
                      </span>
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {b.createdAt instanceof Timestamp
                        ? format(b.createdAt.toDate(), 'MMM d, yyyy')
                        : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </>
  );
}
