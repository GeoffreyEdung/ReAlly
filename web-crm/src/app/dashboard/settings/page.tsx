'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { doc, getDoc, setDoc } from 'firebase/firestore';

interface PricingSettings {
  myAllyFeePercentage: number;
  standardFeePercentage: number;
  signServiceCharge: number;
  wranglerInstallPayout: number;
  wranglerPickupPayout: number;
  baseCoverageRadiusMiles: number;
  distanceSurchargePerMile: number;
}

interface PlatformSettings {
  allowNewSignups: boolean;
  enforceHireRatios?: boolean;
  wranglerRatio?: number;
  allyRatio?: number;
}

export default function SettingsPage() {
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [message, setMessage] = useState('');
  
  const [pricing, setPricing] = useState<PricingSettings>({
    myAllyFeePercentage: 0.10,
    standardFeePercentage: 0.20,
    signServiceCharge: 59.00,
    wranglerInstallPayout: 20.00,
    wranglerPickupPayout: 20.00,
    baseCoverageRadiusMiles: 25.0,
    distanceSurchargePerMile: 1.50,
  });
  
  const [platform, setPlatform] = useState<PlatformSettings>({
    allowNewSignups: true,
    enforceHireRatios: false,
    wranglerRatio: 7,
    allyRatio: 5,
  });

  useEffect(() => {
    async function loadSettings() {
      try {
        const [pricingSnap, platformSnap] = await Promise.all([
          getDoc(doc(db, 'settings', 'pricing')),
          getDoc(doc(db, 'settings', 'platform'))
        ]);
        
        if (pricingSnap.exists()) {
          setPricing({
            myAllyFeePercentage: pricingSnap.data().myAllyFeePercentage ?? 0.10,
            standardFeePercentage: pricingSnap.data().standardFeePercentage ?? 0.20,
            signServiceCharge: pricingSnap.data().signServiceCharge ?? 59.00,
            wranglerInstallPayout: pricingSnap.data().wranglerInstallPayout ?? 20.00,
            wranglerPickupPayout: pricingSnap.data().wranglerPickupPayout ?? 20.00,
            baseCoverageRadiusMiles: pricingSnap.data().baseCoverageRadiusMiles ?? 25.0,
            distanceSurchargePerMile: pricingSnap.data().distanceSurchargePerMile ?? 1.50,
          });
        }
        
        if (platformSnap.exists()) {
          setPlatform({
            allowNewSignups: platformSnap.data().allowNewSignups ?? true,
            enforceHireRatios: platformSnap.data().enforceHireRatios ?? false,
            wranglerRatio: platformSnap.data().wranglerRatio ?? 7,
            allyRatio: platformSnap.data().allyRatio ?? 5,
          });
        }
      } catch (err) {
        console.error('Error loading settings:', err);
      } finally {
        setLoading(false);
      }
    }
    
    loadSettings();
  }, []);

  const handleSave = async () => {
    setSaving(true);
    setMessage('');
    try {
      await Promise.all([
        setDoc(doc(db, 'settings', 'pricing'), pricing, { merge: true }),
        setDoc(doc(db, 'settings', 'platform'), platform, { merge: true })
      ]);
      setMessage('Settings saved successfully.');
      setTimeout(() => setMessage(''), 3000);
    } catch (err) {
      console.error(err);
      setMessage('Failed to save settings.');
    } finally {
      setSaving(false);
    }
  };

  if (loading) {
    return (
      <>
        <div className="topbar"><span className="topbar-title">Platform Settings</span></div>
        <div className="page-body" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100%' }}>
          <div className="spinner" style={{ width: 32, height: 32 }} />
        </div>
      </>
    );
  }

  return (
    <>
      <div className="topbar">
        <span className="topbar-title">Platform Settings</span>
        {message && (
          <span style={{ color: message.includes('Failed') ? 'var(--red)' : 'var(--green)', fontWeight: 600, fontSize: 14 }}>
            {message}
          </span>
        )}
      </div>
      
      <div className="page-body">
        <div style={{ maxWidth: 800 }}>
          
          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Fee Splits (Ally Percentages)</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 24, lineHeight: 1.5 }}>
                Set the global platform fee taken from Ally service payouts. Enter as a decimal so 0.10 means 10%. If you need to give a specific Ally a different rate just go to User Management and hit Manage on their profile.
              </p>
              
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 24 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    MyAlly Fee Percentage
                  </label>
                  <input 
                    type="number" 
                    step="0.01"
                    min="0"
                    max="1"
                    className="admin-input" 
                    style={{ width: '100%' }}
                    value={pricing.myAllyFeePercentage}
                    onChange={e => setPricing({ ...pricing, myAllyFeePercentage: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--orange)' }}>
                    Currently: {(pricing.myAllyFeePercentage * 100).toFixed(1)}%
                  </div>
                </div>
                
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Standard Fee Percentage
                  </label>
                  <input 
                    type="number" 
                    step="0.01"
                    min="0"
                    max="1"
                    className="admin-input" 
                    style={{ width: '100%' }}
                    value={pricing.standardFeePercentage}
                    onChange={e => setPricing({ ...pricing, standardFeePercentage: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--orange)' }}>
                    Currently: {(pricing.standardFeePercentage * 100).toFixed(1)}%
                  </div>
                </div>
              </div>
            </div>
          </div>

          {/* ── Sign Fee & Wrangler Payouts ── */}
          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Sign Fee &amp; Wrangler Payouts</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 24, lineHeight: 1.5 }}>
                The sign service charge is billed to the Broker on every job that requires sign work. The install and pickup payouts are what the Wrangler receives for each completed task.
              </p>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 24 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Sign Service Charge (\$)
                  </label>
                  <input
                    type="number"
                    step="1"
                    min="0"
                    className="admin-input"
                    style={{ width: '100%' }}
                    value={pricing.signServiceCharge}
                    onChange={e => setPricing({ ...pricing, signServiceCharge: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--green)' }}>
                    Broker is billed \${pricing.signServiceCharge.toFixed(2)} per sign job
                  </div>
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Wrangler Install Payout (\$)
                  </label>
                  <input
                    type="number"
                    step="1"
                    min="0"
                    className="admin-input"
                    style={{ width: '100%' }}
                    value={pricing.wranglerInstallPayout}
                    onChange={e => setPricing({ ...pricing, wranglerInstallPayout: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--orange)' }}>
                    Wrangler earns \${pricing.wranglerInstallPayout.toFixed(2)} per install
                  </div>
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Wrangler Pickup Payout (\$)
                  </label>
                  <input
                    type="number"
                    step="1"
                    min="0"
                    className="admin-input"
                    style={{ width: '100%' }}
                    value={pricing.wranglerPickupPayout}
                    onChange={e => setPricing({ ...pricing, wranglerPickupPayout: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--orange)' }}>
                    Wrangler earns \${pricing.wranglerPickupPayout.toFixed(2)} per pickup/removal
                  </div>
                </div>
              </div>
            </div>
          </div>

          {/* ── Distance Surcharge ── */}
          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Distance Surcharge</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 24, lineHeight: 1.5 }}>
                Jobs beyond the base coverage radius incur a per-mile surcharge billed to the Broker. Set the free coverage radius and the rate charged per mile beyond it.
              </p>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 24 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Free Coverage Radius (miles)
                  </label>
                  <input
                    type="number"
                    step="1"
                    min="0"
                    className="admin-input"
                    style={{ width: '100%' }}
                    value={pricing.baseCoverageRadiusMiles}
                    onChange={e => setPricing({ ...pricing, baseCoverageRadiusMiles: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--green)' }}>
                    No surcharge within {pricing.baseCoverageRadiusMiles} miles
                  </div>
                </div>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Surcharge Per Mile (\$)
                  </label>
                  <input
                    type="number"
                    step="0.25"
                    min="0"
                    className="admin-input"
                    style={{ width: '100%' }}
                    value={pricing.distanceSurchargePerMile}
                    onChange={e => setPricing({ ...pricing, distanceSurchargePerMile: parseFloat(e.target.value) || 0 })}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--orange)' }}>
                    \${pricing.distanceSurchargePerMile.toFixed(2)} per mile beyond the free radius
                  </div>
                </div>
              </div>
            </div>
          </div>

          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Platform Access</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 24, lineHeight: 1.5 }}>
                Turn this on or off to control whether new users can join on their own. If you turn it off they can still sign up but they wont get in until you manually approve them from the User Management tab.
              </p>
              
              <label style={{ display: 'flex', alignItems: 'center', gap: 12, cursor: 'pointer', padding: '16px', background: 'var(--bg-elevated)', borderRadius: 'var(--radius-sm)', border: '1px solid var(--border-bright)' }}>
                <input 
                  type="checkbox" 
                  checked={platform.allowNewSignups}
                  onChange={e => setPlatform({ ...platform, allowNewSignups: e.target.checked })}
                  style={{ width: 20, height: 20, accentColor: 'var(--orange)' }}
                />
                <div>
                  <div style={{ fontWeight: 600, fontSize: 15 }}>Allow New Signups</div>
                  <div style={{ color: 'var(--text-muted)', fontSize: 13, marginTop: 4 }}>
                    {platform.allowNewSignups 
                      ? 'New signups are open and users will go through the normal flow.' 
                      : 'New signups are turned off. Anyone trying to join will sit in a pending queue until you let them through.'}
                  </div>
                </div>
              </label>
            </div>
          </div>

          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Hiring Ratio Enforcement</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 24, lineHeight: 1.5 }}>
                If you turn this on the system will stop you from accepting more Allies or Wranglers than your broker count allows. Good way to keep things balanced as you grow.
              </p>
              
              <label style={{ display: 'flex', alignItems: 'center', gap: 12, cursor: 'pointer', padding: '16px', background: 'var(--bg-elevated)', borderRadius: 'var(--radius-sm)', border: '1px solid var(--border-bright)', marginBottom: 24 }}>
                <input 
                  type="checkbox" 
                  checked={platform.enforceHireRatios}
                  onChange={e => setPlatform({ ...platform, enforceHireRatios: e.target.checked })}
                  style={{ width: 20, height: 20, accentColor: 'var(--orange)' }}
                />
                <div>
                  <div style={{ fontWeight: 600, fontSize: 15 }}>Enforce Hiring Ratios</div>
                  <div style={{ color: 'var(--text-muted)', fontSize: 13, marginTop: 4 }}>
                    {platform.enforceHireRatios 
                      ? 'Ratio enforcement is on. You will get a warning before going over the limit.' 
                      : 'Ratios are off right now. You can hire as many freelancers as you want.'}
                  </div>
                </div>
              </label>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 24 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Broker to Wrangler Ratio (e.g. 7)
                  </label>
                  <input 
                    type="number" 
                    min="1"
                    className="admin-input" 
                    style={{ width: '100%' }}
                    value={platform.wranglerRatio}
                    onChange={e => setPlatform({ ...platform, wranglerRatio: parseInt(e.target.value) || 7 })}
                    disabled={!platform.enforceHireRatios}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--green)' }}>
                    {platform.wranglerRatio}:1 (Brokers per Wrangler)
                  </div>
                </div>
                
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Broker to Ally Ratio (e.g. 5)
                  </label>
                  <input 
                    type="number" 
                    min="1"
                    className="admin-input" 
                    style={{ width: '100%' }}
                    value={platform.allyRatio}
                    onChange={e => setPlatform({ ...platform, allyRatio: parseInt(e.target.value) || 5 })}
                    disabled={!platform.enforceHireRatios}
                  />
                  <div style={{ marginTop: 8, fontSize: 12, color: 'var(--orange)' }}>
                    {platform.allyRatio}:1 (Brokers per Ally)
                  </div>
                </div>
              </div>
            </div>
          </div>
          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Tax Reporting (1099-K)</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 8, lineHeight: 1.5 }}>
                <strong>Automated by Stripe:</strong> ReAlly uses Stripe Connect Express accounts for all Allies and Sign Wranglers. Stripe automatically tracks their gross earnings and handles sending 1099-K tax forms to both the IRS and the freelancers directly at the end of the year if they meet the reporting threshold (typically $600/year).
              </p>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, lineHeight: 1.5 }}>
                You do not need to manually issue 1099s. All required tax info (SSN/EIN) was collected securely during their initial bank onboarding flow.
              </p>
            </div>
          </div>

          <button 
            className="btn btn-primary" 
            onClick={handleSave} 
            disabled={saving}
            style={{ width: '200px', justifyContent: 'center' }}
          >
            {saving ? 'Saving...' : 'Save Settings'}
          </button>
          
        </div>
      </div>
    </>
  );
}
