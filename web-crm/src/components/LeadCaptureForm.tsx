'use client';

import { useState } from 'react';
import { db } from '@/lib/firebase';
import { collection, addDoc, serverTimestamp } from 'firebase/firestore';
import { Home, Camera, SignpostBig, Check, AlertCircle } from 'lucide-react';

const ROLES = [
  { id: 'broker',       label: 'Broker',   Icon: Home },
  { id: 'ally',         label: 'Ally',     Icon: Camera },
  { id: 'signWrangler', label: 'Wrangler', Icon: SignpostBig },
];

export default function LeadCaptureForm() {
  const [selectedRoles, setSelectedRoles] = useState<string[]>([]);
  const [form, setForm] = useState({ name: '', email: '', phone: '', zip: '' });
  const [loading, setLoading] = useState(false);
  const [success, setSuccess] = useState(false);
  const [error, setError] = useState('');

  const toggleRole = (id: string) => {
    setSelectedRoles(prev =>
      prev.includes(id) ? prev.filter(r => r !== id) : [...prev, id]
    );
  };

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) =>
    setForm(prev => ({ ...prev, [e.target.name]: e.target.value }));

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    if (selectedRoles.length === 0) { setError('Please select at least one role.'); return; }
    if (!form.name || !form.email || !form.zip) { setError('Please fill in all required fields.'); return; }
    setLoading(true);
    try {
      await addDoc(collection(db, 'leads'), {
        ...form,
        roles: selectedRoles,
        source: 'landing_page',
        createdAt: serverTimestamp(),
      });
      setSuccess(true);
    } catch (err) {
      console.error(err);
      setError('Something went wrong. Please try again.');
    } finally {
      setLoading(false);
    }
  };

  if (success) {
    return (
      <div className="lead-success">
        <div className="lead-success-icon" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <Check size={36} color="var(--green)" />
        </div>
        <h3 className="lead-success-title">You&apos;re on the list!</h3>
        <p className="lead-success-sub">
          Thanks for your interest in bringing ReAlly to your area.<br />
          We&apos;ll be in touch as soon as we expand to your location.
        </p>
      </div>
    );
  }

  return (
    <form onSubmit={handleSubmit}>
      {error && (
        <div className="error-msg" style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
          <AlertCircle size={15} /> {error}
        </div>
      )}

      <p className="form-label" style={{ marginBottom: 12 }}>I am interested in joining as: <span style={{ color: 'var(--orange)' }}>*</span></p>
      <div className="lead-role-grid">
        {ROLES.map(role => (
          <div key={role.id}>
            <input
              type="checkbox"
              id={`role-${role.id}`}
              className="role-checkbox"
              checked={selectedRoles.includes(role.id)}
              onChange={() => toggleRole(role.id)}
            />
            <label htmlFor={`role-${role.id}`} className="role-checkbox-label">
              <span className="role-checkbox-icon" style={{ display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                <role.Icon size={18} />
              </span>
              {role.label}
            </label>
          </div>
        ))}
      </div>

      <div className="lead-form-grid">
        <div className="form-group">
          <label className="form-label">Full Name <span style={{ color: 'var(--orange)' }}>*</span></label>
          <input id="lead-name" name="name" className="form-input" placeholder="Jane Smith" value={form.name} onChange={handleChange} required />
        </div>
        <div className="form-group">
          <label className="form-label">Email <span style={{ color: 'var(--orange)' }}>*</span></label>
          <input id="lead-email" name="email" type="email" className="form-input" placeholder="jane@example.com" value={form.email} onChange={handleChange} required />
        </div>
        <div className="form-group">
          <label className="form-label">Phone Number</label>
          <input id="lead-phone" name="phone" type="tel" className="form-input" placeholder="(555) 000-0000" value={form.phone} onChange={handleChange} />
        </div>
        <div className="form-group">
          <label className="form-label">Zip Code / City <span style={{ color: 'var(--orange)' }}>*</span></label>
          <input id="lead-zip" name="zip" className="form-input" placeholder="Nashville, TN" value={form.zip} onChange={handleChange} required />
        </div>
      </div>

      <button type="submit" className="lead-submit-btn" disabled={loading}>
        {loading ? 'Submitting…' : 'Submit My Interest →'}
      </button>
    </form>
  );
}
