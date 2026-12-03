'use client';

import { useEffect, useState, useMemo } from 'react';
import { db, functions } from '@/lib/firebase';
import { httpsCallable } from 'firebase/functions';
import {
  collection,
  getDocs,
  query,
  orderBy,
  where,
  doc,
  updateDoc,
  deleteDoc,
  addDoc,
  serverTimestamp,
  Timestamp,
} from 'firebase/firestore';
import {
  MousePointerClick,
  X,
  Building2,
  ExternalLink,
  UserPlus,
  CreditCard,
} from 'lucide-react';
import { useAuth } from '@/context/AuthContext';
import ZipCoverageMap from '@/components/ZipCoverageMap';

interface AdItem {
  id: string;
  businessName?: string;
  title?: string;
  description?: string;
  imageUrl?: string;
  destinationUrl?: string;
  zipCode?: string;
  consumerView?: 'broker' | 'freelancer' | 'signWrangler';
  status?: string;
  active?: boolean;
  wasEverActive?: boolean;
  isTestAd?: boolean;
  paymentStatus?: string;
  contractAccepted?: boolean;
  contractSignedName?: string;
  rejectionReason?: string;
  monthlyPrice?: number;
  adRepId?: string;
  adRepName?: string;
  sponsorName?: string;
  sponsorEmail?: string;
  sponsorPhone?: string;
  clicks?: number;
  impressions?: number;
  createdAt?: Timestamp;
}

interface ProposalItem {
  id: string;
  businessName?: string;
  contactName?: string;
  contactEmail?: string;
  contactPhone?: string;
  zipCodes?: string[];
  consumerViews?: string[];
  monthlyPrice?: number;
  adRepId?: string;
  adRepName?: string;
  status?: string;
  isTestAd?: boolean;
  contractAccepted?: boolean;
  contractSignedName?: string;
  createdAt?: Timestamp;
}

interface AdRepItem {
  id: string;
  fullName?: string;
  email?: string;
  phone?: string;
  stripeAccountId?: string;
  customFeePercentage?: number;
  isApproved?: boolean;
}

export default function AdSalesControlCenter() {
  const { user, role } = useAuth();
  const isAdmin = role !== 'adSalesRep';

  const [activeTab, setActiveTab] = useState<'inventory' | 'campaigns' | 'proposals' | 'commissions' | 'reps'>('inventory');
  const [ads, setAds] = useState<AdItem[]>([]);
  const [proposals, setProposals] = useState<ProposalItem[]>([]);
  const [adReps, setAdReps] = useState<AdRepItem[]>([]);

  // Rep Payout Connect State (for logged-in Ad Sales Rep)
  const [connectStatus, setConnectStatus] = useState<{ connected: boolean; loading: boolean }>({
    connected: false,
    loading: false,
  });

  // New Rep Modal (Admin only)
  const [isRepModalOpen, setIsRepModalOpen] = useState(false);
  const [creatingRep, setCreatingRep] = useState(false);
  const [newRep, setNewRep] = useState({
    fullName: '',
    email: '',
    password: '',
    phone: '',
    commissionPercent: 10,
  });

  // Search & Filter
  const [searchZip, setSearchZip] = useState('37064');
  const [campaignSearch, setCampaignSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');

  // Modals
  const [isProposalModalOpen, setIsProposalModalOpen] = useState(false);
  const [previewAd, setPreviewAd] = useState<AdItem | null>(null);

  // New Proposal Form
  const [newProposal, setNewProposal] = useState({
    businessName: '',
    contactName: '',
    contactEmail: '',
    contactPhone: '',
    zipCode: '37064',
    consumerView: 'broker',
    monthlyPrice: 150,
    adRepName: 'Shane Edic',
    isTestAd: false,
  });
  const [creatingProposal, setCreatingProposal] = useState(false);
  const [generatedLink, setGeneratedLink] = useState('');

  useEffect(() => {
    async function load() {
      try {
        const adsSnap = await getDocs(collection(db, 'ads'));
        setAds(adsSnap.docs.map(d => ({ id: d.id, ...d.data() } as AdItem)));

        const propSnap = await getDocs(query(collection(db, 'adProposals'), orderBy('createdAt', 'desc')));
        setProposals(propSnap.docs.map(d => ({ id: d.id, ...d.data() } as ProposalItem)));

        if (isAdmin) {
          const repSnap = await getDocs(query(collection(db, 'users'), where('userType', '==', 'adSalesRep')));
          setAdReps(repSnap.docs.map(d => ({ id: d.id, ...d.data() } as AdRepItem)));
        } else if (user) {
          setNewProposal(prev => ({ ...prev, adRepName: user.displayName || user.email || 'Sales Rep' }));
          try {
            const checkFn = httpsCallable(functions, 'checkConnectStatus');
            const res = await checkFn({});
            const data = res.data as { detailsSubmitted?: boolean; payoutsEnabled?: boolean };
            setConnectStatus({
              connected: Boolean(data?.detailsSubmitted || data?.payoutsEnabled),
              loading: false,
            });
          } catch {
            // Keep default unconnected state
          }
        }
      } catch (err) {
        console.error('Failed to load ad data:', err);
      }
    }

    load();
  }, [isAdmin, user]);

  // Visual ZIP summaries for the interactive ZIP Coverage Map
  const zipSummaries = useMemo(() => {
    const map = new Map<
      string,
      { zip: string; activeCount: number; pendingCount: number; brokerCount: number; freelancerCount: number; wranglerCount: number }
    >();
    const defaultZips = ['37064', '37201', '37203', '37215', '37027'];
    for (const z of defaultZips) {
      map.set(z, { zip: z, activeCount: 0, pendingCount: 0, brokerCount: 0, freelancerCount: 0, wranglerCount: 0 });
    }
    for (const a of ads) {
      const z = (a.zipCode || '').trim();
      if (!z) continue;
      if (!map.has(z)) map.set(z, { zip: z, activeCount: 0, pendingCount: 0, brokerCount: 0, freelancerCount: 0, wranglerCount: 0 });
      const entry = map.get(z)!;
      if (a.active) {
        entry.activeCount++;
        const v = (a.consumerView || 'broker').toLowerCase();
        if (v === 'broker') entry.brokerCount++;
        else if (v === 'freelancer') entry.freelancerCount++;
        else if (v === 'signwrangler') entry.wranglerCount++;
      } else if (a.status === 'pending') {
        entry.pendingCount++;
      }
    }
    for (const p of proposals) {
      for (const z of p.zipCodes || []) {
        const clean = z.trim();
        if (clean && !map.has(clean)) {
          map.set(clean, { zip: clean, activeCount: 0, pendingCount: 0, brokerCount: 0, freelancerCount: 0, wranglerCount: 0 });
        }
      }
    }
    return Array.from(map.values()).sort((a, b) => b.activeCount - a.activeCount || a.zip.localeCompare(b.zip));
  }, [ads, proposals]);

  // Maximum 12 placements per ZIP (4 Broker, 4 Freelancer, 4 Sign Wrangler)
  const currentZipAds = useMemo(() => {
    const targetZip = searchZip.trim();
    if (!targetZip) return [];
    return ads.filter(a => a.zipCode === targetZip && a.active === true);
  }, [ads, searchZip]);

  const brokerSlots = currentZipAds.filter(a => (a.consumerView || 'broker').toLowerCase() === 'broker').slice(0, 4);
  const freelancerSlots = currentZipAds.filter(a => (a.consumerView || '').toLowerCase() === 'freelancer').slice(0, 4);
  const wranglerSlots = currentZipAds.filter(a => (a.consumerView || '').toLowerCase() === 'signwrangler').slice(0, 4);

  // Business Metrics
  const activeAds = ads.filter(a => a.active === true);
  const totalMRR = activeAds.reduce((sum, a) => sum + (a.monthlyPrice || 0), 0);
  const totalRepCommissions = totalMRR * 0.10;
  const pendingApprovalsCount = ads.filter(a => a.status === 'pending' && !a.active).length;

  // Campaign Lifecycle Actions
  const handleApproveAd = async (adId: string) => {
    try {
      await updateDoc(doc(db, 'ads', adId), {
        status: 'active',
        active: true,
        wasEverActive: true,
        updatedAt: serverTimestamp(),
      });
      setAds(prev => prev.map(a => (a.id === adId ? { ...a, status: 'active', active: true, wasEverActive: true } : a)));
      setPreviewAd(prev => (prev?.id === adId ? { ...prev, status: 'active', active: true, wasEverActive: true } : prev));
      alert('Ad approved and activated for 15-second in-app rotation!');
    } catch (err) {
      console.error(err);
      alert('Failed to approve ad.');
    }
  };

  const handleMarkWaitingPayment = async (adId: string) => {
    try {
      await updateDoc(doc(db, 'ads', adId), {
        status: 'waiting_payment',
        active: false,
        updatedAt: serverTimestamp(),
      });
      setAds(prev => prev.map(a => (a.id === adId ? { ...a, status: 'waiting_payment', active: false } : a)));
      setPreviewAd(prev => (prev?.id === adId ? { ...prev, status: 'waiting_payment', active: false } : prev));
    } catch (err) {
      console.error(err);
      alert('Failed to update payment status.');
    }
  };

  const handlePauseAd = async (adId: string) => {
    try {
      await updateDoc(doc(db, 'ads', adId), {
        status: 'paused',
        active: false,
        updatedAt: serverTimestamp(),
      });
      setAds(prev => prev.map(a => (a.id === adId ? { ...a, status: 'paused', active: false } : a)));
      setPreviewAd(prev => (prev?.id === adId ? { ...prev, status: 'paused', active: false } : prev));
    } catch (err) {
      console.error(err);
      alert('Failed to pause ad.');
    }
  };

  const handleRejectAd = async (adId: string) => {
    const reason = prompt('Please provide reason for denying/requesting revision:');
    if (!reason) return;
    try {
      await updateDoc(doc(db, 'ads', adId), {
        status: 'rejected',
        active: false,
        rejectionReason: reason,
        updatedAt: serverTimestamp(),
      });
      setAds(prev =>
        prev.map(a => (a.id === adId ? { ...a, status: 'rejected', active: false, rejectionReason: reason } : a))
      );
      setPreviewAd(prev =>
        prev?.id === adId ? { ...prev, status: 'rejected', active: false, rejectionReason: reason } : prev
      );
    } catch (err) {
      console.error(err);
      alert('Failed to deny ad.');
    }
  };

  const handleDeleteAd = async (ad: AdItem) => {
    if (ad.wasEverActive || ad.active) {
      alert('Previously active campaigns cannot be deleted so they remain in your warm-lead archive. Use Pause instead.');
      return;
    }
    const confirmDelete = window.confirm(
      `Are you sure you want to permanently delete the draft/test ad for "${ad.businessName || ad.sponsorEmail || 'this advertiser'}"?`
    );
    if (!confirmDelete) return;

    try {
      await deleteDoc(doc(db, 'ads', ad.id));
      setAds(prev => prev.filter(a => a.id !== ad.id));
      alert('Ad campaign successfully deleted.');
    } catch (err: unknown) {
      console.error(err);
      alert(`Failed to delete ad: ${err instanceof Error ? err.message : 'Unknown error'}`);
    }
  };

  const handleDeleteProposal = async (proposalId: string, businessName?: string) => {
    const confirmDelete = window.confirm(
      `Are you sure you want to permanently delete the proposal for "${businessName || 'this prospect'}"?`
    );
    if (!confirmDelete) return;

    try {
      await deleteDoc(doc(db, 'adProposals', proposalId));
      setProposals(prev => prev.filter(p => p.id !== proposalId));
      alert('Proposal successfully deleted.');
    } catch (err: unknown) {
      console.error(err);
      alert(`Failed to delete proposal: ${err instanceof Error ? err.message : 'Unknown error'}`);
    }
  };

  const handleCreateProposal = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!newProposal.isTestAd && (newProposal.monthlyPrice < 50 || newProposal.monthlyPrice > 500)) {
      alert('Admin pricing rules: Minimum price is $50/mo and maximum is $500/mo.');
      return;
    }

    setCreatingProposal(true);
    try {
      const effectivePrice = newProposal.isTestAd ? 0 : Number(newProposal.monthlyPrice);
      const docRef = await addDoc(collection(db, 'adProposals'), {
        businessName: newProposal.businessName,
        contactName: newProposal.contactName,
        contactEmail: newProposal.contactEmail,
        contactPhone: newProposal.contactPhone,
        zipCodes: [newProposal.zipCode],
        consumerViews: [newProposal.consumerView],
        monthlyPrice: effectivePrice,
        isTestAd: newProposal.isTestAd,
        adRepId: user?.uid || 'admin',
        adRepName: newProposal.adRepName,
        status: 'sent',
        createdAt: serverTimestamp(),
      });

      const uniqueUrl = `${window.location.origin}/sponsor-setup?proposalId=${docRef.id}`;
      setGeneratedLink(uniqueUrl);

      setProposals(prev => [
        {
          id: docRef.id,
          businessName: newProposal.businessName,
          contactName: newProposal.contactName,
          contactEmail: newProposal.contactEmail,
          contactPhone: newProposal.contactPhone,
          zipCodes: [newProposal.zipCode],
          consumerViews: [newProposal.consumerView],
          monthlyPrice: effectivePrice,
          isTestAd: newProposal.isTestAd,
          adRepId: user?.uid || 'admin',
          adRepName: newProposal.adRepName,
          status: 'sent',
        },
        ...prev,
      ]);
    } catch (err) {
      console.error(err);
      alert('Failed to generate proposal.');
    } finally {
      setCreatingProposal(false);
    }
  };

  const handleCreateRep = async (e: React.FormEvent) => {
    e.preventDefault();
    setCreatingRep(true);
    try {
      const createRepFn = httpsCallable(functions, 'createAdSalesRep');
      const res = await createRepFn({
        fullName: newRep.fullName,
        email: newRep.email,
        password: newRep.password,
        phone: newRep.phone,
        commissionRate: Number(newRep.commissionPercent) / 100,
      });
      const data = res.data as { uid: string; email: string };
      setAdReps(prev => [
        {
          id: data.uid,
          fullName: newRep.fullName,
          email: data.email,
          phone: newRep.phone,
          customFeePercentage: Number(newRep.commissionPercent) / 100,
          isApproved: true,
        },
        ...prev,
      ]);
      setIsRepModalOpen(false);
      setNewRep({ fullName: '', email: '', password: '', phone: '', commissionPercent: 10 });
      alert(
        `Ad Sales Rep account created for ${data.email}. They can log into the CRM Ad Sales portal right away and connect their Stripe bank payouts.`
      );
    } catch (err: unknown) {
      console.error(err);
      alert(`Failed to create Ad Sales Rep: ${err instanceof Error ? err.message : 'Unknown error'}`);
    } finally {
      setCreatingRep(false);
    }
  };

  const handleConnectStripePayouts = async () => {
    setConnectStatus(prev => ({ ...prev, loading: true }));
    try {
      const linkFn = httpsCallable(functions, 'createConnectOnboardingLink');
      const res = await linkFn({
        returnUrl: window.location.href,
        refreshUrl: window.location.href,
      });
      const data = res.data as { url?: string };
      if (data?.url) {
        window.open(data.url, '_blank', 'noopener,noreferrer');
      } else {
        alert('Could not generate Stripe onboarding link.');
      }
    } catch (err: unknown) {
      console.error(err);
      alert(`Stripe Connect error: ${err instanceof Error ? err.message : 'Unknown error'}`);
    } finally {
      setConnectStatus(prev => ({ ...prev, loading: false }));
    }
  };

  const triggerProposalEmail = (prop: ProposalItem, link: string) => {
    const subject = encodeURIComponent(`ReAlly Advertising Proposal — ${prop.zipCodes?.[0] || 'Local Market'} Placement`);
    const body = encodeURIComponent(
      `Hi ${prop.contactName || 'there'},\n\nThank you for your interest in advertising with ReAlly!\n\nHere is your proposed advertising package:\n• Target Market: ZIP ${prop.zipCodes?.join(', ')}\n• Consumer Audience: ${prop.consumerViews?.join(', ')}\n• Monthly Investment: $${prop.monthlyPrice}/mo\n• Display Format: 15-second rotating sponsored banner at the bottom of the mobile app\n\nYou can review your proposal, e-sign the agreement, upload your business logo, and submit your ad creative directly through our secure self-service portal:\n${link}\n\nLet us know if you have any questions!\n\nBest regards,\n${prop.adRepName || 'The ReAlly Team'}`
    );
    window.open(`mailto:${prop.contactEmail}?subject=${subject}&body=${body}`, '_blank');
  };

  return (
    <>
      <div className="topbar">
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          <span className="topbar-title">Local Sponsorship Platform</span>
          <span className="badge badge-blue">ZIP Inventory Engine</span>
        </div>
        <div style={{ display: 'flex', gap: 10 }}>
          {isAdmin && (
            <button
              className="btn btn-secondary btn-sm"
              onClick={() => setIsRepModalOpen(true)}
              style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}
            >
              <UserPlus size={14} /> Add Sales Rep
            </button>
          )}
          <button
            className="btn btn-primary btn-sm"
            onClick={() => {
              setIsProposalModalOpen(true);
              setGeneratedLink('');
            }}
          >
            + Create Sponsor Proposal
          </button>
        </div>
      </div>

      <div className="page-body">
        {/* Ad Sales Rep Stripe Payout Banner */}
        {!isAdmin && (
          <div
            className="card"
            style={{
              marginBottom: 20,
              border: connectStatus.connected ? '1px solid rgba(34,197,94,0.35)' : '1px solid rgba(255,107,0,0.45)',
              background: connectStatus.connected ? 'rgba(34,197,94,0.06)' : 'rgba(255,107,0,0.08)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'space-between',
              flexWrap: 'wrap',
              gap: 12,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
              <CreditCard size={22} color={connectStatus.connected ? 'var(--green)' : 'var(--orange)'} />
              <div>
                <div style={{ fontWeight: 700, fontSize: 14 }}>
                  {connectStatus.connected ? 'Stripe Payouts Connected' : 'Connect Bank Account for 10% Rep Commissions'}
                </div>
                <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                  {connectStatus.connected
                    ? 'Your Stripe Express account is active and ready to receive ad sales commissions.'
                    : 'Set up your Stripe Express payout account so commissions transfer automatically when campaigns are paid.'}
                </div>
              </div>
            </div>
            <button
              className="btn btn-primary btn-sm"
              onClick={handleConnectStripePayouts}
              disabled={connectStatus.loading}
            >
              {connectStatus.loading
                ? 'Opening Stripe...'
                : connectStatus.connected
                ? 'Manage Payouts ↗'
                : 'Connect Bank / Stripe ↗'}
            </button>
          </div>
        )}

        {/* Top Metric Cards */}
        <div className="stats-grid" style={{ marginBottom: 24 }}>
          <div className="stat-card">
            <div className="stat-label">Monthly Ad Revenue (MRR)</div>
            <div className="stat-value" style={{ color: 'var(--green)' }}>${totalMRR.toFixed(2)}</div>
            <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>{activeAds.length} active placements</div>
          </div>
          <div className="stat-card">
            <div className="stat-label">10% Rep Commissions</div>
            <div className="stat-value" style={{ color: 'var(--orange)' }}>${totalRepCommissions.toFixed(2)}</div>
            <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>10% off the top of collected rev</div>
          </div>
          <div className="stat-card">
            <div className="stat-label">Pending Creative Review</div>
            <div
              className="stat-value"
              style={{ color: pendingApprovalsCount > 0 ? 'var(--yellow)' : 'var(--text-secondary)' }}
            >
              {pendingApprovalsCount}
            </div>
            <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>Awaiting admin/rep approval</div>
          </div>
          <div className="stat-card">
            <div className="stat-label">Active Proposals</div>
            <div className="stat-value">{proposals.length}</div>
            <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>Pipeline setup links sent</div>
          </div>
        </div>

        {/* Tab Selection */}
        <div
          style={{
            display: 'flex',
            gap: 8,
            flexWrap: 'wrap',
            borderBottom: '1px solid var(--border)',
            paddingBottom: 12,
            marginBottom: 20,
          }}
        >
          {[
            { id: 'inventory' as const, label: 'ZIP Inventory & Map' },
            { id: 'campaigns' as const, label: `Approved & Campaigns (${ads.length})` },
            { id: 'proposals' as const, label: `Sponsor Proposals (${proposals.length})` },
            { id: 'commissions' as const, label: 'Rep Commissions' },
            ...(isAdmin ? [{ id: 'reps' as const, label: `Ad Sales Reps (${adReps.length})` }] : []),
          ].map(tab => (
            <button
              key={tab.id}
              onClick={() => setActiveTab(tab.id)}
              style={{
                background: activeTab === tab.id ? 'var(--orange-dim)' : 'transparent',
                border: activeTab === tab.id ? '1px solid var(--orange)' : '1px solid transparent',
                color: activeTab === tab.id ? 'var(--orange)' : 'var(--text-muted)',
                padding: '8px 18px',
                borderRadius: 8,
                fontSize: 13,
                fontWeight: 600,
                cursor: 'pointer',
                transition: 'all 0.15s ease',
              }}
            >
              {tab.label}
            </button>
          ))}
        </div>

        {/* TAB 1: ZIP Inventory Matrix & Map */}
        {activeTab === 'inventory' && (
          <div className="card">
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 20, flexWrap: 'wrap', gap: 12 }}>
              <div>
                <h3 style={{ fontSize: 16, fontWeight: 700 }}>ZIP Code Inventory Grid</h3>
                <p style={{ fontSize: 12, color: 'var(--text-muted)', marginTop: 2 }}>
                  Each ZIP code has 12 total available slots: 4 Broker, 4 Freelancer, 4 Sign Wrangler.
                </p>
              </div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <span style={{ fontSize: 13, color: 'var(--text-secondary)' }}>Target ZIP:</span>
                <input
                  type="text"
                  value={searchZip}
                  onChange={e => setSearchZip(e.target.value)}
                  placeholder="e.g. 37064"
                  style={{
                    width: 110,
                    padding: '6px 10px',
                    background: 'var(--bg-elevated)',
                    border: '1px solid var(--border)',
                    borderRadius: 6,
                    color: '#fff',
                    fontSize: 14,
                    fontWeight: 700,
                  }}
                />
              </div>
            </div>

            <ZipCoverageMap selectedZip={searchZip} onSelectZip={setSearchZip} zipSummaries={zipSummaries} />

            {/* Matrix Columns */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 16 }}>
              {[
                { title: 'Broker View', viewKey: 'broker', slots: brokerSlots, badgeClass: 'badge-orange', activeBg: 'rgba(249,115,22,0.1)' },
                { title: 'Freelancer / Ally View', viewKey: 'freelancer', slots: freelancerSlots, badgeClass: 'badge-green', activeBg: 'rgba(34,197,94,0.1)' },
                { title: 'Sign Wrangler View', viewKey: 'signWrangler', slots: wranglerSlots, badgeClass: 'badge-blue', activeBg: 'rgba(59,130,246,0.1)' },
              ].map(col => (
                <div key={col.viewKey} style={{ background: 'var(--bg-elevated)', padding: 16, borderRadius: 12, border: '1px solid var(--border)' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
                    <span style={{ fontWeight: 700, fontSize: 14 }}>{col.title}</span>
                    <span className={`badge ${col.badgeClass}`}>{col.slots.length}/4 Sold</span>
                  </div>
                  <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                    {[1, 2, 3, 4].map(slotNum => {
                      const ad = col.slots[slotNum - 1];
                      return (
                        <div
                          key={slotNum}
                          style={{
                            padding: 10,
                            borderRadius: 8,
                            border: '1px solid var(--border)',
                            background: ad ? col.activeBg : 'rgba(255,255,255,0.02)',
                            display: 'flex',
                            justifyContent: 'space-between',
                            alignItems: 'center',
                          }}
                        >
                          <div>
                            <div style={{ fontSize: 12, fontWeight: 600 }}>
                              Slot #{slotNum}: {ad ? ad.businessName || ad.title : 'Available'}
                            </div>
                            {ad && (
                              <div style={{ fontSize: 11, color: 'var(--green)' }}>
                                {ad.isTestAd ? '$0 (Comp)' : `$${ad.monthlyPrice || 150}/mo`}
                              </div>
                            )}
                          </div>
                          {ad ? (
                            <div style={{ display: 'flex', gap: 6 }}>
                              <button
                                onClick={() => setPreviewAd(ad)}
                                className="btn btn-secondary btn-sm"
                                style={{ padding: '3px 8px', fontSize: 11 }}
                              >
                                Preview
                              </button>
                              {isAdmin && (
                                <button
                                  onClick={() => handlePauseAd(ad.id)}
                                  className="btn btn-danger btn-sm"
                                  style={{
                                    padding: '3px 8px',
                                    fontSize: 11,
                                    background: 'rgba(234, 179, 8, 0.15)',
                                    color: 'var(--yellow)',
                                    border: '1px solid rgba(234, 179, 8, 0.3)',
                                  }}
                                >
                                  Pause
                                </button>
                              )}
                            </div>
                          ) : (
                            <button
                              onClick={() => {
                                setNewProposal(prev => ({
                                  ...prev,
                                  zipCode: searchZip,
                                  consumerView: col.viewKey,
                                  monthlyPrice: 150,
                                }));
                                setIsProposalModalOpen(true);
                                setGeneratedLink('');
                              }}
                              className="btn btn-sm"
                              style={{
                                padding: '3px 8px',
                                fontSize: 11,
                                color: 'var(--green)',
                                background: 'rgba(34,197,94,0.1)',
                                border: '1px solid rgba(34,197,94,0.25)',
                                cursor: 'pointer',
                              }}
                            >
                              + Reserve Slot
                            </button>
                          )}
                        </div>
                      );
                    })}
                  </div>
                </div>
              ))}
            </div>
          </div>
        )}

        {/* TAB 2: Campaigns & Creative Review */}
        {activeTab === 'campaigns' && (
          <div className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 12, marginBottom: 16 }}>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                {[
                  { id: 'all', label: `All (${ads.length})` },
                  { id: 'active', label: `Active (${ads.filter(a => a.active).length})` },
                  { id: 'pending', label: `Pending Review (${ads.filter(a => !a.active && (a.status || 'pending') === 'pending').length})` },
                  {
                    id: 'waiting_payment',
                    label: `Waiting on Payment (${ads.filter(a => ['waiting_payment', 'pending_payment', 'past_due'].includes(a.status || '')).length})`,
                  },
                  {
                    id: 'paused',
                    label: `Not Active / Paused (${ads.filter(a => ['paused', 'cancelled'].includes(a.status || '') && !a.active).length})`,
                  },
                  { id: 'rejected', label: `Denied (${ads.filter(a => a.status === 'rejected').length})` },
                ].map(st => (
                  <button
                    key={st.id}
                    type="button"
                    onClick={() => setStatusFilter(st.id)}
                    style={{
                      padding: '6px 12px',
                      borderRadius: 6,
                      fontSize: 12,
                      fontWeight: 600,
                      cursor: 'pointer',
                      border: statusFilter === st.id ? '1px solid var(--orange)' : '1px solid var(--border)',
                      background: statusFilter === st.id ? 'var(--orange-dim)' : 'var(--bg-elevated)',
                      color: statusFilter === st.id ? 'var(--orange)' : 'var(--text-secondary)',
                    }}
                  >
                    {st.label}
                  </button>
                ))}
              </div>
              <input
                className="admin-input"
                placeholder="Search campaigns by business or ZIP…"
                value={campaignSearch}
                onChange={e => setCampaignSearch(e.target.value)}
                style={{ maxWidth: 280 }}
              />
            </div>

            <div className="table-responsive">
              <table>
                <thead>
                  <tr>
                    <th>Advertiser</th>
                    <th>Target Area</th>
                    <th>Consumer View</th>
                    <th>Rate</th>
                    <th>Status</th>
                    <th>Engagement</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {ads
                    .filter(a => {
                      const s = (a.status || 'pending').toLowerCase();
                      if (statusFilter === 'active' && !a.active) return false;
                      if (statusFilter === 'pending' && (a.active || s !== 'pending')) return false;
                      if (statusFilter === 'waiting_payment' && !['waiting_payment', 'pending_payment', 'past_due'].includes(s)) return false;
                      if (statusFilter === 'paused' && (a.active || !['paused', 'cancelled'].includes(s))) return false;
                      if (statusFilter === 'rejected' && s !== 'rejected') return false;
                      if (campaignSearch) {
                        const q = campaignSearch.toLowerCase();
                        return (a.businessName || a.title || '').toLowerCase().includes(q) || (a.zipCode || '').includes(q);
                      }
                      return true;
                    })
                    .map(ad => {
                      const st = (ad.status || 'pending').toLowerCase();
                      const statusLabel = ad.active
                        ? 'Active'
                        : st === 'waiting_payment' || st === 'pending_payment' || st === 'past_due'
                        ? 'Waiting on Payment'
                        : st === 'paused' || st === 'cancelled'
                        ? 'Not Active / Paused'
                        : st === 'rejected'
                        ? 'Denied'
                        : 'Pending Review';
                      const statusBadge = ad.active
                        ? 'badge-green'
                        : st === 'waiting_payment' || st === 'pending_payment' || st === 'past_due'
                        ? 'badge-blue'
                        : st === 'paused' || st === 'cancelled'
                        ? 'badge-orange'
                        : st === 'rejected'
                        ? 'badge-red'
                        : 'badge-yellow';

                      return (
                        <tr key={ad.id}>
                          <td>
                            <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                              {ad.imageUrl ? (
                                <img src={ad.imageUrl} alt="Logo" style={{ width: 34, height: 34, borderRadius: 6, objectFit: 'cover' }} />
                              ) : (
                                <div style={{ width: 34, height: 34, borderRadius: 6, background: 'var(--bg-elevated)', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                                  <Building2 size={18} color="var(--text-muted)" />
                                </div>
                              )}
                              <div>
                                <div style={{ fontWeight: 600, fontSize: 13.5, display: 'flex', alignItems: 'center', gap: 6 }}>
                                  {ad.businessName || ad.title || 'Untitled Ad'}
                                  {ad.isTestAd && <span className="badge badge-blue" style={{ fontSize: 10 }}>TEST ($0)</span>}
                                  {ad.wasEverActive && !ad.active && <span className="badge badge-orange" style={{ fontSize: 10 }}>Warm Lead</span>}
                                </div>
                                <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>{ad.destinationUrl || 'No destination link'}</div>
                              </div>
                            </div>
                          </td>
                          <td><span style={{ fontWeight: 700, color: 'var(--blue)' }}>{ad.zipCode || 'All'}</span></td>
                          <td>
                            <span className={`badge ${ad.consumerView === 'broker' ? 'badge-orange' : ad.consumerView === 'freelancer' ? 'badge-green' : 'badge-blue'}`}>
                              {ad.consumerView === 'broker' ? 'Broker' : ad.consumerView === 'freelancer' ? 'Freelancer' : 'Wrangler'}
                            </span>
                          </td>
                          <td style={{ color: 'var(--green)', fontWeight: 600 }}>
                            {ad.isTestAd ? '$0 (Comp)' : `$${ad.monthlyPrice || 150}/mo`}
                          </td>
                          <td>
                            <span className={`badge ${statusBadge}`}>{statusLabel}</span>
                          </td>
                          <td style={{ fontSize: 12 }}>
                            <div style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                              <MousePointerClick size={13} /> {ad.clicks || 0} Clicks
                            </div>
                          </td>
                          <td>
                            <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                              <button className="btn btn-secondary btn-sm" onClick={() => setPreviewAd(ad)}>Preview</button>
                              {isAdmin && !ad.active && (
                                <button className="btn btn-primary btn-sm" onClick={() => handleApproveAd(ad.id)}>
                                  {st === 'paused' ? 'Resume' : 'Approve'}
                                </button>
                              )}
                              {isAdmin && ad.active && (
                                <button
                                  className="btn btn-secondary btn-sm"
                                  style={{ color: 'var(--yellow)', borderColor: 'rgba(234,179,8,0.35)' }}
                                  onClick={() => handlePauseAd(ad.id)}
                                >
                                  Pause
                                </button>
                              )}
                              {isAdmin && !ad.active && st === 'pending' && (
                                <button
                                  className="btn btn-danger btn-sm"
                                  style={{ background: 'rgba(239,68,68,0.15)', color: 'var(--red)', border: '1px solid rgba(239,68,68,0.3)' }}
                                  onClick={() => handleRejectAd(ad.id)}
                                >
                                  Deny
                                </button>
                              )}
                              {isAdmin && !ad.wasEverActive && !ad.active && (
                                <button
                                  className="btn btn-danger btn-sm"
                                  style={{ background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                                  onClick={() => handleDeleteAd(ad)}
                                >
                                  Delete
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
          </div>
        )}

        {/* TAB 3: Proposals & Setup Links */}
        {activeTab === 'proposals' && (
          <div className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
              <h3 style={{ fontSize: 16, fontWeight: 700 }}>Sales Proposals &amp; Self-Service Contract Links</h3>
              <button
                className="btn btn-primary btn-sm"
                onClick={() => {
                  setIsProposalModalOpen(true);
                  setGeneratedLink('');
                }}
              >
                + Generate Proposal Link
              </button>
            </div>

            <div className="table-responsive">
              <table>
                <thead>
                  <tr>
                    <th>Business Prospect</th>
                    <th>Contact</th>
                    <th>Target ZIP</th>
                    <th>Views</th>
                    <th>Agreed Rate</th>
                    <th>Rep</th>
                    <th>Setup Link &amp; Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {proposals.map(p => {
                    const setupUrl = typeof window !== 'undefined' ? `${window.location.origin}/sponsor-setup?proposalId=${p.id}` : '';
                    return (
                      <tr key={p.id}>
                        <td style={{ fontWeight: 600 }}>
                          {p.businessName}
                          <div style={{ display: 'flex', gap: 6, marginTop: 4, flexWrap: 'wrap' }}>
                            {p.isTestAd && <span className="badge badge-blue" style={{ fontSize: 10 }}>TEST ($0)</span>}
                            {p.contractAccepted && <span className="badge badge-green" style={{ fontSize: 10 }}>E-Signed: {p.contractSignedName}</span>}
                          </div>
                        </td>
                        <td>
                          <div style={{ fontSize: 12 }}>{p.contactName}</div>
                          <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>{p.contactEmail}</div>
                        </td>
                        <td style={{ fontWeight: 700, color: 'var(--blue)' }}>{p.zipCodes?.join(', ')}</td>
                        <td><span className="badge badge-orange">{p.consumerViews?.join(', ')}</span></td>
                        <td style={{ color: 'var(--green)', fontWeight: 600 }}>
                          {p.isTestAd ? '$0 (Comp)' : `$${p.monthlyPrice}/mo`}
                        </td>
                        <td style={{ fontSize: 12 }}>{p.adRepName || 'Admin'}</td>
                        <td>
                          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                            <a
                              href={setupUrl}
                              target="_blank"
                              rel="noopener noreferrer"
                              className="btn btn-primary btn-sm"
                              style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}
                            >
                              Open Setup ↗
                            </a>
                            <button
                              className="btn btn-secondary btn-sm"
                              onClick={() => {
                                navigator.clipboard.writeText(setupUrl);
                                alert('Proposal link copied to clipboard!');
                              }}
                            >
                              Copy Link
                            </button>
                            <button
                              className="btn btn-secondary btn-sm"
                              onClick={() => triggerProposalEmail(p, setupUrl)}
                            >
                              Email
                            </button>
                            {isAdmin && (
                              <button
                                className="btn btn-danger btn-sm"
                                style={{ background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                                onClick={() => handleDeleteProposal(p.id, p.businessName)}
                              >
                                Delete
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
          </div>
        )}

        {/* TAB 4: Rep Commissions Ledger */}
        {activeTab === 'commissions' && (
          <div className="card">
            <h3 style={{ fontSize: 16, fontWeight: 700, marginBottom: 8 }}>10% Sales Rep Commission Ledger</h3>
            <p style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 20 }}>
              Sales reps receive 10% commission off the top of collected advertising revenue.
            </p>

            <div className="table-responsive">
              <table>
                <thead>
                  <tr>
                    <th>Sales Rep</th>
                    <th>Advertiser Placement</th>
                    <th>ZIP Code</th>
                    <th>Collected Revenue</th>
                    <th>10% Rep Commission</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {activeAds.map(ad => {
                    const price = ad.monthlyPrice || 0;
                    const commission = price * 0.10;
                    return (
                      <tr key={ad.id}>
                        <td style={{ fontWeight: 600 }}>{ad.adRepName || 'Shane Edic'}</td>
                        <td>{ad.businessName || ad.title}</td>
                        <td style={{ fontWeight: 700, color: 'var(--blue)' }}>{ad.zipCode}</td>
                        <td style={{ color: 'var(--green)', fontWeight: 600 }}>${price.toFixed(2)}</td>
                        <td style={{ color: 'var(--orange)', fontWeight: 700 }}>${commission.toFixed(2)}</td>
                        <td><span className="badge badge-green">Accrued / Active</span></td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>
        )}

        {/* TAB 5: Ad Sales Reps (Admin Only) */}
        {activeTab === 'reps' && isAdmin && (
          <div className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
              <div>
                <h3 style={{ fontSize: 16, fontWeight: 700 }}>Ad Sales Representatives</h3>
                <p style={{ fontSize: 12, color: 'var(--text-muted)', marginTop: 2 }}>
                  Reps created here can log into the CRM with access restricted strictly to the Ad Sales portal and connect their Stripe bank account for 10% payouts.
                </p>
              </div>
              <button className="btn btn-primary btn-sm" onClick={() => setIsRepModalOpen(true)}>
                + Create Ad Sales Rep
              </button>
            </div>
            <div className="table-responsive">
              <table>
                <thead>
                  <tr>
                    <th>Rep Name</th>
                    <th>Login Email</th>
                    <th>Phone</th>
                    <th>Commission</th>
                    <th>Stripe Payouts</th>
                  </tr>
                </thead>
                <tbody>
                  {adReps.length === 0 ? (
                    <tr>
                      <td colSpan={5} style={{ textAlign: 'center', color: 'var(--text-muted)', padding: 24 }}>
                        No Ad Sales Reps created yet. Click &ldquo;+ Create Ad Sales Rep&rdquo; to add one.
                      </td>
                    </tr>
                  ) : (
                    adReps.map(rep => (
                      <tr key={rep.id}>
                        <td style={{ fontWeight: 600 }}>{rep.fullName || 'Sales Rep'}</td>
                        <td>{rep.email}</td>
                        <td>{rep.phone || '—'}</td>
                        <td style={{ color: 'var(--orange)', fontWeight: 700 }}>
                          {Math.round((rep.customFeePercentage ?? 0.10) * 100)}%
                        </td>
                        <td>
                          <span className={`badge ${rep.stripeAccountId ? 'badge-green' : 'badge-yellow'}`}>
                            {rep.stripeAccountId ? 'Stripe Connected' : 'Pending Rep Onboarding'}
                          </span>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>

      {/* Modal: New Proposal */}
      {isProposalModalOpen && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.85)', backdropFilter: 'blur(5px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <div className="card" style={{ width: '100%', maxWidth: 520, padding: 28, position: 'relative' }}>
            <button onClick={() => setIsProposalModalOpen(false)} style={{ position: 'absolute', top: 20, right: 20, background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', display: 'flex', padding: 4 }}><X size={18} /></button>
            <h2 style={{ fontSize: 18, fontWeight: 800, marginBottom: 6 }}>Create Advertising Proposal</h2>
            <p style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 20 }}>
              Build an agreed proposal and contract link ($50 - $500/mo, or mark as Comp/Test for $0).
            </p>

            {generatedLink ? (
              <div style={{ background: 'var(--bg-elevated)', padding: 20, borderRadius: 12, border: '1px solid var(--border)' }}>
                <div style={{ fontSize: 14, fontWeight: 700, color: 'var(--green)', marginBottom: 8 }}>Proposal Created Successfully</div>
                <p style={{ fontSize: 12, color: 'var(--text-secondary)', marginBottom: 12 }}>
                  Open the setup &amp; e-sign contract directly on your screen now, or copy the link to share with the sponsor:
                </p>
                <input readOnly value={generatedLink} style={{ width: '100%', padding: '10px 12px', borderRadius: 6, background: '#000', border: '1px solid var(--border)', color: '#fff', fontSize: 12, marginBottom: 12 }} />
                <div style={{ display: 'flex', gap: 10 }}>
                  <a
                    href={generatedLink}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="btn btn-primary"
                    style={{ flex: 1, justifyContent: 'center', display: 'inline-flex', alignItems: 'center', gap: 6 }}
                  >
                    Open Setup &amp; Contract Now <ExternalLink size={14} />
                  </a>
                  <button
                    className="btn btn-secondary"
                    style={{ justifyContent: 'center' }}
                    onClick={() => {
                      navigator.clipboard.writeText(generatedLink);
                      alert('Copied setup link!');
                    }}
                  >
                    Copy Link
                  </button>
                </div>
              </div>
            ) : (
              <form onSubmit={handleCreateProposal} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Prospect Business Name *</label>
                  <input required className="admin-input" style={{ width: '100%' }} placeholder="e.g. Franklin Title & Escrow" value={newProposal.businessName} onChange={e => setNewProposal({ ...newProposal, businessName: e.target.value })} />
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Contact Name *</label>
                    <input required className="admin-input" style={{ width: '100%' }} placeholder="Jane Doe" value={newProposal.contactName} onChange={e => setNewProposal({ ...newProposal, contactName: e.target.value })} />
                  </div>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Contact Email *</label>
                    <input required type="email" className="admin-input" style={{ width: '100%' }} placeholder="jane@franklintitle.com" value={newProposal.contactEmail} onChange={e => setNewProposal({ ...newProposal, contactEmail: e.target.value })} />
                  </div>
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Target ZIP Code *</label>
                    <input required className="admin-input" style={{ width: '100%' }} placeholder="37064" value={newProposal.zipCode} onChange={e => setNewProposal({ ...newProposal, zipCode: e.target.value })} />
                  </div>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Consumer View *</label>
                    <select className="filter-select" style={{ width: '100%' }} value={newProposal.consumerView} onChange={e => setNewProposal({ ...newProposal, consumerView: e.target.value })}>
                      <option value="broker">Broker View</option>
                      <option value="freelancer">Freelancer View</option>
                      <option value="signWrangler">Sign Wrangler View</option>
                    </select>
                  </div>
                </div>

                <label style={{ display: 'flex', alignItems: 'center', gap: 10, padding: '10px 12px', background: 'var(--bg-elevated)', borderRadius: 8, border: '1px solid var(--border)', cursor: 'pointer', fontSize: 12.5 }}>
                  <input
                    type="checkbox"
                    checked={newProposal.isTestAd}
                    onChange={e => setNewProposal({ ...newProposal, isTestAd: e.target.checked })}
                    style={{ width: 16, height: 16, accentColor: 'var(--orange)' }}
                  />
                  <span><strong>Comp / Test Campaign ($0)</strong> — test full creative &amp; approval flow without charging a card</span>
                </label>

                {!newProposal.isTestAd && (
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Agreed Monthly Price ($50 - $500) *</label>
                    <input required type="number" min="50" max="500" className="admin-input" style={{ width: '100%' }} value={newProposal.monthlyPrice} onChange={e => setNewProposal({ ...newProposal, monthlyPrice: Number(e.target.value) })} />
                  </div>
                )}

                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Assigned Sales Rep</label>
                  <input className="admin-input" style={{ width: '100%' }} value={newProposal.adRepName} onChange={e => setNewProposal({ ...newProposal, adRepName: e.target.value })} />
                </div>
                <button type="submit" className="btn btn-primary" style={{ marginTop: 8, justifyContent: 'center' }} disabled={creatingProposal}>
                  {creatingProposal ? 'Generating...' : 'Save Proposal & Open Contract Link →'}
                </button>
              </form>
            )}
          </div>
        </div>
      )}

      {/* Modal: Create Ad Sales Rep */}
      {isRepModalOpen && isAdmin && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.85)', backdropFilter: 'blur(5px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <div className="card" style={{ width: '100%', maxWidth: 460, padding: 28, position: 'relative' }}>
            <button onClick={() => setIsRepModalOpen(false)} style={{ position: 'absolute', top: 20, right: 20, background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', display: 'flex', padding: 4 }}><X size={18} /></button>
            <h2 style={{ fontSize: 18, fontWeight: 800, marginBottom: 6 }}>Create Ad Sales Rep Account</h2>
            <p style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 18 }}>
              Creates a login restricted to the Ad Sales portal where the rep can connect their Stripe bank payouts.
            </p>
            <form onSubmit={handleCreateRep} style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Full Name *</label>
                <input required className="admin-input" style={{ width: '100%' }} value={newRep.fullName} onChange={e => setNewRep({ ...newRep, fullName: e.target.value })} placeholder="e.g. Shane Edic (Sales Rep)" />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Login Email *</label>
                <input required type="email" className="admin-input" style={{ width: '100%' }} value={newRep.email} onChange={e => setNewRep({ ...newRep, email: e.target.value })} placeholder="rep@yourreally.com" />
              </div>
              <div>
                <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Temporary Password (min 8 chars) *</label>
                <input required type="password" minLength={8} className="admin-input" style={{ width: '100%' }} value={newRep.password} onChange={e => setNewRep({ ...newRep, password: e.target.value })} placeholder="••••••••" />
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Phone</label>
                  <input className="admin-input" style={{ width: '100%' }} value={newRep.phone} onChange={e => setNewRep({ ...newRep, phone: e.target.value })} placeholder="(615) 555-0199" />
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Commission (%)</label>
                  <input required type="number" min="1" max="50" className="admin-input" style={{ width: '100%' }} value={newRep.commissionPercent} onChange={e => setNewRep({ ...newRep, commissionPercent: Number(e.target.value) })} />
                </div>
              </div>
              <button type="submit" className="btn btn-primary" style={{ marginTop: 8, justifyContent: 'center' }} disabled={creatingRep}>
                {creatingRep ? 'Creating Account...' : 'Create Ad Sales Rep →'}
              </button>
            </form>
          </div>
        </div>
      )}

      {/* Modal: Live In-App Ad Preview & Review Controls */}
      {previewAd && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.85)', backdropFilter: 'blur(5px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <div className="card" style={{ width: '100%', maxWidth: 500, padding: 24, position: 'relative' }}>
            <button onClick={() => setPreviewAd(null)} style={{ position: 'absolute', top: 16, right: 16, background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', display: 'flex', padding: 4 }}><X size={18} /></button>
            <h3 style={{ fontSize: 16, fontWeight: 800, marginBottom: 6 }}>Live Mobile Ad Preview &amp; Review</h3>
            <p style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 14 }}>
              Targeting: ZIP {previewAd.zipCode} • {previewAd.consumerView || 'broker'} view • 15s cycle
            </p>

            {/* Mobile Banner Mock */}
            <div style={{ background: '#12141A', border: '1px solid var(--border-bright)', borderRadius: 12, padding: 14, display: 'flex', alignItems: 'center', gap: 12, boxShadow: '0 8px 24px rgba(0,0,0,0.5)' }}>
              <div style={{ width: 48, height: 48, borderRadius: 8, overflow: 'hidden', background: '#2A2E3D', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                {previewAd.imageUrl ? (
                  <img src={previewAd.imageUrl} alt="Logo" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                ) : (
                  <Building2 size={24} color="var(--text-muted)" />
                )}
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 2 }}>
                  <span style={{ fontWeight: 700, fontSize: 13, color: '#fff', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                    {previewAd.businessName || previewAd.title || 'Business Name'}
                  </span>
                  <span style={{ background: 'rgba(249,115,22,0.2)', color: 'var(--orange)', fontSize: 9, fontWeight: 800, padding: '1px 5px', borderRadius: 4 }}>
                    Ad
                  </span>
                </div>
                <div style={{ fontSize: 11, color: 'var(--text-secondary)', lineHeight: 1.3 }}>
                  {previewAd.description || 'Local real estate services in your area'}
                </div>
              </div>
              <div style={{ color: 'var(--text-muted)', display: 'flex' }}><X size={14} /></div>
            </div>

            {/* Metadata & Link Check */}
            <div style={{ marginTop: 16, padding: 12, borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', fontSize: 12, display: 'flex', flexDirection: 'column', gap: 6 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <span style={{ color: 'var(--text-muted)' }}>Destination Link:</span>
                {previewAd.destinationUrl ? (
                  <a href={previewAd.destinationUrl} target="_blank" rel="noopener noreferrer" style={{ color: 'var(--blue)', fontWeight: 600, display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                    Test Link <ExternalLink size={12} />
                  </a>
                ) : (
                  <span style={{ color: 'var(--red)' }}>No link provided</span>
                )}
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                <span style={{ color: 'var(--text-muted)' }}>E-Signature:</span>
                <span style={{ color: previewAd.contractAccepted ? 'var(--green)' : 'var(--text-secondary)', fontWeight: 600 }}>
                  {previewAd.contractAccepted ? `Signed by ${previewAd.contractSignedName}` : 'Not recorded'}
                </span>
              </div>
              {previewAd.rejectionReason && (
                <div style={{ color: 'var(--red)', marginTop: 4 }}>
                  Denial Reason: {previewAd.rejectionReason}
                </div>
              )}
            </div>

            {/* Review Actions */}
            <div style={{ marginTop: 18, display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 8 }}>
              {isAdmin ? (
                <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                  {!previewAd.active && (
                    <button className="btn btn-primary btn-sm" onClick={() => handleApproveAd(previewAd.id)}>
                      Approve &amp; Activate
                    </button>
                  )}
                  {!previewAd.active && previewAd.status !== 'waiting_payment' && (
                    <button className="btn btn-secondary btn-sm" onClick={() => handleMarkWaitingPayment(previewAd.id)}>
                      Waiting on Payment
                    </button>
                  )}
                  {previewAd.active && (
                    <button className="btn btn-secondary btn-sm" style={{ color: 'var(--yellow)' }} onClick={() => handlePauseAd(previewAd.id)}>
                      Pause
                    </button>
                  )}
                  {previewAd.status !== 'rejected' && !previewAd.active && (
                    <button
                      className="btn btn-danger btn-sm"
                      style={{ background: 'rgba(239,68,68,0.15)', color: 'var(--red)', border: '1px solid rgba(239,68,68,0.3)' }}
                      onClick={() => handleRejectAd(previewAd.id)}
                    >
                      Deny
                    </button>
                  )}
                </div>
              ) : (
                <div />
              )}
              <button className="btn btn-secondary btn-sm" onClick={() => setPreviewAd(null)}>Close</button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
