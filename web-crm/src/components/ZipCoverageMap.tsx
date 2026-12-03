'use client';

import React from 'react';
import { MapPin, ExternalLink } from 'lucide-react';

interface ZipSummary {
  zip: string;
  activeCount: number;
  pendingCount: number;
  brokerCount: number;
  freelancerCount: number;
  wranglerCount: number;
}

interface ZipCoverageMapProps {
  selectedZip: string;
  onSelectZip: (zip: string) => void;
  zipSummaries: ZipSummary[];
}

export default function ZipCoverageMap({ selectedZip, onSelectZip, zipSummaries }: ZipCoverageMapProps) {
  const cleanZip = selectedZip.trim() || '37064';
  const mapEmbedUrl = `https://maps.google.com/maps?q=${encodeURIComponent(cleanZip + ', USA')}&t=&z=12&ie=UTF8&iwloc=&output=embed`;
  const mapExternalUrl = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(cleanZip + ', USA')}`;

  return (
    <div style={{ display: 'grid', gridTemplateColumns: '1.35fr 1fr', gap: 16, marginBottom: 24 }}>
      {/* Live Geographic Map of Selected ZIP */}
      <div style={{ background: 'var(--bg-elevated)', borderRadius: 12, border: '1px solid var(--border)', overflow: 'hidden', display: 'flex', flexDirection: 'column' }}>
        <div style={{ padding: '12px 16px', borderBottom: '1px solid var(--border)', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <MapPin size={16} color="var(--orange)" />
            <span style={{ fontWeight: 700, fontSize: 13 }}>ZIP {cleanZip} Coverage Map</span>
          </div>
          <a
            href={mapExternalUrl}
            target="_blank"
            rel="noopener noreferrer"
            style={{ display: 'inline-flex', alignItems: 'center', gap: 4, fontSize: 11, color: 'var(--blue)', fontWeight: 600 }}
          >
            Open in Google Maps <ExternalLink size={12} />
          </a>
        </div>
        <div style={{ position: 'relative', width: '100%', height: 260, background: '#0B0F19' }}>
          <iframe
            title={`ZIP ${cleanZip} Map`}
            src={mapEmbedUrl}
            style={{ width: '100%', height: '100%', border: 0, filter: 'invert(90%) hue-rotate(180deg) contrast(95%)' }}
            loading="lazy"
            referrerPolicy="no-referrer-when-downgrade"
          />
        </div>
      </div>

      {/* Visual Territory Availability Board */}
      <div style={{ background: 'var(--bg-elevated)', borderRadius: 12, border: '1px solid var(--border)', padding: 16, display: 'flex', flexDirection: 'column', justifyContent: 'space-between' }}>
        <div>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
            <span style={{ fontWeight: 700, fontSize: 13 }}>Market Availability</span>
            <span style={{ fontSize: 11, color: 'var(--text-muted)' }}>Click any ZIP to inspect</span>
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, maxHeight: 205, overflowY: 'auto' }}>
            {zipSummaries.map(item => {
              const isSelected = item.zip === cleanZip;
              const openSlots = Math.max(0, 12 - item.activeCount);
              const badgeColor =
                item.activeCount >= 12 ? 'var(--red)' : item.activeCount > 0 ? 'var(--orange)' : 'var(--green)';
              const badgeBg =
                item.activeCount >= 12
                  ? 'rgba(239,68,68,0.12)'
                  : item.activeCount > 0
                  ? 'rgba(249,115,22,0.12)'
                  : 'rgba(34,197,94,0.12)';

              return (
                <button
                  key={item.zip}
                  type="button"
                  onClick={() => onSelectZip(item.zip)}
                  style={{
                    padding: '8px 12px',
                    borderRadius: 8,
                    border: isSelected ? '1.5px solid var(--orange)' : '1px solid var(--border)',
                    background: isSelected ? 'rgba(255,107,0,0.14)' : 'rgba(255,255,255,0.02)',
                    color: '#fff',
                    cursor: 'pointer',
                    textAlign: 'left',
                    minWidth: 118,
                  }}
                >
                  <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
                    <span style={{ fontWeight: 700, fontSize: 13 }}>{item.zip}</span>
                    <span style={{ fontSize: 10, fontWeight: 700, padding: '2px 6px', borderRadius: 4, color: badgeColor, background: badgeBg }}>
                      {openSlots}/12 Open
                    </span>
                  </div>
                  <div style={{ fontSize: 10, color: 'var(--text-muted)', marginTop: 4 }}>
                    B:{item.brokerCount}/4 · A:{item.freelancerCount}/4 · W:{item.wranglerCount}/4
                  </div>
                </button>
              );
            })}
          </div>
        </div>

        <div style={{ display: 'flex', gap: 14, fontSize: 11, color: 'var(--text-muted)', borderTop: '1px solid var(--border)', paddingTop: 10, marginTop: 10 }}>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5 }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: 'var(--green)' }} /> Open (12/12)
          </span>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5 }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: 'var(--orange)' }} /> Selling
          </span>
          <span style={{ display: 'inline-flex', alignItems: 'center', gap: 5 }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: 'var(--red)' }} /> Sold Out
          </span>
        </div>
      </div>
    </div>
  );
}
