import React, { useState } from 'react';
import { Award, Lock, Trash2 } from 'lucide-react';
import { fallbackImageForPath, resolveMediaUrl } from '../../api/client';
import { useApp } from '../../contexts/AppContext';

export const SignatureSvg: React.FC<{ width?: number; height?: number }> = ({
  width = 140,
  height = 32,
}) => (
  <svg
    width={width}
    height={height}
    viewBox="0 0 260 58"
    fill="none"
    xmlns="http://www.w3.org/2000/svg"
    aria-label="James Thew"
  >
    <path
      d="M12 42 C24 10, 36 8, 30 46 C28 54, 14 50, 18 38 C24 22, 48 18, 56 32 C60 40, 48 44, 46 36 C44 26, 62 24, 68 38 C72 28, 82 26, 86 38 C90 28, 102 26, 106 38 C116 38, 126 26, 120 22 C112 18, 108 38, 126 38 C138 38, 148 22, 142 20 C134 18, 134 40, 148 38"
      stroke="#1E1915"
      strokeWidth="2.6"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
    <path
      d="M164 14 L198 14 M181 14 L176 44 M194 8 L190 44 C196 26, 208 26, 210 40 C216 40, 224 24, 218 22 C212 20, 212 40, 226 38 C234 36, 238 26, 242 38 C246 28, 254 24, 256 36"
      stroke="#C2522B"
      strokeWidth="2.4"
      strokeLinecap="round"
      strokeLinejoin="round"
    />
  </svg>
);

export const EditorialImage: React.FC<{
  src?: string | null;
  alt: string;
  style?: React.CSSProperties;
  className?: string;
}> = ({ src, alt, style, className }) => {
  const [failedSrc, setFailedSrc] = useState<string | null>(null);
  const failed = failedSrc === (src ?? null);
  const resolved = failed ? fallbackImageForPath(src) : resolveMediaUrl(src);
  return (
    <img
      src={resolved}
      alt={alt}
      className={className}
      style={{ objectFit: 'cover', ...style }}
      onError={() => {
        if (!failed) setFailedSrc(src ?? null);
      }}
    />
  );
};

export type BadgeTone =
  | 'free'
  | 'paid'
  | 'terracotta'
  | 'terracotta-solid'
  | 'neutral'
  | 'danger'
  | 'warning'
  | 'overlay';

export const Badge: React.FC<{
  tone?: BadgeTone;
  children: React.ReactNode;
  style?: React.CSSProperties;
}> = ({ tone = 'free', children, style }) => (
  <span className={`jt-badge jt-badge-${tone}`} style={style}>
    {children}
  </span>
);

export function contestStatusTone(status: string): BadgeTone {
  switch (status.toLowerCase()) {
    case 'open':
      return 'free';
    case 'reviewing':
      return 'terracotta';
    case 'announced':
      return 'paid';
    case 'cancelled':
      return 'danger';
    default:
      return 'neutral';
  }
}

export const PaywallCard: React.FC<{
  title?: string;
  subtitle?: string;
  onUnlock?: () => void;
}> = ({ title, subtitle, onUnlock }) => {
  const { lang, s, setRoleModalOpen } = useApp();
  const isVi = lang === 'vi';
  const handleClick = onUnlock ?? (() => setRoleModalOpen(true));

  const bullets = isVi
    ? [
        'Chi tiết nhiệt độ, thời gian nấu & kỹ thuật sốt chuẩn khách sạn 5 sao',
        'Truy cập toàn bộ công thức & mẹo nấu ăn do cộng đồng thành viên chia sẻ',
        'Đồng bộ hồ sơ & nội dung song ngữ EN/VI giữa Web và Flutter Android',
        'Giá minh bạch: $10/tháng hoặc $100/năm (Tiết kiệm $20)',
      ]
    : [
        'Step-by-step temperatures, render times & pan-sauce reductions',
        'Access all community recipes & tips shared by fellow members',
        'Bilingual EN/VI content synchronized seamlessly between Web and Android',
        'Simple pricing: $10/month or $100/year (Save $20)',
      ];

  return (
    <div className="jt-brass-box" style={{ padding: '28px 30px', display: 'flex', flexDirection: 'column', gap: 14 }}>
      <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-accent-brass)', display: 'flex', alignItems: 'center', gap: 6 }}>
        <Lock size={13} />
        {isVi ? 'CÔNG THỨC THÀNH VIÊN · MỞ KHÓA THÀNH VIÊN' : 'MEMBERS-ONLY FORMULA · UNLOCK WITH MEMBERSHIP'}
      </div>
      <h2 className="jt-serif-lg" style={{ fontSize: 27 }}>
        {title ?? s.unlockTitle}
      </h2>
      {subtitle && (
        <p style={{ margin: 0, fontSize: 14, color: 'var(--color-text-secondary)' }}>{subtitle}</p>
      )}
      <ul style={{ margin: '2px 0', paddingLeft: 18, color: 'var(--color-text-secondary)', fontSize: 14, lineHeight: 1.75 }}>
        {bullets.map((b) => (
          <li key={b}>{b}</li>
        ))}
      </ul>
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 12, marginTop: 4 }}>
        <button type="button" className="jt-btn jt-btn-brass" onClick={handleClick}>
          <Award size={15} />
          {s.unlockCta}
        </button>
        <button type="button" className="jt-btn jt-btn-secondary" onClick={handleClick}>
          {s.alreadyMemberSignIn}
        </button>
      </div>
    </div>
  );
};

export const ConfirmDeleteModal: React.FC<{
  open: boolean;
  title: string;
  itemName: string;
  message: string;
  loading?: boolean;
  onCancel: () => void;
  onConfirm: () => void;
}> = ({ open, title, itemName, message, loading, onCancel, onConfirm }) => {
  const { s } = useApp();
  if (!open) return null;

  return (
    <div className="jt-modal-backdrop" onClick={onCancel}>
      <div
        className="jt-modal"
        style={{ maxWidth: 420, textAlign: 'center', background: 'var(--color-bg-surface)', borderRadius: 20 }}
        onClick={(e) => e.stopPropagation()}
      >
        <div
          style={{
            width: 52,
            height: 52,
            margin: '0 auto 14px',
            borderRadius: '50%',
            background: 'var(--color-status-danger-tint)',
            color: 'var(--color-status-danger)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
          }}
        >
          <Trash2 size={22} />
        </div>
        <h3 className="jt-serif-md" style={{ fontSize: 22, marginBottom: 8 }}>
          {title}
        </h3>
        <p style={{ margin: '0 0 8px', fontWeight: 600, fontSize: 14 }}>"{itemName}"</p>
        <p style={{ margin: '0 0 22px', fontSize: 13.5, color: 'var(--color-text-secondary)' }}>{message}</p>
        <div style={{ display: 'flex', gap: 10 }}>
          <button
            type="button"
            className="jt-btn jt-btn-secondary"
            style={{ flex: 1, borderRadius: 999 }}
            onClick={onCancel}
            disabled={loading}
          >
            {s.cancel}
          </button>
          <button
            type="button"
            className="jt-btn jt-btn-danger"
            style={{ flex: 1, borderRadius: 999 }}
            onClick={onConfirm}
            disabled={loading}
          >
            {loading ? '...' : s.delete}
          </button>
        </div>
      </div>
    </div>
  );
};

export const EmptyState: React.FC<{
  icon: React.ReactNode;
  title: string;
  message: string;
  action?: React.ReactNode;
}> = ({ icon, title, message, action }) => (
  <div className="jt-card jt-empty">
    <div
      style={{
        width: 52,
        height: 52,
        borderRadius: '50%',
        background: 'var(--color-bg-gold-card)',
        border: '1px solid var(--color-border-gold-soft)',
        color: 'var(--color-accent-brass)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
      }}
    >
      {icon}
    </div>
    <h3 className="jt-serif-md">{title}</h3>
    <p style={{ margin: 0, maxWidth: 460, fontSize: 14, color: 'var(--color-text-secondary)' }}>{message}</p>
    {action && <div style={{ marginTop: 8 }}>{action}</div>}
  </div>
);
