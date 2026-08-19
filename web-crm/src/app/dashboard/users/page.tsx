'use client';

import { useEffect, useState, useCallback } from 'react';
import { db } from '@/lib/firebase';
import {
  collection, getDocs, doc, updateDoc,
  query, orderBy, Timestamp, serverTimestamp
} from 'firebase/firestore';
import { format } from 'date-fns';

interface AppUser {
  id: string;
  fullName?: string;
  firstName?: string;
  lastName?: string;
  email?: string;
  userType?: string;
  isApproved?: boolean;
  createdAt?: Timestamp;
  customFeePercentage?: number | null;
  phone?: string;
  serviceAddress?: string;
}

const ROLE_LABELS: Record<string, string> = {
  broker: 'Broker', ally: 'Ally', signWrangler: 'Wrangler', admin: 'Admin', adSalesRep: 'Ad Sales',
};

function roleBadge(role: string) {
  const map: Record<string, string> = { broker: 'badge-blue', ally: 'badge-orange', signWrangler: 'badge-green', admin: 'badge-red', adSalesRep: 'badge-yellow' };
  return map[role] || 'badge-muted';
}

export default function UsersPage() {
  const [users, setUsers] = useState<AppUser[]>([]);
  const [filtered, setFiltered] = useState<AppUser[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('all');
  const [actionLoading, setActionLoading] = useState<string | null>(null);

  const [selectedUser, setSelectedUser] = useState<AppUser | null>(null);
  const [feePercent, setFeePercent] = useState<string>('');

  const fetchUsers = useCallback(async () => {
    const snap = await getDocs(query(collection(db, 'users'), orderBy('createdAt', 'desc')));
    const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as AppUser));
    setUsers(data);
    setFiltered(data);
    setLoading(false);
  }, []);

  useEffect(() => { fetchUsers(); }, [fetchUsers]);

  useEffect(() => {
    let result = users;
    if (roleFilter !== 'all') result = result.filter(u => u.userType === roleFilter);
    if (statusFilter === 'pending') result = result.filter(u => !u.isApproved && (u.userType === 'ally' || u.userType === 'signWrangler'));
    if (statusFilter === 'approved') result = result.filter(u => u.isApproved);
    if (search.trim()) {
      const q = search.toLowerCase();
      result = result.filter(u =>
        (u.fullName || `${u.firstName || ''} ${u.lastName || ''}`).toLowerCase().includes(q) ||
        u.email?.toLowerCase().includes(q)
      );
    }
    setFiltered(result);
  }, [users, search, roleFilter, statusFilter]);

  const setApproval = async (uid: string, approve: boolean) => {
    setActionLoading(uid + (approve ? '_approve' : '_suspend'));
    try {
      await updateDoc(doc(db, 'users', uid), {
        isApproved: approve,
        approvedAt: approve ? serverTimestamp() : null,
      });
      setUsers(prev => prev.map(u => u.id === uid ? { ...u, isApproved: approve } : u));
    } catch (e) {
      console.error(e);
    } finally {
      setActionLoading(null);
    }
  };

  const openEditModal = (u: AppUser) => {
    setSelectedUser(u);
    setFeePercent(u.customFeePercentage ? (u.customFeePercentage * 100).toString() : '');
  };

  const saveCustomFee = async () => {
    if (!selectedUser) return;
    setActionLoading('saving_fee');
    const val = parseFloat(feePercent) / 100;
    try {
      const updates = isNaN(val) ? { customFeePercentage: null } : { customFeePercentage: val };
      await updateDoc(doc(db, 'users', selectedUser.id), updates);
      setUsers(prev => prev.map(u => u.id === selectedUser.id ? { ...u, ...updates } : u));
      setSelectedUser(null);
    } catch (e) {
      console.error(e);
    } finally {
      setActionLoading(null);
    }
  };

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">User Management</span>
        <span style={{ color: 'var(--text-muted)', fontSize: 13 }}>{filtered.length} users</span>
      </div>
      <div className="page-body">
        <div className="filter-bar">
          <div className="search-box">
            <span style={{ color: 'var(--text-muted)' }}>🔍</span>
            <input
              placeholder="Search by name or email…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={roleFilter} onChange={e => setRoleFilter(e.target.value)}>
            <option value="all">All Roles</option>
            <option value="broker">Brokers</option>
            <option value="ally">Allies</option>
            <option value="signWrangler">Wranglers</option>
            <option value="adSalesRep">Ad Sales</option>
          </select>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="all">All Status</option>
            <option value="pending">Pending Approval</option>
            <option value="approved">Approved</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state"><div className="empty-icon">👤</div><p>No users found</p></div>
          ) : (
            <div className="table-responsive">
            <table style={{ minWidth: 900 }}>
              <thead>
                <tr>
                  <th style={{ minWidth: 200 }}>User</th>
                  <th style={{ minWidth: 100 }}>Role</th>
                  <th style={{ minWidth: 220 }}>Email</th>
                  <th style={{ minWidth: 120 }}>Status</th>
                  <th style={{ minWidth: 120 }}>Joined</th>
                  <th style={{ minWidth: 200 }}>Actions</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map(u => {
                  const name = (u.fullName || `${u.firstName || ''} ${u.lastName || ''}`).trim() || 'No Name';
                  const initials = name.split(' ').map(n => n[0]).join('').slice(0, 2).toUpperCase();
                  const needsApproval = (u.userType === 'ally' || u.userType === 'signWrangler');
                  return (
                    <tr key={u.id}>
                      <td style={{ whiteSpace: 'nowrap' }}>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                          <div className="avatar">{initials}</div>
                          <div>
                            <div style={{ fontWeight: 600, fontSize: 14, color: 'var(--text-primary)' }}>{name}</div>
                            {u.phone && <div style={{ color: 'var(--text-muted)', fontSize: 12, marginTop: 2 }}>{u.phone}</div>}
                          </div>
                        </div>
                      </td>
                      <td style={{ whiteSpace: 'nowrap' }}><span className={`badge ${roleBadge(u.userType || '')}`}>{ROLE_LABELS[u.userType || ''] || u.userType}</span></td>
                      <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{u.email || '—'}</td>
                      <td style={{ whiteSpace: 'nowrap' }}>
                        {!needsApproval ? (
                          <span className="badge badge-blue">Auto</span>
                        ) : u.isApproved ? (
                          <span className="badge badge-green">✓ Approved</span>
                        ) : (
                          <span className="badge badge-yellow">⏳ Pending</span>
                        )}
                      </td>
                      <td style={{ color: 'var(--text-muted)', fontSize: 13, whiteSpace: 'nowrap' }}>
                        {u.createdAt instanceof Timestamp ? format(u.createdAt.toDate(), 'MMM d, yyyy') : '—'}
                      </td>
                      <td style={{ whiteSpace: 'nowrap' }}>
                        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                          <button
                            className="btn btn-ghost btn-sm"
                            onClick={() => openEditModal(u)}
                          >
                            Manage
                          </button>
                          {needsApproval && !u.isApproved && (
                            <button
                              className="btn btn-success btn-sm"
                              disabled={!!actionLoading}
                              onClick={() => setApproval(u.id, true)}
                            >
                              {actionLoading === u.id + '_approve' ? '…' : 'Approve'}
                            </button>
                          )}
                          {needsApproval && u.isApproved && (
                            <button
                              className="btn btn-danger btn-sm"
                              disabled={!!actionLoading}
                              onClick={() => setApproval(u.id, false)}
                            >
                              {actionLoading === u.id + '_suspend' ? '…' : 'Suspend'}
                            </button>
                          )}
                        </div>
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

      {selectedUser && (
        <div className="modal-overlay">
          <div className="modal-content" style={{ maxWidth: 500 }}>
            <h3 style={{ marginTop: 0, marginBottom: 16 }}>Manage User</h3>
            
            <div style={{ marginBottom: 20, padding: 12, background: 'var(--bg-elevated)', borderRadius: 8 }}>
              <div style={{ fontWeight: 600, marginBottom: 8 }}>{selectedUser.fullName || selectedUser.firstName + ' ' + selectedUser.lastName}</div>
              <div style={{ fontSize: 13, color: 'var(--text-muted)', marginBottom: 4 }}>Email: {selectedUser.email || 'N/A'}</div>
              <div style={{ fontSize: 13, color: 'var(--text-muted)', marginBottom: 4 }}>Phone: {selectedUser.phone || 'N/A'}</div>
              <div style={{ fontSize: 13, color: 'var(--text-muted)' }}>Role: {ROLE_LABELS[selectedUser.userType || ''] || selectedUser.userType}</div>
            </div>

            <div style={{ marginBottom: 24 }}>
              <label style={{ display: 'block', fontSize: 12, fontWeight: 600, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>
                Custom Split Percentage (%)
              </label>
              <input 
                type="number"
                placeholder="e.g. 15 for 15%"
                className="admin-input"
                style={{ width: '100%' }}
                value={feePercent}
                onChange={e => setFeePercent(e.target.value)}
              />
              <p style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 6, lineHeight: 1.4 }}>
                Leave blank to use the global platform split. Enter a number (like 15) to override the split for this specific user.
              </p>
            </div>

            <div style={{ display: 'flex', gap: 12, justifyContent: 'flex-end' }}>
              <button 
                className="btn btn-secondary" 
                onClick={() => setSelectedUser(null)}
                disabled={actionLoading === 'saving_fee'}
              >
                Cancel
              </button>
              <button 
                className="btn btn-primary" 
                onClick={saveCustomFee}
                disabled={actionLoading === 'saving_fee'}
              >
                {actionLoading === 'saving_fee' ? 'Saving...' : 'Save Changes'}
              </button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
