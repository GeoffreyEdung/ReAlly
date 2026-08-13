'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, orderBy, Timestamp } from 'firebase/firestore';
import { format } from 'date-fns';

interface Booking {
  id: string;
  brokerName?: string;
  agentName?: string;
  allyName?: string;
  freelancerName?: string;
  status?: string;
  amount?: number;
  totalAmount?: number;
  serviceDate?: string;
  serviceAddress?: string;
  createdAt?: Timestamp;
  packageNames?: string[];
}

function statusBadge(status: string) {
  const map: Record<string, string> = {
    completed: 'badge-green', confirmed: 'badge-blue',
    pending: 'badge-yellow', cancelled: 'badge-red', inProgress: 'badge-orange',
  };
  return map[status] || 'badge-muted';
}

export default function BookingsPage() {
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [filtered, setFiltered] = useState<Booking[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');

  useEffect(() => {
    async function load() {
      const snap = await getDocs(query(collection(db, 'bookings'), orderBy('createdAt', 'desc')));
      const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as Booking));
      setBookings(data);
      setFiltered(data);
      setLoading(false);
    }
    load();
  }, []);

  useEffect(() => {
    let result = bookings;
    if (statusFilter !== 'all') result = result.filter(b => b.status === statusFilter);
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(b =>
        (b.brokerName || b.agentName || '').toLowerCase().includes(q) ||
        (b.allyName || b.freelancerName || '').toLowerCase().includes(q) ||
        b.id.toLowerCase().includes(q)
      );
    }
    setFiltered(result);
  }, [bookings, search, statusFilter]);

  const totalRevenue = filtered.reduce((sum, b) => sum + (b.amount || b.totalAmount || 0), 0);

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Bookings</span>
        <span style={{ color: 'var(--green)', fontWeight: 700, fontSize: 14 }}>
          ${totalRevenue.toFixed(2)} revenue
        </span>
      </div>
      <div className="page-body">
        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)' }}>🔍</span>
            <input
              placeholder="Search by broker, ally, or booking ID…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="all">All Statuses</option>
            <option value="pending">Pending</option>
            <option value="confirmed">Confirmed</option>
            <option value="inProgress">In Progress</option>
            <option value="completed">Completed</option>
            <option value="cancelled">Cancelled</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state"><div className="empty-icon">📋</div><p>No bookings found</p></div>
          ) : (
            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Broker</th>
                  <th>Ally</th>
                  <th>Services</th>
                  <th>Amount</th>
                  <th>Status</th>
                  <th>Service Date</th>
                  <th>Created</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map(b => (
                  <tr key={b.id}>
                    <td style={{ color: 'var(--text-muted)', fontSize: 11, fontFamily: 'monospace' }}>{b.id.slice(0, 10)}</td>
                    <td style={{ fontWeight: 500 }}>{b.brokerName || b.agentName || '—'}</td>
                    <td>{b.allyName || b.freelancerName || '—'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12, maxWidth: 180 }}>
                      {b.packageNames?.join(', ') || '—'}
                    </td>
                    <td style={{ color: 'var(--green)', fontWeight: 700 }}>
                      {(b.amount || b.totalAmount) ? `$${Number(b.amount || b.totalAmount).toFixed(2)}` : '—'}
                    </td>
                    <td>
                      <span className={`badge ${statusBadge(b.status || '')}`}>{b.status || 'unknown'}</span>
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>{b.serviceDate || '—'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {b.createdAt instanceof Timestamp ? format(b.createdAt.toDate(), 'MMM d, yyyy') : '—'}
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
