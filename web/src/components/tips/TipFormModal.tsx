import React, { useEffect, useState } from 'react';
import { ImagePlus, Upload, X } from 'lucide-react';
import { extractApiError, mediaApi, tipsApi } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import type { TipDto, UpsertTipRequest } from '../../types/api';
import { EditorialImage } from '../ui/EditorialUi';

const PRESET_IMAGES = [
  '/uploads/seed/recipe-cavatelli.jpg',
  '/uploads/seed/recipe-cauliflower.jpg',
  '/uploads/seed/recipe-risotto.jpg',
  '/uploads/seed/recipe-carrot-tonic.jpg',
];

export const TipFormModal: React.FC<{
  open: boolean;
  existingTip?: TipDto | null;
  onClose: () => void;
  onSaved: (tip: TipDto) => void;
}> = ({ open, existingTip, onClose, onSaved }) => {
  const { lang, s, isAdmin, showToast } = useApp();
  const isVi = lang === 'vi';
  const isEdit = Boolean(existingTip);

  const [tab, setTab] = useState<'en' | 'vi'>('en');
  const [titleEn, setTitleEn] = useState('');
  const [contentEn, setContentEn] = useState('');
  const [titleVi, setTitleVi] = useState('');
  const [contentVi, setContentVi] = useState('');
  const [imageUrl, setImageUrl] = useState<string | null>(null);
  const [isFree, setIsFree] = useState(true);
  const [uploading, setUploading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!open) return;
    setError(null);
    setTab(lang);
    if (existingTip) {
      const en = existingTip.translations.find((t) => t.langCode.toLowerCase() === 'en');
      const vi = existingTip.translations.find((t) => t.langCode.toLowerCase() === 'vi');
      setTitleEn(en?.title ?? (existingTip.resolvedLanguage === 'en' ? existingTip.title : ''));
      setContentEn(en?.content ?? (existingTip.resolvedLanguage === 'en' ? existingTip.content ?? '' : ''));
      setTitleVi(vi?.title ?? (existingTip.resolvedLanguage === 'vi' ? existingTip.title : ''));
      setContentVi(vi?.content ?? (existingTip.resolvedLanguage === 'vi' ? existingTip.content ?? '' : ''));
      setImageUrl(existingTip.imageUrl ?? null);
      setIsFree(existingTip.isFree);
    } else {
      setTitleEn('');
      setContentEn('');
      setTitleVi('');
      setContentVi('');
      setImageUrl(null);
      setIsFree(true);
    }
  }, [open, existingTip, lang]);

  if (!open) return null;

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploading(true);
    setError(null);
    try {
      const url = await mediaApi.uploadImage(file, 'tips');
      setImageUrl(url);
      showToast(isVi ? 'Đã tải ảnh lên thành công.' : 'Image uploaded successfully.');
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setUploading(false);
      e.target.value = '';
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    const hasTitleEn = titleEn.trim().length > 0;
    const hasContentEn = contentEn.trim().length > 0;
    const hasTitleVi = titleVi.trim().length > 0;
    const hasContentVi = contentVi.trim().length > 0;
    const hasEn = hasTitleEn && hasContentEn;
    const hasVi = hasTitleVi && hasContentVi;

    if (!hasEn && !hasVi) {
      setError(
        isVi
          ? 'Vui lòng nhập đầy đủ Tiêu đề và Nội dung cho ít nhất 1 ngôn ngữ (EN hoặc VI).'
          : 'Please enter both Title and Content in at least one language (English or Vietnamese).',
      );
      return;
    }
    if (hasTitleEn !== hasContentEn) {
      setError(isVi ? 'Bản Tiếng Anh cần đủ cả Tiêu đề và Nội dung.' : 'English tab requires both Title and Content.');
      return;
    }
    if (hasTitleVi !== hasContentVi) {
      setError(isVi ? 'Bản Tiếng Việt cần đủ cả Tiêu đề và Nội dung.' : 'Vietnamese tab requires both Title and Content.');
      return;
    }

    const payload: UpsertTipRequest = {
      titleEn: hasEn ? titleEn.trim() : null,
      contentEn: hasEn ? contentEn.trim() : null,
      titleVi: hasVi ? titleVi.trim() : null,
      contentVi: hasVi ? contentVi.trim() : null,
      imageUrl,
      isFree,
      status: 'Published',
    };

    setSaving(true);
    try {
      const result = existingTip
        ? await tipsApi.updateTip(existingTip.id, payload)
        : await tipsApi.createTip(payload);
      showToast(
        isEdit
          ? isVi
            ? 'Đã cập nhật mẹo nấu ăn.'
            : 'Cooking tip updated.'
          : isVi
            ? 'Đã đăng mẹo nấu ăn mới.'
            : 'Cooking tip published.',
      );
      onSaved(result);
      onClose();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="jt-modal-backdrop" onClick={onClose}>
      <div className="jt-modal" style={{ maxWidth: 640 }} onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
          <div>
            <div className="jt-kicker">{isEdit ? 'UPDATE COOKING TIP' : 'NEW COOKING TIP'}</div>
            <h2 className="jt-serif-lg" style={{ fontSize: 24, marginTop: 3 }}>
              {isEdit ? s.editTip : s.createTipTitle}
            </h2>
          </div>
          <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={onClose}>
            <X size={18} />
          </button>
        </div>

        <form onSubmit={(e) => void handleSubmit(e)} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          {/* Bilingual EN/VI Tab Switch */}
          <div
            style={{
              display: 'grid',
              gridTemplateColumns: '1fr 1fr',
              gap: 6,
              padding: 4,
              borderRadius: 999,
              background: 'var(--color-bg-parchment)',
              border: '1px solid var(--color-border-hairline)',
            }}
          >
            {(
              [
                ['en', 'English (EN)'],
                ['vi', 'Tiếng Việt (VI)'],
              ] as const
            ).map(([code, label]) => (
              <button
                key={code}
                type="button"
                onClick={() => setTab(code)}
                style={{
                  border: 'none',
                  borderRadius: 999,
                  padding: '8px 12px',
                  fontSize: 13,
                  fontWeight: 600,
                  cursor: 'pointer',
                  background: tab === code ? 'var(--color-brand-terracotta)' : 'transparent',
                  color: tab === code ? '#FFFFFF' : 'var(--color-text-secondary)',
                }}
              >
                {label}
              </button>
            ))}
          </div>

          {tab === 'en' ? (
            <>
              <div>
                <label className="jt-label">Tip Title (English)</label>
                <input
                  className="jt-input"
                  value={titleEn}
                  onChange={(e) => setTitleEn(e.target.value)}
                  placeholder="e.g. Why Salting Onions Early Changes Your Sauce"
                />
              </div>
              <div>
                <label className="jt-label">Tip Content (English)</label>
                <textarea
                  className="jt-textarea"
                  rows={5}
                  value={contentEn}
                  onChange={(e) => setContentEn(e.target.value)}
                  placeholder="Explain the technique, temperature, and why it works..."
                />
              </div>
            </>
          ) : (
            <>
              <div>
                <label className="jt-label">Tiêu đề Mẹo bếp (Tiếng Việt)</label>
                <input
                  className="jt-input"
                  value={titleVi}
                  onChange={(e) => setTitleVi(e.target.value)}
                  placeholder="VD: Mẹo giữ thớt gỗ không trượt khi thái nhanh"
                />
              </div>
              <div>
                <label className="jt-label">Nội dung chi tiết (Tiếng Việt)</label>
                <textarea
                  className="jt-textarea"
                  rows={5}
                  value={contentVi}
                  onChange={(e) => setContentVi(e.target.value)}
                  placeholder="Chia sẻ bí quyết thực tế từ gian bếp của bạn..."
                />
              </div>
            </>
          )}

          {/* Cover Photo Upload & Preset Picker */}
          <div className="jt-card" style={{ padding: 14, display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
              <span className="jt-label" style={{ margin: 0 }}>
                {isVi ? 'Ảnh minh họa (Tùy chọn)' : 'Cover Photo (Optional)'}
              </span>
              <div style={{ display: 'flex', gap: 8 }}>
                <label className="jt-btn jt-btn-secondary jt-btn-sm" style={{ cursor: 'pointer' }}>
                  <Upload size={13} />
                  {uploading ? (isVi ? 'Đang tải...' : 'Uploading...') : isVi ? 'Tải ảnh từ máy' : 'Upload Photo'}
                  <input type="file" accept="image/*" onChange={(e) => void handleFileChange(e)} hidden disabled={uploading} />
                </label>
                {imageUrl && (
                  <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={() => setImageUrl(null)}>
                    {isVi ? 'Gỡ ảnh' : 'Remove'}
                  </button>
                )}
              </div>
            </div>

            {imageUrl ? (
              <EditorialImage src={imageUrl} alt="Tip cover preview" style={{ width: '100%', height: 150, borderRadius: 8 }} />
            ) : (
              <div
                style={{
                  padding: '14px 12px',
                  borderRadius: 8,
                  background: 'var(--color-bg-parchment)',
                  color: 'var(--color-text-muted)',
                  fontSize: 12.5,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 8,
                }}
              >
                <ImagePlus size={16} />
                {isVi ? 'Chọn ảnh từ máy hoặc chọn nhanh ảnh bếp mẫu bên dưới' : 'Upload JPG/PNG (<= 5MB) or quick-pick an editorial photo below'}
              </div>
            )}

            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              {PRESET_IMAGES.map((url) => (
                <button
                  key={url}
                  type="button"
                  onClick={() => setImageUrl(url)}
                  style={{
                    padding: 2,
                    borderRadius: 8,
                    cursor: 'pointer',
                    background: 'transparent',
                    border: imageUrl === url ? '2px solid var(--color-brand-terracotta)' : '1px solid var(--color-border-hairline)',
                  }}
                >
                  <EditorialImage src={url} alt="Preset" style={{ width: 64, height: 46, borderRadius: 6 }} />
                </button>
              ))}
            </div>
          </div>

          {isAdmin && (
            <label
              className="jt-parchment-box"
              style={{ padding: '12px 14px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', cursor: 'pointer' }}
            >
              <div>
                <div style={{ fontWeight: 600, fontSize: 13 }}>
                  {isFree ? 'FREE TIP (Public)' : 'MEMBERS ONLY (Paywall Protected)'}
                </div>
                <div style={{ fontSize: 12, color: 'var(--color-text-secondary)' }}>
                  {isVi
                    ? 'Quyền Admin: quyết định mẹo này mở miễn phí hay chỉ dành cho thành viên.'
                    : 'Admin privilege: control whether this tip is public or Members-Only.'}
                </div>
              </div>
              <input type="checkbox" checked={isFree} onChange={(e) => setIsFree(e.target.checked)} />
            </label>
          )}

          {error && (
            <div
              style={{
                padding: '10px 12px',
                borderRadius: 8,
                background: 'var(--color-status-danger-tint)',
                color: 'var(--color-status-danger)',
                fontSize: 13,
              }}
            >
              {error}
            </div>
          )}

          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 10 }}>
            <button type="button" className="jt-btn jt-btn-secondary" onClick={onClose} disabled={saving}>
              {s.cancel}
            </button>
            <button type="submit" className="jt-btn jt-btn-primary" disabled={saving || uploading}>
              {saving ? (isVi ? 'Đang lưu...' : 'Saving...') : isEdit ? s.save : s.newTip}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
