import { useEffect, useState } from 'react';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import { ArrowRight, LogOut, Moon, ShieldCheck, Store, Sun } from 'lucide-react';
import { auth } from './firebase';
import { fetchPortalMe } from './portalApi';
import SellerLoginPage from './pages/SellerLoginPage';
import AdminLoginPage from './pages/AdminLoginPage';

function normalizePath(pathname) {
  const clean = pathname.replace(/\/+$/, '') || '/';
  if (clean === '/admin' || clean === '/seller') return clean;
  return '/';
}

export default function App() {
  const [dark, setDark] = useState(false);
  const [route, setRoute] = useState(() => normalizePath(window.location.pathname));
  const [firebaseUser, setFirebaseUser] = useState(null);
  const [portalAccount, setPortalAccount] = useState(null);
  const [authReady, setAuthReady] = useState(false);
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', dark ? 'dark' : 'light');
  }, [dark]);

  useEffect(() => {
    const onPopState = () => setRoute(normalizePath(window.location.pathname));
    window.addEventListener('popstate', onPopState);
    return () => window.removeEventListener('popstate', onPopState);
  }, []);

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (user) => {
      setFirebaseUser(user);
      if (!user) {
        setPortalAccount(null);
        setAuthReady(true);
        return;
      }
      try {
        const existing = await fetchPortalMe(user);
        if (existing) {
          setPortalAccount(existing);
        }
      } catch {
        // Keep session active; login handler sets portalAccount on fresh sign-in.
      } finally {
        setAuthReady(true);
      }
    });
    return () => unsub();
  }, []);

  function navigate(nextPath) {
    const target = normalizePath(nextPath);
    if (target !== route) {
      window.history.pushState({}, '', target);
      setRoute(target);
    }
  }

  async function handleSignOut() {
    setBusy(true);
    try {
      await signOut(auth);
      setPortalAccount(null);
    } finally {
      setBusy(false);
    }
  }

  const logoSrc = dark
    ? '/daily_tail_darkmode-wobg.png'
    : '/Daily_Tail-removebg-preview.png';

  return (
    <div className="dt-page">
      <button
        type="button"
        className="dt-theme-toggle"
        onClick={() => setDark((d) => !d)}
      >
        {dark ? <Sun size={15} /> : <Moon size={15} />}
        {dark ? 'Light' : 'Dark'}
      </button>

      {!authReady ? (
        <main className="dt-card">
          <div className="dt-logo-wrap">
            <img src={logoSrc} alt="Daily Tail" className="dt-logo" />
          </div>
          <p className="dt-subtitle">Checking your session...</p>
        </main>
      ) : firebaseUser ? (
        <main className="dt-card">
          <div className="dt-logo-wrap">
            <img src={logoSrc} alt="Daily Tail" className="dt-logo" />
            <span
              className="dt-portal-badge"
              style={{
                background:
                  portalAccount?.role === 'admin'
                    ? 'var(--dt-peach)'
                    : 'var(--dt-sand)',
              }}
            >
              {portalAccount?.role === 'admin' ? (
                <ShieldCheck size={13} />
              ) : (
                <Store size={13} />
              )}
              {portalAccount?.role === 'admin'
                ? 'Daily Tail Admin Portal'
                : 'Goodies Seller Portal'}
            </span>
          </div>

          <h1 className="dt-heading">You&apos;re signed in</h1>
          <p className="dt-subtitle">
            Your portal login has been recorded in the Daily Tail D1 database.
          </p>

          <div className="dt-info-card">
            <div className="dt-info-row">
              <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>
                Account
              </span>
              <strong>
                {portalAccount?.displayName ||
                  firebaseUser.displayName ||
                  firebaseUser.email}
              </strong>
            </div>
            <div className="dt-info-row">
              <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>
                Email
              </span>
              <span>{portalAccount?.email || firebaseUser.email}</span>
            </div>
            <div className="dt-info-row">
              <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>
                Role
              </span>
              <span
                className={`dt-pill ${portalAccount?.role === 'admin' ? 'peach' : ''}`}
              >
                {portalAccount?.role === 'admin' ? 'Daily Tail Admin' : 'Seller'}
              </span>
            </div>
            <div className="dt-info-row">
              <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>
                Status
              </span>
              <span style={{ fontWeight: 800, textTransform: 'capitalize' }}>
                {portalAccount?.status || 'active'}
              </span>
            </div>
          </div>

          <button
            type="button"
            className="dt-primary-btn"
            disabled={busy}
            onClick={handleSignOut}
          >
            <LogOut size={16} />
            Sign Out
          </button>

          <p className="dt-footer-note">
            Dashboard modules (products, sales, stock, analytics &amp; approvals)
            can now be built on top of this verified session.
          </p>
        </main>
      ) : route === '/seller' ? (
        <SellerLoginPage
          dark={dark}
          onSignedIn={setPortalAccount}
          onNavigate={navigate}
        />
      ) : route === '/admin' ? (
        <AdminLoginPage
          dark={dark}
          onSignedIn={setPortalAccount}
          onNavigate={navigate}
        />
      ) : (
        <main className="dt-card">
          <div className="dt-logo-wrap">
            <img src={logoSrc} alt="Daily Tail" className="dt-logo" />
            <span className="dt-portal-badge">Daily Tail Portals</span>
          </div>

          <h1 className="dt-heading">Choose your portal</h1>
          <p className="dt-subtitle">
            Select whether you are signing in as a Goodies Seller or a Daily Tail
            Admin.
          </p>

          <button
            type="button"
            className="dt-portal-choice"
            onClick={() => navigate('/seller')}
          >
            <div className="dt-choice-icon seller">
              <Store size={22} />
            </div>
            <div className="dt-choice-body">
              <strong>Seller Portal</strong>
              <span>Add products, track sales, and update inventory</span>
            </div>
            <ArrowRight size={18} className="dt-choice-arrow" />
          </button>

          <button
            type="button"
            className="dt-portal-choice"
            onClick={() => navigate('/admin')}
          >
            <div className="dt-choice-icon admin">
              <ShieldCheck size={22} />
            </div>
            <div className="dt-choice-body">
              <strong>Daily Tail Admin</strong>
              <span>View active users, seller performance, and approvals</span>
            </div>
            <ArrowRight size={18} className="dt-choice-arrow" />
          </button>

          <p className="dt-footer-note">
            Direct URLs: <code>/seller</code> and <code>/admin</code>
          </p>
        </main>
      )}
    </div>
  );
}
