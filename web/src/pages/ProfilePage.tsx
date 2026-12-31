import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { Camera, Edit3, Eye, Plus, Receipt, Shield, Trash2, User } from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { extractApiError, mediaApi, profileApi, tipsApi } from '../api/client';
import { useApp } from '../contexts/AppContext';
import type { TipDto } from '../types/api';
import { Badge, ConfirmDeleteModal, EditorialImage, EmptyState } from '../components/ui/EditorialUi';
import { TipFormModal } from '../components/tips/TipFormModal';

function formatDate(iso: string, lang: 'en' | 'vi'): string {
  return new Intl.DateTimeFormat(lang === 'vi' ? 'vi-VN' : 'en-US', {
    month: 'short',
    day: '2-digit',
    year: 'numeric',
  }).format(new Date(iso));
}

function getInitials(name: string): string {
  const parts = name.trim().split(/\s+/);
  if (!parts[0]) return 'JT';
  return parts.length === 1
    ? parts[0][0].toUpperCase()
    : `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase();
}

export const ProfilePage: React.FC = () => {
  const {
    lang,
    s,
    currentUser,
    isGuest,
    isAdmin,
    setRoleModalOpen,
    switchToGuest,
    syncProfileUpdate,
    showToast,
  } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();

  const [activeTab, setActiveTab] = useState<'overview' | 'tips' | 'billing'>('overview');
  const [fullName, setFullName] = useState('');
  const [phone, setPhone] = useState('');
  const [city, setCity] = useState('');
  const [bio, setBio] = useState('');
  const [avatarUrl, setAvatarUrl] = useState<string | null>(null);
  const [preferredLang, setPreferredLang] = useState<'en' | 'vi'>('en');
  const [formError, setFormError] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);
  const [uploadingAvatar, setUploadingAvatar] = useState(false);

  const [tipModalOpen, setTipModalOpen] = useState(false);
  const [editingTip, setEditingTip] = useState<TipDto | null>(null);
  const [deletingTip, setDeletingTip] = useState<TipDto | null>(null);
  const [deletingLoading, setDeletingLoading] = useState(false);

  const profileQuery = useQuery({
    queryKey: ['profile', currentUser?.id ?? 0, lang],
    queryFn: () => profileApi.getMyProfile(),
    enabled: !isGuest,
  });

  const myTipsQuery = useQuery({
    queryKey: ['profile-my-tips', currentUser?.id ?? 0, lang],
    queryFn: () => tipsApi.getTips({ page: 1, pageSize: 20, scope: 'mine' }),
    enabled: !isGuest,
  });

  const hydrate = (p: NonNullable<typeof profileQuery.data>) => {
    setFullName(p.fullName);
    setPhone(p.phone ?? '');
    setCity(p.city ?? '');
    setBio(p.bio ?? '');
    setAvatarUrl(p.avatarUrl ?? null);
    setPreferredLang(p.preferredLang === 'vi' ? 'vi' : 'en');
    setFormError(null);
  };

  useEffect(() => {
    if (profileQuery.data) {
      hydrate(profileQuery.data);
    }
  }, [profileQuery.data]);

  if (isGuest) {
    const compareRows = [
      [isVi ? 'Công thức & Mẹo miễn phí' : 'Free Recipes & Tips', isVi ? 'Có' : 'Yes', isVi ? 'Có' : 'Yes'],
      [isVi ? 'Xem Vinh danh Cuộc thi' : 'Contest Announcements', isVi ? 'Có' : 'Yes', isVi ? 'Có' : 'Yes'],
      [isVi ? 'Công thức Thành viên' : 'Members-Only Formulas', '—', isVi ? 'Tất cả' : 'All'],
      [isVi ? 'Đăng & Sửa Mẹo bếp' : 'Publish / Edit Own Tips', '—', isVi ? 'Có' : 'Yes'],
    ];

    return (
      <div className="jt-container" style={{ maxWidth: 820, display: 'flex', flexDirection: 'column', gap: 20 }}>
        <div className="jt-card" style={{ padding: '36px 32px', textAlign: 'center' }}>
          <div
            style={{
              width: 60,
              height: 60,
              borderRadius: '50%',
              margin: '0 auto 14px',
              background: 'var(--color-bg-gold-card)',
              border: '1px solid var(--color-border-gold-soft)',
              color: 'var(--color-accent-brass)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
            }}
          >
            <User size={26} />
          </div>
          <h1 className="jt-serif-lg" style={{ fontSize: 28 }}>
            {s.guestHubTitle}
          </h1>
          <p style={{ margin: '8px auto 22px', maxWidth: 500, fontSize: 14.5, color: 'var(--color-text-secondary)' }}>
            {s.guestHubDesc}
          </p>
          <div style={{ display: 'flex', justifyContent: 'center', flexWrap: 'wrap', gap: 12 }}>
            <button type="button" className="jt-btn jt-btn-primary" onClick={() => setRoleModalOpen(true)}>
              {s.joinMembership}
            </button>
            <button type="button" className="jt-btn jt-btn-secondary" onClick={() => setRoleModalOpen(true)}>
              {isVi ? 'Đăng nhập tài khoản có sẵn' : 'Sign In to Existing Account'}
            </button>
          </div>
        </div>

        <div className="jt-brass-box" style={{ padding: '20px 24px' }}>
          <div className="jt-kicker" style={{ marginBottom: 12 }}>
            {isVi ? 'SO SÁNH KHÁCH & THÀNH VIÊN' : 'GUEST VS REGISTERED MEMBER'}
          </div>
          <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13.5 }}>
            <thead>
              <tr style={{ borderBottom: '1px solid var(--color-border-gold-soft)' }}>
                <th style={{ textAlign: 'left', padding: '8px 0', fontSize: 11 }} className="jt-mono">
                  {isVi ? 'TÍNH NĂNG' : 'FEATURE'}
                </th>
                <th style={{ textAlign: 'center', padding: '8px 0', fontSize: 11 }} className="jt-mono">
                  {isVi ? 'KHÁCH' : 'GUEST'}
                </th>
                <th style={{ textAlign: 'center', padding: '8px 0', fontSize: 11, color: 'var(--color-brand-terracotta)' }} className="jt-mono">
                  {isVi ? 'THÀNH VIÊN' : 'MEMBER'}
                </th>
              </tr>
            </thead>
            <tbody>
              {compareRows.map(([feat, g, m]) => (
                <tr key={feat} style={{ borderBottom: '1px solid rgba(222, 201, 164, 0.5)' }}>
                  <td style={{ padding: '10px 0' }}>{feat}</td>
                  <td style={{ textAlign: 'center', fontWeight: 600, color: g === '—' ? 'var(--color-text-muted)' : undefined }}>{g}</td>
                  <td style={{ textAlign: 'center', fontWeight: 600 }}>{m}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    );
  }

  if (profileQuery.isLoading) {
    return (
      <div className="jt-container">
        <div className="jt-card" style={{ height: 340, background: 'var(--color-bg-parchment)', opacity: 0.6 }} />
      </div>
    );
  }

  if (profileQuery.isError || !profileQuery.data) {
    return (
      <div className="jt-container">
        <EmptyState
          icon={<User size={24} />}
          title={isVi ? 'Không tải được hồ sơ cá nhân' : 'Unable to load profile'}
          message={extractApiError(profileQuery.error)}
          action={
            <button type="button" className="jt-btn jt-btn-primary" onClick={() => void profileQuery.refetch()}>
              {s.retry}
            </button>
          }
        />
      </div>
    );
  }

  const profile = profileQuery.data;
  const sub = profile.currentSubscription;
  const myTips = myTipsQuery.data?.items ?? [];

  const handleAvatarUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploadingAvatar(true);
    try {
      const url = await mediaApi.uploadImage(file, 'avatars');
      setAvatarUrl(url);
      showToast(isVi ? 'Đã tải ảnh đại diện mới. Hãy bấm Lưu thay đổi.' : 'Avatar uploaded. Click Save Profile Changes to persist.');
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setUploadingAvatar(false);
      e.target.value = '';
    }
  };

  const handleSaveProfile = async (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);
    const trimmedName = fullName.trim();
    if (trimmedName.length < 2 || trimmedName.length > 150) {
      setFormError(isVi ? 'Họ và tên phải từ 2 đến 150 ký tự.' : 'Full name must be between 2 and 150 characters.');
      return;
    }
    const trimmedPhone = phone.trim();
    if (trimmedPhone && !/^[0-9+\-\s()]{7,20}$/.test(trimmedPhone)) {
      setFormError(isVi ? 'Số điện thoại không hợp lệ (7–20 ký tự số).' : 'Invalid phone format (7–20 digits).');
      return;
    }
    if (city.trim().length > 100) {
      setFormError(isVi ? 'Tên thành phố tối đa 100 ký tự.' : 'City must be 100 characters or fewer.');
      return;
    }
    if (bio.trim().length > 500) {
      setFormError(isVi ? 'Giới thiệu gian bếp tối đa 500 ký tự.' : 'Kitchen bio must be 500 characters or fewer.');
      return;
    }

    setSaving(true);
    try {
      const updated = await profileApi.updateMyProfile({
        fullName: trimmedName,
        phone: trimmedPhone || null,
        city: city.trim() || null,
        bio: bio.trim() || null,
        avatarUrl,
        preferredLang,
      });
      syncProfileUpdate({
        fullName: updated.fullName,
        avatarUrl: updated.avatarUrl,
        preferredLang: updated.preferredLang === 'vi' ? 'vi' : 'en',
      });
      await queryClient.invalidateQueries({ queryKey: ['profile'] });
      showToast(s.profileSaved);
    } catch (err) {
      setFormError(extractApiError(err));
    } finally {
      setSaving(false);
    }
  };

  const handleEditTip = async (tip: TipDto) => {
    try {
      const full = await tipsApi.getTip(tip.id);
      setEditingTip(full);
      setTipModalOpen(true);
    } catch (err) {
      showToast(extractApiError(err), true);
    }
  };

  const handleConfirmDeleteTip = async () => {
    if (!deletingTip) return;
    setDeletingLoading(true);
    try {
      await tipsApi.deleteTip(deletingTip.id);
      setDeletingTip(null);
      showToast(isVi ? 'Đã xóa mẹo nấu ăn.' : 'Cooking tip deleted.');
      await queryClient.invalidateQueries({ queryKey: ['profile-my-tips'] });
      await queryClient.invalidateQueries({ queryKey: ['profile'] });
      await queryClient.invalidateQueries({ queryKey: ['tips'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setDeletingLoading(false);
    }
  };

  return (
    <div className="jt-container" style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
      {/* Figma W09 Top Identity & Membership Summary Banner */}
      <section
        className="jt-card"
        style={{
          padding: '22px 26px',
          display: 'flex',
          flexWrap: 'wrap',
          justifyContent: 'space-between',
          alignItems: 'center',
          gap: 18,
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 16 }}>
          <div style={{ position: 'relative' }}>
            <div
              style={{
                width: 68,
                height: 68,
                borderRadius: '50%',
                overflow: 'hidden',
                border: '2px solid var(--color-brand-terracotta)',
                background: 'var(--color-bg-gold-card)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontFamily: 'var(--font-display)',
                fontWeight: 700,
                fontSize: 22,
                color: 'var(--color-brand-terracotta)',
              }}
            >
              {avatarUrl ? (
                <EditorialImage src={avatarUrl} alt={profile.fullName} style={{ width: '100%', height: '100%' }} />
              ) : (
                getInitials(profile.fullName)
              )}
            </div>
            <label
              title={isVi ? 'Đổi ảnh đại diện' : 'Upload avatar'}
              style={{
                position: 'absolute',
                right: -2,
                bottom: -2,
                width: 26,
                height: 26,
                borderRadius: '50%',
                background: 'var(--color-brand-terracotta)',
                color: '#FFFFFF',
                border: '2px solid #FFFFFF',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                cursor: 'pointer',
              }}
            >
              <Camera size={12} />
              <input type="file" accept="image/*" hidden disabled={uploadingAvatar} onChange={(e) => void handleAvatarUpload(e)} />
            </label>
          </div>

          <div>
            <h1 className="jt-serif-lg" style={{ fontSize: 28 }}>
              {profile.fullName} · {profile.role}
            </h1>
            <div style={{ fontSize: 13.5, color: 'var(--color-text-secondary)', marginTop: 3 }}>
              {[profile.email, profile.city, `Preferred Language: ${profile.preferredLang.toUpperCase()}`]
                .filter(Boolean)
                .join(' · ')}
            </div>
          </div>
        </div>

        {/* Right Brass Membership Box (Figma W09) */}
        <div
          className="jt-brass-box"
          style={{
            padding: '12px 18px',
            minWidth: 260,
            borderWidth: 1,
            background: sub?.isExpired ? 'var(--color-status-warning-tint)' : 'var(--color-accent-brass-tint)',
          }}
        >
          {isAdmin ? (
            <>
              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-accent-brass)' }}>
                CHEF JAMES STUDIO ADMIN
              </div>
              <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 12, marginTop: 4 }}>
                <span style={{ fontSize: 12.5, fontWeight: 600 }}>{isVi ? 'Toàn quyền quản trị cuộc thi' : 'Full Contest & Content Control'}</span>
                <Link to="/admin/contests" className="jt-btn jt-btn-brass jt-btn-sm">
                  <Shield size={12} />
                  {s.navAdminPortal}
                </Link>
              </div>
            </>
          ) : sub ? (
            <>
              <div className="jt-mono" style={{ fontSize: 11, color: sub.isExpired ? 'var(--color-status-warning)' : 'var(--color-accent-brass)' }}>
                {sub.isExpired
                  ? 'MEMBERSHIP EXPIRED'
                  : `ACTIVE ${sub.planCode.toUpperCase()} MEMBERSHIP ($${sub.priceUsd.toFixed(0)})`}
              </div>
              <div style={{ fontSize: 12.5, fontWeight: 600, marginTop: 3 }}>
                {isVi ? 'Hiệu lực đến' : 'Valid until'} {formatDate(sub.endDate, lang)}
                {profile.paymentHistory[0] ? ` · ${profile.paymentHistory[0].receiptCode}` : ''}
              </div>
            </>
          ) : (
            <div className="jt-mono" style={{ fontSize: 11.5, color: 'var(--color-text-secondary)' }}>
              {profile.myTipsCount} TIPS · {profile.myRecipesCount} RECIPES
            </div>
          )}
        </div>
      </section>

      {/* Figma W09 Tab Pills */}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, alignItems: 'center' }}>
        {(
          [
            ['overview', s.editProfileInline],
            ['tips', `${s.myTipsCrud} (${profile.myTipsCount})`],
            ['billing', `${s.billingHistory} (${profile.paymentHistory.length})`],
          ] as const
        ).map(([key, label]) => (
          <button
            key={key}
            type="button"
            className={`jt-btn jt-btn-sm ${activeTab === key ? 'jt-btn-primary' : 'jt-btn-secondary'}`}
            onClick={() => setActiveTab(key)}
          >
            {label}
          </button>
        ))}

        <button
          type="button"
          className="jt-btn jt-btn-danger-soft jt-btn-sm"
          style={{ marginLeft: 'auto' }}
          onClick={() => {
            switchToGuest();
            showToast(isVi ? 'Đã đăng xuất về chế độ Khách.' : 'Signed out to Guest mode.');
          }}
        >
          {isVi ? 'Đăng xuất' : 'Sign Out'}
        </button>
      </div>

      {/* Main W09 Content */}
      {activeTab === 'overview' && (
        <section className="jt-profile-grid">
          {/* Left Card: Edit Profile Inline */}
          <form className="jt-card" style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 14 }} onSubmit={(e) => void handleSaveProfile(e)}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <h2 className="jt-serif-md" style={{ fontSize: 22 }}>
                {s.editProfileInline}
              </h2>
              <Badge tone="terracotta">{isVi ? 'SỬA TRỰC TIẾP' : 'EDITING INLINE'}</Badge>
            </div>

            <div>
              <label className="jt-label">{isVi ? 'Họ và tên *' : 'Full Name *'}</label>
              <input className="jt-input" value={fullName} onChange={(e) => setFullName(e.target.value)} required />
            </div>

            <div>
              <label className="jt-label">{isVi ? 'Email (Chỉ đọc)' : 'Email Address (Read-only)'}</label>
              <input className="jt-input" value={profile.email} disabled />
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
              <div>
                <label className="jt-label">{isVi ? 'Số điện thoại' : 'Phone'}</label>
                <input
                  className="jt-input"
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  placeholder="+84 908 112 233"
                />
              </div>
              <div>
                <label className="jt-label">{isVi ? 'Thành phố' : 'City'}</label>
                <input
                  className="jt-input"
                  value={city}
                  onChange={(e) => setCity(e.target.value)}
                  placeholder="Ho Chi Minh City"
                />
              </div>
            </div>

            <div>
              <label className="jt-label">
                {isVi ? 'Giới thiệu gian bếp (Bio)' : 'Kitchen Bio'}{' '}
                <span className="jt-mono" style={{ fontWeight: 400, color: 'var(--color-text-muted)' }}>
                  ({bio.length}/500)
                </span>
              </label>
              <textarea
                className="jt-textarea"
                rows={3}
                maxLength={500}
                value={bio}
                onChange={(e) => setBio(e.target.value)}
                placeholder={isVi ? 'Giới thiệu phong cách nấu ăn của bạn...' : 'Weekend baker obsessed with hand-rolled pasta...'}
              />
            </div>

            <div>
              <label className="jt-label">{isVi ? 'Ngôn ngữ ưu tiên (EN / VI)' : 'Preferred Language (EN / VI)'}</label>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
                {(
                  [
                    ['en', 'English (EN)'],
                    ['vi', 'Tiếng Việt (VI)'],
                  ] as const
                ).map(([code, label]) => (
                  <button
                    key={code}
                    type="button"
                    onClick={() => setPreferredLang(code)}
                    style={{
                      padding: '9px 12px',
                      borderRadius: 6,
                      cursor: 'pointer',
                      fontWeight: 600,
                      fontSize: 13,
                      background: preferredLang === code ? 'var(--color-brand-terracotta-tint)' : 'var(--color-bg-surface)',
                      color: preferredLang === code ? 'var(--color-brand-terracotta)' : 'var(--color-text-secondary)',
                      border:
                        preferredLang === code
                          ? '1.5px solid var(--color-brand-terracotta)'
                          : '1px solid var(--color-border-hairline)',
                    }}
                  >
                    {label}
                  </button>
                ))}
              </div>
            </div>

            {formError && (
              <div
                style={{
                  padding: '10px 12px',
                  borderRadius: 6,
                  background: 'var(--color-status-danger-tint)',
                  color: 'var(--color-status-danger)',
                  fontSize: 13,
                }}
              >
                {formError}
              </div>
            )}

            <div style={{ display: 'flex', gap: 10, marginTop: 4 }}>
              <button
                type="button"
                className="jt-btn jt-btn-secondary"
                onClick={() => hydrate(profile)}
                disabled={saving}
              >
                {s.cancel}
              </button>
              <button type="submit" className="jt-btn jt-btn-primary" style={{ flex: 1 }} disabled={saving}>
                {saving ? (isVi ? 'Đang lưu...' : 'Saving...') : s.saveProfile}
              </button>
            </div>
          </form>

          {/* Right Column: My Tips (CRUD) + Billing History Summary */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
            <div className="jt-card" style={{ padding: 22, display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10 }}>
                <h2 className="jt-serif-md" style={{ fontSize: 21 }}>
                  {s.myTipsCrud}
                </h2>
                <button
                  type="button"
                  className="jt-btn jt-btn-primary jt-btn-sm"
                  onClick={() => {
                    setEditingTip(null);
                    setTipModalOpen(true);
                  }}
                >
                  <Plus size={14} />
                  {s.newTip.replace(/^\+\s*/, '')}
                </button>
              </div>

              {myTips.length === 0 ? (
                <div style={{ fontSize: 13.5, color: 'var(--color-text-secondary)', padding: '8px 0' }}>
                  {isVi ? 'Bạn chưa đăng mẹo nấu ăn nào.' : 'You have not posted any cooking tips yet.'}
                </div>
              ) : (
                myTips.map((tip) => (
                  <div
                    key={tip.id}
                    className="jt-parchment-box"
                    style={{
                      padding: '11px 14px',
                      display: 'flex',
                      flexWrap: 'wrap',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      gap: 10,
                    }}
                  >
                    <div>
                      <div style={{ fontWeight: 600, fontSize: 13.5 }}>{tip.title}</div>
                      <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-text-muted)' }}>
                        {tip.isFree ? 'FREE' : 'MEMBERS ONLY'} · {tip.readTimeMinutes} min
                        {tip.isFallback ? ` · ${tip.resolvedLanguage.toUpperCase()} fallback` : ''}
                      </div>
                    </div>
                    <div style={{ display: 'flex', gap: 8 }}>
                      <Link to="/tips?scope=mine" className="jt-btn jt-btn-ghost jt-btn-sm">
                        <Eye size={13} />
                        {s.view}
                      </Link>
                      {tip.canEdit && (
                        <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={() => void handleEditTip(tip)}>
                          <Edit3 size={13} />
                          {s.edit}
                        </button>
                      )}
                      {tip.canDelete && (
                        <button
                          type="button"
                          className="jt-btn jt-btn-ghost jt-btn-sm"
                          style={{ color: 'var(--color-status-danger)' }}
                          onClick={() => setDeletingTip(tip)}
                        >
                          <Trash2 size={13} />
                          {s.delete}
                        </button>
                      )}
                    </div>
                  </div>
                ))
              )}
            </div>

            <div className="jt-card" style={{ padding: 22, display: 'flex', flexDirection: 'column', gap: 12 }}>
              <h2 className="jt-serif-md" style={{ fontSize: 21 }}>
                {s.billingHistory}
              </h2>
              {profile.paymentHistory.length === 0 ? (
                <div style={{ fontSize: 13.5, color: 'var(--color-text-secondary)' }}>
                  {isVi ? 'Chưa có lịch sử thanh toán.' : 'No billing transactions recorded yet.'}
                </div>
              ) : (
                profile.paymentHistory.map((tx) => (
                  <div
                    key={tx.id}
                    className="jt-parchment-box"
                    style={{ padding: '12px 14px', display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12 }}
                  >
                    <div>
                      <div className="jt-mono" style={{ fontSize: 12.5, fontWeight: 600 }}>
                        {tx.receiptCode}
                      </div>
                      <div style={{ fontSize: 12.5, color: 'var(--color-text-secondary)' }}>
                        {tx.method}
                        {tx.cardLast4 ? ` •••• ${tx.cardLast4}` : ''} · {formatDate(tx.createdAt, lang)}
                      </div>
                    </div>
                    <div style={{ textAlign: 'right' }}>
                      <div className="jt-mono" style={{ color: 'var(--color-brand-terracotta)', fontWeight: 700 }}>
                        ${tx.amountUsd.toFixed(2)}
                      </div>
                      <Badge tone="free">{tx.status}</Badge>
                    </div>
                  </div>
                ))
              )}
            </div>
          </div>
        </section>
      )}

      {activeTab === 'tips' && (
        <div className="jt-card" style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 14 }}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <h2 className="jt-serif-md" style={{ fontSize: 22 }}>
              {s.myTipsCrud}
            </h2>
            <button
              type="button"
              className="jt-btn jt-btn-primary jt-btn-sm"
              onClick={() => {
                setEditingTip(null);
                setTipModalOpen(true);
              }}
            >
              <Plus size={14} />
              {s.newTip.replace(/^\+\s*/, '')}
            </button>
          </div>
          {myTips.length === 0 ? (
            <EmptyState
              icon={<Edit3 size={22} />}
              title={isVi ? 'Chưa có bài viết nào' : 'No cooking tips posted yet'}
              message={isVi ? 'Hãy bấm nút Đăng mẹo mới để chia sẻ kinh nghiệm bếp.' : 'Click Post New Tip to publish your first kitchen technique.'}
            />
          ) : (
            myTips.map((tip) => (
              <div
                key={tip.id}
                className="jt-parchment-box"
                style={{ padding: '14px 16px', display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12 }}
              >
                <div>
                  <div style={{ fontWeight: 600, fontSize: 15 }}>{tip.title}</div>
                  <div style={{ fontSize: 13, color: 'var(--color-text-secondary)', marginTop: 2 }}>{tip.summary}</div>
                </div>
                <div style={{ display: 'flex', gap: 8 }}>
                  {tip.canEdit && (
                    <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" onClick={() => void handleEditTip(tip)}>
                      <Edit3 size={13} />
                      {s.edit}
                    </button>
                  )}
                  {tip.canDelete && (
                    <button type="button" className="jt-btn jt-btn-danger-soft jt-btn-sm" onClick={() => setDeletingTip(tip)}>
                      <Trash2 size={13} />
                      {s.delete}
                    </button>
                  )}
                </div>
              </div>
            ))
          )}
        </div>
      )}

      {activeTab === 'billing' && (
        <div className="jt-card" style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 12 }}>
          <h2 className="jt-serif-md" style={{ fontSize: 22 }}>
            {s.billingHistory}
          </h2>
          {profile.paymentHistory.length === 0 ? (
            <EmptyState
              icon={<Receipt size={22} />}
              title={isVi ? 'Chưa có giao dịch nào' : 'No billing history yet'}
              message={isVi ? 'Hóa đơn đăng ký gói thành viên sẽ hiển thị tại đây.' : 'Subscription receipts and payment records will appear here.'}
            />
          ) : (
            profile.paymentHistory.map((tx) => (
              <div
                key={tx.id}
                className="jt-parchment-box"
                style={{ padding: '14px 18px', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}
              >
                <div>
                  <div className="jt-mono" style={{ fontWeight: 700 }}>
                    {tx.receiptCode}
                  </div>
                  <div style={{ fontSize: 13, color: 'var(--color-text-secondary)' }}>
                    {tx.method}
                    {tx.cardLast4 ? ` •••• ${tx.cardLast4}` : ''} · {formatDate(tx.createdAt, lang)}
                  </div>
                </div>
                <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                  <span className="jt-mono" style={{ fontWeight: 700, color: 'var(--color-brand-terracotta)' }}>
                    ${tx.amountUsd.toFixed(2)}
                  </span>
                  <Badge tone="free">{tx.status}</Badge>
                </div>
              </div>
            ))
          )}
        </div>
      )}

      <TipFormModal
        open={tipModalOpen}
        existingTip={editingTip}
        onClose={() => setTipModalOpen(false)}
        onSaved={() => {
          void queryClient.invalidateQueries({ queryKey: ['profile-my-tips'] });
          void queryClient.invalidateQueries({ queryKey: ['profile'] });
          void queryClient.invalidateQueries({ queryKey: ['tips'] });
        }}
      />

      <ConfirmDeleteModal
        open={Boolean(deletingTip)}
        title={s.deleteTipTitle}
        itemName={deletingTip?.title ?? ''}
        message={s.deleteTipConfirm}
        loading={deletingLoading}
        onCancel={() => setDeletingTip(null)}
        onConfirm={() => void handleConfirmDeleteTip()}
      />
    </div>
  );
};
