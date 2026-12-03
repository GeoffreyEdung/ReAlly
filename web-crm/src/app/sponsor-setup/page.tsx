'use client';

import { Suspense, useState, useEffect } from 'react';
import { useSearchParams } from 'next/navigation';
import { db } from '@/lib/firebase';
import { doc, getDoc, setDoc, updateDoc, serverTimestamp } from 'firebase/firestore';
import { CheckCircle2, MapPin, Eye, CreditCard, Smartphone, Building2, X } from 'lucide-react';

interface ProposalData {
  businessName?: string;
  contactName?: string;
  contactEmail?: string;
  contactPhone?: string;
  websiteUrl?: string;
  zipCodes?: string[];
  consumerViews?: string[];
  monthlyPrice?: number;
  adRepId?: string;
  adRepName?: string;
  status?: string;
  isTestAd?: boolean;
}

function SponsorSetupContent() {
  const searchParams = useSearchParams();
  const proposalId = searchParams.get('proposalId') || searchParams.get('id') || '';

  const [loading, setLoading] = useState(true);
  const [proposal, setProposal] = useState<ProposalData | null>(null);
  const [step, setStep] = useState<number>(1);
  const [submitting, setSubmitting] = useState(false);
  const [submitted, setSubmitted] = useState(false);

  // Form fields
  const [businessName, setBusinessName] = useState('');
  const [contactName, setContactName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [websiteUrl, setWebsiteUrl] = useState('');
  const [description, setDescription] = useState('');
  const [imageUrl, setImageUrl] = useState('');
  const [destinationUrl, setDestinationUrl] = useState('');
  const [imagePreview, setImagePreview] = useState<string>('');
  const [contractAccepted, setContractAccepted] = useState(false);
  const [contractSignedName, setContractSignedName] = useState('');

  useEffect(() => {
    async function fetchProposal() {
      if (!proposalId) {
        setLoading(false);
        return;
      }
      try {
        const snap = await getDoc(doc(db, 'adProposals', proposalId));
        if (snap.exists()) {
          const data = snap.data() as ProposalData;
          setProposal(data);
          setBusinessName(data.businessName || '');
          setContactName(data.contactName || '');
          setEmail(data.contactEmail || '');
          setPhone(data.contactPhone || '');
          setWebsiteUrl(data.websiteUrl || '');
          setDestinationUrl(data.websiteUrl || '');
        }
      } catch (err) {
        console.error('Failed to load proposal:', err);
      } finally {
        setLoading(false);
      }
    }
    fetchProposal();
  }, [proposalId]);

  // Handle local image file preview
  const handleImageFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (file) {
      const reader = new FileReader();
      reader.onload = () => {
        const result = reader.result as string;
        setImagePreview(result);
        setImageUrl(result); // In production, upload to Firebase Storage or URL
      };
      reader.readAsDataURL(file);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!contractAccepted || !contractSignedName.trim()) {
      alert('Please type your full name and accept the Sponsorship Agreement to continue.');
      return;
    }
    setSubmitting(true);
    try {
      const adDocId = proposalId || `ad_${Date.now()}`;
      const zip = proposal?.zipCodes?.[0] || '37064';
      const view = proposal?.consumerViews?.[0] || 'broker';
      const safeImageUrl =
        imageUrl.trim().length > 0 && imageUrl.trim().length <= 950
          ? imageUrl.trim()
          : 'https://images.unsplash.com/photo-1560518883-ce09059eeffa?w=200&h=200&fit=crop';

      // 1. Create or update the ad record in Firestore
      await setDoc(doc(db, 'ads', adDocId), {
        businessName: businessName.trim(),
        title: businessName.trim(),
        description: description.trim() || 'Local real estate services in your area',
        imageUrl: safeImageUrl,
        destinationUrl: (destinationUrl.trim() || websiteUrl.trim() || 'https://yourreally.com'),
        zipCode: zip,
        consumerView: view,
        status: 'pending', // Pending Admin/Rep approval
        active: false,
        isTestAd: Boolean(proposal?.isTestAd),
        paymentStatus: proposal?.isTestAd ? 'test_comp' : 'waiting_payment',
        monthlyPrice: proposal?.isTestAd ? 0 : (proposal?.monthlyPrice || 150),
        adRepId: proposal?.adRepId || 'admin',
        adRepName: proposal?.adRepName || 'Admin',
        sponsorName: contactName.trim(),
        sponsorEmail: email.trim(),
        sponsorPhone: phone.trim(),
        contractAccepted: true,
        contractSignedName: contractSignedName.trim(),
        contractSignedAt: serverTimestamp(),
        clicks: 0,
        impressions: 0,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      }, { merge: true });

      // 2. Update proposal status & e-signature if proposalId exists
      if (proposalId) {
        await updateDoc(doc(db, 'adProposals', proposalId), {
          status: 'submitted',
          submittedAt: serverTimestamp(),
          contractAccepted: true,
          contractSignedName: contractSignedName.trim(),
          contractSignedAt: serverTimestamp(),
          adId: adDocId,
        }).catch(() => {});
      }

      setSubmitted(true);
    } catch (err) {
      console.error(err);
      alert('Failed to submit advertising creative. Please try again.');
    } finally {
      setSubmitting(false);
    }
  };

  if (loading) {
    return (
      <div style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', background: 'var(--bg-base)', color: 'var(--text-secondary)' }}>
        Loading proposal details...
      </div>
    );
  }

  if (submitted) {
    return (
      <div style={{ minHeight: '100vh', display: 'flex', alignItems: 'center', justifyContent: 'center', background: 'var(--bg-base)', padding: 24 }}>
        <div style={{ maxWidth: 560, width: '100%', background: 'var(--bg-surface)', border: '1px solid var(--border-bright)', borderRadius: 'var(--radius)', padding: 40, textAlign: 'center' }}>
          <div style={{ display: 'flex', justifyContent: 'center', marginBottom: 16 }}>
            <CheckCircle2 size={54} color="var(--orange)" />
          </div>
          <h2 style={{ fontSize: 24, fontWeight: 700, color: 'var(--text-primary)', marginBottom: 12 }}>Ad Creative Submitted!</h2>
          <p style={{ color: 'var(--text-secondary)', fontSize: 15, lineHeight: 1.6, marginBottom: 28 }}>
            Thank you, <strong>{businessName}</strong>! Your advertising placement has been successfully submitted to the ReAlly team for creative review.
          </p>
          <div style={{ background: 'var(--bg-elevated)', borderRadius: 12, padding: 18, border: '1px solid var(--border)', textAlign: 'left', marginBottom: 28 }}>
            <div style={{ fontSize: 13, color: 'var(--text-muted)', marginBottom: 6 }}>Campaign Summary:</div>
            <div style={{ fontSize: 14, color: 'var(--text-primary)', marginBottom: 6, display: 'flex', alignItems: 'center', gap: 6 }}><MapPin size={15} color="var(--orange)" /> <strong>Target ZIP:</strong> {proposal?.zipCodes?.join(', ') || '37064'}</div>
            <div style={{ fontSize: 14, color: 'var(--text-primary)', marginBottom: 6, display: 'flex', alignItems: 'center', gap: 6 }}><Eye size={15} color="var(--blue)" /> <strong>App View:</strong> {proposal?.consumerViews?.map(v => v === 'broker' ? 'Broker View' : v === 'freelancer' ? 'Freelancer View' : 'Sign Wrangler View').join(', ') || 'Broker View'}</div>
            <div style={{ fontSize: 14, color: 'var(--text-primary)', display: 'flex', alignItems: 'center', gap: 6 }}><CreditCard size={15} color="var(--green)" /> <strong>Agreed Rate:</strong> ${proposal?.monthlyPrice || 150}/mo (15-second rotation)</div>
          </div>
          <p style={{ fontSize: 13, color: 'var(--text-muted)' }}>
            You will receive an email confirmation once your placement is approved and activated. Questions? Reach out to support@yourreally.com.
          </p>
        </div>
      </div>
    );
  }

  return (
    <div style={{ minHeight: '100vh', background: 'var(--bg-base)', color: 'var(--text-primary)', padding: '40px 20px' }}>
      <div style={{ maxWidth: 840, margin: '0 auto' }}>
        {/* Header */}
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 32 }}>
          <div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 6 }}>
              <span style={{ fontSize: 22, fontWeight: 800, color: 'var(--orange)' }}>ReAlly</span>
              <span style={{ fontSize: 12, background: 'var(--orange-dim)', color: 'var(--orange)', padding: '2px 8px', borderRadius: 6, fontWeight: 600 }}>Sponsor Portal</span>
            </div>
            <h1 style={{ fontSize: 26, fontWeight: 800 }}>Advertising Self-Service Setup</h1>
          </div>
          {proposal?.monthlyPrice && (
            <div style={{ textAlign: 'right', background: 'var(--bg-surface)', padding: '10px 16px', borderRadius: 12, border: '1px solid var(--border)' }}>
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>Agreed Investment</div>
              <div style={{ fontSize: 20, fontWeight: 800, color: 'var(--green)' }}>${proposal.monthlyPrice}<span style={{ fontSize: 12, color: 'var(--text-muted)' }}>/mo</span></div>
            </div>
          )}
        </div>

        {/* Steps Nav */}
        <div style={{ display: 'flex', gap: 8, marginBottom: 32 }}>
          {[
            { num: 1, label: '1. Business Info' },
            { num: 2, label: '2. Creative & Preview' },
            { num: 3, label: '3. Terms & Review' },
          ].map(s => (
            <button
              key={s.num}
              type="button"
              onClick={() => setStep(s.num)}
              style={{
                flex: 1,
                padding: '12px 16px',
                borderRadius: 10,
                border: step === s.num ? '1px solid var(--orange)' : '1px solid var(--border)',
                background: step === s.num ? 'var(--orange-dim)' : 'var(--bg-surface)',
                color: step === s.num ? 'var(--orange)' : 'var(--text-muted)',
                fontWeight: 600,
                fontSize: 13,
                cursor: 'pointer',
                transition: 'all 0.2s',
              }}
            >
              {s.label}
            </button>
          ))}
        </div>

        {/* Form Container */}
        <form onSubmit={handleSubmit} style={{ background: 'var(--bg-surface)', border: '1px solid var(--border)', borderRadius: 'var(--radius)', padding: 32 }}>
          {step === 1 && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
              <h2 style={{ fontSize: 18, fontWeight: 700, marginBottom: 4 }}>Business Information</h2>
              <p style={{ color: 'var(--text-secondary)', fontSize: 14 }}>Enter your organization details as they should appear on your invoice and campaign records.</p>

              <div>
                <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Business Name *</label>
                <input
                  required
                  type="text"
                  placeholder="e.g. Franklin Title & Escrow"
                  value={businessName}
                  onChange={e => setBusinessName(e.target.value)}
                  style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                />
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Contact Name *</label>
                  <input
                    required
                    type="text"
                    placeholder="e.g. Jane Doe"
                    value={contactName}
                    onChange={e => setContactName(e.target.value)}
                    style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                  />
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Email Address *</label>
                  <input
                    required
                    type="email"
                    placeholder="jane@franklintitle.com"
                    value={email}
                    onChange={e => setEmail(e.target.value)}
                    style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                  />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Phone Number *</label>
                  <input
                    required
                    type="tel"
                    placeholder="(615) 555-0199"
                    value={phone}
                    onChange={e => setPhone(e.target.value)}
                    style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                  />
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Company Website *</label>
                  <input
                    required
                    type="url"
                    placeholder="https://franklintitle.com"
                    value={websiteUrl}
                    onChange={e => {
                      setWebsiteUrl(e.target.value);
                      if (!destinationUrl) setDestinationUrl(e.target.value);
                    }}
                    style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                  />
                </div>
              </div>

              <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: 12 }}>
                <button
                  type="button"
                  onClick={() => setStep(2)}
                  style={{ background: 'var(--orange)', color: '#fff', border: 'none', padding: '12px 24px', borderRadius: 8, fontWeight: 700, cursor: 'pointer' }}
                >
                  Continue to Creative Setup →
                </button>
              </div>
            </div>
          )}

          {step === 2 && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 24 }}>
              <h2 style={{ fontSize: 18, fontWeight: 700, marginBottom: 4 }}>Ad Creative & Live Preview</h2>
              <p style={{ color: 'var(--text-secondary)', fontSize: 14 }}>
                Your ad appears along the bottom of the consumer app in your designated ZIP codes, rotating on a 15-second cycle.
              </p>

              <div>
                <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Logo / Feature Image</label>
                <input
                  type="file"
                  accept="image/*"
                  onChange={handleImageFileChange}
                  style={{ display: 'block', marginBottom: 8, fontSize: 13, color: 'var(--text-muted)' }}
                />
                <input
                  type="url"
                  placeholder="Or paste an image URL (e.g. https://...)"
                  value={imageUrl}
                  onChange={e => {
                    setImageUrl(e.target.value);
                    setImagePreview(e.target.value);
                  }}
                  style={{ width: '100%', padding: '10px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 13 }}
                />
              </div>

              <div>
                <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Short Advertising Description (Max 90 chars) *</label>
                <textarea
                  required
                  maxLength={90}
                  rows={2}
                  placeholder="e.g. Fast, reliable title and closing services in Williamson County."
                  value={description}
                  onChange={e => setDescription(e.target.value)}
                  style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14, resize: 'none' }}
                />
                <div style={{ textAlign: 'right', fontSize: 11, color: 'var(--text-muted)', marginTop: 4 }}>{description.length}/90 characters</div>
              </div>

              <div>
                <label style={{ display: 'block', fontSize: 13, fontWeight: 600, marginBottom: 6 }}>Destination Click URL *</label>
                <input
                  required
                  type="url"
                  placeholder="https://franklintitle.com/contact"
                  value={destinationUrl}
                  onChange={e => setDestinationUrl(e.target.value)}
                  style={{ width: '100%', padding: '12px 14px', borderRadius: 8, background: 'var(--bg-elevated)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                />
                <span style={{ fontSize: 11, color: 'var(--text-muted)' }}>When a user taps your banner in the app, they will be securely directed to this link.</span>
              </div>

              {/* LIVE MOBILE PREVIEW */}
              <div style={{ marginTop: 12 }}>
                <div style={{ fontSize: 13, fontWeight: 700, color: 'var(--orange)', marginBottom: 8, display: 'flex', alignItems: 'center', gap: 6 }}>
                  <Smartphone size={14} /> Live In-App Banner Preview:
                </div>
                <div style={{
                  background: '#12141A',
                  border: '1px solid var(--border-bright)',
                  borderRadius: 14,
                  padding: 16,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 12,
                  boxShadow: '0 8px 24px rgba(0,0,0,0.4)',
                }}>
                  <div style={{
                    width: 50,
                    height: 50,
                    borderRadius: 8,
                    overflow: 'hidden',
                    background: '#2A2E3D',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    flexShrink: 0,
                  }}>
                    {imagePreview || imageUrl ? (
                      <img src={imagePreview || imageUrl} alt="Logo" style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                    ) : (
                      <Building2 size={24} color="var(--text-muted)" />
                    )}
                  </div>
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 2 }}>
                      <span style={{ fontWeight: 700, fontSize: 13, color: '#fff', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                        {businessName || 'Your Business Name'}
                      </span>
                      <span style={{ background: 'rgba(249, 115, 22, 0.2)', color: 'var(--orange)', fontSize: 9, fontWeight: 800, padding: '1px 5px', borderRadius: 4 }}>
                        Ad
                      </span>
                    </div>
                    <div style={{ fontSize: 11, color: 'var(--text-secondary)', lineHeight: 1.3, display: '-webkit-box', WebkitLineClamp: 2, WebkitBoxOrient: 'vertical', overflow: 'hidden' }}>
                      {description || 'Your brief promotional tagline will be highlighted here.'}
                    </div>
                  </div>
                  <div style={{ color: 'var(--text-muted)', display: 'flex', padding: 4, cursor: 'pointer' }} title="Dismiss button">
                    <X size={14} />
                  </div>
                </div>
              </div>

              <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 12 }}>
                <button
                  type="button"
                  onClick={() => setStep(1)}
                  style={{ background: 'transparent', color: 'var(--text-muted)', border: '1px solid var(--border)', padding: '12px 20px', borderRadius: 8, fontWeight: 600, cursor: 'pointer' }}
                >
                  ← Back
                </button>
                <button
                  type="button"
                  onClick={() => setStep(3)}
                  style={{ background: 'var(--orange)', color: '#fff', border: 'none', padding: '12px 24px', borderRadius: 8, fontWeight: 700, cursor: 'pointer' }}
                >
                  Review Terms & Submit →
                </button>
              </div>
            </div>
          )}

          {step === 3 && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 24 }}>
              <h2 style={{ fontSize: 18, fontWeight: 700, marginBottom: 4 }}>Review Campaign & Terms</h2>

              <div style={{ background: 'var(--bg-elevated)', borderRadius: 12, padding: 20, border: '1px solid var(--border)' }}>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16, marginBottom: 16 }}>
                  <div>
                    <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>Business Name</div>
                    <div style={{ fontSize: 15, fontWeight: 600 }}>{businessName}</div>
                  </div>
                  <div>
                    <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>Monthly Investment</div>
                    <div style={{ fontSize: 18, fontWeight: 700, color: 'var(--green)' }}>${proposal?.monthlyPrice || 150} / month</div>
                  </div>
                </div>
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 16 }}>
                  <div>
                    <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>Target ZIP Code(s)</div>
                    <div style={{ fontSize: 14, fontWeight: 600 }}>{proposal?.zipCodes?.join(', ') || '37064'}</div>
                  </div>
                  <div>
                    <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>App Placement View</div>
                    <div style={{ fontSize: 14, fontWeight: 600 }}>
                      {proposal?.consumerViews?.map(v => v === 'broker' ? 'Broker View' : v === 'freelancer' ? 'Freelancer View' : 'Sign Wrangler View').join(', ') || 'Broker View'}
                    </div>
                  </div>
                </div>
              </div>

              <div style={{ fontSize: 13, color: 'var(--text-secondary)', lineHeight: 1.6, background: 'rgba(255,255,255,0.02)', padding: 16, borderRadius: 10, border: '1px solid var(--border)' }}>
                <strong>Advertising Terms &amp; Conditions:</strong>
                <ul style={{ paddingLeft: 18, marginTop: 8, display: 'flex', flexDirection: 'column', gap: 6 }}>
                  <li>Your ad will rotate on a 15-second cycle with a maximum of 4 active advertisers per consumer view in your selected ZIP code.</li>
                  <li>All creative materials are subject to review by the ReAlly compliance team prior to activation.</li>
                  <li>{proposal?.isTestAd ? 'This is a Comp / Test Campaign ($0.00) for internal preview and QA testing.' : `Billing is recurring monthly ($${proposal?.monthlyPrice || 150}/mo). You may pause or modify your campaign with 7 days notice prior to renewal.`}</li>
                  <li>Placements that fail to process recurring payment will be moved to Waiting on Payment and paused from rotation.</li>
                </ul>
              </div>

              <div style={{ background: 'var(--bg-elevated)', padding: 18, borderRadius: 10, border: '1px solid var(--border-bright)', display: 'flex', flexDirection: 'column', gap: 12 }}>
                <div style={{ fontSize: 13, fontWeight: 700, color: '#fff' }}>Electronic Signature &amp; Acceptance</div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 600, color: 'var(--text-secondary)', marginBottom: 6 }}>
                    Typed Full Legal Name (E-Signature) *
                  </label>
                  <input
                    required
                    value={contractSignedName}
                    onChange={e => setContractSignedName(e.target.value)}
                    placeholder="e.g. Jane Doe"
                    style={{ width: '100%', padding: '10px 12px', borderRadius: 6, background: 'var(--bg-surface)', border: '1px solid var(--border)', color: '#fff', fontSize: 14 }}
                  />
                </div>
                <label style={{ display: 'flex', alignItems: 'flex-start', gap: 10, cursor: 'pointer', fontSize: 13, color: 'var(--text-secondary)', lineHeight: 1.4 }}>
                  <input
                    type="checkbox"
                    checked={contractAccepted}
                    onChange={e => setContractAccepted(e.target.checked)}
                    style={{ marginTop: 3, width: 16, height: 16, accentColor: 'var(--orange)', flexShrink: 0 }}
                  />
                  <span>I accept the ReAlly Advertising Terms &amp; Conditions and electronically sign this campaign agreement.</span>
                </label>
              </div>

              <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 12 }}>
                <button
                  type="button"
                  onClick={() => setStep(2)}
                  style={{ background: 'transparent', color: 'var(--text-muted)', border: '1px solid var(--border)', padding: '12px 20px', borderRadius: 8, fontWeight: 600, cursor: 'pointer' }}
                >
                  ← Back to Creative
                </button>
                <button
                  type="submit"
                  disabled={submitting}
                  style={{ background: 'var(--orange)', color: '#fff', border: 'none', padding: '14px 28px', borderRadius: 8, fontWeight: 700, cursor: 'pointer', opacity: submitting ? 0.7 : 1 }}
                >
                  {submitting ? 'Submitting Creative...' : 'Submit Ad for Review'}
                </button>
              </div>
            </div>
          )}
        </form>
      </div>
    </div>
  );
}

export default function SponsorSetupPage() {
  return (
    <Suspense fallback={<div style={{ minHeight: '100vh', background: '#050608', color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>Loading...</div>}>
      <SponsorSetupContent />
    </Suspense>
  );
}
