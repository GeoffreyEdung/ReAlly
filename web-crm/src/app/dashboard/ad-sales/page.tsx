'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, orderBy, Timestamp } from 'firebase/firestore';
import { format } from 'date-fns';

interface AdSale {
  id: string;
  brokerName?: string;
  email?: string;
  zipCode?: string;
  price?: number;
  status?: string;
  startDate?: Timestamp;
  endDate?: Timestamp;
  createdAt?: Timestamp;
}

function statusBadge(status: string) {
  const s = (status || '').toLowerCase();
  if (s === 'active') return 'badge-green';
  if (s === 'pending') return 'badge-yellow';
  if (s === 'expired') return 'badge-red';
  return 'badge-muted';
}

export default function AdSalesPage() {
  const [sales, setSales] = useState<AdSale[]>([]);
  const [filtered, setFiltered] = useState<AdSale[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');

  const [isModalOpen, setIsModalOpen] = useState(false);
  const [newSale, setNewSale] = useState({ brokerName: '', email: '', zipCode: '', price: '', status: 'active' });
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    load();
  }, []);

  async function load() {
    setLoading(true);
    try {
      const snap = await getDocs(query(collection(db, 'adSales'), orderBy('createdAt', 'desc')));
      const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as AdSale));
      setSales(data);
      setFiltered(data);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    let result = sales;
    if (statusFilter !== 'all') result = result.filter(s => s.status?.toLowerCase() === statusFilter);
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(s => 
        s.brokerName?.toLowerCase().includes(q) || 
        s.zipCode?.toLowerCase().includes(q) ||
        s.email?.toLowerCase().includes(q)
      );
    }
    setFiltered(result);
  }, [sales, search, statusFilter]);

  const activeCount = sales.filter(s => s.status?.toLowerCase() === 'active').length;
  const totalRevenue = sales.reduce((acc, curr) => acc + (curr.price || 0), 0);

  const handleCreateSale = async (e: React.FormEvent) => {
    e.preventDefault();
    setSaving(true);
    try {
      const { addDoc, serverTimestamp } = await import('firebase/firestore');
      await addDoc(collection(db, 'adSales'), {
        brokerName: newSale.brokerName,
        email: newSale.email,
        zipCode: newSale.zipCode,
        price: parseFloat(newSale.price) || 0,
        status: newSale.status,
        startDate: serverTimestamp(),
        createdAt: serverTimestamp(),
      });
      setIsModalOpen(false);
      setNewSale({ brokerName: '', email: '', zipCode: '', price: '', status: 'active' });
      load();
    } catch (err) {
      console.error(err);
      alert("Failed to create ad sale.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Ad Sales</span>
        <button className="btn btn-primary btn-sm" onClick={() => setIsModalOpen(true)}>
          + New Ad Sale
        </button>
      </div>

      <div className="page-body">
        {/* Mini Stats */}
        <div className="stats-grid" style={{ marginBottom: 24 }}>
          <div className="stat-card"><div className="stat-label">Total Sold</div><div className="stat-value">{sales.length}</div></div>
          <div className="stat-card"><div className="stat-label">Active Zips</div><div className="stat-value" style={{ color: 'var(--green)' }}>{activeCount}</div></div>
          <div className="stat-card"><div className="stat-label">Total Revenue</div><div className="stat-value" style={{ color: 'var(--orange)' }}>${totalRevenue.toFixed(2)}</div></div>
        </div>

        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)' }}>🔍</span>
            <input
              placeholder="Search by broker, email, or ZIP code…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="all">All Statuses</option>
            <option value="active">Active</option>
            <option value="pending">Pending</option>
            <option value="expired">Expired</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state">
              <div className="empty-icon">📈</div>
              <p>No ad sales data found. Start selling ZIP codes to brokers!</p>
            </div>
          ) : (
            <div className="table-responsive">
            <table>
              <thead>
                <tr>
                  <th>Broker</th>
                  <th>Email</th>
                  <th>ZIP Code</th>
                  <th>Price</th>
                  <th>Status</th>
                  <th>Start Date</th>
                  <th>End Date</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map(s => (
                  <tr key={s.id}>
                    <td style={{ fontWeight: 600 }}>{s.brokerName || 'No name'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{s.email || 'No email'}</td>
                    <td style={{ fontWeight: 700, color: 'var(--blue)' }}>{s.zipCode || 'No ZIP'}</td>
                    <td style={{ color: 'var(--green)', fontWeight: 600 }}>{s.price ? `$${s.price.toFixed(2)}` : 'Not set'}</td>
                    <td><span className={`badge ${statusBadge(s.status || '')}`}>{s.status || 'Unknown'}</span></td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {s.startDate instanceof Timestamp ? format(s.startDate.toDate(), 'MMM d, yyyy') : 'Not started'}
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {s.endDate instanceof Timestamp ? format(s.endDate.toDate(), 'MMM d, yyyy') : 'Open ended'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          )}
        </div>
      </div>

      {isModalOpen && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.8)', backdropFilter: 'blur(4px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <div className="card" style={{ width: '100%', maxWidth: 440, padding: 32, position: 'relative' }}>
            <button 
              onClick={() => setIsModalOpen(false)}
              style={{ position: 'absolute', top: 20, right: 24, fontSize: 18, color: 'var(--text-muted)' }}
            >✕</button>
            <h2 style={{ marginBottom: 24, fontSize: 20, fontWeight: 800 }}>New Ad Sale</h2>
            <form onSubmit={handleCreateSale} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>Broker Name</label>
                <input required className="admin-input" style={{ width: '100%' }} value={newSale.brokerName} onChange={e => setNewSale({...newSale, brokerName: e.target.value})} placeholder="e.g. Shane Edic" />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>Email</label>
                <input type="email" className="admin-input" style={{ width: '100%' }} value={newSale.email} onChange={e => setNewSale({...newSale, email: e.target.value})} placeholder="broker@example.com" />
              </div>
              <div style={{ display: 'flex', gap: 16 }}>
                <div style={{ flex: 1 }}>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>ZIP Code</label>
                  <input required className="admin-input" style={{ width: '100%' }} value={newSale.zipCode} onChange={e => setNewSale({...newSale, zipCode: e.target.value})} placeholder="e.g. 78701" />
                </div>
                <div style={{ flex: 1 }}>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>Price ($)</label>
                  <input required type="number" step="0.01" className="admin-input" style={{ width: '100%' }} value={newSale.price} onChange={e => setNewSale({...newSale, price: e.target.value})} placeholder="0.00" />
                </div>
              </div>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>Status</label>
                <select className="filter-select" style={{ width: '100%' }} value={newSale.status} onChange={e => setNewSale({...newSale, status: e.target.value})}>
                  <option value="active">Active</option>
                  <option value="pending">Pending</option>
                </select>
              </div>
              <button type="submit" className="btn btn-primary" style={{ marginTop: 8, justifyContent: 'center' }} disabled={saving}>
                {saving ? 'Saving...' : 'Create Sale'}
              </button>
            </form>
          </div>
        </div>
      )}
    </>
  );
}
