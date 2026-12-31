import type { Metadata } from 'next';
import './globals.css';
import { AuthProvider } from '@/context/AuthContext';
import { ToastProvider } from '@/components/ToastProvider';

export const metadata: Metadata = {
  title: 'ReAlly CRM — Admin Dashboard',
  description: 'Internal admin dashboard for managing the ReAlly platform.',
  icons: {
    icon: '/really-icon.png',
    apple: '/really-icon.png',
  },
  verification: {
    google: 'sAFVVxAbbBYQr_Ub5Sfq3Xf_smgMjPf2TitCNNt1s_A',
  },
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>
        <AuthProvider>
          <ToastProvider>{children}</ToastProvider>
        </AuthProvider>
      </body>
    </html>
  );
}
