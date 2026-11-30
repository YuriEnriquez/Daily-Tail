import { useEffect, useState } from 'react';
import { onAuthStateChanged, signOut } from 'firebase/auth';
import { ArrowRight, Moon, ShieldCheck, Store, Sun } from 'lucide-react';
import { auth } from './firebase';
import { fetchPortalMe } from './portalApi';
import SellerLoginPage from './pages/SellerLoginPage';
import AdminLoginPage from './pages/AdminLoginPage';
import AdminDashboardPage from './pages/AdminDashboardPage';
import SellerDashboardPage from './pages/SellerDashboardPage';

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
    const activeRole =
      portalAccount?.role ||
      (route === '/admin' ? 'admin' : route === '/seller' ? 'seller' : null);

    if (activeRole === 'admin') {
      document.title = 'Daily Tail Admin Portal';
    } else if (activeRole === 'seller') {
      document.title = 'Daily Tail Seller Portal';
    } else {
      document.title = 'Daily Tail Portal';
    }
  }, [route, portalAccount]);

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

  if (authReady && firebaseUser) {
    const activeRole =
      portalAccount?.role || (route === '/admin' ? 'admin' : 'seller');
    if (activeRole === 'admin') {
      return (
        <AdminDashboardPage
          user={firebaseUser}
          portalAccount={portalAccount}
          dark={dark}
          onToggleDark={() => setDark((d) => !d)}
          onSignOut={handleSignOut}
          busy={busy}
        />
      );
    }
    return (
      <SellerDashboardPage
        user={firebaseUser}
        portalAccount={portalAccount}
        dark={dark}
        onToggleDark={() => setDark((d) => !d)}
        onSignOut={handleSignOut}
        busy={busy}
      />
    );
  }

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
