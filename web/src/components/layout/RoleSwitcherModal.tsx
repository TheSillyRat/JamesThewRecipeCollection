import React from 'react';
import { RefreshCw, X } from 'lucide-react';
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
    switchToGuest,
    switchToUser,
    showToast,
  } = useApp();

  if (!roleModalOpen) return null;
  const isVi = lang === 'vi';

  return (
    <div className="jt-modal-backdrop" onClick={() => setRoleModalOpen(false)}>
      <div className="jt-modal" style={{ maxWidth: 520 }} onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12 }}>
          <div>
            <div className="jt-kicker">DEV ROLE SWITCHER</div>
            <h2 className="jt-serif-lg" style={{ fontSize: 24, marginTop: 4 }}>
              {isVi ? 'Chuyển Vai Trò Thử Nghiệm' : 'Switch Studio Persona'}
            </h2>
          </div>
          <button
            type="button"
            className="jt-btn jt-btn-ghost jt-btn-sm"
            onClick={() => setRoleModalOpen(false)}
            aria-label="Close"
          >
            <X size={18} />
          </button>
        </div>

        <p style={{ margin: '8px 0 16px', fontSize: 13, color: 'var(--color-text-secondary)' }}>
          {isVi
            ? 'Chuyển nhanh vai trò kết nối trực tiếp tới JamesThewAPI (/api/v1/dev-auth/personas) để kiểm thử Server Paywall, quyền sở hữu Mẹo bếp và Cổng Quản trị Cuộc thi.'
            : 'Switch personas live against JamesThewAPI (/api/v1/dev-auth/personas) to test Server Paywall (Guest/Expired), Tip Ownership (2 Members), and Admin Contest Judging.'}
        </p>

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
                {isVi ? 'Chưa đăng nhập · Chỉ xem trọn vẹn món FREE, Paywall hoạt động' : 'Unauthenticated · FREE items only, Server Paywall active'}
              </div>
            </div>
            <Badge tone="neutral">GUEST</Badge>
          </button>

          {loadingPersonas && (
            <div style={{ padding: 20, textAlign: 'center', fontSize: 13, color: 'var(--color-text-muted)' }}>
              Loading personas from JamesThewAPI...
            </div>
          )}

          {personasError && (
            <div
              style={{
                padding: 12,
                borderRadius: 8,
                background: 'var(--color-status-danger-tint)',
                color: 'var(--color-status-danger)',
                fontSize: 12.5,
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                gap: 10,
              }}
            >
              <span>{personasError}</span>
              <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" onClick={() => void reloadPersonas()}>
                <RefreshCw size={13} />
                Retry
              </button>
            </div>
          )}

          {!loadingPersonas &&
            personas.map((p) => {
              const selected = currentUser?.id === p.id;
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
                    showToast(isVi ? `Đã đăng nhập với vai trò ${p.fullName}` : `Signed in as ${p.fullName}`);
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
      </div>
    </div>
  );
};
