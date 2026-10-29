'use client';

import { useEffect, useState, useMemo } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, orderBy, Timestamp, doc, updateDoc } from 'firebase/firestore';
import { format } from 'date-fns';
import { Search, CalendarDays } from 'lucide-react';

interface Booking {
  id: string;
  // Firestore field is agentName (broker), not brokerName
  agentName?: string;
  brokerName?: string;
  // Firestore field is freelancerName (ally)
  freelancerName?: string;
  allyName?: string;
  status?: string;
  // Firestore field is servicePrice, not amount
  servicePrice?: number;
  amount?: number;
  totalAmount?: number;
  serviceDateTime?: Timestamp;  // stored as Timestamp, not a string
  serviceDate?: string;
  serviceAddress?: string;
  serviceTitle?: string;
  createdAt?: Timestamp;
  packageNames?: string[];
}

function statusBadge(status: string) {
  const s = (status || '').toLowerCase();
  if (s === 'completed') return 'badge-green';
  if (s === 'confirmed' || s === 'accepted') return 'badge-blue';
  if (s === 'pending' || s === 'awaiting approval' || s === 'pending_acceptance' || s === 'open') return 'badge-yellow';
  if (s === 'cancelled') return 'badge-red';
  if (s === 'inprogress' || s === 'in progress' || s === 'in_progress') return 'badge-orange';
  return 'badge-muted';
}

export default function BookingsPage() {
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');

  useEffect(() => {
    async function load() {
      try {
        const snap = await getDocs(query(collection(db, 'bookings'), orderBy('createdAt', 'desc')));
        const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as Booking));
        setBookings(data);
      } catch (err) {
        console.error(err);
      } finally {
        setLoading(false);
      }
    }
    load();
  }, []);

  const handleForceComplete = async (bookingId: string) => {
    if (!confirm("Are you sure you want to force complete this booking?")) return;
    try {
      await updateDoc(doc(db, 'bookings', bookingId), { status: 'Completed' });
      // Update local state
      setBookings(prev => prev.map(b => b.id === bookingId ? { ...b, status: 'Completed' } : b));
    } catch (err) {
      console.error(err);
      alert("Failed to force complete booking.");
    }
  };

  const filtered = useMemo(() => {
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
    return result;
  }, [bookings, search, statusFilter]);

  const totalRevenue = filtered.reduce((sum, b) => sum + (b.servicePrice || b.amount || b.totalAmount || 0), 0);
  const hasActions = filtered.some(b => !(b.status || '').toLowerCase().includes('completed') && !(b.status || '').toLowerCase().includes('cancel'));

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
            <span style={{ color: 'var(--text-muted)', display: 'flex', alignItems: 'center' }}><Search size={14} /></span>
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
            <div className="empty-state"><div className="empty-icon" style={{ display: 'flex', justifyContent: 'center', color: 'var(--text-muted)' }}><CalendarDays size={38} /></div><p>No bookings found</p></div>
          ) : (
            <div className="table-responsive">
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
                  {hasActions && <th>Actions</th>}
                </tr>
              </thead>
              <tbody>
                {filtered.map(b => (
                  <tr key={b.id}>
                    <td style={{ color: 'var(--text-muted)', fontSize: 11, fontFamily: 'monospace' }}>{b.id.slice(0, 10)}</td>
                    <td style={{ fontWeight: 500 }}>{b.agentName || b.brokerName || 'No name on file'}</td>
                    <td>
                      {b.freelancerName || b.allyName ? (
                        b.freelancerName || b.allyName
                      ) : (
                        <span className="badge badge-muted">
                          {(b.status || '').toLowerCase() === 'completed' ? 'Unknown' : 'Unassigned'}
                        </span>
                      )}
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12, maxWidth: 180 }}>
                      {b.serviceTitle || b.packageNames?.join(', ') || 'No service listed'}
                    </td>
                    <td style={{ color: 'var(--green)', fontWeight: 700 }}>
                      {(b.servicePrice || b.amount || b.totalAmount)
                        ? `$${Number(b.servicePrice || b.amount || b.totalAmount).toFixed(2)}`
                        : 'Not set'}
                    </td>
                    <td>
                      <span className={`badge ${statusBadge(b.status || '')}`}>{b.status || 'unknown'}</span>
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {b.serviceDateTime instanceof Timestamp
                        ? format(b.serviceDateTime.toDate(), 'MMM d, yyyy')
                        : b.serviceDate || 'Not scheduled'}
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {b.createdAt instanceof Timestamp ? format(b.createdAt.toDate(), 'MMM d, yyyy') : 'No date'}
                    </td>
                    {hasActions && (
                      <td>
                        {!(b.status || '').toLowerCase().includes('completed') && !(b.status || '').toLowerCase().includes('cancel') && (
                          <button 
                            className="btn btn-ghost btn-sm" 
                            onClick={() => handleForceComplete(b.id)}
                            style={{ color: 'var(--blue)' }}
                          >
                            Force Complete
                          </button>
                        )}
                      </td>
                    )}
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
