import React, { useState } from 'react';
import { RefreshCw, X } from 'lucide-react';
import { extractApiError } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import { Badge } from '../ui/EditorialUi';

export const RoleSwitcherModal: React.FC = () => {
  const {
    lang,
    roleModalOpen,
    setRoleModalOpen,
    personas,
    loadingPersonas,
    personasError,
    reloadPersonas,
    currentUser,
    isGuest,
    isAuthenticated,
    isJwtSession,
    login,
    register,
    logout,
    switchToGuest,
    switchToUser,
    showToast,
  } = useApp();

  const [tab, setTab] = useState<'login' | 'register' | 'dev'>('login');
  const [fullName, setFullName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  if (!roleModalOpen) return null;
  const isVi = lang === 'vi';

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    setBusy(true);
    try {
      await login(email.trim(), password);
      setRoleModalOpen(false);
      showToast(isVi ? 'Đăng nhập thành công.' : 'Signed in successfully.');
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusy(false);
    }
  };

  const handleRegister = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    if (fullName.trim().length < 2) {
      setError(isVi ? 'Họ tên tối thiểu 2 ký tự.' : 'Full name must be at least 2 characters.');
      return;
    }
    if (password.length < 8) {
      setError(isVi ? 'Mật khẩu tối thiểu 8 ký tự.' : 'Password must be at least 8 characters.');
      return;
    }
    setBusy(true);
    try {
      await register({ fullName: fullName.trim(), email: email.trim(), password });
      setRoleModalOpen(false);
      showToast(isVi ? 'Đăng ký thành công.' : 'Account created and signed in.');
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="jt-modal-backdrop" onClick={() => setRoleModalOpen(false)}>
      <div className="jt-modal" style={{ maxWidth: 520 }} onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12 }}>
          <div>
            <div className="jt-kicker">JAMESTHEW STUDIO ACCOUNT</div>
            <h2 className="jt-serif-lg" style={{ fontSize: 24, marginTop: 4 }}>
              {isVi ? 'Tài khoản & Vai trò' : 'Account & Studio Access'}
            </h2>
          </div>
          <div style={{ display: 'flex', gap: 6 }}>
            {isAuthenticated && (
              <button
                type="button"
                className="jt-btn jt-btn-secondary jt-btn-sm"
                onClick={() => {
                  void logout();
                  setRoleModalOpen(false);
                  showToast(isVi ? 'Đã đăng xuất.' : 'Signed out.');
                }}
              >
                {isVi ? 'Đăng xuất' : 'Sign Out'}
              </button>
            )}
            <button
              type="button"
              className="jt-btn jt-btn-ghost jt-btn-sm"
              onClick={() => setRoleModalOpen(false)}
              aria-label="Close"
            >
              <X size={18} />
            </button>
          </div>
        </div>

        <div style={{ display: 'flex', gap: 6, margin: '14px 0' }}>
          <button type="button" className={`jt-pill ${tab === 'login' ? 'is-active' : ''}`} onClick={() => { setTab('login'); setError(null); }}>
            {isVi ? 'Đăng nhập' : 'Sign In'}
          </button>
          <button type="button" className={`jt-pill ${tab === 'register' ? 'is-active' : ''}`} onClick={() => { setTab('register'); setError(null); }}>
            {isVi ? 'Đăng ký' : 'Create Account'}
          </button>
          <button type="button" className={`jt-pill ${tab === 'dev' ? 'is-active' : ''}`} onClick={() => { setTab('dev'); setError(null); }}>
            {isVi ? 'Vai trò Dev' : 'Dev Personas'}
          </button>
        </div>

        {error && (
          <div style={{ padding: 10, borderRadius: 8, marginBottom: 12, background: 'var(--color-status-danger-tint)', color: 'var(--color-status-danger)', fontSize: 12.5 }}>
            {error}
          </div>
        )}

        {tab === 'login' && (
          <form onSubmit={(e) => void handleLogin(e)} style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <input className="jt-input" type="email" required placeholder="member@jamesthew.com" value={email} onChange={(e) => setEmail(e.target.value)} />
            <input className="jt-input" type="password" required placeholder={isVi ? 'Mật khẩu' : 'Password'} value={password} onChange={(e) => setPassword(e.target.value)} />
            <button type="submit" className="jt-btn jt-btn-primary" disabled={busy}>
              {busy ? (isVi ? 'Đang đăng nhập...' : 'Signing in...') : (isVi ? 'Đăng nhập' : 'Sign In')}
            </button>
          </form>
        )}

        {tab === 'register' && (
          <form onSubmit={(e) => void handleRegister(e)} style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <input className="jt-input" required placeholder={isVi ? 'Họ và tên' : 'Full Name'} value={fullName} onChange={(e) => setFullName(e.target.value)} />
            <input className="jt-input" type="email" required placeholder="Email" value={email} onChange={(e) => setEmail(e.target.value)} />
            <input className="jt-input" type="password" required minLength={8} placeholder={isVi ? 'Mật khẩu (tối thiểu 8 ký tự)' : 'Password (min 8 chars)'} value={password} onChange={(e) => setPassword(e.target.value)} />
            <button type="submit" className="jt-btn jt-btn-primary" disabled={busy}>
              {busy ? (isVi ? 'Đang tạo tài khoản...' : 'Creating account...') : (isVi ? 'Tạo tài khoản' : 'Create Account')}
            </button>
          </form>
        )}

        {tab === 'dev' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            <button
              type="button"
              onClick={() => {
                switchToGuest();
                setRoleModalOpen(false);
                showToast(isVi ? 'Đã chuyển sang Khách (Guest).' : 'Switched to Guest Visitor.');
              }}
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                textAlign: 'left',
                padding: '12px 14px',
                borderRadius: 10,
                cursor: 'pointer',
                background: isGuest ? 'var(--color-brand-terracotta-tint)' : 'var(--color-bg-surface)',
                border: isGuest ? '1.5px solid var(--color-brand-terracotta)' : '1px solid var(--color-border-hairline)',
              }}
            >
              <div>
                <div style={{ fontWeight: 600, fontSize: 14 }}>{isVi ? 'Khách (Guest Visitor)' : 'Guest Visitor'}</div>
                <div style={{ fontSize: 12, color: 'var(--color-text-secondary)' }}>
                  {isVi ? 'Chưa đăng nhập · Chỉ xem món FREE' : 'Unauthenticated · FREE items only'}
                </div>
              </div>
              <Badge tone="neutral">GUEST</Badge>
            </button>

            {loadingPersonas && (
              <div style={{ padding: 16, textAlign: 'center', fontSize: 13, color: 'var(--color-text-muted)' }}>
                Loading personas...
              </div>
            )}

            {personasError && (
              <div style={{ padding: 12, borderRadius: 8, background: 'var(--color-status-danger-tint)', color: 'var(--color-status-danger)', fontSize: 12.5, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <span>{personasError}</span>
                <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" onClick={() => void reloadPersonas()}>
                  <RefreshCw size={13} /> Retry
                </button>
              </div>
            )}

            {!loadingPersonas &&
              personas.map((p) => {
                const selected = !isJwtSession && currentUser?.id === p.id;
                const isAdmin = p.role.toLowerCase() === 'admin';
                const tone = isAdmin ? 'terracotta' : p.isActiveMember ? 'free' : 'warning';
                const badgeLabel = isAdmin ? 'ADMIN' : p.isActiveMember ? 'ACTIVE' : 'EXPIRED';

                return (
                  <button
                    key={p.id}
                    type="button"
                    onClick={() => {
                      switchToUser(p);
                      setRoleModalOpen(false);
                      showToast(`${isVi ? 'Đã chuyển sang' : 'Switched to'} ${p.fullName}`);
                    }}
                    style={{
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'space-between',
                      textAlign: 'left',
                      padding: '12px 14px',
                      borderRadius: 10,
                      cursor: 'pointer',
                      background: selected ? 'var(--color-brand-terracotta-tint)' : 'var(--color-bg-surface)',
                      border: selected ? '1.5px solid var(--color-brand-terracotta)' : '1px solid var(--color-border-hairline)',
                    }}
                  >
                    <div>
                      <div style={{ fontWeight: 600, fontSize: 14 }}>{p.fullName}</div>
                      <div style={{ fontSize: 12, color: 'var(--color-text-secondary)' }}>
                        {p.email} · {p.label}
                      </div>
                    </div>
                    <Badge tone={tone}>{badgeLabel}</Badge>
                  </button>
                );
              })}
          </div>
        )}
      </div>
    </div>
  );
};
