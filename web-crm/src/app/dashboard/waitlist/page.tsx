/* eslint-disable */
'use client';

import { useEffect, useState, useCallback, useMemo } from 'react';
import { db, functions } from '@/lib/firebase';
import { collection, getDocs, doc, getDoc, updateDoc, deleteDoc, addDoc, serverTimestamp, query, where, orderBy, Timestamp } from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';
import { format } from 'date-fns';
import { 
  Search, Mail, CheckCircle2, UserCheck, Eye, Trash2, 
  Smartphone, FileText, ShieldCheck, ExternalLink, X, ClipboardList 
} from 'lucide-react';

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
  photoURL?: string;
  appUserId?: string;
  isApproved?: boolean;
  userType?: string;
  status?: string;
  requestedAt?: Timestamp;
}

const ROLE_LABELS: Record<string, string> = {
  ally: 'Ally (Freelancer)', signWrangler: 'Sign Wrangler'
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
  const [selectedApplicant, setSelectedApplicant] = useState<WaitlistEntry | null>(null);
  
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
      const waitlistData = waitlistSnap.docs
        .map(d => {
          const data = d.data();
          return {
            id: d.id,
            ...data,
            driversLicenseURL: data.driversLicenseURL || (data.driversLicense && String(data.driversLicense).startsWith('http') ? data.driversLicense : undefined),
            insuranceDocURL: data.insuranceDocURL || data.insuranceURL,
            portfolioUrl: data.portfolioUrl || data.portfolio,
          } as WaitlistEntry;
        })
        .filter(d => (d as any).source !== 'app_signup');
      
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
      
      // 2. Load Active Users for Ratios & Profile Matching
      const usersSnap = await getDocs(collection(db, 'users'));
      let b = 0, a = 0, w = 0;
      const userMap: Record<string, any> = {};
      usersSnap.forEach(d => {
        const u = d.data();
        if (u.userType === 'broker') b++;
        if (u.userType === 'ally' && u.isApproved) a++;
        if (u.userType === 'signWrangler' && u.isApproved) w++;
        if (u.email) {
          userMap[u.email.toLowerCase().trim()] = { id: d.id, ...u };
        }
      });
      setActiveBrokers(b);
      setActiveAllies(a);
      setActiveWranglers(w);

      // 3. Deduplicate and merge waitlist and leads by normalized email
      const entryMap = new Map<string, WaitlistEntry>();

      for (const entry of waitlistData) {
        const key = entry.email ? entry.email.toLowerCase().trim() : entry.id;
        entryMap.set(key, entry);
      }

      for (const lead of leadsData) {
        const key = lead.email ? lead.email.toLowerCase().trim() : lead.id;
        if (entryMap.has(key)) {
          const existing = entryMap.get(key)!;
          entryMap.set(key, {
            ...lead,
            ...existing,
            phone: existing.phone || lead.phone,
            address: existing.address || lead.address,
            fullName: (existing.fullName && existing.fullName !== 'New Applicant') ? existing.fullName : (lead.fullName || existing.fullName),
            driversLicenseURL: existing.driversLicenseURL || lead.driversLicenseURL,
            insuranceDocURL: existing.insuranceDocURL || lead.insuranceDocURL,
            portfolioUrl: existing.portfolioUrl || lead.portfolioUrl,
            status: (existing.status && existing.status !== 'pending') ? existing.status : (lead.status || existing.status || 'pending'),
          });
        } else {
          entryMap.set(key, lead);
        }
      }

      // 3b. Add direct mobile app signups (like Gio) who registered directly in the app
      usersSnap.forEach(d => {
        const u = d.data();
        if (u.userType === 'ally' || u.userType === 'signWrangler') {
          const key = u.email ? u.email.toLowerCase().trim() : d.id;
          if (!entryMap.has(key)) {
            entryMap.set(key, {
              id: d.id,
              fullName: (u.fullName && u.fullName !== 'ReAlly Member' && u.fullName !== 'User')
                ? u.fullName
                : `${u.firstName || ''} ${u.lastName || ''}`.trim() || 'Applicant',
              email: u.email,
              phone: u.phone,
              address: u.serviceAddress || u.address || u.zip,
              driversLicense: u.driversLicense,
              driversLicenseURL: u.driversLicenseURL || (u.driversLicense && String(u.driversLicense).startsWith('http') ? u.driversLicense : undefined),
              insuranceDocURL: u.insuranceDocURL || u.insuranceURL,
              portfolioUrl: (u.portfolio && Array.isArray(u.portfolio) && u.portfolio.length > 0) ? u.portfolio[0] : (u.portfolioUrl || u.portfolio),
              photoURL: u.photoURL,
              appUserId: d.id,
              isApproved: u.isApproved ?? false,
              userType: u.userType,
              status: u.isApproved ? 'hired' : 'in_review',
              requestedAt: u.createdAt || Timestamp.now()
            });
          }
        }
      });

      const combined = Array.from(entryMap.values()).map(entry => {
        const emailKey = entry.email?.toLowerCase().trim() || '';
        const appUser = userMap[emailKey];
        if (appUser) {
          const realName = (appUser.fullName && appUser.fullName !== 'ReAlly Member' && appUser.fullName !== 'User')
            ? appUser.fullName
            : (entry.fullName && entry.fullName !== 'ReAlly Member' && entry.fullName !== 'User')
              ? entry.fullName
              : (appUser.fullName || entry.fullName || 'Applicant');

          return {
            ...entry,
            fullName: realName,
            appUserId: appUser.id,
            photoURL: appUser.photoURL || entry.photoURL,
            driversLicenseURL: entry.driversLicenseURL || appUser.driversLicenseURL || (appUser.driversLicense && String(appUser.driversLicense).startsWith('http') ? appUser.driversLicense : undefined),
            insuranceDocURL: entry.insuranceDocURL || appUser.insuranceDocURL || appUser.insuranceURL,
            isApproved: appUser.isApproved,
          };
        }
        return entry;
      }).sort((a, b) => {
        const tA = (a.requestedAt as any)?.toMillis?.() || 0;
        const tB = (b.requestedAt as any)?.toMillis?.() || 0;
        return tB - tA;
      });

      setEntries(combined);

      // 4. Load Ratio Settings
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

  // Senior Engineer Fix: Hidden iframe prevents mailto from closing or navigating away from CRM tab!
  const openMailto = (url: string, rawText?: string) => {
    if (rawText && typeof navigator !== 'undefined' && navigator.clipboard) {
      navigator.clipboard.writeText(rawText).catch(() => {});
    }
    try {
      const a = document.createElement('a');
      a.href = url;
      a.target = '_self';
      document.body.appendChild(a);
      a.click();
      setTimeout(() => {
        if (document.body.contains(a)) document.body.removeChild(a);
      }, 500);
    } catch (_) {
      window.location.href = url;
    }
  };

  // Step 1 Email: tailored for Freelancer (Ally) vs Sign Wrangler
  const triggerInviteEmail = (email: string, name: string, role: string) => {
    if (!email || !email.trim()) {
      alert(`Cannot send invite: No email address found for ${name || 'this applicant'}. Please verify their contact information.`);
      return;
    }
    const cleanEmail = email.trim();
    const firstName = (name || '').trim().split(' ')[0] || 'there';
    
    let subject = '';
    let bodyText = '';

    if (role === 'signWrangler') {
      subject = 'Next Steps: Complete Your ReAlly Sign Wrangler Application';
      bodyText = 
        `Hi ${firstName},\n\n` +
        `Thanks for your interest in joining ReAlly as a Sign Wrangler! To help us complete your application, please reply with the following information:\n\n` +
        `• Full name and best contact number\n` +
        `• Driver's License (Photo ID)\n` +
        `• Vehicle year, make, and model (truck, SUV, or suitable vehicle for post installation)\n` +
        `• Proof of current auto liability insurance\n` +
        `• Service areas and zip codes you cover\n\n` +
        `Once we receive your information, we’ll review your application and follow up with next steps.\n\n` +
        `We appreciate your interest in ReAlly and look forward to partnering with you!\n\n` +
        `The ReAlly Team\nYour Business Deserves an Ally.`;
    } else {
      subject = 'Next Steps: Complete Your ReAlly Application';
      bodyText = 
        `Hi ${firstName},\n\n` +
        `Thanks for your interest in joining ReAlly! To help us complete your application, please reply with the following information:\n\n` +
        `• Full name and best contact number\n` +
        `• Photo ID\n` +
        `• Vehicle year, make, and model (if applicable)\n` +
        `• Proof of current auto insurance (if driving is required)\n` +
        `• Services you offer and areas you serve\n` +
        `• Link to your portfolio, website, social media, or examples of your work\n\n` +
        `Once we receive your information, we’ll review your application and follow up with next steps.\n\n` +
        `We appreciate your interest in ReAlly and look forward to helping your business grow!\n\n` +
        `The ReAlly Team\nYour Business Deserves an Ally.`;
    }

    const mailtoUrl = `mailto:${cleanEmail}?cc=shane@yourreally.com&subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(bodyText)}`;
    openMailto(mailtoUrl, `Subject: ${subject}\n\n${bodyText}`);
    alert(`Invite email opened in your default email client!\n\nThe full message text has also been copied to your clipboard so you can paste it directly into Gmail or webmail.`);
  };

  // Step 2 Email: Accepted & In Queue (Context-aware: omits download links if user already registered in app)
  const triggerAcceptedEmail = (email: string, name: string, role: string, hasAppAccount: boolean = false) => {
    const firstName = (name || '').trim().split(' ')[0] || 'there';
    const roleLabel = role === 'ally' ? 'Ally' : 'Sign Wrangler';
    
    let subject: string;
    let body: string;

    if (hasAppAccount) {
      subject = encodeURIComponent(`Account Approved! Welcome to ReAlly as a ${roleLabel}`);
      body = encodeURIComponent(
        `Hi ${firstName},\n\n` +
        `Great news! Your ReAlly account has been officially approved!\n\n` +
        `Your account is now active and ready to receive assignments and view open jobs in your market. You can open the ReAlly app right now to get started!\n\n` +
        `If you have any questions or need anything as you get started, feel free to reach out to our support team at support@yourreally.com.\n\n` +
        `Welcome to the team!\n` +
        `The ReAlly Team\nYour Business Deserves an Ally.`
      );
    } else {
      subject = encodeURIComponent(`You're In! Welcome to ReAlly as a ${roleLabel}`);
      body = encodeURIComponent(
        `Hi ${firstName},\n\n` +
        `Great news! Your application to join ReAlly as a ${roleLabel} has been officially approved!\n\n` +
        `You can now download the app and get started:\n` +
        `• App Store (iOS): https://apps.apple.com/app/id6770837816\n` +
        `• Google Play (Android): https://play.google.com/store/apps/details?id=com.re_ally.app\n\n` +
        `Your account is now ready to receive assignments and view open jobs in your market.\n\n` +
        `If you have any questions or need anything as you get started, feel free to reach out to our support team at support@yourreally.com.\n\n` +
        `Welcome to the team!\n` +
        `The ReAlly Team\nYour Business Deserves an Ally.`
      );
    }
    openMailto(`mailto:${email}?cc=shane@yourreally.com&subject=${subject}&body=${body}`);
  };

  const updateStatus = async (id: string, role: string, newStatus: string, applicantEmail?: string, applicantName?: string, launchEmail: boolean = false) => {
    if (newStatus === 'accepted' && ratios.enforce) {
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

    const targetUser = entries.find(e => e.id === id);
    const hasAppAccount = !!(targetUser?.appUserId);

    if (launchEmail && applicantEmail) {
      if (newStatus === 'in_review') {
        triggerInviteEmail(applicantEmail, applicantName || '', role);
      } else if (newStatus === 'accepted') {
        triggerAcceptedEmail(applicantEmail, applicantName || '', role, hasAppAccount);
      }
    }

    setActionLoading(id);
    try {
      try {
        const updateFn = httpsCallable(functions, 'updateWaitlistStatus');
        await updateFn({ waitlistId: id, status: newStatus });
      } catch (_) {
        // Fallback if the user registered directly in the app and has no waitlist doc
      }

      // Ensure the registered app user's document is synchronized in Firestore
      const appUid = targetUser?.appUserId || id;
      if (appUid) {
        try {
          if (newStatus === 'accepted' || newStatus === 'hired') {
            await updateDoc(doc(db, 'users', appUid), { isApproved: true });
            try {
              await addDoc(collection(db, 'notifications'), {
                userId: appUid,
                title: 'Account Approved!',
                body: 'Your ReAlly account is now active. You can now accept assignments and view open jobs.',
                createdAt: serverTimestamp(),
                read: false,
                isRead: false,
                type: 'account_approved',
              });
            } catch (_) {}
          } else if (newStatus === 'declined') {
            await updateDoc(doc(db, 'users', appUid), { isApproved: false });
          }
        } catch (_) {}
      }
      
      setEntries(prev => prev.map(e => e.id === id ? { ...e, status: newStatus, isApproved: newStatus === 'accepted' || newStatus === 'hired' } : e));
      if (selectedApplicant?.id === id) {
        setSelectedApplicant(prev => prev ? { ...prev, status: newStatus, isApproved: newStatus === 'accepted' || newStatus === 'hired' } : null);
      }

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

  const deleteApplicant = async (entry: WaitlistEntry) => {
    const name = entry.fullName || entry.email || 'this applicant';
    const confirmDelete = window.confirm(
      `Are you sure you want to permanently delete the application for ${name}?\n\n` +
      `This removes them from the application queue, deletes their user profile, and removes their account. This cannot be undone.`
    );
    if (!confirmDelete) return;

    setActionLoading(entry.id);
    try {
      try {
        const deleteFn = httpsCallable(functions, 'deleteWaitlistEntry');
        await deleteFn({ waitlistId: entry.id, appUserId: entry.appUserId });
      } catch (fnErr) {
        console.warn('deleteWaitlistEntry function failed, falling back to direct purge:', fnErr);
      }

      // Direct client fallback: purge from waitlist, leads, and users collection
      const deletePromises: Promise<any>[] = [
        deleteDoc(doc(db, 'waitlist', entry.id)),
        deleteDoc(doc(db, 'leads', entry.id)),
      ];

      if (entry.appUserId) {
        deletePromises.push(deleteDoc(doc(db, 'users', entry.appUserId)));
      }
      deletePromises.push(deleteDoc(doc(db, 'users', entry.id)));

      if (entry.email) {
        try {
          const uSnap = await getDocs(query(collection(db, 'users'), where('email', '==', entry.email.toLowerCase().trim())));
          uSnap.forEach(d => deletePromises.push(deleteDoc(d.ref)));
        } catch (_) {}
      }

      await Promise.allSettled(deletePromises);

      setEntries(prev => prev.filter(e => e.id !== entry.id && e.appUserId !== entry.appUserId));
      if (selectedApplicant?.id === entry.id) {
        setSelectedApplicant(null);
      }
    } catch (e: any) {
      alert(`Error deleting applicant: ${e.message}`);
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
            <span style={{ color: 'var(--text-muted)', display: 'flex', alignItems: 'center' }}><Search size={14} /></span>
            <input
              placeholder="Search by name, email, or location…"
              value={search}
              onChange={e => setSearch(e.target.value)}
            />
          </div>
          <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
            <option value="active">Active Applications (Needs Action)</option>
            <option value="all">All (Includes Hired & Rejected)</option>
            <option value="pending">Needs Reviewed</option>
            <option value="in_review">In Review (Waiting on Docs)</option>
            <option value="accepted">Accepted & In Queue</option>
            <option value="hired">Hired (Completed)</option>
            <option value="declined">Rejected</option>
          </select>
        </div>

        <div className="card">
          {loading ? (
            <div className="empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
          ) : filtered.length === 0 ? (
            <div className="empty-state"><div className="empty-icon" style={{ display: 'flex', justifyContent: 'center', color: 'var(--text-muted)' }}><ClipboardList size={38} /></div><p>No applications found</p></div>
          ) : (
            <div className="table-responsive">
            <table>
              <thead>
                <tr>
                  <th>Applicant</th>
                  <th>Role</th>
                  <th>Documents & Info</th>
                  <th>Status</th>
                  <th>Applied On</th>
                  <th style={{ textAlign: 'right' }}>Actions</th>
                </tr>
              </thead>
              <tbody>
                {filtered.map(e => {
                  const name = e.fullName || 'Applicant';
                  const isCurrentPending = e.status === 'pending';
                  const isCurrentInReview = e.status === 'in_review';
                  const isCurrentAccepted = e.status === 'accepted';
                  const isCurrentHired = e.status === 'hired';

                  return (
                    <tr key={e.id}>
                      <td>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                          {e.photoURL ? (
                            <img 
                              src={e.photoURL} 
                              alt={name} 
                              style={{ width: 36, height: 36, borderRadius: '50%', objectFit: 'cover', border: '1px solid var(--border-bright)' }} 
                            />
                          ) : (
                            <div style={{ width: 36, height: 36, borderRadius: '50%', background: 'var(--bg-hover)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 13, fontWeight: 700, color: 'var(--text-secondary)' }}>
                              {name.charAt(0).toUpperCase()}
                            </div>
                          )}
                          <div>
                            <div style={{ fontWeight: 600, fontSize: 13.5 }}>{name}</div>
                            <div style={{ color: 'var(--text-muted)', fontSize: 12 }}>{e.email}</div>
                            {e.phone && <div style={{ color: 'var(--text-muted)', fontSize: 11 }}>{e.phone}</div>}
                          </div>
                        </div>
                      </td>
                      <td>
                        <span className={`badge ${e.userType === 'ally' ? 'badge-orange' : 'badge-green'}`}>
                          {e.userType === 'ally' ? 'Ally' : 'Wrangler'}
                        </span>
                      </td>
                      <td>
                        <div style={{ fontSize: 12, display: 'flex', flexDirection: 'column', gap: 4 }}>
                          {e.appUserId ? (
                            <div style={{ color: 'var(--purple)', fontSize: 11, fontWeight: 600, display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                              <Smartphone size={12} /> App Account: {e.isApproved ? 'Approved' : 'Pending Review'}
                            </div>
                          ) : (
                            <div style={{ color: 'var(--text-muted)', fontSize: 11 }}>
                              No app account yet
                            </div>
                          )}

                          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 2 }}>
                            {e.driversLicenseURL ? (
                              <a href={e.driversLicenseURL} target="_blank" rel="noreferrer" style={{ color: 'var(--blue)', fontSize: 11, textDecoration: 'underline', display: 'inline-flex', alignItems: 'center', gap: 3 }}>
                                <FileText size={12} /> DL Attached
                              </a>
                            ) : e.driversLicense ? (
                              <span style={{ color: 'var(--text-muted)', fontSize: 11 }}>DL: {e.driversLicense}</span>
                            ) : null}

                            {e.insuranceDocURL && (
                              <a href={e.insuranceDocURL} target="_blank" rel="noreferrer" style={{ color: 'var(--green)', fontSize: 11, textDecoration: 'underline', display: 'inline-flex', alignItems: 'center', gap: 3 }}>
                                <ShieldCheck size={12} /> Insurance
                              </a>
                            )}

                            {e.portfolioUrl && (
                              <a href={e.portfolioUrl} target="_blank" rel="noreferrer" style={{ color: 'var(--orange)', fontSize: 11, textDecoration: 'underline', display: 'inline-flex', alignItems: 'center', gap: 3 }}>
                                <ExternalLink size={12} /> Portfolio
                              </a>
                            )}
                          </div>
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
                        {e.requestedAt instanceof Timestamp ? format(e.requestedAt.toDate(), 'MMM d, yyyy') : 'Recently'}
                      </td>
                      <td>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'flex-end', gap: 6 }}>
                          {/* Step-by-Step Natural Workflow Action Button */}
                          {isCurrentPending && (
                            <button
                              type="button"
                              disabled={actionLoading === e.id}
                              onClick={() => updateStatus(e.id, e.userType || '', 'in_review', e.email, e.fullName, true)}
                              style={{
                                background: 'linear-gradient(135deg, #f59e0b, #d97706)',
                                border: 'none',
                                color: 'white',
                                fontSize: 11,
                                fontWeight: 600,
                                padding: '5px 10px',
                                borderRadius: 6,
                                cursor: 'pointer',
                                display: 'inline-flex',
                                alignItems: 'center',
                                gap: 5,
                                whiteSpace: 'nowrap'
                              }}
                              title="Opens invitation email requesting documents and moves status to In Review"
                            >
                              <Mail size={12} strokeWidth={2.2} /> Send Invite
                            </button>
                          )}

                          {isCurrentInReview && (
                            <button
                              type="button"
                              disabled={actionLoading === e.id}
                              onClick={() => updateStatus(e.id, e.userType || '', 'accepted', e.email, e.fullName, true)}
                              style={{
                                background: 'linear-gradient(135deg, #3b82f6, #2563eb)',
                                border: 'none',
                                color: 'white',
                                fontSize: 11,
                                fontWeight: 600,
                                padding: '5px 10px',
                                borderRadius: 6,
                                cursor: 'pointer',
                                display: 'inline-flex',
                                alignItems: 'center',
                                gap: 5,
                                whiteSpace: 'nowrap'
                              }}
                              title="Accepts applicant and opens Welcome & App Download email"
                            >
                              <CheckCircle2 size={12} strokeWidth={2.2} /> Accept & Queue
                            </button>
                          )}

                          {isCurrentAccepted && (
                            <button
                              type="button"
                              disabled={actionLoading === e.id}
                              onClick={() => updateStatus(e.id, e.userType || '', 'hired', e.email, e.fullName, false)}
                              style={{
                                background: 'linear-gradient(135deg, #10b981, #059669)',
                                border: 'none',
                                color: 'white',
                                fontSize: 11,
                                fontWeight: 600,
                                padding: '5px 10px',
                                borderRadius: 6,
                                cursor: 'pointer',
                                display: 'inline-flex',
                                alignItems: 'center',
                                gap: 5,
                                whiteSpace: 'nowrap'
                              }}
                              title="Marks applicant as officially Hired (they move out of the active queue)"
                            >
                              <UserCheck size={12} strokeWidth={2.2} /> Mark Hired
                            </button>
                          )}

                          {/* View Profile & Docs Modal Trigger */}
                          <button
                            type="button"
                            onClick={() => setSelectedApplicant(e)}
                            style={{
                              background: 'var(--bg-hover)',
                              border: '1px solid var(--border-bright)',
                              color: 'var(--text-primary)',
                              fontSize: 11,
                              padding: '5px 8px',
                              borderRadius: 6,
                              cursor: 'pointer',
                              display: 'inline-flex',
                              alignItems: 'center',
                              gap: 4
                            }}
                            title="View Full Profile & Submitted Documents"
                          >
                            <Eye size={12} /> View
                          </button>

                          {/* Quick Delete / Remove Button */}
                          <button
                            type="button"
                            disabled={actionLoading === e.id}
                            onClick={() => deleteApplicant(e)}
                            style={{
                              background: 'transparent',
                              border: '1px solid rgba(239, 68, 68, 0.3)',
                              color: 'var(--red)',
                              fontSize: 11,
                              padding: '5px 8px',
                              borderRadius: 6,
                              cursor: 'pointer',
                              display: 'inline-flex',
                              alignItems: 'center',
                              justifyContent: 'center'
                            }}
                            title="Permanently remove application (e.g. wrong role or duplicate submission)"
                          >
                            <Trash2 size={12} />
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

      {/* ─────────────────────────────────────────────────────────────
          IN-WINDOW APPLICANT PROFILE & DOCUMENTS MODAL
          ───────────────────────────────────────────────────────────── */}
      {selectedApplicant && (
        <div 
          className="modal-overlay" 
          style={{ 
            position: 'fixed', 
            top: 0, 
            left: 0, 
            right: 0, 
            bottom: 0, 
            background: 'rgba(0,0,0,0.65)', 
            backdropFilter: 'blur(4px)', 
            display: 'flex', 
            alignItems: 'center', 
            justifyContent: 'center', 
            zIndex: 9999, 
            padding: 20 
          }}
          onClick={() => setSelectedApplicant(null)}
        >
          <div 
            className="modal-card" 
            style={{ 
              background: 'var(--bg-card, #1e293b)', 
              color: 'var(--text-primary, #f8fafc)',
              borderRadius: 14, 
              width: '100%', 
              maxWidth: 620, 
              maxHeight: '90vh', 
              overflowY: 'auto', 
              boxShadow: '0 20px 25px -5px rgba(0,0,0,0.4)', 
              border: '1px solid var(--border-bright, rgba(255,255,255,0.1))',
              padding: 24 
            }}
            onClick={ev => ev.stopPropagation()}
          >
            {/* Modal Header */}
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', borderBottom: '1px solid var(--border-bright, rgba(255,255,255,0.1))', paddingBottom: 16, marginBottom: 20 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                {selectedApplicant.photoURL ? (
                  <img 
                    src={selectedApplicant.photoURL} 
                    alt={selectedApplicant.fullName || 'Applicant'} 
                    style={{ width: 48, height: 48, borderRadius: '50%', objectFit: 'cover' }} 
                  />
                ) : (
                  <div style={{ width: 48, height: 48, borderRadius: '50%', background: 'var(--orange, #ff6b00)', color: 'white', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 18, fontWeight: 700 }}>
                    {(selectedApplicant.fullName || 'A').charAt(0).toUpperCase()}
                  </div>
                )}
                <div>
                  <h3 style={{ margin: 0, fontSize: 18, fontWeight: 700 }}>{selectedApplicant.fullName || 'Applicant'}</h3>
                  <div style={{ fontSize: 13, color: 'var(--text-muted, #94a3b8)', marginTop: 2 }}>{selectedApplicant.email}</div>
                </div>
              </div>
              <button 
                type="button" 
                onClick={() => setSelectedApplicant(null)} 
                style={{ background: 'transparent', border: 'none', color: 'var(--text-muted, #94a3b8)', cursor: 'pointer', display: 'flex', alignItems: 'center', padding: 4 }}
                title="Close"
              >
                <X size={20} />
              </button>
            </div>

            {/* Quick Badges */}
            <div style={{ display: 'flex', gap: 8, marginBottom: 20, flexWrap: 'wrap', alignItems: 'center' }}>
              <span className={`badge ${selectedApplicant.userType === 'ally' ? 'badge-orange' : 'badge-green'}`}>
                Role: {selectedApplicant.userType === 'ally' ? 'Ally (Freelancer)' : 'Sign Wrangler'}
              </span>
              <span className={`badge ${
                selectedApplicant.status === 'pending' ? 'badge-yellow' : 
                selectedApplicant.status === 'in_review' ? 'badge-orange' : 
                selectedApplicant.status === 'accepted' ? 'badge-blue' : 
                selectedApplicant.status === 'hired' ? 'badge-green' : 'badge-red'
              }`}>
                Status: {STATUS_LABELS[selectedApplicant.status || 'pending'] || selectedApplicant.status}
              </span>
              {selectedApplicant.appUserId && (
                <span className="badge badge-purple" style={{ background: 'rgba(168,85,247,0.15)', color: '#a855f7', border: '1px solid rgba(168,85,247,0.3)', display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                  <Smartphone size={12} /> App User: {selectedApplicant.isApproved ? 'Approved' : 'Pending Review'}
                </span>
              )}
            </div>

            {/* Applicant Details & Documents */}
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              {/* Contact & Location */}
              <div style={{ background: 'var(--bg-hover, rgba(255,255,255,0.04))', padding: 14, borderRadius: 8 }}>
                <div style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted, #94a3b8)', textTransform: 'uppercase', marginBottom: 8 }}>Contact & Coverage</div>
                <div style={{ fontSize: 13, display: 'flex', flexDirection: 'column', gap: 6 }}>
                  <div><strong>Phone:</strong> {selectedApplicant.phone || 'Not provided'}</div>
                  <div><strong>Address / Zip:</strong> {selectedApplicant.address || 'Not provided'}</div>
                  <div><strong>Applied On:</strong> {selectedApplicant.requestedAt instanceof Timestamp ? format(selectedApplicant.requestedAt.toDate(), 'MMMM d, yyyy') : 'Recently'}</div>
                </div>
              </div>

              {/* Driver's License */}
              <div style={{ background: 'var(--bg-hover, rgba(255,255,255,0.04))', padding: 14, borderRadius: 8 }}>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
                  <div style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted, #94a3b8)', textTransform: 'uppercase' }}>Driver&apos;s License (Photo ID)</div>
                  {selectedApplicant.driversLicenseURL && (
                    <a href={selectedApplicant.driversLicenseURL} target="_blank" rel="noreferrer" style={{ fontSize: 12, color: 'var(--blue, #3b82f6)', textDecoration: 'underline' }}>
                      Open Full Document ↗
                    </a>
                  )}
                </div>
                {selectedApplicant.driversLicenseURL ? (
                  <div>
                    <img 
                      src={selectedApplicant.driversLicenseURL} 
                      alt="Driver's License" 
                      style={{ maxHeight: 180, maxWidth: '100%', borderRadius: 8, objectFit: 'contain', border: '1px solid var(--border-bright, rgba(255,255,255,0.1))' }} 
                    />
                  </div>
                ) : selectedApplicant.driversLicense ? (
                  <div style={{ fontSize: 13 }}>DL Number: <code>{selectedApplicant.driversLicense}</code> (Image not uploaded yet)</div>
                ) : (
                  <div style={{ fontSize: 12, color: 'var(--text-muted, #94a3b8)' }}>No Driver&apos;s License submitted yet.</div>
                )}
              </div>

              {/* Insurance */}
              <div style={{ background: 'var(--bg-hover, rgba(255,255,255,0.04))', padding: 14, borderRadius: 8 }}>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 8 }}>
                  <div style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted, #94a3b8)', textTransform: 'uppercase' }}>Auto / Liability Insurance</div>
                  {selectedApplicant.insuranceDocURL && (
                    <a href={selectedApplicant.insuranceDocURL} target="_blank" rel="noreferrer" style={{ fontSize: 12, color: 'var(--green, #10b981)', textDecoration: 'underline' }}>
                      Open Insurance Document ↗
                    </a>
                  )}
                </div>
                {selectedApplicant.insuranceDocURL ? (
                  <div style={{ fontSize: 13, color: 'var(--green, #10b981)', display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                    <ShieldCheck size={16} /> Insurance document is on file. Click above to view/verify.
                  </div>
                ) : (
                  <div style={{ fontSize: 12, color: 'var(--text-muted, #94a3b8)' }}>No insurance document submitted yet.</div>
                )}
              </div>

              {/* Portfolio / Website */}
              {selectedApplicant.portfolioUrl && (
                <div style={{ background: 'var(--bg-hover, rgba(255,255,255,0.04))', padding: 14, borderRadius: 8 }}>
                  <div style={{ fontSize: 12, fontWeight: 700, color: 'var(--text-muted, #94a3b8)', textTransform: 'uppercase', marginBottom: 6 }}>Portfolio / Work Samples</div>
                  <a href={selectedApplicant.portfolioUrl} target="_blank" rel="noreferrer" style={{ fontSize: 13, color: 'var(--blue, #3b82f6)', textDecoration: 'underline', wordBreak: 'break-all', display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                    <ExternalLink size={13} /> {selectedApplicant.portfolioUrl}
                  </a>
                </div>
              )}
            </div>

            {/* Modal Actions */}
            <div style={{ borderTop: '1px solid var(--border-bright, rgba(255,255,255,0.1))', marginTop: 24, paddingTop: 20, display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 10 }}>
              <button
                type="button"
                onClick={() => deleteApplicant(selectedApplicant)}
                style={{
                  background: 'transparent',
                  border: '1px solid rgba(239, 68, 68, 0.4)',
                  color: 'var(--red, #ef4444)',
                  padding: '7px 12px',
                  borderRadius: 6,
                  fontSize: 12,
                  fontWeight: 600,
                  cursor: 'pointer',
                  display: 'inline-flex',
                  alignItems: 'center',
                  gap: 6
                }}
              >
                <Trash2 size={13} /> Remove Applicant
              </button>

              <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                <button
                  type="button"
                  onClick={() => updateStatus(selectedApplicant.id, selectedApplicant.userType || '', 'declined', selectedApplicant.email, selectedApplicant.fullName, false)}
                  style={{
                    background: 'var(--bg-hover, rgba(255,255,255,0.08))',
                    border: '1px solid var(--border-bright, rgba(255,255,255,0.15))',
                    color: 'var(--text-muted, #94a3b8)',
                    padding: '7px 14px',
                    borderRadius: 6,
                    fontSize: 12,
                    cursor: 'pointer'
                  }}
                >
                  Reject
                </button>

                {selectedApplicant.status === 'pending' && (
                  <button
                    type="button"
                    onClick={() => updateStatus(selectedApplicant.id, selectedApplicant.userType || '', 'in_review', selectedApplicant.email, selectedApplicant.fullName, true)}
                    style={{
                      background: 'linear-gradient(135deg, #f59e0b, #d97706)',
                      border: 'none',
                      color: 'white',
                      padding: '7px 16px',
                      borderRadius: 6,
                      fontSize: 12,
                      fontWeight: 600,
                      cursor: 'pointer',
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: 6
                    }}
                  >
                    <Mail size={13} /> Send Invite & Move to In Review
                  </button>
                )}

                {selectedApplicant.status === 'in_review' && (
                  <>
                    <button
                      type="button"
                      onClick={() => triggerInviteEmail(selectedApplicant.email || '', selectedApplicant.fullName || '', selectedApplicant.userType || '')}
                      style={{
                        background: 'transparent',
                        border: '1px solid var(--orange, #ff6b00)',
                        color: 'var(--orange, #ff6b00)',
                        padding: '7px 12px',
                        borderRadius: 6,
                        fontSize: 12,
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: 5
                      }}
                    >
                      <Mail size={13} /> Re-send Invite
                    </button>
                    <button
                      type="button"
                      onClick={() => updateStatus(selectedApplicant.id, selectedApplicant.userType || '', 'accepted', selectedApplicant.email, selectedApplicant.fullName, true)}
                      style={{
                        background: 'linear-gradient(135deg, #3b82f6, #2563eb)',
                        border: 'none',
                        color: 'white',
                        padding: '7px 16px',
                        borderRadius: 6,
                        fontSize: 12,
                        fontWeight: 600,
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: 6
                      }}
                    >
                      <CheckCircle2 size={13} /> Accept & Send Queue Email
                    </button>
                  </>
                )}

                {selectedApplicant.status === 'accepted' && (
                  <button
                    type="button"
                    onClick={() => updateStatus(selectedApplicant.id, selectedApplicant.userType || '', 'hired', selectedApplicant.email, selectedApplicant.fullName, false)}
                    style={{
                      background: 'linear-gradient(135deg, #10b981, #059669)',
                      border: 'none',
                      color: 'white',
                      padding: '7px 16px',
                      borderRadius: 6,
                      fontSize: 12,
                      fontWeight: 600,
                      cursor: 'pointer',
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: 6
                    }}
                  >
                    <UserCheck size={13} /> Mark as Hired
                  </button>
                )}
              </div>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
