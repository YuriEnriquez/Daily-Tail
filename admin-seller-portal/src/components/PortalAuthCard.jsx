import { useState } from 'react';
import {
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
  signInWithPopup,
} from 'firebase/auth';
import { Eye, EyeOff, Lock, Mail, ShieldCheck, Store } from 'lucide-react';
import { auth, googleProvider } from '../firebase';
import { recordPortalLogin } from '../portalApi';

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
  if (code === 'auth/popup-closed-by-user') {
    return 'Google sign-in was cancelled.';
  }
  return err?.message || 'Authentication failed. Please try again.';
}

export default function PortalAuthCard({
  role,
  dark,
  onSignedIn,
  onNavigate,
}) {
  const isAdmin = role === 'admin';
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);

  const [busy, setBusy] = useState(false);
  const [errorMsg, setErrorMsg] = useState('');
  const [statusMsg, setStatusMsg] = useState('');

  const [forgotOpen, setForgotOpen] = useState(false);
  const [resetEmail, setResetEmail] = useState('');

  const logoSrc = dark
    ? '/daily_tail_darkmode-wobg.png'
    : '/Daily_Tail-removebg-preview.png';

  async function syncLoginToDatabase(user) {
    const res = await recordPortalLogin(user, {
      role,
      displayName: user.displayName || '',
    });
    onSignedIn(res.account);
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

    setBusy(true);
    try {
      const cred = await signInWithEmailAndPassword(auth, trimmedEmail, password);
      await syncLoginToDatabase(cred.user);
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
      await syncLoginToDatabase(cred.user);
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

  return (
    <>
      <main className="dt-card">
        <div className="dt-logo-wrap">
          <img src={logoSrc} alt="Daily Tail" className="dt-logo" />
          <span
            className="dt-portal-badge"
            style={{
              background: isAdmin ? 'var(--dt-peach)' : 'var(--dt-sand)',
            }}
          >
            {isAdmin ? <ShieldCheck size={13} /> : <Store size={13} />}
            {isAdmin ? 'Daily Tail Admin Portal' : 'Goodies Seller Portal'}
          </span>
        </div>

        <h1 className="dt-heading">
          {isAdmin ? 'Admin Sign In' : 'Seller Sign In'}
        </h1>
        <p className="dt-subtitle">
          {isAdmin
            ? 'Manage Daily Tail users, seller performance, sales, and applications'
            : 'Manage your Goodies products, inventory, and shop sales'}
        </p>

        {errorMsg && <div className="dt-error">{errorMsg}</div>}
        {statusMsg && <div className="dt-success">{statusMsg}</div>}

        <form onSubmit={handleEmailSubmit}>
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
                autoComplete="current-password"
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

          <button type="submit" className="dt-primary-btn" disabled={busy}>
            {busy ? 'Signing in...' : 'Sign In'}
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

        <div className="dt-switch-portal">
          <button
            type="button"
            className="dt-link-btn"
            onClick={() => onNavigate(isAdmin ? '/seller' : '/admin')}
          >
            {isAdmin
              ? 'Are you a Goodies seller? Go to Seller Login →'
              : 'Daily Tail team member? Go to Admin Login →'}
          </button>
        </div>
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
    </>
  );
}
