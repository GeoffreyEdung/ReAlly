'use client';

import { useEffect, useState, useMemo } from 'react';
import { db } from '@/lib/firebase';
import { 
  collection, 
  getDocs, 
  query, 
  orderBy, 
  doc, 
  updateDoc, 
  deleteDoc,
  addDoc, 
  serverTimestamp, 
  Timestamp 
} from 'firebase/firestore';
import { MousePointerClick, X, Building2 } from 'lucide-react';

interface AdItem {
  id: string;
  businessName?: string;
  title?: string;
  description?: string;
  imageUrl?: string;
  destinationUrl?: string;
  zipCode?: string;
  consumerView?: 'broker' | 'freelancer' | 'signWrangler';
  status?: string; // 'active' | 'pending' | 'past_due' | 'cancelled'
  active?: boolean;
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
  adRepName?: string;
  status?: string; // 'draft' | 'sent' | 'submitted' | 'approved'
  createdAt?: Timestamp;
}

export default function AdSalesControlCenter() {
  const [activeTab, setActiveTab] = useState<'inventory' | 'campaigns' | 'proposals' | 'commissions'>('inventory');
  const [ads, setAds] = useState<AdItem[]>([]);
  const [proposals, setProposals] = useState<ProposalItem[]>([]);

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
  });
  const [creatingProposal, setCreatingProposal] = useState(false);
  const [generatedLink, setGeneratedLink] = useState('');

  useEffect(() => {
    async function load() {
      try {
        // 1. Load Ads
        const adsSnap = await getDocs(collection(db, 'ads'));
        const adsList = adsSnap.docs.map(d => ({ id: d.id, ...d.data() } as AdItem));
        setAds(adsList);

        // 2. Load Proposals
        const propSnap = await getDocs(query(collection(db, 'adProposals'), orderBy('createdAt', 'desc')));
        const propList = propSnap.docs.map(d => ({ id: d.id, ...d.data() } as ProposalItem));
        setProposals(propList);
      } catch (err) {
        console.error('Failed to load ad data:', err);
      }
    }

    load();
  }, []);

  // PRD Section 1: Maximum 12 placements per ZIP (4 Broker, 4 Freelancer, 4 Sign Wrangler)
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
  const totalRepCommissions = totalMRR * 0.10; // PRD Section 9.3: 10% off the top of collected revenue
  const pendingApprovalsCount = ads.filter(a => a.status === 'pending').length;

  // Approve / Reject Actions (PRD Section 7)
  const handleApproveAd = async (adId: string) => {
    try {
      await updateDoc(doc(db, 'ads', adId), {
        status: 'active',
        active: true,
        updatedAt: serverTimestamp(),
      });
      setAds(prev => prev.map(a => a.id === adId ? { ...a, status: 'active', active: true } : a));
      alert('Ad approved and activated for 15-second in-app rotation!');
    } catch (err) {
      console.error(err);
      alert('Failed to approve ad.');
    }
  };

  const handleRejectAd = async (adId: string) => {
    const reason = prompt('Please provide feedback/reasons for requested revisions:');
    if (!reason) return;
    try {
      await updateDoc(doc(db, 'ads', adId), {
        status: 'rejected',
        active: false,
        rejectionReason: reason,
        updatedAt: serverTimestamp(),
      });
      setAds(prev => prev.map(a => a.id === adId ? { ...a, status: 'rejected', active: false } : a));
    } catch (err) {
      console.error(err);
      alert('Failed to reject ad.');
    }
  };

  const handleDeleteAd = async (adId: string, businessName?: string) => {
    const confirmDelete = window.confirm(
      `Are you sure you want to permanently delete the ad for "${businessName || 'this advertiser'}"?\n\nThis will remove it completely from rotation and delete the document from the database.`
    );
    if (!confirmDelete) return;

    try {
      await deleteDoc(doc(db, 'ads', adId));
      setAds(prev => prev.filter(a => a.id !== adId));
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

  // Create Proposal & Unique Link (PRD Section 4 & 5.3)
  const handleCreateProposal = async (e: React.FormEvent) => {
    e.preventDefault();
    if (newProposal.monthlyPrice < 50 || newProposal.monthlyPrice > 500) {
      alert('Admin pricing rules: Minimum price is $50/mo and maximum is $500/mo.');
      return;
    }

    setCreatingProposal(true);
    try {
      const docRef = await addDoc(collection(db, 'adProposals'), {
        businessName: newProposal.businessName,
        contactName: newProposal.contactName,
        contactEmail: newProposal.contactEmail,
        contactPhone: newProposal.contactPhone,
        zipCodes: [newProposal.zipCode],
        consumerViews: [newProposal.consumerView],
        monthlyPrice: Number(newProposal.monthlyPrice),
        adRepName: newProposal.adRepName,
        status: 'sent',
        createdAt: serverTimestamp(),
      });

      const uniqueUrl = `${window.location.origin}/sponsor-setup?proposalId=${docRef.id}`;
      setGeneratedLink(uniqueUrl);

      // Prepend to proposals list
      setProposals(prev => [
        {
          id: docRef.id,
          businessName: newProposal.businessName,
          contactName: newProposal.contactName,
          contactEmail: newProposal.contactEmail,
          contactPhone: newProposal.contactPhone,
          zipCodes: [newProposal.zipCode],
          consumerViews: [newProposal.consumerView],
          monthlyPrice: Number(newProposal.monthlyPrice),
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

  const triggerProposalEmail = (prop: ProposalItem, link: string) => {
    const subject = encodeURIComponent(`ReAlly Advertising Proposal — ${prop.zipCodes?.[0] || 'Local Market'} Placement`);
    const body = encodeURIComponent(
      `Hi ${prop.contactName || 'there'},\n\nThank you for your interest in advertising with ReAlly!\n\nHere is your proposed advertising package:\n• Target Market: ZIP ${prop.zipCodes?.join(', ')}\n• Consumer Audience: ${prop.consumerViews?.join(', ')}\n• Monthly Investment: $${prop.monthlyPrice}/mo\n• Display Format: 15-second rotating sponsored banner at the bottom of the mobile app\n\nYou can review your proposal, upload your business logo, and submit your ad creative directly through our secure self-service portal:\n${link}\n\nLet us know if you have any questions!\n\nBest regards,\n${prop.adRepName || 'The ReAlly Team'}`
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
        <button className="btn btn-primary btn-sm" onClick={() => { setIsProposalModalOpen(true); setGeneratedLink(''); }}>
          + Create Sponsor Proposal
        </button>
      </div>

      <div className="page-body">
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
            <div className="stat-value" style={{ color: pendingApprovalsCount > 0 ? 'var(--yellow)' : 'var(--text-secondary)' }}>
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
        <div style={{ display: 'flex', gap: 8, borderBottom: '1px solid var(--border)', paddingBottom: 12, marginBottom: 20 }}>
          {[
            { id: 'inventory' as const, label: 'ZIP Inventory Matrix' },
            { id: 'campaigns' as const, label: `Campaign Approvals (${ads.length})` },
            { id: 'proposals' as const, label: `Sponsor Proposals (${proposals.length})` },
            { id: 'commissions' as const, label: 'Rep Commissions' },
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

        {/* TAB 1: ZIP Inventory Matrix */}
        {activeTab === 'inventory' && (
          <div className="card">
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 20 }}>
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
                  style={{ width: 110, padding: '6px 10px', background: 'var(--bg-elevated)', border: '1px solid var(--border)', borderRadius: 6, color: '#fff', fontSize: 14, fontWeight: 700 }}
                />
              </div>
            </div>

            {/* Matrix Columns */}
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 16 }}>
              {/* Broker View */}
              <div style={{ background: 'var(--bg-elevated)', padding: 16, borderRadius: 12, border: '1px solid var(--border)' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
                  <span style={{ fontWeight: 700, fontSize: 14 }}>Broker View</span>
                  <span className="badge badge-orange">{brokerSlots.length}/4 Sold</span>
                </div>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {[1, 2, 3, 4].map(slotNum => {
                    const ad = brokerSlots[slotNum - 1];
                    return (
                      <div key={slotNum} style={{ padding: 10, borderRadius: 8, border: '1px solid var(--border)', background: ad ? 'rgba(249,115,22,0.1)' : 'rgba(255,255,255,0.02)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <div>
                          <div style={{ fontSize: 12, fontWeight: 600 }}>Slot #{slotNum}: {ad ? (ad.businessName || ad.title) : 'Available'}</div>
                          {ad && <div style={{ fontSize: 11, color: 'var(--green)' }}>${ad.monthlyPrice || 150}/mo</div>}
                        </div>
                        {ad ? (
                          <div style={{ display: 'flex', gap: 6 }}>
                            <button onClick={() => setPreviewAd(ad)} className="btn btn-secondary btn-sm" style={{ padding: '3px 8px', fontSize: 11 }}>Preview</button>
                            <button 
                              onClick={() => handleDeleteAd(ad.id, ad.businessName || ad.sponsorEmail)} 
                              className="btn btn-danger btn-sm" 
                              style={{ padding: '3px 8px', fontSize: 11, background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                            >
                              Delete
                            </button>
                          </div>
                        ) : (
                          <button
                            onClick={() => {
                              setNewProposal(prev => ({
                                ...prev,
                                zipCode: searchZip,
                                consumerView: 'broker',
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

              {/* Freelancer View */}
              <div style={{ background: 'var(--bg-elevated)', padding: 16, borderRadius: 12, border: '1px solid var(--border)' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
                  <span style={{ fontWeight: 700, fontSize: 14 }}>Freelancer / Ally View</span>
                  <span className="badge badge-green">{freelancerSlots.length}/4 Sold</span>
                </div>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {[1, 2, 3, 4].map(slotNum => {
                    const ad = freelancerSlots[slotNum - 1];
                    return (
                      <div key={slotNum} style={{ padding: 10, borderRadius: 8, border: '1px solid var(--border)', background: ad ? 'rgba(34,197,94,0.1)' : 'rgba(255,255,255,0.02)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <div>
                          <div style={{ fontSize: 12, fontWeight: 600 }}>Slot #{slotNum}: {ad ? (ad.businessName || ad.title) : 'Available'}</div>
                          {ad && <div style={{ fontSize: 11, color: 'var(--green)' }}>${ad.monthlyPrice || 150}/mo</div>}
                        </div>
                        {ad ? (
                          <div style={{ display: 'flex', gap: 6 }}>
                            <button onClick={() => setPreviewAd(ad)} className="btn btn-secondary btn-sm" style={{ padding: '3px 8px', fontSize: 11 }}>Preview</button>
                            <button 
                              onClick={() => handleDeleteAd(ad.id, ad.businessName || ad.sponsorEmail)} 
                              className="btn btn-danger btn-sm" 
                              style={{ padding: '3px 8px', fontSize: 11, background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                            >
                              Delete
                            </button>
                          </div>
                        ) : (
                          <button
                            onClick={() => {
                              setNewProposal(prev => ({
                                ...prev,
                                zipCode: searchZip,
                                consumerView: 'freelancer',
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

              {/* Sign Wrangler View */}
              <div style={{ background: 'var(--bg-elevated)', padding: 16, borderRadius: 12, border: '1px solid var(--border)' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
                  <span style={{ fontWeight: 700, fontSize: 14 }}>Sign Wrangler View</span>
                  <span className="badge badge-blue">{wranglerSlots.length}/4 Sold</span>
                </div>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
                  {[1, 2, 3, 4].map(slotNum => {
                    const ad = wranglerSlots[slotNum - 1];
                    return (
                      <div key={slotNum} style={{ padding: 10, borderRadius: 8, border: '1px solid var(--border)', background: ad ? 'rgba(59,130,246,0.1)' : 'rgba(255,255,255,0.02)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <div>
                          <div style={{ fontSize: 12, fontWeight: 600 }}>Slot #{slotNum}: {ad ? (ad.businessName || ad.title) : 'Available'}</div>
                          {ad && <div style={{ fontSize: 11, color: 'var(--green)' }}>${ad.monthlyPrice || 150}/mo</div>}
                        </div>
                        {ad ? (
                          <div style={{ display: 'flex', gap: 6 }}>
                            <button onClick={() => setPreviewAd(ad)} className="btn btn-secondary btn-sm" style={{ padding: '3px 8px', fontSize: 11 }}>Preview</button>
                            <button 
                              onClick={() => handleDeleteAd(ad.id, ad.businessName || ad.sponsorEmail)} 
                              className="btn btn-danger btn-sm" 
                              style={{ padding: '3px 8px', fontSize: 11, background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                            >
                              Delete
                            </button>
                          </div>
                        ) : (
                          <button
                            onClick={() => {
                              setNewProposal(prev => ({
                                ...prev,
                                zipCode: searchZip,
                                consumerView: 'signWrangler',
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
            </div>
          </div>
        )}

        {/* TAB 2: Campaigns & Creative Review */}
        {activeTab === 'campaigns' && (
          <div className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 16 }}>
              <input
                className="admin-input"
                placeholder="Search campaigns by business or ZIP…"
                value={campaignSearch}
                onChange={e => setCampaignSearch(e.target.value)}
                style={{ maxWidth: 320 }}
              />
              <select className="filter-select" value={statusFilter} onChange={e => setStatusFilter(e.target.value)}>
                <option value="all">All Statuses</option>
                <option value="active">Active (Rotating)</option>
                <option value="pending">Pending Review</option>
                <option value="rejected">Rejected / Needs Revision</option>
              </select>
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
                      if (statusFilter !== 'all' && (a.status || 'pending').toLowerCase() !== statusFilter) return false;
                      if (campaignSearch) {
                        const q = campaignSearch.toLowerCase();
                        return (a.businessName || a.title || '').toLowerCase().includes(q) || (a.zipCode || '').includes(q);
                      }
                      return true;
                    })
                    .map(ad => (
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
                              <div style={{ fontWeight: 600, fontSize: 13.5 }}>{ad.businessName || ad.title || 'Untitled Ad'}</div>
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
                        <td style={{ color: 'var(--green)', fontWeight: 600 }}>${ad.monthlyPrice || 150}/mo</td>
                        <td>
                          <span className={`badge ${ad.active ? 'badge-green' : ad.status === 'pending' ? 'badge-yellow' : 'badge-red'}`}>
                            {ad.active ? 'Active' : (ad.status || 'Pending')}
                          </span>
                        </td>
                        <td style={{ fontSize: 12 }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: 4 }}>
                            <MousePointerClick size={13} /> {ad.clicks || 0} Clicks
                          </div>
                        </td>
                        <td>
                          <div style={{ display: 'flex', gap: 8 }}>
                            <button className="btn btn-secondary btn-sm" onClick={() => setPreviewAd(ad)}>Preview</button>
                            {!ad.active && (
                              <button className="btn btn-primary btn-sm" onClick={() => handleApproveAd(ad.id)}>Approve</button>
                            )}
                            {ad.active && (
                              <button className="btn btn-danger btn-sm" onClick={() => handleRejectAd(ad.id)}>Pause</button>
                            )}
                            <button 
                              className="btn btn-danger btn-sm" 
                              style={{ background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                              onClick={() => handleDeleteAd(ad.id, ad.businessName || ad.sponsorEmail)}
                            >
                              Delete
                            </button>
                          </div>
                        </td>
                      </tr>
                    ))}
                </tbody>
              </table>
            </div>
          </div>
        )}

        {/* TAB 3: Proposals & Setup Links */}
        {activeTab === 'proposals' && (
          <div className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
              <h3 style={{ fontSize: 16, fontWeight: 700 }}>Sales Proposals & Self-Service Setup Links</h3>
              <button className="btn btn-primary btn-sm" onClick={() => { setIsProposalModalOpen(true); setGeneratedLink(''); }}>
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
                    <th>Setup Link & Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {proposals.map(p => {
                    const setupUrl = typeof window !== 'undefined' ? `${window.location.origin}/sponsor-setup?proposalId=${p.id}` : '';
                    return (
                      <tr key={p.id}>
                        <td style={{ fontWeight: 600 }}>{p.businessName}</td>
                        <td>
                          <div style={{ fontSize: 12 }}>{p.contactName}</div>
                          <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>{p.contactEmail}</div>
                        </td>
                        <td style={{ fontWeight: 700, color: 'var(--blue)' }}>{p.zipCodes?.join(', ')}</td>
                        <td><span className="badge badge-orange">{p.consumerViews?.join(', ')}</span></td>
                        <td style={{ color: 'var(--green)', fontWeight: 600 }}>${p.monthlyPrice}/mo</td>
                        <td style={{ fontSize: 12 }}>{p.adRepName || 'Admin'}</td>
                        <td>
                          <div style={{ display: 'flex', gap: 8 }}>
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
                              className="btn btn-primary btn-sm"
                              onClick={() => triggerProposalEmail(p, setupUrl)}
                            >
                              Email Proposal
                            </button>
                            <button
                              className="btn btn-danger btn-sm"
                              style={{ background: 'rgba(239, 68, 68, 0.15)', color: 'var(--red)', border: '1px solid rgba(239, 68, 68, 0.3)' }}
                              onClick={() => handleDeleteProposal(p.id, p.businessName)}
                            >
                              Delete
                            </button>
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
              Per PRD Section 9.3: Sales reps receive 10% commission off the top of collected advertising revenue.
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
                    const price = ad.monthlyPrice || 150;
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
      </div>

      {/* Modal: New Proposal */}
      {isProposalModalOpen && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.85)', backdropFilter: 'blur(5px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <div className="card" style={{ width: '100%', maxWidth: 520, padding: 28, position: 'relative' }}>
            <button onClick={() => setIsProposalModalOpen(false)} style={{ position: 'absolute', top: 20, right: 20, background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', display: 'flex', padding: 4 }}><X size={18} /></button>
            <h2 style={{ fontSize: 18, fontWeight: 800, marginBottom: 6 }}>Create Advertising Proposal</h2>
            <p style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 20 }}>
              Build an agreed proposal for a prospective sponsor within admin pricing limits ($50 - $500/mo).
            </p>

            {generatedLink ? (
              <div style={{ background: 'var(--bg-elevated)', padding: 20, borderRadius: 12, border: '1px solid var(--border)' }}>
                <div style={{ fontSize: 14, fontWeight: 700, color: 'var(--green)', marginBottom: 8 }}>Proposal Created Successfully</div>
                <p style={{ fontSize: 12, color: 'var(--text-secondary)', marginBottom: 12 }}>
                  Share this unique link with the advertiser to let them upload their creative and review their agreed pricing:
                </p>
                <input readOnly value={generatedLink} style={{ width: '100%', padding: '10px 12px', borderRadius: 6, background: '#000', border: '1px solid var(--border)', color: '#fff', fontSize: 12, marginBottom: 12 }} />
                <button
                  className="btn btn-primary"
                  style={{ width: '100%', justifyContent: 'center' }}
                  onClick={() => {
                    navigator.clipboard.writeText(generatedLink);
                    alert('Copied setup link!');
                  }}
                >
                  Copy Setup Link
                </button>
              </div>
            ) : (
              <form onSubmit={handleCreateProposal} style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Prospect Business Name *</label>
                  <input required className="admin-input" style={{ width: '100%' }} placeholder="e.g. Franklin Title & Escrow" value={newProposal.businessName} onChange={e => setNewProposal({...newProposal, businessName: e.target.value})} />
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Contact Name *</label>
                    <input required className="admin-input" style={{ width: '100%' }} placeholder="Jane Doe" value={newProposal.contactName} onChange={e => setNewProposal({...newProposal, contactName: e.target.value})} />
                  </div>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Contact Email *</label>
                    <input required type="email" className="admin-input" style={{ width: '100%' }} placeholder="jane@franklintitle.com" value={newProposal.contactEmail} onChange={e => setNewProposal({...newProposal, contactEmail: e.target.value})} />
                  </div>
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Target ZIP Code *</label>
                    <input required className="admin-input" style={{ width: '100%' }} placeholder="37064" value={newProposal.zipCode} onChange={e => setNewProposal({...newProposal, zipCode: e.target.value})} />
                  </div>
                  <div>
                    <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Consumer View *</label>
                    <select className="filter-select" style={{ width: '100%' }} value={newProposal.consumerView} onChange={e => setNewProposal({...newProposal, consumerView: e.target.value})}>
                      <option value="broker">Broker View</option>
                      <option value="freelancer">Freelancer View</option>
                      <option value="signWrangler">Sign Wrangler View</option>
                    </select>
                  </div>
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Agreed Monthly Price ($50 - $500) *</label>
                  <input required type="number" min="50" max="500" className="admin-input" style={{ width: '100%' }} value={newProposal.monthlyPrice} onChange={e => setNewProposal({...newProposal, monthlyPrice: Number(e.target.value)})} />
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, marginBottom: 4 }}>Assigned Sales Rep</label>
                  <input className="admin-input" style={{ width: '100%' }} value={newProposal.adRepName} onChange={e => setNewProposal({...newProposal, adRepName: e.target.value})} />
                </div>
                <button type="submit" className="btn btn-primary" style={{ marginTop: 8, justifyContent: 'center' }} disabled={creatingProposal}>
                  {creatingProposal ? 'Generating...' : 'Save Proposal & Get Link →'}
                </button>
              </form>
            )}
          </div>
        </div>
      )}

      {/* Modal: Live In-App Ad Preview */}
      {previewAd && (
        <div style={{ position: 'fixed', inset: 0, background: 'rgba(5,6,8,0.85)', backdropFilter: 'blur(5px)', zIndex: 9999, display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 20 }}>
          <div className="card" style={{ width: '100%', maxWidth: 460, padding: 24, position: 'relative' }}>
            <button onClick={() => setPreviewAd(null)} style={{ position: 'absolute', top: 16, right: 16, background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', display: 'flex', padding: 4 }}><X size={18} /></button>
            <h3 style={{ fontSize: 16, fontWeight: 800, marginBottom: 12 }}>Live Mobile Ad Rendering</h3>
            <p style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 16 }}>
              Targeting: ZIP {previewAd.zipCode} • {previewAd.consumerView || 'broker'} view • 15s cycle
            </p>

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

            <div style={{ marginTop: 20, textAlign: 'right' }}>
              <button className="btn btn-secondary btn-sm" onClick={() => setPreviewAd(null)}>Close Preview</button>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
