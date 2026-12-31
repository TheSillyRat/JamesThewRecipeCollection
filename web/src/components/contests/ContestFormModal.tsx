import React, { useEffect, useState } from 'react';
import { AlertTriangle, X } from 'lucide-react';
import { contestAdminApi, extractApiError } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import type { ContestAdminDto, UpsertContestRequest } from '../../types/api';

function toLocalDateTimeInput(d: Date): string {
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export function validateContestDeadlines(
  startIso: string,
  endIso: string,
  status: string,
  isEdit: boolean,
): string | null {
  const start = new Date(startIso);
  const end = new Date(endIso);
  if (Number.isNaN(start.getTime()) || Number.isNaN(end.getTime())) {
    return 'Please select valid start and deadline timestamps.';
  }
  if (end.getTime() <= start.getTime()) {
    return 'Submission deadline (End) must be strictly after Start date.';
  }
  if ((end.getTime() - start.getTime()) / 60000 < 60) {
    return 'Contest window must be at least 1 hour long.';
  }
  const mustBeFuture = status === 'Open' || (!isEdit && status === 'Upcoming');
  if (mustBeFuture && end.getTime() <= Date.now()) {
    return `Submission deadline must be in the future for ${status} contests.`;
  }
  return null;
}

export const ContestFormModal: React.FC<{
  open: boolean;
  existing?: ContestAdminDto | null;
  onClose: () => void;
  onSaved: () => void;
}> = ({ open, existing, onClose, onSaved }) => {
  const { lang, s, showToast } = useApp();
  const isVi = lang === 'vi';
  const isEdit = Boolean(existing);

  const [entryType, setEntryType] = useState('Recipe');
  const [status, setStatus] = useState('Upcoming');
  const [startStr, setStartStr] = useState('');
  const [endStr, setEndStr] = useState('');
  const [titleEn, setTitleEn] = useState('');
  const [descEn, setDescEn] = useState('');
  const [prizeEn, setPrizeEn] = useState('');
  const [titleVi, setTitleVi] = useState('');
  const [descVi, setDescVi] = useState('');
  const [prizeVi, setPrizeVi] = useState('');
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!open) return;
    setError(null);
    if (existing) {
      const en = existing.translations.find((t) => t.langCode.toLowerCase() === 'en');
      const vi = existing.translations.find((t) => t.langCode.toLowerCase() === 'vi');
      setEntryType(existing.entryType);
      setStatus(existing.status);
      setStartStr(toLocalDateTimeInput(new Date(existing.submissionStartAt)));
      setEndStr(toLocalDateTimeInput(new Date(existing.submissionEndAt)));
      setTitleEn(en?.title ?? existing.title);
      setDescEn(en?.description ?? existing.description);
      setPrizeEn(en?.prizeInfo ?? existing.prizeInfo ?? '');
      setTitleVi(vi?.title ?? '');
      setDescVi(vi?.description ?? '');
      setPrizeVi(vi?.prizeInfo ?? '');
    } else {
      const now = new Date();
      const start = new Date(now.getTime() + 2 * 3600 * 1000);
      const end = new Date(now.getTime() + 10 * 24 * 3600 * 1000);
      setEntryType('Recipe');
      setStatus('Upcoming');
      setStartStr(toLocalDateTimeInput(start));
      setEndStr(toLocalDateTimeInput(end));
      setTitleEn('');
      setDescEn('');
      setPrizeEn('');
      setTitleVi('');
      setDescVi('');
      setPrizeVi('');
    }
  }, [open, existing]);

  if (!open) return null;

  const deadlineError = validateContestDeadlines(startStr, endStr, status, isEdit);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    if (deadlineError) {
      setError(deadlineError);
      return;
    }
    if (!titleEn.trim() || !descEn.trim()) {
      setError('English title and description are required.');
      return;
    }

    const payload: UpsertContestRequest = {
      entryType,
      status,
      submissionStartAt: new Date(startStr).toISOString(),
      submissionEndAt: new Date(endStr).toISOString(),
      titleEn: titleEn.trim(),
      descriptionEn: descEn.trim(),
      prizeInfoEn: prizeEn.trim() || null,
      titleVi: titleVi.trim() || null,
      descriptionVi: descVi.trim() || null,
      prizeInfoVi: prizeVi.trim() || null,
    };

    setSaving(true);
    try {
      if (existing) {
        await contestAdminApi.updateContest(existing.id, payload);
        showToast(isVi ? 'Đã cập nhật cuộc thi.' : 'Contest updated.');
      } else {
        await contestAdminApi.createContest(payload);
        showToast(isVi ? 'Đã tạo cuộc thi mới.' : 'Contest created.');
      }
      onSaved();
      onClose();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="jt-modal-backdrop" onClick={onClose}>
      <div className="jt-modal" style={{ maxWidth: 680 }} onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
          <div>
            <div className="jt-kicker">CHEF JAMES ADMIN · CONTEST CONFIGURATION</div>
            <h2 className="jt-serif-lg" style={{ fontSize: 24, marginTop: 3 }}>
              {isEdit ? s.editContest : s.createContest.replace(/^\+\s*/, '')}
            </h2>
          </div>
          <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={onClose}>
            <X size={18} />
          </button>
        </div>

        <form onSubmit={(e) => void handleSubmit(e)} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          <div className="jt-card" style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 12 }}>
            <div style={{ display: 'grid', gridTemplateColumns: isEdit ? '1fr' : '1fr 1fr', gap: 12 }}>
              <div>
                <label className="jt-label">Entry Type</label>
                <select className="jt-select" value={entryType} onChange={(e) => setEntryType(e.target.value)}>
                  <option value="Recipe">Recipe</option>
                  <option value="Tip">Cooking Tip</option>
                </select>
              </div>
              {!isEdit && (
                <div>
                  <label className="jt-label">Initial State</label>
                  <select className="jt-select" value={status} onChange={(e) => setStatus(e.target.value)}>
                    <option value="Upcoming">Upcoming</option>
                    <option value="Open">Open Immediately</option>
                  </select>
                </div>
              )}
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 12 }}>
              <div>
                <label className="jt-label">Submission Start *</label>
                <input
                  type="datetime-local"
                  className="jt-input"
                  value={startStr}
                  onChange={(e) => setStartStr(e.target.value)}
                  required
                />
              </div>
              <div>
                <label className="jt-label">Submission Deadline *</label>
                <input
                  type="datetime-local"
                  className="jt-input"
                  value={endStr}
                  onChange={(e) => setEndStr(e.target.value)}
                  required
                />
              </div>
            </div>

            {deadlineError && (
              <div
                style={{
                  padding: '9px 12px',
                  borderRadius: 6,
                  background: 'var(--color-status-danger-tint)',
                  color: 'var(--color-status-danger)',
                  fontSize: 12.5,
                  display: 'flex',
                  alignItems: 'center',
                  gap: 8,
                }}
              >
                <AlertTriangle size={15} />
                {deadlineError}
              </div>
            )}
          </div>

          <div className="jt-card" style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div className="jt-kicker">ENGLISH DETAILS (REQUIRED)</div>
            <div>
              <label className="jt-label">Contest Title (EN) *</label>
              <input
                className="jt-input"
                value={titleEn}
                onChange={(e) => setTitleEn(e.target.value)}
                placeholder="e.g. Summer Citrus & Herb Showcase"
                required
              />
            </div>
            <div>
              <label className="jt-label">Rules &amp; Description (EN) *</label>
              <textarea
                className="jt-textarea"
                rows={3}
                value={descEn}
                onChange={(e) => setDescEn(e.target.value)}
                required
              />
            </div>
            <div>
              <label className="jt-label">Prize Summary (EN)</label>
              <input
                className="jt-input"
                value={prizeEn}
                onChange={(e) => setPrizeEn(e.target.value)}
                placeholder="e.g. $200 + Signed Cookbook"
              />
            </div>
          </div>

          <div className="jt-card" style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 10 }}>
            <div className="jt-kicker" style={{ color: 'var(--color-accent-sage)' }}>
              TIẾNG VIỆT (TÙY CHỌN)
            </div>
            <div>
              <label className="jt-label">Tên cuộc thi (VI)</label>
              <input className="jt-input" value={titleVi} onChange={(e) => setTitleVi(e.target.value)} />
            </div>
            <div>
              <label className="jt-label">Thể lệ &amp; Mô tả (VI)</label>
              <textarea className="jt-textarea" rows={2} value={descVi} onChange={(e) => setDescVi(e.target.value)} />
            </div>
            <div>
              <label className="jt-label">Giải thưởng (VI)</label>
              <input className="jt-input" value={prizeVi} onChange={(e) => setPrizeVi(e.target.value)} />
            </div>
          </div>

          {error && (
            <div
              style={{
                padding: '10px 12px',
                borderRadius: 6,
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
            <button type="submit" className="jt-btn jt-btn-primary" disabled={saving || Boolean(deadlineError)}>
              {saving ? (isVi ? 'Đang lưu...' : 'Saving...') : isEdit ? s.save : s.createContest.replace(/^\+\s*/, '')}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
