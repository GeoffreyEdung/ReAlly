/* eslint-disable */
'use client';

import { useEffect, useState, useCallback, useMemo } from 'react';
import Link from 'next/link';
import { db, functions } from '@/lib/firebase';
import {
  collection, getDocs, doc, updateDoc, deleteDoc, addDoc,
  query, where, orderBy, Timestamp, serverTimestamp
} from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';
import { format } from 'date-fns';
import { 
  Search, User, Check, Clock, X, XCircle, AlertTriangle, CheckCircle2, ExternalLink, Trash2 
} from 'lucide-react';

interface AppUser {
  id: string;
  fullName?: string;
  firstName?: string;
  lastName?: string;
  email?: string;
  userType?: string;
  status?: string;
  isApproved?: boolean;
  createdAt?: Timestamp;
  customFeePercentage?: number | null;
  customSignPrice?: number | null;
  phone?: string;
  serviceAddress?: string;
  serviceRadius?: number;
  driversLicense?: string;
  driversLicenseURL?: string;
  dlExpiryDate?: Timestamp;
  insuranceURL?: string;
  insuranceDocURL?: string;
  insuranceExpiryDate?: Timestamp;
  portfolio?: string[];
  photoURL?: string;
  about?: string;
  vehicleType?: string;
  videoReel?: string;
}

const ROLE_LABELS: Record<string, string> = {
  broker: 'Broker', ally: 'Ally', signWrangler: 'Wrangler', admin: 'Admin', adSalesRep: 'Ad Sales',
};

function roleBadge(role: string) {
  const map: Record<string, string> = { broker: 'badge-blue', ally: 'badge-orange', signWrangler: 'badge-green', admin: 'badge-red', adSalesRep: 'badge-yellow' };
  return map[role] || 'badge-muted';
}

function hasExpiredDocs(u: AppUser): boolean {
  const now = new Date();
  if (u.dlExpiryDate && u.dlExpiryDate.toDate() < now) return true;
  if (u.userType === 'signWrangler' && u.insuranceExpiryDate && u.insuranceExpiryDate.toDate() < now) return true;
  return false;
}

export default function UsersPage() {
  const [users, setUsers] = useState<AppUser[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [statusFilter, setStatusFilter] = useState('all');
  const [actionLoading, setActionLoading] = useState<string | null>(null);

  const [selectedUser, setSelectedUser] = useState<AppUser | null>(null);
  const [feePercent, setFeePercent] = useState<string>('');
  const [customSignCharge, setCustomSignCharge] = useState<string>('');

  const fetchUsers = useCallback(async () => {
    try {
      const snap = await getDocs(query(collection(db, 'users'), orderBy('createdAt', 'desc')));
      const data = snap.docs.map(d => ({ id: d.id, ...d.data() } as AppUser));
      const validData = data.filter(u => u.userType && u.userType !== 'admin');
      setUsers(validData);
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => { fetchUsers(); }, [fetchUsers]);

  const filtered = useMemo(() => {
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
    return result;
  }, [users, search, roleFilter, statusFilter]);

  const setApproval = async (uid: string, approve: boolean) => {
    setActionLoading(uid + (approve ? '_approve' : '_suspend'));
    try {
      await updateDoc(doc(db, 'users', uid), {
        isApproved: approve,
        approvedAt: approve ? serverTimestamp() : null,
      });
      if (approve) {
        try {
          await addDoc(collection(db, 'notifications'), {
            userId: uid,
            title: 'Account Approved!',
            body: 'Your ReAlly account is now active. You can now accept assignments and view open jobs.',
            createdAt: serverTimestamp(),
            read: false,
            isRead: false,
            type: 'account_approved',
          });
        } catch (notifErr) {
          console.warn('Failed to dispatch in-app notification:', notifErr);
        }
      }
      setUsers(prev => prev.map(u => u.id === uid ? { ...u, isApproved: approve } : u));
    } catch (e) {
      console.error(e);
    } finally {
      setActionLoading(null);
    }
  };

  const deleteUser = async (u: AppUser) => {
    const name = u.fullName || `${u.firstName || ''} ${u.lastName || ''}`.trim() || u.email || 'this user';
    const confirmDelete = window.confirm(
      `Are you sure you want to permanently delete user "${name}"?\n\n` +
      `Email: ${u.email || 'No email'}\n` +
      `Role: ${u.userType || 'Unknown'}\n\n` +
      `This permanently deletes their profile from Firestore and removes their account. This cannot be undone.`
    );
    if (!confirmDelete) return;

    setActionLoading(u.id + '_delete');
    try {
      try {
        const deleteFn = httpsCallable(functions, 'adminDeleteUser');
        await deleteFn({ userId: u.id });
      } catch (fnErr) {
        console.warn('adminDeleteUser cloud function failed, using client fallback:', fnErr);
      }

      // Direct client fallback
      const deletePromises: Promise<any>[] = [
        deleteDoc(doc(db, 'users', u.id)),
        deleteDoc(doc(db, 'waitlist', u.id)),
        deleteDoc(doc(db, 'leads', u.id)),
      ];

      if (u.email) {
        try {
          const wSnap = await getDocs(query(collection(db, 'waitlist'), where('email', '==', u.email.toLowerCase().trim())));
          wSnap.forEach(d => deletePromises.push(deleteDoc(d.ref)));
          const lSnap = await getDocs(query(collection(db, 'leads'), where('email', '==', u.email.toLowerCase().trim())));
          lSnap.forEach(d => deletePromises.push(deleteDoc(d.ref)));
        } catch (_) {}
      }

      await Promise.allSettled(deletePromises);

      setUsers(prev => prev.filter(user => user.id !== u.id));
      if (selectedUser?.id === u.id) {
        setSelectedUser(null);
      }
      alert(`User "${name}" has been permanently deleted.`);
    } catch (e: any) {
      alert(`Error deleting user: ${e.message}`);
    } finally {
      setActionLoading(null);
    }
  };

  const openEditModal = (u: AppUser) => {
    setSelectedUser(u);
    setFeePercent(u.customFeePercentage ? (u.customFeePercentage * 100).toString() : '');
    setCustomSignCharge(u.customSignPrice ? u.customSignPrice.toString() : '');
  };

  const saveCustomFee = async () => {
    if (!selectedUser) return;
    setActionLoading('saving_fee');
    const feeVal = parseFloat(feePercent) / 100;
    const signVal = parseFloat(customSignCharge);
    try {
      const updates: Record<string, any> = {};
      if (selectedUser.userType === 'ally') {
        updates.customFeePercentage = isNaN(feeVal) ? null : feeVal;
      }
      if (selectedUser.userType === 'broker') {
        updates.customSignPrice = isNaN(signVal) ? null : signVal;
      }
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
            <span style={{ color: 'var(--text-muted)', display: 'flex', alignItems: 'center' }}><Search size={14} /></span>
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
            <div className="empty-state"><div className="empty-icon" style={{ display: 'flex', justifyContent: 'center', color: 'var(--text-muted)' }}><User size={38} /></div><p>No users found</p></div>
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
                            <div style={{ fontWeight: 600, fontSize: 14, color: 'var(--text-primary)', display: 'flex', alignItems: 'center', gap: 6 }}>
                              {name}
                              {hasExpiredDocs(u) && (
                                <span title="Expired Documents (Check Profile)" style={{ 
                                  backgroundColor: '#fee2e2', 
                                  color: '#dc2626', 
                                  padding: '2px 6px', 
                                  borderRadius: '4px', 
                                  fontSize: '10px', 
                                  fontWeight: 'bold',
                                  textTransform: 'uppercase',
                                  letterSpacing: '0.5px',
                                  cursor: 'help'
                                }}>
                                  Expired
                                </span>
                              )}
                            </div>
                            {u.phone && <div style={{ color: 'var(--text-muted)', fontSize: 12, marginTop: 2 }}>{u.phone}</div>}
                          </div>
                        </div>
                      </td>
                      <td style={{ whiteSpace: 'nowrap' }}>
                        <span className={`badge ${roleBadge(u.userType || '')}`}>{ROLE_LABELS[u.userType || ''] || u.userType}</span>
                        {u.customSignPrice && (
                          <div style={{ marginTop: 4 }}>
                            <span className="badge" style={{ background: 'rgba(168,85,247,0.15)', color: '#c084fc', border: '1px solid rgba(168,85,247,0.3)', fontSize: 10, padding: '2px 6px' }}>
                              ${u.customSignPrice.toFixed(2)} Sign Rate
                            </span>
                          </div>
                        )}
                      </td>
                      <td style={{ color: 'var(--text-muted)', fontSize: 13 }}>{u.email || 'No email'}</td>
                      <td style={{ whiteSpace: 'nowrap' }}>
                        {!needsApproval ? (
                          <span className="badge badge-blue">Auto</span>
                        ) : u.isApproved ? (
                          <span className="badge badge-green" style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><Check size={12} strokeWidth={2.5} /> Approved</span>
                        ) : (
                          <span className="badge badge-yellow" style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><Clock size={12} strokeWidth={2.2} /> Pending</span>
                        )}
                      </td>
                      <td style={{ color: 'var(--text-muted)', fontSize: 13, whiteSpace: 'nowrap' }}>
                        {u.createdAt instanceof Timestamp ? format(u.createdAt.toDate(), 'MMM d, yyyy') : 'No date'}
                      </td>
                      <td style={{ whiteSpace: 'nowrap' }}>
                        <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                          <button
                            className="btn btn-ghost btn-sm"
                            onClick={() => openEditModal(u)}
                          >
                            View Profile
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
                          <button
                            className="btn btn-ghost btn-sm"
                            style={{ color: 'var(--red, #ef4444)', padding: '6px 8px' }}
                            title="Permanently delete user"
                            disabled={actionLoading === u.id + '_delete'}
                            onClick={() => deleteUser(u)}
                          >
                            {actionLoading === u.id + '_delete' ? '…' : <Trash2 size={14} />}
                          </button>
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
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.8)', backdropFilter: 'blur(4px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <div className="card" style={{ width: '100%', maxWidth: 500, padding: 32, position: 'relative', maxHeight: '90vh', overflowY: 'auto' }}>
            <button 
              onClick={() => setSelectedUser(null)}
              style={{ position: 'absolute', top: 20, right: 24, background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', display: 'flex', padding: 4 }}
              title="Close"
            ><X size={18} /></button>
            <h3 style={{ marginTop: 0, marginBottom: 16 }}>User Profile</h3>
            
            <div style={{ marginBottom: 20, padding: 16, background: 'var(--bg-elevated)', borderRadius: 8, border: '1px solid var(--border-bright)' }}>
              <div style={{ fontWeight: 700, marginBottom: 8, fontSize: 16, color: 'var(--text-primary)' }}>{selectedUser.fullName || selectedUser.firstName + ' ' + selectedUser.lastName}</div>
              <div style={{ fontSize: 13, color: 'var(--text-muted)', marginBottom: 4 }}>Email: {selectedUser.email || 'N/A'}</div>
              <div style={{ fontSize: 13, color: 'var(--text-muted)', marginBottom: 4 }}>Phone: {selectedUser.phone || 'N/A'}</div>
              <div style={{ fontSize: 13, color: 'var(--text-muted)' }}>Role: {ROLE_LABELS[selectedUser.userType || ''] || selectedUser.userType}</div>
            </div>

            {/* Profile Info Preview */}
            <div style={{ marginBottom: 24, padding: 16, background: 'var(--bg-elevated)', borderRadius: 8, border: '1px solid var(--border-bright)' }}>
              <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 12, textTransform: 'uppercase' }}>Profile Info</label>
              
              <div style={{ display: 'flex', gap: 16, alignItems: 'flex-start' }}>
                {selectedUser.photoURL ? (
                   
                  <img src={selectedUser.photoURL} alt="Profile" style={{ width: 64, height: 64, borderRadius: '50%', objectFit: 'cover' }} />
                ) : (
                  <div style={{ width: 64, height: 64, borderRadius: '50%', background: 'var(--bg-hover)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'var(--text-muted)' }}>
                    <User size={28} />
                  </div>
                )}
                
                <div style={{ flex: 1 }}>
                  {selectedUser.about && <div style={{ fontSize: 13, marginBottom: 8 }}><strong>About:</strong> {selectedUser.about}</div>}
                  {selectedUser.serviceAddress && <div style={{ fontSize: 13, marginBottom: 4 }}><strong>Service Area:</strong> {selectedUser.serviceAddress} {selectedUser.serviceRadius ? `(${selectedUser.serviceRadius} miles)` : ''}</div>}
                  {selectedUser.vehicleType && <div style={{ fontSize: 13, marginBottom: 4 }}><strong>Vehicle:</strong> {selectedUser.vehicleType}</div>}
                </div>
              </div>
            </div>

            {/* Profile Documents Section */}
            {(selectedUser.userType === 'ally' || selectedUser.userType === 'signWrangler') && (
              <div style={{ marginBottom: 24 }}>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 12, textTransform: 'uppercase' }}>Profile Documents</label>
                
                <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                  {/* Driver's License */}
                  <div style={{ padding: '12px 16px', background: 'var(--bg-hover)', borderRadius: 8 }}>
                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
                      <div style={{ fontSize: 14, fontWeight: 500 }}>Driver&apos;s License</div>
                      {(selectedUser.driversLicenseURL || selectedUser.driversLicense) ? (
                        <a href={selectedUser.driversLicenseURL || selectedUser.driversLicense} target="_blank" rel="noreferrer" className="btn btn-ghost btn-sm" style={{ color: 'var(--blue)' }}>View Document</a>
                      ) : (
                        <span className="badge badge-muted">Not Uploaded</span>
                      )}
                    </div>
                    {/* DL Expiry Badge */}
                    {selectedUser.dlExpiryDate && (() => {
                      const exp = selectedUser.dlExpiryDate!.toDate();
                      const now = new Date();
                      const soon = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
                      const isExpired = exp < now;
                      const isSoon = !isExpired && exp < soon;
                      return (
                        <div style={{
                          display: 'inline-flex', alignItems: 'center', gap: 6,
                          padding: '3px 10px', borderRadius: 20, fontSize: 12, fontWeight: 600,
                          background: isExpired ? 'rgba(239,68,68,0.15)' : isSoon ? 'rgba(245,158,11,0.15)' : 'rgba(34,197,94,0.15)',
                          color: isExpired ? 'var(--red)' : isSoon ? '#d97706' : 'var(--green)',
                        }}>
                          {isExpired ? <><XCircle size={13} /> EXPIRED</> : isSoon ? <><AlertTriangle size={13} /> Expiring Soon</> : <><CheckCircle2 size={13} /> Valid</>} — {format(exp, 'MM/dd/yyyy')}
                        </div>
                      );
                    })()}
                    {!selectedUser.dlExpiryDate && (
                      <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>No expiry date recorded</div>
                    )}
                  </div>
                  
                  {/* Insurance (Wrangler) */}
                  {selectedUser.userType === 'signWrangler' && (
                    <div style={{ padding: '12px 16px', background: 'var(--bg-hover)', borderRadius: 8 }}>
                      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
                        <div style={{ fontSize: 14, fontWeight: 500 }}>Liability Insurance</div>
                        {(selectedUser.insuranceURL || selectedUser.insuranceDocURL) ? (
                          <a href={selectedUser.insuranceURL || selectedUser.insuranceDocURL} target="_blank" rel="noreferrer" className="btn btn-ghost btn-sm" style={{ color: 'var(--blue)' }}>View Document</a>
                        ) : (
                          <span className="badge badge-muted">Not Uploaded</span>
                        )}
                      </div>
                      {/* Insurance Expiry Badge */}
                      {selectedUser.insuranceExpiryDate && (() => {
                        const exp = selectedUser.insuranceExpiryDate!.toDate();
                        const now = new Date();
                        const soon = new Date(now.getTime() + 30 * 24 * 60 * 60 * 1000);
                        const isExpired = exp < now;
                        const isSoon = !isExpired && exp < soon;
                        return (
                          <div style={{
                            display: 'inline-flex', alignItems: 'center', gap: 6,
                            padding: '3px 10px', borderRadius: 20, fontSize: 12, fontWeight: 600,
                            background: isExpired ? 'rgba(239,68,68,0.15)' : isSoon ? 'rgba(245,158,11,0.15)' : 'rgba(34,197,94,0.15)',
                            color: isExpired ? 'var(--red)' : isSoon ? '#d97706' : 'var(--green)',
                          }}>
                            {isExpired ? <><XCircle size={13} /> EXPIRED</> : isSoon ? <><AlertTriangle size={13} /> Expiring Soon</> : <><CheckCircle2 size={13} /> Valid</>} — {format(exp, 'MM/dd/yyyy')}
                          </div>
                        );
                      })()}
                      {!selectedUser.insuranceExpiryDate && (
                        <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>No expiry date recorded</div>
                      )}
                    </div>
                  )}

                  {/* Portfolio (Ally) */}
                  {selectedUser.userType === 'ally' && (
                    <div style={{ padding: '12px 16px', background: 'var(--bg-hover)', borderRadius: 8 }}>
                      <div style={{ fontSize: 14, fontWeight: 500, marginBottom: 8 }}>Portfolio Images</div>
                      {(selectedUser.portfolio && Array.isArray(selectedUser.portfolio) && selectedUser.portfolio.length > 0) ? (
                        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                          {selectedUser.portfolio.map((imgUrl: string, idx: number) => (
                            <a key={idx} href={imgUrl} target="_blank" rel="noreferrer" style={{ width: 60, height: 60, borderRadius: 6, overflow: 'hidden', border: '1px solid var(--border-bright)' }}>
                              <img src={imgUrl} alt={`Portfolio ${idx}`} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                            </a>
                          ))}
                        </div>
                      ) : (
                        <span className="badge badge-muted">No Portfolio Uploaded</span>
                      )}
                      
                      {selectedUser.videoReel && (
                        <div style={{ marginTop: 16 }}>
                          <div style={{ fontSize: 14, fontWeight: 500, marginBottom: 8 }}>Video Reel</div>
                          <a href={selectedUser.videoReel} target="_blank" rel="noreferrer" className="btn btn-ghost btn-sm" style={{ color: 'var(--blue)', paddingLeft: 0, display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                            <ExternalLink size={13} /> {selectedUser.videoReel}
                          </a>
                        </div>
                      )}
                    </div>
                  )}
                </div>
              </div>
            )}

            {selectedUser.userType === 'ally' && (
              <div style={{ marginBottom: 24 }}>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>Custom Split Percentage (%)</label>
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
            )}

            {selectedUser.userType === 'broker' && (
              <div style={{ marginBottom: 24 }}>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase' }}>Custom Sign Service Charge ($)</label>
                <input 
                  type="number"
                  placeholder="e.g. 69 (Standard platform fee is $59)"
                  className="admin-input"
                  style={{ width: '100%' }}
                  value={customSignCharge}
                  onChange={e => setCustomSignCharge(e.target.value)}
                />
                <p style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 6, lineHeight: 1.4 }}>
                  Leave blank to use the standard $59.00 fee. Enter a higher value for Partner Media Teams and Freelancers booking signs through this Broker account.
                </p>
              </div>
            )}

            <div style={{ marginBottom: 24, padding: 16, background: 'rgba(59,130,246,0.1)', borderRadius: 8, border: '1px solid rgba(59,130,246,0.25)', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <div>
                <div style={{ fontWeight: 700, fontSize: 14, color: 'var(--blue)', marginBottom: 4 }}>Live Messages</div>
                <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>View the message thread and application history for this user.</div>
              </div>
              <Link href={`/dashboard/users/${selectedUser.id}/messages`} className="btn btn-primary btn-sm">
                View Messages
              </Link>
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <button 
                type="button"
                className="btn btn-danger btn-sm"
                style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}
                disabled={actionLoading === selectedUser.id + '_delete'}
                onClick={() => deleteUser(selectedUser)}
              >
                <Trash2 size={14} />
                {actionLoading === selectedUser.id + '_delete' ? 'Deleting...' : 'Delete User Account'}
              </button>
              <div style={{ display: 'flex', gap: 12 }}>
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
        </div>
      )}
    </>
  );
}
