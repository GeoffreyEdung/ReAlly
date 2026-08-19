'use client';

import { useEffect, useState } from 'react';
import { db } from '@/lib/firebase';
import { doc, getDoc, setDoc } from 'firebase/firestore';

interface PricingSettings {
  myAllyFeePercentage: number;
  standardFeePercentage: number;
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
                Adjust the global platform fee percentage taken from Ally service payouts. 
                Enter as a decimal (e.g., 0.10 for 10%). Note: Per-user custom fees can be set directly on individual Ally profiles via the mobile app admin tools.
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

          <div className="card" style={{ marginBottom: 32 }}>
            <div className="card-header">
              <span className="card-title">Platform Access</span>
            </div>
            <div style={{ padding: '24px' }}>
              <p style={{ color: 'var(--text-muted)', fontSize: 14, marginBottom: 24, lineHeight: 1.5 }}>
                Control whether new users are allowed to join the platform automatically. If disabled, users may still register but will be placed in a queue awaiting manual approval from the User Management tab.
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
                      ? 'New signups are permitted and will follow standard routing.' 
                      : 'New signups are disabled. Users will be placed in a pending queue.'}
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
                Enforce a maximum ratio of freelancers to active brokers. If enabled, the system will warn you when trying to accept new applications that exceed the allowed ratio.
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
                      ? 'Ratio enforcement is active. You will be warned if limits are exceeded.' 
                      : 'Ratio enforcement is disabled. You can hire unlimited freelancers.'}
                  </div>
                </div>
              </label>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 24 }}>
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Wrangler to Broker Ratio (e.g. 7)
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
                    {platform.wranglerRatio}:1 (Wranglers per Broker)
                  </div>
                </div>
                
                <div>
                  <label style={{ display: 'block', fontSize: 12, fontWeight: 700, color: 'var(--text-secondary)', marginBottom: 8, textTransform: 'uppercase', letterSpacing: 1 }}>
                    Ally to Broker Ratio (e.g. 5)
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
                    {platform.allyRatio}:1 (Allies per Broker)
                  </div>
                </div>
              </div>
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
