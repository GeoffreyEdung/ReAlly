'use client';

import { useEffect, useState, useMemo } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, orderBy, Timestamp } from 'firebase/firestore';
import { format } from 'date-fns';
import { Search, MapPin } from 'lucide-react';

interface Lead {
  id: string;
  name?: string;
  email?: string;
  phone?: string;
  zip?: string;
  roles?: string[];
  source?: string;
  status?: string;
  createdAt?: Timestamp;
}

const ROLE_LABELS: Record<string, string> = {
  broker: 'Broker',
  ally: 'Ally',
  signWrangler: 'Wrangler',
};

const ROLE_BADGE: Record<string, string> = {
  broker: 'badge-blue',
  ally: 'badge-orange',
  signWrangler: 'badge-green',
};

export default function LeadsPage() {
  const [leads, setLeads] = useState<Lead[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');

  useEffect(() => {
    async function load() {
      try {
        const [leadsSnap, waitlistSnap] = await Promise.all([
          getDocs(query(collection(db, 'leads'), orderBy('createdAt', 'desc'))),
          getDocs(query(collection(db, 'waitlist'), orderBy('requestedAt', 'desc')))
        ]);

        const leadsData = leadsSnap.docs.map(d => ({ id: d.id, ...d.data(), source: 'Website Form' } as Lead));
        
        const waitlistData = waitlistSnap.docs.map(d => {
          const w = d.data();
          return {
            id: d.id,
            name: w.fullName,
            email: w.email,
            phone: w.phone,
            zip: w.address,
            roles: w.userType ? [w.userType] : [],
            source: 'Mobile App',
            status: w.status,
            createdAt: w.requestedAt
          } as Lead;
        });

        const combined = [...leadsData, ...waitlistData].sort((a, b) => {
          const tA = (a.createdAt as Timestamp)?.toMillis?.() || 0;
          const tB = (b.createdAt as Timestamp)?.toMillis?.() || 0;
          return tB - tA;
        });

        // Filter out Middle TN zip codes (37xxx, 38xxx) — these are local hires, not expansion interest
        const isMiddleTN = (zip?: string) => {
          if (!zip) return false;
          const digits = zip.trim().replace(/\D/g, '');
          return digits.startsWith('37') || digits.startsWith('38');
        };
        const expansionOnly = combined.filter(l => !isMiddleTN(l.zip));

        setLeads(expansionOnly);
      } catch (e) {
        console.error('Failed to load leads:', e);
      } finally {
        setLoading(false);
      }
    }
    load();
  }, []);

  const filtered = useMemo(() => {
    let result = leads.filter(l => l.status !== 'hired' && l.status !== 'declined');
    if (roleFilter !== 'all') result = result.filter(l => l.roles?.includes(roleFilter));
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(l =>
        l.name?.toLowerCase().includes(q) ||
        l.email?.toLowerCase().includes(q) ||
        l.zip?.toLowerCase().includes(q)
      );
    }
    return result;
  }, [leads, search, roleFilter]);

  const brokers  = leads.filter(l => l.roles?.includes('broker')).length;
  const allies   = leads.filter(l => l.roles?.includes('ally')).length;
  const wranglers = leads.filter(l => l.roles?.includes('signWrangler')).length;

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Expansion Leads</span>
        <span style={{ color: 'var(--text-muted)', fontSize: 13 }}>{leads.length} total submissions</span>
      </div>
      <div className="page-body">
        {/* Mini Stats */}
        <div className="stats-grid" style={{ marginBottom: 24 }}>
          <div className="stat-card"><div className="stat-label">Total Leads</div><div className="stat-value">{leads.length}</div></div>
          <div className="stat-card"><div className="stat-label">Broker Interest</div><div className="stat-value" style={{ color: 'var(--blue)' }}>{brokers}</div></div>
          <div className="stat-card"><div className="stat-label">Ally Interest</div><div className="stat-value" style={{ color: 'var(--orange)' }}>{allies}</div></div>
          <div className="stat-card"><div className="stat-label">Wrangler Interest</div><div className="stat-value" style={{ color: 'var(--green)' }}>{wranglers}</div></div>
        </div>

        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)', display: 'flex', alignItems: 'center' }}><Search size={14} /></span>
            <input
              placeholder="Search by name, email, or location…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={roleFilter} onChange={e => setRoleFilter(e.target.value)}>
            <option value="all">All Roles</option>
            <option value="broker">Brokers</option>
            <option value="ally">Allies</option>
            <option value="signWrangler">Wranglers</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state">
              <div className="empty-icon" style={{ display: 'flex', justifyContent: 'center', color: 'var(--text-muted)' }}><MapPin size={38} /></div>
              <p>No leads yet. Share the landing page to start collecting interest!</p>
            </div>
          ) : (
            <div className="table-responsive">
            <table>
              <thead>
                <tr>
                  <th>Name</th>
                  <th>Email</th>
                  <th>Phone</th>
                  <th>Location</th>
                  <th>Interested As</th>
                  <th>Submitted</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map(l => (
                  <tr key={l.id}>
                    <td style={{ fontWeight: 600 }}>{l.name || 'No name'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{l.email || 'No email'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{l.phone || 'No phone'}</td>
                    <td style={{ fontSize: 13 }}>{l.zip || 'No ZIP'}</td>
                    <td>
                      <div style={{ display: 'flex', gap: 4, flexWrap: 'wrap' }}>
                        {(l.roles || []).map(r => (
                          <span key={r} className={`badge ${ROLE_BADGE[r] || 'badge-muted'}`}>
                            {ROLE_LABELS[r] || r}
                          </span>
                        ))}
                      </div>
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {l.createdAt instanceof Timestamp ? format(l.createdAt.toDate(), 'MMM d, yyyy') : 'No date'}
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
