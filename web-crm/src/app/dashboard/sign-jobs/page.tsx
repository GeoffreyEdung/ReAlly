'use client';

import { useEffect, useState, useMemo } from 'react';
import { db } from '@/lib/firebase';
import { collection, getDocs, query, orderBy, Timestamp, doc, updateDoc } from 'firebase/firestore';
import { format } from 'date-fns';
import { Search, SignpostBig } from 'lucide-react';

interface SignJob {
  id: string;
  brokerId?: string;
  brokerName?: string;
  agentName?: string;
  wranglerName?: string;
  freelancerName?: string;
  status?: string;
  isInstall?: boolean;
  reAllyInstalled?: boolean;
  verifiedPriorInstall?: boolean;
  installReviewRequired?: boolean;
  charge?: number;
  wranglerPayout?: number;
  address?: string;
  pickupAddress?: string;
  dropoffAddress?: string;
  // App stores scheduledDateTime as a Timestamp, not a string
  scheduledDateTime?: Timestamp;
  scheduledDate?: string;
  createdAt?: Timestamp;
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

export default function SignJobsPage() {
  const [jobs, setJobs] = useState<SignJob[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [typeFilter, setTypeFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('all');

  useEffect(() => {
    async function load() {
      try {
        const snap = await getDocs(query(collection(db, 'signJobs'), orderBy('createdAt', 'desc')));
        const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as SignJob));
        setJobs(data);
      } catch (err) {
        console.error(err);
      } finally {
        setLoading(false);
      }
    }
    load();
  }, []);

  const handleForceComplete = async (jobId: string) => {
    if (!confirm("Are you sure you want to force complete this sign job?")) return;
    try {
      await updateDoc(doc(db, 'signJobs', jobId), { status: 'Completed' });
      setJobs(prev => prev.map(j => j.id === jobId ? { ...j, status: 'Completed' } : j));
    } catch (err) {
      console.error(err);
      alert("Failed to force complete sign job.");
    }
  };

  const filtered = useMemo(() => {
    let result = jobs;
    if (typeFilter === 'install') result = result.filter(j => j.isInstall);
    if (typeFilter === 'pickup') result = result.filter(j => !j.isInstall);
    if (typeFilter === 'unverified') result = result.filter(j => !j.isInstall && j.reAllyInstalled && j.verifiedPriorInstall === false);
    if (statusFilter !== 'all') result = result.filter(j => j.status === statusFilter);
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(j =>
        (j.brokerName || j.agentName || '').toLowerCase().includes(q) ||
        (j.wranglerName || j.freelancerName || '').toLowerCase().includes(q) ||
        (j.address || j.pickupAddress || j.dropoffAddress || '').toLowerCase().includes(q) ||
        j.id.toLowerCase().includes(q)
      );
    }
    return result;
  }, [jobs, search, typeFilter, statusFilter]);

  const totalRevenue = filtered.reduce((sum, j) => sum + (j.charge || 0), 0);
  const hasActions = filtered.some(j => !(j.status || '').toLowerCase().includes('completed') && !(j.status || '').toLowerCase().includes('cancel'));

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Sign Jobs</span>
        <span style={{ color: 'var(--orange)', fontWeight: 700, fontSize: 14 }}>
          ${totalRevenue.toFixed(2)} charged
        </span>
      </div>
      <div className="page-body">
        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)', display: 'flex', alignItems: 'center' }}><Search size={14} /></span>
            <input
              placeholder="Search by broker, wrangler, or address…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={typeFilter} onChange={e => setTypeFilter(e.target.value)}>
            <option value="all">All Types</option>
            <option value="install">Install</option>
            <option value="pickup">Pickup</option>
            <option value="unverified">Review Required (Unverified)</option>
          </select>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="all">All Statuses</option>
            <option value="pending">Pending</option>
            <option value="accepted">Accepted</option>
            <option value="inProgress">In Progress</option>
            <option value="completed">Completed</option>
            <option value="cancelled">Cancelled</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state"><div className="empty-icon" style={{ display: 'flex', justifyContent: 'center', color: 'var(--text-muted)' }}><SignpostBig size={38} /></div><p>No sign jobs found</p></div>
          ) : (
            <div className="table-responsive">
            <table>
              <thead>
                <tr>
                  <th>ID</th>
                  <th>Type</th>
                  <th>Broker</th>
                  <th>Wrangler</th>
                  <th>Broker Charge</th>
                  <th>Wrangler Payout</th>
                  <th>Status</th>
                  <th>Scheduled</th>
                  <th>Created</th>
                  {hasActions && <th>Actions</th>}
                </tr>
              </thead>
              <tbody>
                {filtered.map(j => (
                  <tr key={j.id}>
                    <td style={{ color: 'var(--text-muted)', fontSize: 11, fontFamily: 'monospace' }}>{j.id.slice(0, 10)}</td>
                    <td>
                      <div style={{ display: 'flex', flexDirection: 'column', gap: 4, alignItems: 'flex-start' }}>
                        <span className={`badge ${j.isInstall ? 'badge-orange' : 'badge-green'}`}>
                          {j.isInstall ? 'Install' : 'Pickup'}
                        </span>
                        {!j.isInstall && j.reAllyInstalled && j.verifiedPriorInstall === false && (
                          <span
                            className="badge badge-yellow"
                            title="Broker claimed complimentary removal but no past ReAlly install was matched for this address"
                            style={{ fontSize: 10, padding: '2px 6px', whiteSpace: 'nowrap' }}
                          >
                            Unverified Prior Install
                          </span>
                        )}
                        {!j.isInstall && j.reAllyInstalled && j.verifiedPriorInstall === true && (
                          <span
                            className="badge badge-green"
                            title="Verified: ReAlly installed this sign at this address"
                            style={{ fontSize: 10, padding: '2px 6px', whiteSpace: 'nowrap' }}
                          >
                            Verified Prior Install
                          </span>
                        )}
                        {!j.isInstall && j.reAllyInstalled === false && (
                          <span
                            className="badge badge-muted"
                            style={{ fontSize: 10, padding: '2px 6px', whiteSpace: 'nowrap' }}
                          >
                            Standalone Removal
                          </span>
                        )}
                      </div>
                    </td>
                    <td style={{ fontWeight: 500 }}>{j.brokerName || j.agentName || 'No name on file'}</td>
                    <td>
                      {j.wranglerName || j.freelancerName ? (
                        j.wranglerName || j.freelancerName
                      ) : (
                        <span className="badge badge-muted">
                          {(j.status || '').toLowerCase() === 'completed' ? 'Unknown' : 'Unassigned'}
                        </span>
                      )}
                    </td>
                    <td style={{ color: (j.charge && j.charge > 0) ? 'var(--orange)' : 'var(--green)', fontWeight: 700 }}>
                      {j.charge && j.charge > 0 ? `$${Number(j.charge).toFixed(2)}` : 'FREE'}
                    </td>
                    <td style={{ color: 'var(--green)', fontWeight: 600 }}>
                      {j.wranglerPayout ? `$${Number(j.wranglerPayout).toFixed(2)}` : 'Not set'}
                    </td>
                    <td><span className={`badge ${statusBadge(j.status || '')}`}>{j.status || 'unknown'}</span></td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {j.scheduledDateTime instanceof Timestamp
                        ? format(j.scheduledDateTime.toDate(), 'MMM d, yyyy')
                        : j.scheduledDate || 'Not scheduled'}
                    </td>
                    <td style={{ color: 'var(--text-muted)', fontSize: 12 }}>
                      {j.createdAt instanceof Timestamp ? format(j.createdAt.toDate(), 'MMM d, yyyy') : 'No date'}
                    </td>
                    {hasActions && (
                      <td>
                        {!(j.status || '').toLowerCase().includes('completed') && !(j.status || '').toLowerCase().includes('cancel') && (
                          <button 
                            className="btn btn-ghost btn-sm" 
                            onClick={() => handleForceComplete(j.id)}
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
