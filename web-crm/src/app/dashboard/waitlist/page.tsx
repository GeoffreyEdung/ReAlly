'use client';

import { useEffect, useState, useCallback } from 'react';
import { db, functions } from '@/lib/firebase';
import { collection, getDocs, doc, getDoc, query, orderBy, Timestamp } from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';
import { format } from 'date-fns';

interface WaitlistEntry {
  id: string;
  fullName?: string;
  email?: string;
  phone?: string;
  address?: string;
  driversLicense?: string;
  portfolioUrl?: string;
  userType?: string;
  status?: string;
  requestedAt?: Timestamp;
}

const ROLE_LABELS: Record<string, string> = {
  ally: 'Ally', signWrangler: 'Wrangler'
};

const STATUS_LABELS: Record<string, string> = {
  pending: 'Needs Reviewed',
  accepted: 'Accepted & In Queue',
  hired: 'Hired',
  declined: 'Rejected'
};

export default function WaitlistPage() {
  const [entries, setEntries] = useState<WaitlistEntry[]>([]);
  const [filtered, setFiltered] = useState<WaitlistEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [actionLoading, setActionLoading] = useState<string | null>(null);
  
  const [activeBrokers, setActiveBrokers] = useState(0);
  const [activeAllies, setActiveAllies] = useState(0);
  const [activeWranglers, setActiveWranglers] = useState(0);
  const [ratios, setRatios] = useState({ enforce: false, ally: 5, wrangler: 7 });

  const loadData = useCallback(async () => {
    try {
      // 1. Load Waitlist
      const snap = await getDocs(query(collection(db, 'waitlist'), orderBy('requestedAt', 'desc')));
      const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as WaitlistEntry));
      setEntries(data);
      setFiltered(data);
      
      // 2. Load Active Users for Ratios
      const usersSnap = await getDocs(collection(db, 'users'));
      let b = 0, a = 0, w = 0;
      usersSnap.forEach(d => {
        const u = d.data();
        if (u.userType === 'broker') b++;
        if (u.userType === 'ally' && u.isApproved) a++;
        if (u.userType === 'signWrangler' && u.isApproved) w++;
      });
      setActiveBrokers(b);
      setActiveAllies(a);
      setActiveWranglers(w);

      // 3. Load Ratio Settings
      const pSnap = await getDoc(doc(db, 'settings', 'platform'));
      if (pSnap.exists()) {
        const pData = pSnap.data();
        setRatios({
          enforce: pData.enforceHireRatios ?? false,
          ally: pData.allyRatio ?? 5,
          wrangler: pData.wranglerRatio ?? 7
        });
      }
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { loadData(); }, [loadData]);

  useEffect(() => {
    let result = entries;
    if (statusFilter !== 'all') result = result.filter(e => e.status === statusFilter);
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(e =>
        e.fullName?.toLowerCase().includes(q) ||
        e.email?.toLowerCase().includes(q)
      );
    }
    setFiltered(result);
  }, [entries, search, statusFilter]);

  const updateStatus = async (id: string, role: string, newStatus: string) => {
    if (newStatus === 'accepted' && ratios.enforce) {
      // Check limits
      if (role === 'ally') {
        const limit = activeBrokers * ratios.ally;
        if (activeAllies >= limit) {
          alert(`Hiring Ratio Exceeded!\nYou currently have ${activeAllies} Allies and ${activeBrokers} Brokers.\nThe limit is ${ratios.ally}:1 (${limit} max).`);
          return;
        }
      } else if (role === 'signWrangler') {
        const limit = activeBrokers * ratios.wrangler;
        if (activeWranglers >= limit) {
          alert(`Hiring Ratio Exceeded!\nYou currently have ${activeWranglers} Wranglers and ${activeBrokers} Brokers.\nThe limit is ${ratios.wrangler}:1 (${limit} max).`);
          return;
        }
      }
    }

    setActionLoading(id);
    try {
      const updateFn = httpsCallable(functions, 'updateWaitlistStatus');
      await updateFn({ waitlistId: id, status: newStatus });
      
      // Update local state
      setEntries(prev => prev.map(e => e.id === id ? { ...e, status: newStatus } : e));
      if (newStatus === 'accepted') {
        if (role === 'ally') setActiveAllies(a => a + 1);
        if (role === 'signWrangler') setActiveWranglers(w => w + 1);
      }
    } catch (e: any) {
      alert(`Error updating status: ${e.message}`);
    } finally {
      setActionLoading(null);
    }
  };

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Application Queue</span>
        <span style={{ color: 'var(--text-muted)', fontSize: 13 }}>{filtered.length} applications</span>
      </div>
      
      <div className="page-body">
        
        {ratios.enforce && (
          <div className="stats-grid" style={{ marginBottom: 24 }}>
            <div className="stat-card">
              <div className="stat-label">Active Brokers</div>
              <div className="stat-value">{activeBrokers}</div>
            </div>
            <div className="stat-card">
              <div className="stat-label">Allies (Limit: {activeBrokers * ratios.ally})</div>
              <div className="stat-value" style={{ color: activeAllies >= (activeBrokers * ratios.ally) ? 'var(--red)' : 'var(--orange)' }}>
                {activeAllies}
              </div>
            </div>
            <div className="stat-card">
              <div className="stat-label">Wranglers (Limit: {activeBrokers * ratios.wrangler})</div>
              <div className="stat-value" style={{ color: activeWranglers >= (activeBrokers * ratios.wrangler) ? 'var(--red)' : 'var(--green)' }}>
                {activeWranglers}
              </div>
            </div>
          </div>
        )}

        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)' }}>🔍</span>
            <input
              placeholder="Search by name or email…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="all">All Statuses</option>
            <option value="pending">Needs Reviewed</option>
            <option value="accepted">Accepted & In Queue</option>
            <option value="hired">Hired</option>
            <option value="declined">Rejected</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state"><div className="empty-icon">📝</div><p>No applications found</p></div>
          ) : (
            <div className="table-responsive">
            <table>
              <thead>
                <tr>
                  <th>Applicant</th>
                  <th>Role</th>
                  <th>Details</th>
                  <th>Status</th>
                  <th>Applied On</th>
                  <th>Action</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map(e => {
                  const name = e.fullName || 'No Name';
                  return (
                    <tr key={e.id}>
                      <td>
                        <div style={{ fontWeight: 600, fontSize: 13.5 }}>{name}</div>
                        <div style={{ color: 'var(--text-muted)', fontSize: 12 }}>{e.email}</div>
                        {e.phone && <div style={{ color: 'var(--text-muted)', fontSize: 11 }}>{e.phone}</div>}
                      </td>
                      <td>
                        <span className={`badge ${e.userType === 'ally' ? 'badge-orange' : 'badge-green'}`}>
                          {ROLE_LABELS[e.userType || ''] || e.userType}
                        </span>
                      </td>
                      <td>
                        <div style={{ fontSize: 12, display: 'flex', flexDirection: 'column', gap: 4 }}>
                          {e.address && <div><span style={{ color: 'var(--text-muted)' }}>Addr:</span> {e.address}</div>}
                          {e.driversLicense && <div><span style={{ color: 'var(--text-muted)' }}>DL:</span> {e.driversLicense}</div>}
                          {e.portfolioUrl && (
                            <div>
                              <span style={{ color: 'var(--text-muted)' }}>Portfolio:</span>{' '}
                              <a href={e.portfolioUrl} target="_blank" rel="noreferrer" style={{ color: 'var(--blue)', textDecoration: 'underline' }}>View Link</a>
                            </div>
                          )}
                        </div>
                      </td>
                      <td>
                        <span className={`badge ${
                          e.status === 'pending' ? 'badge-yellow' : 
                          e.status === 'accepted' ? 'badge-blue' : 
                          e.status === 'hired' ? 'badge-green' : 'badge-red'
                        }`}>
                          {STATUS_LABELS[e.status || 'pending'] || e.status}
                        </span>
                      </td>
                      <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                        {e.requestedAt instanceof Timestamp ? format(e.requestedAt.toDate(), 'MMM d, yyyy') : 'No date'}
                      </td>
                      <td>
                        <select 
                          className="admin-input" 
                          style={{ padding: '6px 12px', fontSize: 12, minWidth: 140 }}
                          value={e.status || 'pending'}
                          disabled={actionLoading === e.id}
                          onChange={(ev) => updateStatus(e.id, e.userType || '', ev.target.value)}
                        >
                          <option value="pending">Needs Reviewed</option>
                          <option value="accepted">Accepted & In Queue</option>
                          <option value="hired">Hired</option>
                          <option value="declined">Rejected</option>
                        </select>
                        {actionLoading === e.id && <div style={{ fontSize: 11, color: 'var(--orange)', marginTop: 4 }}>Saving...</div>}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>
          )}
        </div>
      </div>
    </>
  );
}
