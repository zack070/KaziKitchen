import { useEffect, useState } from 'react';
import { supabase } from './lib/supabase';

export default function App() {
  const [ready, setReady] = useState(false);

  useEffect(() => {
    if (supabase) {
      setReady(true);
    }
  }, []);

  return (
    <div style={{ padding: 24, fontFamily: 'system-ui, sans-serif' }}>
      <h1>Kazi Kitchen Vendor Dashboard</h1>
      <p>Phase 1 starter PWA for live order receipt and vendor operations.</p>
      <p>
        {ready
          ? 'Supabase client initialized successfully.'
          : 'Initializing Supabase client...'}
      </p>
    </div>
  );
}
