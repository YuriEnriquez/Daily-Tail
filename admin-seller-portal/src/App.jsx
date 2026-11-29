import { useEffect, useState } from 'react';
import {
  createUserWithEmailAndPassword,
  onAuthStateChanged,
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
  signInWithPopup,
  signOut,
  updateProfile,
} from 'firebase/auth';
import {
  Eye,
  EyeOff,
  Lock,
  LogOut,
  Mail,
  Moon,
  ShieldCheck,
  Store,
  Sun,
  User,
} from 'lucide-react';
import { auth, googleProvider } from './firebase';
import { fetchPortalMe, recordPortalLogin } from './portalApi';

function GoogleLogo() {
  return (
    <svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true">
      <path
        fill="#EA4335"
        d="M12 10.2v3.9h5.5c-.24 1.25-.97 2.31-2.06 3.02l3.33 2.58c1.94-1.79 3.06-4.43 3.06-7.55 0-.72-.06-1.41-.19-2.08H12z"
      />
      <path
        fill="#34A853"
        d="M12 22c2.77 0 5.1-.92 6.8-2.49l-3.33-2.58c-.92.62-2.1.99-3.47.99-2.67 0-4.93-1.8-5.74-4.22H2.82v2.65A10.25 10.25 0 0 0 12 22z"
      />
      <path
        fill="#FBBC05"
        d="M6.26 13.7a6.17 6.17 0 0 1 0-3.4V7.65H2.82a10.26 10.26 0 0 0 0 8.7l3.44-2.65z"
      />
      <path
        fill="#4285F4"
        d="M12 6.08c1.5 0 2.85.52 3.91 1.53l2.93-2.93C17.09 3.05 14.77 2 12 2A10.25 10.25 0 0 0 2.82 7.65l3.44 2.65C7.07 7.88 9.33 6.08 12 6.08z"
      />
    </svg>
  );
}

function formatFirebaseError(err) {
  const code = err?.code || '';
  if (code === 'auth/invalid-credential' || code === 'auth/wrong-password') {
    return 'Incorrect email or password.';
  }
  if (code === 'auth/user-not-found') {
    return 'No account found for that email.';
  }
  if (code === 'auth/email-already-in-use') {
    return 'An account with this email already exists.';
  }
  if (code === 'auth/weak-password') {
    return 'Password should be at least 6 characters.';
  }
  if (code === 'auth/popup-closed-by-user') {
    return 'Google sign-in was cancelled.';
  }
  return err?.message || 'Authentication failed. Please try again.';
}

export default function App() {
  const [dark, setDark] = useState(false);
  const [portalRole, setPortalRole] = useState('seller'); // 'seller' | 'admin'
  const [isSignUp, setIsSignUp] = useState(false);
  const [displayName, setDisplayName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  const [busy, setBusy] = useState(false);
  const [errorMsg, setErrorMsg] = useState('');
  const [statusMsg, setStatusMsg] = useState('');

  const [firebaseUser, setFirebaseUser] = useState(null);
  const [portalAccount, setPortalAccount] = useState(null);
  const [authReady, setAuthReady] = useState(false);

  const [forgotOpen, setForgotOpen] = useState(false);
  const [resetEmail, setResetEmail] = useState('');

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', dark ? 'dark' : 'light');
  }, [dark]);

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

  async function syncLoginToDatabase(user, role, name) {
    const res = await recordPortalLogin(user, { role, displayName: name });
    setPortalAccount(res.account);
  }

  async function handleEmailSubmit(e) {
    e.preventDefault();
    setErrorMsg('');
    setStatusMsg('');

    const trimmedEmail = email.trim();
    if (!trimmedEmail || !password) {
      setErrorMsg('Please enter your email and password.');
      return;
    }
    if (isSignUp && !displayName.trim()) {
      setErrorMsg('Please enter your name or store name.');
      return;
    }

    setBusy(true);
    try {
      let cred;
      if (isSignUp) {
        cred = await createUserWithEmailAndPassword(auth, trimmedEmail, password);
        await updateProfile(cred.user, { displayName: displayName.trim() });
      } else {
        cred = await signInWithEmailAndPassword(auth, trimmedEmail, password);
      }
      await syncLoginToDatabase(cred.user, portalRole, displayName.trim());
    } catch (err) {
      setErrorMsg(formatFirebaseError(err));
    } finally {
      setBusy(false);
    }
  }

  async function handleGoogleLogin() {
    setErrorMsg('');
    setStatusMsg('');
    setBusy(true);
    try {
      const cred = await signInWithPopup(auth, googleProvider);
      await syncLoginToDatabase(cred.user, portalRole, cred.user.displayName || '');
    } catch (err) {
      setErrorMsg(formatFirebaseError(err));
    } finally {
      setBusy(false);
    }
  }

  async function handlePasswordReset(e) {
    e.preventDefault();
    const target = resetEmail.trim();
    if (!target) return;
    setBusy(true);
    setErrorMsg('');
    try {
      await sendPasswordResetEmail(auth, target);
      setForgotOpen(false);
      setStatusMsg(`Password reset link sent to ${target}.`);
    } catch (err) {
      setErrorMsg(formatFirebaseError(err));
    } finally {
      setBusy(false);
    }
  }

  async function handleSignOut() {
    setBusy(true);
    try {
      await signOut(auth);
      setPortalAccount(null);
      setStatusMsg('');
      setErrorMsg('');
    } finally {
      setBusy(false);
    }
  }

  const logoSrc = dark ? '/daily_tail_darkmode-wobg.png' : '/Daily_Tail-removebg-preview.png';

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

      <main className="dt-card">
        <div className="dt-logo-wrap">
          <img src={logoSrc} alt="Daily Tail" className="dt-logo" />
          <span className="dt-portal-badge">
            {portalRole === 'admin' ? <ShieldCheck size={13} /> : <Store size={13} />}
            {portalRole === 'admin' ? 'Daily Tail Admin Portal' : 'Goodies Seller Portal'}
          </span>
        </div>

        {!authReady ? (
          <p className="dt-subtitle">Checking your session...</p>
        ) : firebaseUser ? (
          <div>
            <h1 className="dt-heading">You&apos;re signed in</h1>
            <p className="dt-subtitle">
              Your portal login has been recorded in the Daily Tail D1 database.
            </p>

            <div className="dt-info-card">
              <div className="dt-info-row">
                <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>Account</span>
                <strong>{portalAccount?.displayName || firebaseUser.displayName || firebaseUser.email}</strong>
              </div>
              <div className="dt-info-row">
                <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>Email</span>
                <span>{portalAccount?.email || firebaseUser.email}</span>
              </div>
              <div className="dt-info-row">
                <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>Role</span>
                <span className={`dt-pill ${portalAccount?.role === 'admin' ? 'peach' : ''}`}>
                  {portalAccount?.role === 'admin' ? 'Daily Tail Admin' : 'Seller'}
                </span>
              </div>
              <div className="dt-info-row">
                <span style={{ color: 'var(--dt-muted)', fontWeight: 700 }}>Status</span>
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
              Dashboard modules (products, sales, stock, analytics &amp; approvals) can now be built on top of this verified session.
            </p>
          </div>
        ) : (
          <div>
            <h1 className="dt-heading">
              {isSignUp ? 'Create Portal Account' : 'Welcome back'}
            </h1>
            <p className="dt-subtitle">
              {portalRole === 'admin'
                ? 'Sign in to the Daily Tail Admin Portal'
                : 'Sign in to manage your Goodies seller account'}
            </p>

            {/* Role switch: Seller vs Daily Tail Admin */}
            <div className="dt-segmented" aria-label="Portal role">
              <button
                type="button"
                className={`dt-seg-btn ${portalRole === 'seller' ? 'active' : ''}`}
                onClick={() => {
                  setPortalRole('seller');
                  setErrorMsg('');
                }}
              >
                <Store size={15} />
                Seller
              </button>
              <button
                type="button"
                className={`dt-seg-btn ${portalRole === 'admin' ? 'active-peach' : ''}`}
                onClick={() => {
                  setPortalRole('admin');
                  setErrorMsg('');
                }}
              >
                <ShieldCheck size={15} />
                Daily Tail Admin
              </button>
            </div>

            {/* Auth mode switch: Sign In vs Sign Up */}
            <div className="dt-segmented" aria-label="Authentication mode">
              <button
                type="button"
                className={`dt-seg-btn ${!isSignUp ? 'active' : ''}`}
                onClick={() => {
                  setIsSignUp(false);
                  setErrorMsg('');
                }}
              >
                Sign In
              </button>
              <button
                type="button"
                className={`dt-seg-btn ${isSignUp ? 'active' : ''}`}
                onClick={() => {
                  setIsSignUp(true);
                  setErrorMsg('');
                }}
              >
                Sign Up
              </button>
            </div>

            {errorMsg && <div className="dt-error">{errorMsg}</div>}
            {statusMsg && <div className="dt-success">{statusMsg}</div>}

            <form onSubmit={handleEmailSubmit}>
              {isSignUp && (
                <div className="dt-field">
                  <label className="dt-label" htmlFor="dt-name">
                    {portalRole === 'admin' ? 'Admin Name' : 'Seller / Store Name'}
                  </label>
                  <div className="dt-input-wrap">
                    <User size={16} className="dt-input-icon" />
                    <input
                      id="dt-name"
                      type="text"
                      className="dt-input"
                      placeholder={
                        portalRole === 'admin' ? 'e.g. Alex Reyes' : 'e.g. Paws & Co. PH'
                      }
                      value={displayName}
                      onChange={(e) => setDisplayName(e.target.value)}
                    />
                  </div>
                </div>
              )}

              <div className="dt-field">
                <label className="dt-label" htmlFor="dt-email">
                  Email address
                </label>
                <div className="dt-input-wrap">
                  <Mail size={16} className="dt-input-icon" />
                  <input
                    id="dt-email"
                    type="email"
                    className="dt-input"
                    placeholder="you@example.com"
                    autoComplete="email"
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                  />
                </div>
              </div>

              <div className="dt-field">
                <label className="dt-label" htmlFor="dt-password">
                  Password
                </label>
                <div className="dt-input-wrap">
                  <Lock size={16} className="dt-input-icon" />
                  <input
                    id="dt-password"
                    type={showPassword ? 'text' : 'password'}
                    className="dt-input"
                    placeholder="Enter your password"
                    autoComplete={isSignUp ? 'new-password' : 'current-password'}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                  />
                  <button
                    type="button"
                    className="dt-eye-btn"
                    aria-label={showPassword ? 'Hide password' : 'Show password'}
                    onClick={() => setShowPassword((s) => !s)}
                  >
                    {showPassword ? <EyeOff size={16} /> : <Eye size={16} />}
                  </button>
                </div>
              </div>

              {!isSignUp && (
                <div className="dt-forgot-row">
                  <button
                    type="button"
                    className="dt-link-btn"
                    onClick={() => {
                      setResetEmail(email);
                      setForgotOpen(true);
                    }}
                  >
                    Forgot password?
                  </button>
                </div>
              )}

              <button type="submit" className="dt-primary-btn" disabled={busy}>
                {busy
                  ? 'Signing in...'
                  : isSignUp
                    ? 'Create Portal Account'
                    : 'Sign In'}
              </button>
            </form>

            <div className="dt-divider">or</div>

            <button
              type="button"
              className="dt-google-btn"
              disabled={busy}
              onClick={handleGoogleLogin}
            >
              <GoogleLogo />
              Continue with Google
            </button>

            <p className="dt-footer-note">
              Every portal login is verified with Firebase Auth and logged to Daily Tail D1.
            </p>
          </div>
        )}
      </main>

      {forgotOpen && (
        <div className="dt-modal-backdrop" role="dialog" aria-modal="true">
          <div className="dt-modal">
            <h2 style={{ margin: '0 0 6px', fontSize: 18, fontWeight: 800 }}>
              Reset Password
            </h2>
            <p className="dt-subtitle" style={{ textAlign: 'left', margin: '0 0 14px' }}>
              Enter your email address and we&apos;ll send a password reset link.
            </p>
            <form onSubmit={handlePasswordReset}>
              <div className="dt-field">
                <div className="dt-input-wrap">
                  <Mail size={16} className="dt-input-icon" />
                  <input
                    type="email"
                    className="dt-input"
                    placeholder="you@example.com"
                    value={resetEmail}
                    onChange={(e) => setResetEmail(e.target.value)}
                    required
                  />
                </div>
              </div>
              <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
                <button
                  type="button"
                  className="dt-link-btn"
                  onClick={() => setForgotOpen(false)}
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="dt-primary-btn"
                  style={{ width: 'auto', padding: '10px 18px' }}
                  disabled={busy}
                >
                  Send Reset Link
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
