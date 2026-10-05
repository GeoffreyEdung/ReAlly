/* eslint-disable */
'use client';

import { useEffect, useState, use } from 'react';
import { db } from '@/lib/firebase';
import { collection, query, where, getDocs, doc, getDoc, orderBy } from 'firebase/firestore';
import { format } from 'date-fns';
import Link from 'next/link';
import { ArrowLeft, MessageSquare } from 'lucide-react';

interface Booking {
  id: string;
  serviceTitle?: string;
  agentName?: string;
  freelancerName?: string;
  agentId?: string;
  freelancerId?: string;
  status?: string;
  createdAt?: any;
}

interface Message {
  id: string;
  text?: string;
  imageUrl?: string;
  senderId?: string;
  senderName?: string;
  receiverId?: string;
  type?: string;
  timestamp?: any;
}

export default function UserMessagesPage({ params }: { params: Promise<{ id: string }> }) {
  const unwrappedParams = use(params);
  const userId = unwrappedParams.id;
  
  const [userName, setUserName] = useState('User');
  const [bookings, setBookings] = useState<Booking[]>([]);
  const [loading, setLoading] = useState(true);
  
  // Selected booking's messages
  const [selectedBooking, setSelectedBooking] = useState<Booking | null>(null);
  const [messages, setMessages] = useState<Message[]>([]);
  const [loadingMessages, setLoadingMessages] = useState(false);

  useEffect(() => {
    async function init() {
      try {
        // Fetch user name
        const userSnap = await getDoc(doc(db, 'users', userId));
        if (userSnap.exists()) {
          const d = userSnap.data();
          setUserName(d.fullName || `${d.firstName || ''} ${d.lastName || ''}`.trim() || 'User');
        }

        // Fetch bookings where user is broker (agentId) OR ally/wrangler (freelancerId)
        // Note: Firestore requires separate queries if using '==' on different fields
        const agentQuery = query(collection(db, 'bookings'), where('agentId', '==', userId));
        const freeQuery = query(collection(db, 'bookings'), where('freelancerId', '==', userId));
        
        const [agentSnap, freeSnap] = await Promise.all([getDocs(agentQuery), getDocs(freeQuery)]);
        
        const bMap = new Map();
        agentSnap.forEach(d => bMap.set(d.id, { id: d.id, ...d.data() }));
        freeSnap.forEach(d => bMap.set(d.id, { id: d.id, ...d.data() }));
        
        const combined = Array.from(bMap.values()).sort((a, b) => {
          const ta = a.createdAt?.toMillis?.() || 0;
          const tb = b.createdAt?.toMillis?.() || 0;
          return tb - ta;
        });

        setBookings(combined);
      } catch (err) {
        console.error("Error fetching bookings:", err);
      } finally {
        setLoading(false);
      }
    }
    init();
  }, [userId]);

  const loadMessages = async (booking: Booking) => {
    setSelectedBooking(booking);
    setLoadingMessages(true);
    try {
      const snap = await getDocs(
        query(collection(db, 'bookings', booking.id, 'messages'), orderBy('timestamp', 'asc'))
      );
      setMessages(snap.docs.map(d => ({ id: d.id, ...d.data() } as Message)));
    } catch (err) {
      console.error("Error fetching messages:", err);
    } finally {
      setLoadingMessages(false);
    }
  };

  return (
    <>
      <div className="topbar">
        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
          <Link href="/dashboard/users" className="btn btn-ghost btn-sm" style={{ padding: '4px 8px' }}>
            <ArrowLeft size={16} style={{ marginRight: 6 }} /> Back
          </Link>
          <span className="topbar-title">{userName}'s Messages</span>
        </div>
      </div>
      
      <div className="page-body">
        {loading ? (
          <div className="card empty-state"><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
        ) : bookings.length === 0 ? (
          <div className="card empty-state">
            <div className="empty-icon"></div>
            <p>This user has no bookings and no messages.</p>
          </div>
        ) : (
          <div style={{ display: 'flex', gap: 24, height: 'calc(100vh - 120px)' }}>
            
            {/* Sidebar: Bookings List */}
            <div className="card" style={{ width: 320, display: 'flex', flexDirection: 'column', overflow: 'hidden' }}>
              <div style={{ padding: 16, borderBottom: '1px solid var(--border-bright)', fontWeight: 600 }}>
                Active Threads ({bookings.length})
              </div>
              <div style={{ flex: 1, overflowY: 'auto' }}>
                {bookings.map(b => (
                  <div 
                    key={b.id} 
                    onClick={() => loadMessages(b)}
                    style={{ 
                      padding: 16, 
                      borderBottom: '1px solid var(--border)',
                      cursor: 'pointer',
                      background: selectedBooking?.id === b.id ? 'var(--bg-hover)' : 'transparent',
                      borderLeft: selectedBooking?.id === b.id ? '3px solid var(--blue)' : '3px solid transparent'
                    }}
                  >
                    <div style={{ fontSize: 13, fontWeight: 600, color: 'var(--text-primary)', marginBottom: 4 }}>
                      {b.serviceTitle || 'Service'}
                    </div>
                    <div style={{ fontSize: 12, color: 'var(--text-muted)', marginBottom: 4 }}>
                      {b.freelancerId === userId ? `With Broker: ${b.agentName || 'Unknown'}` : `With Freelancer: ${b.freelancerName || 'Unknown'}`}
                    </div>
                    <div style={{ fontSize: 11, color: 'var(--text-muted)' }}>
                      ID: {b.id.slice(0, 8)} • Status: {b.status}
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* Main Area: Chat Viewer */}
            <div className="card" style={{ flex: 1, display: 'flex', flexDirection: 'column', overflow: 'hidden' }}>
              {!selectedBooking ? (
                <div className="empty-state" style={{ height: '100%' }}>
                  <div className="empty-icon" style={{ display: 'flex', justifyContent: 'center' }}><MessageSquare size={32} color="var(--text-muted)" /></div>
                  <p>Select a thread to view messages</p>
                </div>
              ) : loadingMessages ? (
                <div className="empty-state" style={{ height: '100%' }}><div className="spinner" style={{ width: 28, height: 28, margin: '0 auto' }} /></div>
              ) : (
                <>
                  <div style={{ padding: 16, borderBottom: '1px solid var(--border-bright)' }}>
                    <div style={{ fontWeight: 600, fontSize: 16 }}>Live View: {selectedBooking.serviceTitle}</div>
                    <div style={{ fontSize: 13, color: 'var(--text-muted)', marginTop: 4 }}>
                      Monitoring chat to enforce community guidelines
                    </div>
                  </div>
                  
                  <div style={{ flex: 1, overflowY: 'auto', padding: 20, display: 'flex', flexDirection: 'column', gap: 16 }}>
                    {messages.length === 0 ? (
                      <div style={{ textAlign: 'center', color: 'var(--text-muted)', fontSize: 14, marginTop: 40 }}>
                        No messages in this booking yet.
                      </div>
                    ) : (
                      messages.map(m => {
                        const isTargetUser = m.senderId === userId;
                        return (
                          <div key={m.id} style={{ 
                            alignSelf: isTargetUser ? 'flex-end' : 'flex-start',
                            maxWidth: '70%',
                            display: 'flex',
                            flexDirection: 'column',
                            alignItems: isTargetUser ? 'flex-end' : 'flex-start'
                          }}>
                            <div style={{ fontSize: 11, color: 'var(--text-muted)', marginBottom: 4 }}>
                              {m.senderName || 'Unknown'} • {m.timestamp?.toDate ? format(m.timestamp.toDate(), 'h:mm a, MMM d') : 'No time'}
                            </div>
                            <div style={{ 
                              padding: '10px 14px', 
                              borderRadius: 12, 
                              background: isTargetUser ? 'var(--blue)' : 'var(--bg-hover)',
                              color: isTargetUser ? '#fff' : 'var(--text-primary)',
                              fontSize: 14,
                              lineHeight: 1.5,
                              wordBreak: 'break-word'
                            }}>
                              {m.type === 'image' && m.imageUrl ? (
                                <a href={m.imageUrl} target="_blank" rel="noreferrer">
                                  <img src={m.imageUrl} alt="Chat image" style={{ maxWidth: 200, borderRadius: 8, display: 'block' }} />
                                </a>
                              ) : (
                                m.text || 'Empty message'
                              )}
                            </div>
                          </div>
                        );
                      })
                    )}
                  </div>
                </>
              )}
            </div>

          </div>
        )}
      </div>
    </>
  );
}
