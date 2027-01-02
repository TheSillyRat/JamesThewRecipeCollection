import React, { useState } from 'react';
import { Star, X } from 'lucide-react';
import { useQueryClient } from '@tanstack/react-query';
import { extractApiError, feedbackApi } from '../../api/client';
import { useApp } from '../../contexts/AppContext';

export const SiteFeedbackModal: React.FC<{ open: boolean; onClose: () => void }> = ({ open, onClose }) => {
  const { lang, isGuest, showToast } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();

  const [rating, setRating] = useState(5);
  const [comment, setComment] = useState('');
  const [guestName, setGuestName] = useState('');
  const [guestEmail, setGuestEmail] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  if (!open) return null;

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);
    if (comment.trim().length < 5) {
      setError(isVi ? 'Nội dung góp ý tối thiểu 5 ký tự.' : 'Feedback must be at least 5 characters.');
      return;
    }
    if (isGuest && (guestName.trim().length < 2 || !guestEmail.includes('@'))) {
      setError(isVi ? 'Nhập họ tên và email hợp lệ.' : 'Please enter your name and valid email.');
      return;
    }

    setSubmitting(true);
    try {
      await feedbackApi.createFeedback({
        targetType: 'Site',
        rating,
        comment: comment.trim(),
        guestName: isGuest ? guestName.trim() : null,
        guestEmail: isGuest ? guestEmail.trim() : null,
      });
      setComment('');
      showToast(isVi ? 'Đã gửi góp ý website.' : 'Site feedback submitted.');
      await queryClient.invalidateQueries({ queryKey: ['admin-feedback'] });
      onClose();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="jt-modal-backdrop" onClick={onClose}>
      <div className="jt-modal" style={{ maxWidth: 480 }} onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
          <div>
            <div className="jt-kicker">SITE FEEDBACK</div>
            <h2 className="jt-serif-lg" style={{ fontSize: 24, marginTop: 4 }}>
              {isVi ? 'Góp ý chung cho website' : 'Share Website Feedback'}
            </h2>
          </div>
          <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={onClose} aria-label="Close">
            <X size={18} />
          </button>
        </div>

        <form onSubmit={(e) => void handleSubmit(e)} style={{ display: 'flex', flexDirection: 'column', gap: 12, marginTop: 14 }}>
          <div style={{ display: 'flex', gap: 6, alignItems: 'center' }}>
            {[1, 2, 3, 4, 5].map((star) => (
              <button
                key={star}
                type="button"
                onClick={() => setRating(star)}
                style={{
                  border: 'none',
                  background: 'transparent',
                  cursor: 'pointer',
                  padding: 2,
                  color: star <= rating ? 'var(--color-accent-brass)' : 'var(--color-border-strong)',
                }}
              >
                <Star size={22} fill={star <= rating ? 'currentColor' : 'none'} />
              </button>
            ))}
          </div>

          {isGuest && (
            <>
              <input
                className="jt-input"
                placeholder={isVi ? 'Họ và tên *' : 'Full Name *'}
                value={guestName}
                onChange={(e) => setGuestName(e.target.value)}
              />
              <input
                className="jt-input"
                type="email"
                placeholder={isVi ? 'Email *' : 'Email *'}
                value={guestEmail}
                onChange={(e) => setGuestEmail(e.target.value)}
              />
            </>
          )}

          <textarea
            className="jt-input"
            rows={4}
            placeholder={isVi ? 'Đề xuất cải thiện hoặc báo lỗi...' : 'Suggestions, bugs, or overall experience...'}
            value={comment}
            onChange={(e) => setComment(e.target.value)}
          />

          {error && <div style={{ fontSize: 12.5, color: 'var(--color-status-danger)' }}>{error}</div>}

          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
            <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" onClick={onClose}>
              {isVi ? 'Hủy' : 'Cancel'}
            </button>
            <button type="submit" className="jt-btn jt-btn-primary jt-btn-sm" disabled={submitting}>
              {submitting ? (isVi ? 'Đang gửi...' : 'Sending...') : (isVi ? 'Gửi góp ý' : 'Send Feedback')}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
