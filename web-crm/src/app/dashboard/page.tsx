'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, where, orderBy, limit, Timestamp } from 'firebase/firestore';
import { format } from 'date-fns';
import { ClipboardList } from 'lucide-react';
import { NumberOdometer } from '@/components/NumberOdometer';

interface Stats {
  totalUsers: number;
  pendingApprovals: number;
  totalBookings: number;
  totalSignJobs: number;
  totalGrossRevenue: number;
  totalNetRevenue: number;
}

interface RecentBooking {
  id: string;
  // Bookings collection uses agentName for the broker
  agentName?: string;
  brokerName?: string;
  // Bookings collection uses freelancerName for the ally
  freelancerName?: string;
  allyName?: string;
  status?: string;
  servicePrice?: number;
  amount?: number;
  totalAmount?: number;
  createdAt?: Timestamp;
}

function StatCard({
  label,
  value,
  prefix = '',
  decimals = 0,
  sub,
  color = 'var(--text-primary)',
}: {
  label: string;
  value: number;
  prefix?: string;
  decimals?: number;
  sub?: string;
  color?: string;
}) {
  return (
    <div className="stat-card">
      <div className="stat-label">{label}</div>
      <div className="stat-value" style={{ color }}>
        <NumberOdometer value={value} prefix={prefix} decimals={decimals} />
      </div>
      {sub && <div className="stat-sub">{sub}</div>}
    </div>
  );
}

function statusBadge(status: string) {
  // Map every status string the Flutter app actually writes to a badge style
  const s = (status || '').toLowerCase();
  if (s === 'completed') return 'badge-green';
  if (s === 'confirmed' || s === 'accepted') return 'badge-blue';
  if (s === 'pending' || s === 'awaiting approval' || s === 'pending_acceptance' || s === 'open') return 'badge-yellow';
  if (s === 'cancelled') return 'badge-red';
  if (s === 'inprogress' || s === 'in progress' || s === 'in_progress') return 'badge-orange';
  return 'badge-muted';
}

export default function DashboardPage() {
  const [stats, setStats] = useState<Stats | null>(null);
  const [recentBookings, setRecentBookings] = useState<RecentBooking[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let cancelled = false;

    async function load() {
      try {
        const [usersSnap, pendingSnap, bookingsSnap, signJobsSnap] = await Promise.all([
          getDocs(collection(db, 'users')),
          // isApproved=false correctly identifies Allies/Wranglers awaiting admin activation
          getDocs(query(collection(db, 'users'), where('isApproved', '==', false), where('userType', 'in', ['ally', 'signWrangler']))),
          getDocs(collection(db, 'bookings')),
          getDocs(collection(db, 'signJobs')),
        ]);

        let grossRevenue = 0;
        let netRevenue = 0;

        // Calculate Revenue from Bookings
        bookingsSnap.forEach(d => { 
          const data = d.data();
          const basePrice = (data.servicePrice || data.amount || data.totalAmount || 0);
          grossRevenue += basePrice;
          
          // Platform takes a cut, Ally gets payoutAmount
          // If payoutAmount is missing, assume platform took 20% by default for historical records
          const payout = data.payoutAmount ?? (basePrice * 0.8);
          netRevenue += (basePrice - payout);
        });

        // Calculate Revenue from Sign Jobs
        signJobsSnap.forEach(d => {
          const data = d.data();
          const charge = data.charge || 0;
          const payout = data.wranglerPayout || 0;
          grossRevenue += charge;
          netRevenue += (charge - payout);
        });

        const validUsers = usersSnap.docs.filter(d => {
          const data = d.data();
          return data.userType && data.userType !== 'admin';
        });

        if (!cancelled) {
          setStats({
            totalUsers: validUsers.length,
            pendingApprovals: pendingSnap.size,
            totalBookings: bookingsSnap.size,
            totalSignJobs: signJobsSnap.size,
            totalGrossRevenue: grossRevenue,
            totalNetRevenue: netRevenue,
          });
        }

        const recentQ = query(collection(db, 'bookings'), orderBy('createdAt', 'desc'), limit(8));
        const recentSnap = await getDocs(recentQ);
        const bookings: RecentBooking[] = recentSnap.docs.map(d => ({ id: d.id, ...d.data() } as RecentBooking));
        if (!cancelled) {
          setRecentBookings(bookings);
          setError(null);
        }
      } catch (e) {
        console.error(e);
        if (!cancelled) {
          setError('Unable to load dashboard metrics. Please check your connection and refresh.');
        }
      } finally {
        if (!cancelled) {
          setLoading(false);
        }
      }
    }
    load();
    return () => {
      cancelled = true;
    };
  }, []);

  if (loading) return (
    <>
      <div className="topbar"><span className="topbar-title">Overview</span><span className="topbar-pill">● Live</span></div>
      <div className="page-body" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%' }}>
        <div className="spinner" style={{ width: 32, height: 32 }} />
      </div>
    </>
  );

  if (error) return (
    <>
      <div className="topbar"><span className="topbar-title">Overview</span><span className="topbar-pill">● Live</span></div>
      <div className="page-body">
        <div className="card" role="alert" style={{ padding: 24, borderColor: 'rgba(239, 68, 68, 0.35)' }}>
          <div style={{ fontWeight: 600, marginBottom: 6, color: 'var(--red)' }}>Failed to load overview</div>
          <p style={{ color: 'var(--text-secondary)', fontSize: 13 }}>{error}</p>
        </div>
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
          <StatCard label="Total Users" value={stats?.totalUsers ?? 0} sub="Everyone registered on ReAlly" />
          <StatCard label="Pending Approvals" value={stats?.pendingApprovals ?? 0} sub="Allies and Wranglers waiting on you" color="var(--yellow)" />
          <StatCard label="Total Bookings" value={stats?.totalBookings ?? 0} sub="All bookings ever placed" color="var(--blue)" />
          <StatCard label="Sign Jobs" value={stats?.totalSignJobs ?? 0} sub="Install and pickup jobs" color="var(--orange)" />
          <StatCard label="Gross Revenue" value={stats?.totalGrossRevenue ?? 0} prefix="$" decimals={2} sub="Total money that came through" color="var(--text-primary)" />
          <StatCard label="Net Revenue" value={stats?.totalNetRevenue ?? 0} prefix="$" decimals={2} sub="What ReAlly actually keeps" color="var(--green)" />
        </div>

        <div className="card">
          <div className="card-header">
            <span className="card-title">Recent Bookings</span>
          </div>
          {recentBookings.length === 0 ? (
            <div className="empty-state">
              <div className="empty-icon" style={{ display: 'flex', justifyContent: 'center', color: 'var(--text-muted)' }}><ClipboardList size={38} /></div>
              <p>No bookings yet</p>
            </div>
          ) : (
            <div className="table-responsive">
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
                    <td>{b.agentName || b.brokerName || 'No name on file'}</td>
                    <td>
                      {b.freelancerName || b.allyName ? (
                        b.freelancerName || b.allyName
                      ) : (
                        <span className="badge badge-muted">
                          {(b.status || '').toLowerCase() === 'completed' ? 'Unknown' : 'Unassigned'}
                        </span>
                      )}
                    </td>
                    <td style={{ color: 'var(--green)', fontWeight: 600 }}>
                      {(b.servicePrice || b.amount || b.totalAmount)
                        ? `$${Number(b.servicePrice || b.amount || b.totalAmount).toFixed(2)}`
                        : 'Not set'}
                    </td>
                    <td>
                      <span className={`badge ${statusBadge(b.status || '')}`}>
                        {b.status || 'unknown'}
                      </span>
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {b.createdAt instanceof Timestamp
                        ? format(b.createdAt.toDate(), 'MMM d, yyyy')
                        : 'No date'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          )}
        </div>
      </div>
    </>
  );
}
