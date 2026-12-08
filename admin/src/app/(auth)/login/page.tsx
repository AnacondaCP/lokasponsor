'use client';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { FormEvent, Suspense, useState } from 'react';
import { createClient } from '@/lib/supabase/browser';

function LoginForm() {
  const router = useRouter();
  const params = useSearchParams();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [message, setMessage] = useState('');
  const [busy, setBusy] = useState(false);
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setBusy(true); setMessage('');
    try {
      const supabase = createClient();
      const { error } = await supabase.auth.signInWithPassword({ email: email.trim(), password });
      if (error) throw error;
      const requested = params.get('next') ?? '/dashboard';
      const next = requested.startsWith('/') && !requested.startsWith('//') ? requested : '/dashboard';
      router.replace(next); router.refresh();
    } catch (error) { setMessage(error instanceof Error ? error.message : 'Email atau password tidak sesuai.'); }
    finally { setBusy(false); }
  }
  return <main className="auth-layout"><section className="auth-aside"><Link href="/" className="brand"><span className="brandmark">L</span>LokaSponsor</Link><h1>Setiap peluang sponsor, lebih terarah.</h1><p>Kelola proposal, brand, dan hubungan sponsorship dari satu workspace.</p></section><section className="auth-main"><div className="auth-card"><Link href="/" className="sub">← Kembali ke beranda</Link><h1>Selamat datang kembali</h1><p className="sub">Masuk untuk melanjutkan workspace kamu.</p><form onSubmit={submit}><div className="formfield"><label htmlFor="email">Email</label><input id="email" className="input" type="email" autoComplete="email" required value={email} onChange={e=>setEmail(e.target.value)} placeholder="nama@email.com"/></div><div className="formfield"><label htmlFor="password">Password</label><input id="password" className="input" type="password" autoComplete="current-password" required value={password} onChange={e=>setPassword(e.target.value)} placeholder="Password kamu"/></div><div className="auth-links"><Link href="/forgot-password">Lupa password?</Link></div><button className="btn" style={{width:'100%',marginTop:10}} disabled={busy}>{busy?'Memeriksa akun…':'Masuk'}</button></form>{message&&<p className="form-error" role="alert">{message}</p>}<p className="sub" style={{marginTop:20}}>Belum punya akun? <Link href="/register" className="text-link">Daftar gratis</Link></p></div></section></main>;
}
export default function Login(){return <Suspense fallback={<main className="auth-main">Memuat…</main>}><LoginForm/></Suspense>}
