/* eslint-disable */
'use client';

import { useEffect, useState, useCallback, useMemo } from 'react';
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
  driversLicenseURL?: string;
  insuranceURL?: string;
  insuranceDocURL?: string;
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
  in_review: 'In Review',
  accepted: 'Accepted & In Queue',
  hired: 'Hired',
  declined: 'Rejected'
};

export default function WaitlistPage() {
  const [entries, setEntries] = useState<WaitlistEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('active');
  const [actionLoading, setActionLoading] = useState<string | null>(null);
  
  const [activeBrokers, setActiveBrokers] = useState(0);
  const [activeAllies, setActiveAllies] = useState(0);
  const [activeWranglers, setActiveWranglers] = useState(0);
  const [ratios, setRatios] = useState({ enforce: false, ally: 5, wrangler: 7 });

  const loadData = useCallback(async () => {
    try {
      // 1. Load Waitlist & Leads
      const [waitlistSnap, leadsSnap] = await Promise.all([
        getDocs(query(collection(db, 'waitlist'), orderBy('requestedAt', 'desc'))),
        getDocs(query(collection(db, 'leads'), orderBy('createdAt', 'desc')))
      ]);
      const waitlistData = waitlistSnap.docs.map(d => {
        const data = d.data();
        return {
          id: d.id,
          ...data,
          driversLicenseURL: data.driversLicenseURL || (data.driversLicense && String(data.driversLicense).startsWith('http') ? data.driversLicense : undefined),
          insuranceDocURL: data.insuranceDocURL || data.insuranceURL,
          portfolioUrl: data.portfolioUrl || data.portfolio,
        } as WaitlistEntry;
      });
      
      const leadsData = leadsSnap.docs
        .map(d => {
          const l = d.data();
          return {
            id: d.id,
            fullName: l.name,
            email: l.email,
            phone: l.phone,
            address: l.zip,
            driversLicense: l.driversLicense,
            driversLicenseURL: l.driversLicenseURL || (l.driversLicense && String(l.driversLicense).startsWith('http') ? l.driversLicense : undefined),
            insuranceDocURL: l.insuranceDocURL || l.insuranceURL,
            portfolioUrl: l.portfolioUrl || l.portfolio,
            userType: (l.roles || []).includes('ally') ? 'ally' : (l.roles || []).includes('signWrangler') ? 'signWrangler' : null,
            status: l.status || 'pending',
            requestedAt: l.createdAt
          } as WaitlistEntry;
        })
        .filter(e => e.userType !== null);
      
      const combined = [...waitlistData, ...leadsData].sort((a, b) => {
        const tA = (a.requestedAt as any)?.toMillis?.() || 0;
        const tB = (b.requestedAt as any)?.toMillis?.() || 0;
        return tB - tA;
      });

      setEntries(combined);
      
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
        const r = {
          enforce: pData.enforceHireRatios ?? false,
          ally: pData.allyRatio ?? 5,
          wrangler: pData.wranglerRatio ?? 7
        };
        setRatios(r);
      }
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  }, []);

   
  useEffect(() => { loadData(); }, [loadData]);

  const filtered = useMemo(() => {
    let result = entries;
    if (statusFilter === 'active') {
      result = result.filter(e => e.status !== 'hired' && e.status !== 'declined');
    } else if (statusFilter !== 'all') {
      result = result.filter(e => e.status === statusFilter);
    }
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(e =>
        e.fullName?.toLowerCase().includes(q) ||
        e.email?.toLowerCase().includes(q) ||
        e.address?.toLowerCase().includes(q)
      );
    }
    return result;
  }, [entries, search, statusFilter]);

  const triggerAcceptedEmail = (email: string, name: string, role: string) => {
    const roleLabel = role === 'ally' ? 'Ally' : 'Sign Wrangler';
    const subject = encodeURIComponent(`You're In! Welcome to ReAlly as a ${roleLabel}`);
    const body = encodeURIComponent(
      `Hi ${name || 'there'},\n\nGreat news, your application to join ReAlly as a ${roleLabel} has been approved!\n\nYou can now download the app and set up your account using the links below:\n\n• TestFlight (iOS): https://testflight.apple.com/join/2DtUnunyE\n• Google Play (Android): https://play.google.com/store/apps/details?id=com.re-ally.app\n\nOnce you are inside the app, complete your profile setup and you will have immediate access to the platform.\n\nIf you have any questions, feel free to reach out to our support team at support@yourreally.com.\n\nWelcome to the team!\nThe ReAlly Team`
    );
    window.open(`mailto:${email}?subject=${subject}&body=${body}`, '_blank');
  };

  const updateStatus = async (id: string, role: string, newStatus: string, applicantEmail?: string, applicantName?: string) => {
    if (newStatus === 'accepted' && ratios.enforce) {
      // Check limits
      if (role === 'ally') {
        const limit = Math.floor(activeBrokers / ratios.ally);
        if (activeAllies >= limit) {
          alert(`Hiring Ratio Exceeded!\nYou currently have ${activeAllies} Allies and ${activeBrokers} Brokers.\nThe limit requires ${ratios.ally} Brokers per Ally (Max allowed: ${limit}).`);
          return;
        }
      } else if (role === 'signWrangler') {
        const limit = Math.floor(activeBrokers / ratios.wrangler);
        if (activeWranglers >= limit) {
          alert(`Hiring Ratio Exceeded!\nYou currently have ${activeWranglers} Wranglers and ${activeBrokers} Brokers.\nThe limit requires ${ratios.wrangler} Brokers per Wrangler (Max allowed: ${limit}).`);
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
        // Automatically open a pre-drafted welcome email to the applicant
        if (applicantEmail) {
          triggerAcceptedEmail(applicantEmail, applicantName || '', role);
        }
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
              <div className="stat-label">Allies (Limit: {Math.floor(activeBrokers / ratios.ally)})</div>
              <div style={{ fontSize: 11, color: 'var(--text-muted)', marginBottom: 4 }}>Ratio: {ratios.ally} Brokers per Ally</div>
              <div className="stat-value" style={{ color: activeAllies >= Math.floor(activeBrokers / ratios.ally) ? 'var(--red)' : 'var(--orange)' }}>
                {activeAllies}
              </div>
            </div>
            <div className="stat-card">
              <div className="stat-label">Wranglers (Limit: {Math.floor(activeBrokers / ratios.wrangler)})</div>
              <div style={{ fontSize: 11, color: 'var(--text-muted)', marginBottom: 4 }}>Ratio: {ratios.wrangler} Brokers per Wrangler</div>
              <div className="stat-value" style={{ color: activeWranglers >= Math.floor(activeBrokers / ratios.wrangler) ? 'var(--red)' : 'var(--green)' }}>
                {activeWranglers}
              </div>
            </div>
          </div>
        )}

        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)' }}>🔍</span>
            <input
              placeholder="Search by name, email, or location…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="active">Active Applications</option>
            <option value="all">All (Includes Hired/Rejected)</option>
            <option value="pending">Needs Reviewed</option>
            <option value="in_review">In Review</option>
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
                        <div style={{ fontSize: 12, display: 'flex', flexDirection: 'column', gap: 6 }}>
                          {e.address && <div><span style={{ color: 'var(--text-muted)' }}>Addr:</span> {e.address}</div>}
                          {e.driversLicense && !e.driversLicenseURL && (
                            <div><span style={{ color: 'var(--text-muted)' }}>DL#:</span> {e.driversLicense}</div>
                          )}
                          {e.driversLicenseURL && (
                            <div>
                              <a 
                                href={e.driversLicenseURL} 
                                target="_blank" 
                                rel="noreferrer" 
                                style={{ 
                                  display: 'inline-flex', 
                                  alignItems: 'center', 
                                  gap: 4, 
                                  fontSize: 11, 
                                  color: 'var(--blue)', 
                                  fontWeight: 500,
                                  textDecoration: 'underline' 
                                }}
                              >
                                📄 View Driver&apos;s License
                              </a>
                            </div>
                          )}
                          {e.insuranceDocURL && (
                            <div>
                              <a 
                                href={e.insuranceDocURL} 
                                target="_blank" 
                                rel="noreferrer" 
                                style={{ 
                                  display: 'inline-flex', 
                                  alignItems: 'center', 
                                  gap: 4, 
                                  fontSize: 11, 
                                  color: 'var(--green)', 
                                  fontWeight: 500,
                                  textDecoration: 'underline' 
                                }}
                              >
                                🛡️ View Insurance
                              </a>
                            </div>
                          )}
                          {e.portfolioUrl && (
                            <div>
                              <a href={e.portfolioUrl} target="_blank" rel="noreferrer" style={{ color: 'var(--blue)', textDecoration: 'underline' }}>
                                🔗 Portfolio Link
                              </a>
                            </div>
                          )}
                        </div>
                      </td>
                      <td>
                        <span className={`badge ${
                          e.status === 'pending' ? 'badge-yellow' : 
                          e.status === 'in_review' ? 'badge-orange' : 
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
                          onChange={(ev) => updateStatus(e.id, e.userType || '', ev.target.value, e.email, e.fullName)}
                        >
                          <option value="pending">Needs Reviewed</option>
                          <option value="in_review">In Review</option>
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
