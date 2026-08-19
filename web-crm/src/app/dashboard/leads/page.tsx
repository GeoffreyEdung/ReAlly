'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, orderBy, Timestamp } from 'firebase/firestore';
import { format } from 'date-fns';

interface Lead {
  id: string;
  name?: string;
  email?: string;
  phone?: string;
  zip?: string;
  roles?: string[];
  source?: string;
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
  const [filtered, setFiltered] = useState<Lead[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');

  useEffect(() => {
    async function load() {
      const snap = await getDocs(query(collection(db, 'leads'), orderBy('createdAt', 'desc')));
      const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as Lead));
      setLeads(data);
      setFiltered(data);
      setLoading(false);
    }
    load();
  }, []);

  useEffect(() => {
    let result = leads;
    if (roleFilter !== 'all') result = result.filter(l => l.roles?.includes(roleFilter));
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(l =>
        l.name?.toLowerCase().includes(q) ||
        l.email?.toLowerCase().includes(q) ||
        l.zip?.toLowerCase().includes(q)
      );
    }
    setFiltered(result);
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
        <div style={{ background: 'rgba(59, 130, 246, 0.1)', border: '1px solid rgba(59, 130, 246, 0.2)', padding: '16px 20px', borderRadius: 'var(--radius-sm)', marginBottom: 24, display: 'flex', gap: 16, alignItems: 'flex-start' }}>
          <div style={{ fontSize: 24 }}>💡</div>
          <div>
            <div style={{ fontWeight: 700, color: 'var(--blue)', marginBottom: 4 }}>How to use Expansion Leads</div>
            <div style={{ fontSize: 14, color: 'var(--text-secondary)', lineHeight: 1.5 }}>
              These are users who submitted the waitlist form on your landing page because ReAlly is not yet active in their area. 
              Use this list to gauge geographic demand, and export these emails to notify them when you launch in their ZIP code.
            </div>
          </div>
        </div>

        {/* Mini Stats */}
        <div className="stats-grid" style={{ marginBottom: 24 }}>
          <div className="stat-card"><div className="stat-label">Total Leads</div><div className="stat-value">{leads.length}</div></div>
          <div className="stat-card"><div className="stat-label">Broker Interest</div><div className="stat-value" style={{ color: 'var(--blue)' }}>{brokers}</div></div>
          <div className="stat-card"><div className="stat-label">Ally Interest</div><div className="stat-value" style={{ color: 'var(--orange)' }}>{allies}</div></div>
          <div className="stat-card"><div className="stat-label">Wrangler Interest</div><div className="stat-value" style={{ color: 'var(--green)' }}>{wranglers}</div></div>
        </div>

        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)' }}>🔍</span>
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
              <div className="empty-icon">📍</div>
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
                    <td style={{ fontWeight: 600 }}>{l.name || '—'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{l.email || '—'}</td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{l.phone || '—'}</td>
                    <td style={{ fontSize: 13 }}>{l.zip || '—'}</td>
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
                      {l.createdAt instanceof Timestamp ? format(l.createdAt.toDate(), 'MMM d, yyyy') : '—'}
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
