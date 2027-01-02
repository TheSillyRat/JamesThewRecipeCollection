import React, { useState } from 'react';
import { Star } from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { extractApiError, feedbackApi } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import { Badge } from '../ui/EditorialUi';

export const RecipeFeedbackSection: React.FC<{ recipeId: number }> = ({ recipeId }) => {
  const { lang, isGuest, showToast } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();

  const [rating, setRating] = useState(5);
  const [comment, setComment] = useState('');
  const [guestName, setGuestName] = useState('');
  const [guestEmail, setGuestEmail] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [formError, setFormError] = useState<string | null>(null);

  const feedbackQuery = useQuery({
    queryKey: ['recipe-feedback', recipeId, lang],
    queryFn: () => feedbackApi.getRecipeFeedback(recipeId, 1, 20),
  });

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);

    if (comment.trim().length < 5) {
      setFormError(isVi ? 'Nhận xét tối thiểu 5 ký tự.' : 'Comment must be at least 5 characters.');
      return;
    }
    if (isGuest && (guestName.trim().length < 2 || !guestEmail.includes('@'))) {
      setFormError(isVi ? 'Vui lòng nhập họ tên và email hợp lệ.' : 'Please enter your name and a valid email.');
      return;
    }

    setSubmitting(true);
    try {
      await feedbackApi.createFeedback({
        targetType: 'Recipe',
        recipeId,
        rating,
        comment: comment.trim(),
        guestName: isGuest ? guestName.trim() : null,
        guestEmail: isGuest ? guestEmail.trim() : null,
      });
      setComment('');
      showToast(isVi ? 'Cảm ơn bạn đã gửi đánh giá.' : 'Thank you for your review.');
      await queryClient.invalidateQueries({ queryKey: ['recipe-feedback', recipeId] });
      await queryClient.invalidateQueries({ queryKey: ['admin-feedback'] });
    } catch (err) {
      setFormError(extractApiError(err));
    } finally {
      setSubmitting(false);
    }
  };

  const summary = feedbackQuery.data?.summary;
  const items = feedbackQuery.data?.page.items ?? [];

  return (
    <section style={{ marginTop: 32, paddingTop: 24, borderTop: '1px solid var(--color-border-hairline)' }}>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 12, flexWrap: 'wrap' }}>
        <div>
          <div className="jt-kicker">{isVi ? 'CỘNG ĐỒNG & ĐÁNH GIÁ' : 'RATINGS & REVIEWS'}</div>
          <h2 className="jt-serif-md" style={{ fontSize: 24, marginTop: 4 }}>
            {isVi ? 'Nhận xét công thức' : 'Reader Feedback'}
          </h2>
        </div>
        {summary && summary.totalCount > 0 && (
          <Badge tone="paid">
            <Star size={12} fill="currentColor" /> {summary.averageRating.toFixed(1)} / 5 ({summary.totalCount})
          </Badge>
        )}
      </div>

      <form
        onSubmit={(e) => void handleSubmit(e)}
        className="jt-card"
        style={{ marginTop: 14, padding: 18, display: 'flex', flexDirection: 'column', gap: 12 }}
      >
        <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
          <span className="jt-mono" style={{ fontSize: 11, color: 'var(--color-text-muted)', marginRight: 6 }}>
            {isVi ? 'CHỌN SAO' : 'RATING'}
          </span>
          {[1, 2, 3, 4, 5].map((star) => (
            <button
              key={star}
              type="button"
              onClick={() => setRating(star)}
              aria-label={`${star} stars`}
              style={{
                border: 'none',
                background: 'transparent',
                cursor: 'pointer',
                padding: 2,
                color: star <= rating ? 'var(--color-accent-brass)' : 'var(--color-border-strong)',
              }}
            >
              <Star size={20} fill={star <= rating ? 'currentColor' : 'none'} />
            </button>
          ))}
        </div>

        {isGuest && (
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))', gap: 10 }}>
            <input
              className="jt-input"
              placeholder={isVi ? 'Họ và tên *' : 'Your Name *'}
              value={guestName}
              onChange={(e) => setGuestName(e.target.value)}
            />
            <input
              className="jt-input"
              type="email"
              placeholder={isVi ? 'Email *' : 'Your Email *'}
              value={guestEmail}
              onChange={(e) => setGuestEmail(e.target.value)}
            />
          </div>
        )}

        <textarea
          className="jt-input"
          rows={3}
          placeholder={isVi ? 'Chia sẻ cảm nhận khi nấu món này...' : 'Share your notes after cooking this recipe...'}
          value={comment}
          onChange={(e) => setComment(e.target.value)}
        />

        {formError && (
          <div style={{ fontSize: 12.5, color: 'var(--color-status-danger)' }}>{formError}</div>
        )}

        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
          <button type="submit" className="jt-btn jt-btn-primary jt-btn-sm" disabled={submitting}>
            {submitting ? (isVi ? 'Đang gửi...' : 'Posting...') : (isVi ? 'Gửi đánh giá' : 'Post Review')}
          </button>
        </div>
      </form>

      <div style={{ marginTop: 16, display: 'flex', flexDirection: 'column', gap: 10 }}>
        {feedbackQuery.isLoading && (
          <div style={{ fontSize: 13, color: 'var(--color-text-muted)' }}>
            {isVi ? 'Đang tải đánh giá...' : 'Loading reviews...'}
          </div>
        )}

        {!feedbackQuery.isLoading && items.length === 0 && (
          <div style={{ fontSize: 13, color: 'var(--color-text-muted)' }}>
            {isVi ? 'Chưa có đánh giá nào cho công thức này.' : 'No reviews yet for this recipe.'}
          </div>
        )}

        {items.map((item) => (
          <div key={item.id} className="jt-card" style={{ padding: 16 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <strong style={{ fontSize: 14 }}>{item.authorName}</strong>
                {item.isGuest && <Badge tone="neutral">GUEST</Badge>}
              </div>
              <span className="jt-mono" style={{ fontSize: 11.5, color: 'var(--color-accent-brass)' }}>
                {item.rating} / 5
              </span>
            </div>
            <p style={{ margin: '8px 0 6px', fontSize: 14, lineHeight: 1.55 }}>{item.comment}</p>
            <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)' }}>
              {new Intl.DateTimeFormat(isVi ? 'vi-VN' : 'en-US', {
                day: '2-digit',
                month: 'short',
                year: 'numeric',
              }).format(new Date(item.createdAt))}
            </div>
            {item.chefReply && (
              <div
                style={{
                  marginTop: 10,
                  padding: '10px 12px',
                  borderRadius: 8,
                  background: 'var(--color-bg-gold-card)',
                  border: '1px solid var(--color-border-gold-soft)',
                  fontSize: 13,
                }}
              >
                <strong>Chef James: </strong>
                {item.chefReply}
              </div>
            )}
          </div>
        ))}
      </div>
    </section>
  );
};
