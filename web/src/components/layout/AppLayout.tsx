import React, { useState } from 'react';
import { Link, NavLink, Outlet } from 'react-router-dom';
import { ChevronDown, Shield } from 'lucide-react';
import { useApp } from '../../contexts/AppContext';
import { SiteFeedbackModal } from '../feedback/SiteFeedbackModal';
import { SignatureSvg } from '../ui/EditorialUi';
import { RoleSwitcherModal } from './RoleSwitcherModal';

export const AppLayout: React.FC = () => {
  const [siteFeedbackOpen, setSiteFeedbackOpen] = useState(false);
  const {
    lang,
    s,
    setLang,
    currentUser,
    isGuest,
    isAdmin,
    hasPremiumAccess,
    setRoleModalOpen,
    unreadAnnouncements,
    markAnnouncementsSeen,
    toasts,
  } = useApp();

  const firstName = currentUser?.fullName.split(' ').slice(0, 2).join(' ') ?? '';

  return (
    <div className="jt-app-shell">
      <header className="jt-header">
        <div className="jt-header-inner">
          <Link to="/recipes" className="jt-brand-link" aria-label="JamesThew.com Home">
            <SignatureSvg width={142} height={32} />
          </Link>

          <nav className="jt-nav-links" aria-label="Primary Navigation">
            <NavLink to="/recipes" className={({ isActive }) => `jt-nav-link ${isActive ? 'is-active' : ''}`}>
              {hasPremiumAccess ? s.navAllRecipes : s.navFreeRecipes}
            </NavLink>
            <NavLink to="/tips" className={({ isActive }) => `jt-nav-link ${isActive ? 'is-active' : ''}`}>
              {s.navTips}
            </NavLink>
            <NavLink to="/contests" className={({ isActive }) => `jt-nav-link ${isActive ? 'is-active' : ''}`}>
              {lang === 'vi' ? 'Cuộc thi' : 'Contests'}
            </NavLink>
            <NavLink
              to="/announcements"
              onClick={markAnnouncementsSeen}
              className={({ isActive }) => `jt-nav-link ${isActive ? 'is-active' : ''}`}
            >
              {s.navAnnouncements}
              {unreadAnnouncements > 0 && <span className="jt-nav-dot" title="New winner published" />}
            </NavLink>
            {isAdmin && (
              <NavLink to="/admin" className={({ isActive }) => `jt-nav-link ${isActive ? 'is-active' : ''}`}>
                {s.navAdminPortal}
              </NavLink>
            )}
          </nav>

          <div className="jt-header-actions">
            {/* Figma Control / Language Toggle */}
            <div className="jt-lang-toggle" role="group" aria-label="Language">
              <button
                type="button"
                className={`jt-lang-btn ${lang === 'en' ? 'is-active' : ''}`}
                onClick={() => setLang('en')}
              >
                EN
              </button>
              <button
                type="button"
                className={`jt-lang-btn ${lang === 'vi' ? 'is-active' : ''}`}
                onClick={() => setLang('vi')}
              >
                VI
              </button>
            </div>

            {isGuest && (
              <>
                <button
                  type="button"
                  className="jt-btn jt-btn-ghost jt-btn-sm"
                  onClick={() => setRoleModalOpen(true)}
                >
                  {s.login}
                </button>
                <button
                  type="button"
                  className="jt-btn jt-btn-primary jt-btn-sm"
                  onClick={() => setRoleModalOpen(true)}
                >
                  {s.joinMembership}
                </button>
              </>
            )}

            {!isGuest && !isAdmin && (
              <>
                <Link to="/profile" className="jt-btn jt-btn-secondary jt-btn-sm">
                  {s.navMyKitchen} · {firstName}
                </Link>
                <button
                  type="button"
                  className="jt-btn jt-btn-ghost jt-btn-sm"
                  onClick={() => setRoleModalOpen(true)}
                  title={s.switchRole}
                >
                  <ChevronDown size={14} />
                </button>
              </>
            )}

            {isAdmin && (
              <>
                <Link
                  to="/admin"
                  className="jt-btn jt-btn-sm"
                  style={{
                    background: 'var(--color-accent-brass-tint)',
                    color: 'var(--color-accent-brass)',
                    borderColor: 'var(--color-accent-brass)',
                  }}
                >
                  <Shield size={13} />
                  {s.navAdminPortal}
                </Link>
                <Link to="/profile" style={{ fontSize: 13, fontWeight: 600, padding: '0 4px' }}>
                  {firstName || 'Chef James'}
                </Link>
                <button
                  type="button"
                  className="jt-btn jt-btn-ghost jt-btn-sm"
                  onClick={() => setRoleModalOpen(true)}
                  title={s.switchRole}
                >
                  <ChevronDown size={14} />
                </button>
              </>
            )}
          </div>
        </div>
      </header>

      <main className="jt-main">
        <Outlet />
      </main>

      <footer className="jt-footer">
        <div className="jt-footer-inner">
          <div>
            <SignatureSvg width={128} height={28} />
            <div style={{ fontSize: 12.5, color: 'var(--color-text-secondary)', marginTop: 6 }}>
              {lang === 'vi'
                ? 'Liên hệ Chef James Thew: james@jamesthew.com · Studio: 42 Xuân Thủy, TP.HCM · +84 28 3898 1204'
                : 'Owner & Studio Contact: james@jamesthew.com · Studio Kitchen: 42 Xuan Thuy, HCMC · +84 28 3898 1204'}
            </div>
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 20, fontSize: 13, fontWeight: 500, alignItems: 'center' }}>
            <Link to="/recipes">{s.navAllRecipes}</Link>
            <Link to="/tips">{s.navTips}</Link>
            <Link to="/contests">{lang === 'vi' ? 'Cuộc thi' : 'Contests'}</Link>
            <Link to="/announcements">{s.navAnnouncements}</Link>
            <button
              type="button"
              onClick={() => setSiteFeedbackOpen(true)}
              style={{ border: 'none', background: 'transparent', padding: 0, cursor: 'pointer', font: 'inherit', color: 'var(--color-brand-terracotta)', fontWeight: 600 }}
            >
              {lang === 'vi' ? 'Góp ý website' : 'Site Feedback'}
            </button>
            <Link to="/profile">{s.navMyKitchen}</Link>
            <Link to="/admin">{s.navAdminPortal}</Link>
          </div>
        </div>
      </footer>

      <RoleSwitcherModal />
      <SiteFeedbackModal open={siteFeedbackOpen} onClose={() => setSiteFeedbackOpen(false)} />

      {toasts.length > 0 && (
        <div className="jt-toast-container" aria-live="polite">
          {toasts.map((t) => (
            <div key={t.id} className={`jt-toast ${t.isError ? 'is-error' : ''}`}>
              {t.message}
            </div>
          ))}
        </div>
      )}
    </div>
  );
};
