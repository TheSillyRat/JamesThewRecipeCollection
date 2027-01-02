import React, { useState } from 'react';
import { MessageSquare, Search, Star, Trash2 } from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { adminFeedbackApi, extractApiError } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import type { FeedbackItemDto } from '../../types/api';
import { Badge, ConfirmDeleteModal } from '../ui/EditorialUi';

export const AdminFeedbackPanel: React.FC = () => {
  const { lang, isAdmin, switchToAdmin, showToast } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();

  const [targetType, setTargetType] = useState<'all' | 'recipe' | 'site'>('all');
  const [rating, setRating] = useState<number | undefined>(undefined);
  const [replyStatus, setReplyStatus] = useState<'all' | 'replied' | 'unreplied'>('all');
  const [searchInput, setSearchInput] = useState('');
  const [replyingId, setReplyingId] = useState<number | null>(null);
  const [replyDraft, setReplyDraft] = useState('');
  const [deletingItem, setDeletingItem] = useState<FeedbackItemDto | null>(null);
  const [busy, setBusy] = useState(false);

  const summaryQuery = useQuery({
    queryKey: ['admin-feedback-summary', targetType],
    queryFn: () => adminFeedbackApi.summary({ targetType }),
    enabled: isAdmin,
  });

  const listQuery = useQuery({
    queryKey: ['admin-feedback', targetType, rating ?? 'all', replyStatus, searchInput, lang],
    queryFn: () =>
      adminFeedbackApi.list({
        targetType,
        rating,
        replyStatus,
        q: searchInput.trim() || undefined,
        page: 1,
        pageSize: 30,
      }),
    enabled: isAdmin,
  });

  if (!isAdmin) {
    return (
      <div className="jt-card" style={{ padding: 28, textAlign: 'center' }}>
        <div className="jt-kicker">ADMIN ACCESS</div>
        <h2 className="jt-serif-lg" style={{ marginTop: 6 }}>
          {isVi ? 'Cần quyền Quản trị viên' : 'Admin Access Required'}
        </h2>
        <button type="button" className="jt-btn jt-btn-primary" style={{ marginTop: 14 }} onClick={switchToAdmin}>
          {isVi ? 'Chuyển sang Admin (Dev)' : 'Switch to Admin (Dev)'}
        </button>
      </div>
    );
  }

  const summary = summaryQuery.data;
  const items = listQuery.data?.items ?? [];

  const handleSaveReply = async (id: number) => {
    if (replyDraft.trim().length < 2) {
      showToast(isVi ? 'Câu trả lời tối thiểu 2 ký tự.' : 'Reply must be at least 2 characters.', true);
      return;
    }
    setBusy(true);
    try {
      await adminFeedbackApi.reply(id, replyDraft.trim());
      setReplyingId(null);
      setReplyDraft('');
      showToast(isVi ? 'Đã lưu phản hồi của Chef.' : 'Chef reply saved.');
      await queryClient.invalidateQueries({ queryKey: ['admin-feedback'] });
      await queryClient.invalidateQueries({ queryKey: ['admin-feedback-summary'] });
      await queryClient.invalidateQueries({ queryKey: ['recipe-feedback'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  const handleDelete = async () => {
    if (!deletingItem) return;
    setBusy(true);
    try {
      await adminFeedbackApi.delete(deletingItem.id);
      setDeletingItem(null);
      showToast(isVi ? 'Đã xóa phản hồi.' : 'Feedback deleted.');
      await queryClient.invalidateQueries({ queryKey: ['admin-feedback'] });
      await queryClient.invalidateQueries({ queryKey: ['admin-feedback-summary'] });
      await queryClient.invalidateQueries({ queryKey: ['recipe-feedback'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
      <div>
        <div className="jt-kicker">FEEDBACK & RATINGS</div>
        <h1 className="adm-heading" style={{ fontSize: 30, marginTop: 4 }}>
          {isVi ? 'Quản Trị Phản Hồi' : 'Feedback Dashboard'}
        </h1>
      </div>

      {/* Summary KPI + 1-5 Star Distribution */}
      {summary && (
        <div className="jt-card" style={{ padding: 18, display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: 18 }}>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 10 }}>
            <div>
              <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)' }}>
                {isVi ? 'TỔNG SỐ' : 'TOTAL'}
              </div>
              <div className="jt-serif-lg" style={{ fontSize: 28 }}>{summary.totalCount}</div>
            </div>
            <div>
              <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)' }}>
                {isVi ? 'ĐIỂM TB' : 'AVG RATING'}
              </div>
              <div className="jt-serif-lg" style={{ fontSize: 28, color: 'var(--color-accent-brass)' }}>
                {summary.averageRating.toFixed(1)}
              </div>
            </div>
            <div>
              <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)' }}>RECIPE / SITE</div>
              <div style={{ fontWeight: 700, fontSize: 15 }}>
                {summary.recipeFeedbackCount} / {summary.siteFeedbackCount}
              </div>
            </div>
            <div>
              <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)' }}>
                {isVi ? 'CHƯA TRẢ LỜI' : 'UNREPLIED'}
              </div>
              <div style={{ fontWeight: 700, fontSize: 15, color: 'var(--color-brand-terracotta)' }}>
                {summary.unrepliedCount}
              </div>
            </div>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: 6, justifyContent: 'center' }}>
            {[5, 4, 3, 2, 1].map((star) => {
              const count = summary.ratingBreakdown[String(star)] ?? 0;
              const pct = summary.totalCount === 0 ? 0 : Math.round((count / summary.totalCount) * 100);
              return (
                <div key={star} style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                  <span className="jt-mono" style={{ width: 28, fontSize: 11, display: 'inline-flex', alignItems: 'center', gap: 2 }}>
                    {star} <Star size={10} fill="currentColor" />
                  </span>
                  <div style={{ flex: 1, height: 7, borderRadius: 99, background: 'var(--color-bg-parchment)', overflow: 'hidden' }}>
                    <div style={{ width: `${pct}%`, height: '100%', background: 'var(--color-accent-brass)' }} />
                  </div>
                  <span className="jt-mono" style={{ width: 26, textAlign: 'right', fontSize: 11 }}>{count}</span>
                </div>
              );
            })}
          </div>
        </div>
      )}

      {/* Filters */}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, alignItems: 'center' }}>
        {(['all', 'recipe', 'site'] as const).map((t) => (
          <button
            key={t}
            type="button"
            className={`jt-pill ${targetType === t ? 'is-active' : ''}`}
            onClick={() => setTargetType(t)}
          >
            {t === 'all' ? (isVi ? 'Tất cả' : 'All') : t === 'recipe' ? 'Recipe' : 'Site'}
          </button>
        ))}

        <select
          className="jt-input"
          style={{ width: 'auto', minWidth: 120 }}
          value={rating ?? ''}
          onChange={(e) => setRating(e.target.value ? Number(e.target.value) : undefined)}
        >
          <option value="">{isVi ? 'Mọi mức sao' : 'All Ratings'}</option>
          {[5, 4, 3, 2, 1].map((s) => (
            <option key={s} value={s}>{s} Stars</option>
          ))}
        </select>

        <select
          className="jt-input"
          style={{ width: 'auto', minWidth: 140 }}
          value={replyStatus}
          onChange={(e) => setReplyStatus(e.target.value as 'all' | 'replied' | 'unreplied')}
        >
          <option value="all">{isVi ? 'Mọi trạng thái' : 'All Statuses'}</option>
          <option value="unreplied">{isVi ? 'Chưa trả lời' : 'Unreplied'}</option>
          <option value="replied">{isVi ? 'Đã trả lời' : 'Replied'}</option>
        </select>

        <div style={{ position: 'relative', flex: '1 1 200px', maxWidth: 280 }}>
          <Search size={14} style={{ position: 'absolute', left: 10, top: '50%', transform: 'translateY(-50%)', color: 'var(--color-text-muted)' }} />
          <input
            className="jt-input"
            style={{ paddingLeft: 32 }}
            placeholder={isVi ? 'Tìm nội dung, email...' : 'Search comment, author...'}
            value={searchInput}
            onChange={(e) => setSearchInput(e.target.value)}
          />
        </div>
      </div>

      {/* List */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        {listQuery.isLoading && (
          <div style={{ fontSize: 13, color: 'var(--color-text-muted)' }}>Loading feedback...</div>
        )}
        {!listQuery.isLoading && items.length === 0 && (
          <div className="jt-card" style={{ padding: 24, textAlign: 'center', fontSize: 13.5, color: 'var(--color-text-muted)' }}>
            {isVi ? 'Không tìm thấy phản hồi phù hợp.' : 'No feedback matching current filters.'}
          </div>
        )}
        {items.map((item) => (
          <div key={item.id} className="jt-card" style={{ padding: 16 }}>
            <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <Badge tone={item.targetType === 'Site' ? 'paid' : 'terracotta'}>{item.targetType.toUpperCase()}</Badge>
                {item.isGuest && <Badge tone="neutral">GUEST</Badge>}
                {item.recipeTitle && <span style={{ fontSize: 13, fontWeight: 600 }}>{item.recipeTitle}</span>}
              </div>
              <span className="jt-mono" style={{ color: 'var(--color-accent-brass)', fontSize: 12 }}>
                {item.rating} / 5
              </span>
            </div>

            <div style={{ marginTop: 8, fontSize: 13 }}>
              <strong>{item.authorName}</strong>
              {item.authorEmail && (
                <span className="jt-mono" style={{ marginLeft: 8, fontSize: 11, color: 'var(--color-text-muted)' }}>
                  {item.authorEmail}
                </span>
              )}
            </div>

            <p style={{ margin: '6px 0 8px', fontSize: 14, lineHeight: 1.55 }}>{item.comment}</p>

            {item.chefReply && replyingId !== item.id && (
              <div
                style={{
                  padding: '10px 12px',
                  borderRadius: 8,
                  background: 'var(--color-bg-gold-card)',
                  border: '1px solid var(--color-border-gold-soft)',
                  fontSize: 13,
                  marginBottom: 8,
                }}
              >
                <strong>Chef James: </strong>
                {item.chefReply}
              </div>
            )}

            {replyingId === item.id ? (
              <div style={{ display: 'flex', flexDirection: 'column', gap: 8, marginTop: 8 }}>
                <textarea
                  className="jt-input"
                  rows={3}
                  value={replyDraft}
                  onChange={(e) => setReplyDraft(e.target.value)}
                  placeholder={isVi ? 'Nhập phản hồi của Chef...' : 'Write Chef reply...'}
                />
                <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
                  <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" onClick={() => setReplyingId(null)}>
                    {isVi ? 'Hủy' : 'Cancel'}
                  </button>
                  <button
                    type="button"
                    className="jt-btn jt-btn-primary jt-btn-sm"
                    disabled={busy}
                    onClick={() => void handleSaveReply(item.id)}
                  >
                    {isVi ? 'Lưu trả lời' : 'Save Reply'}
                  </button>
                </div>
              </div>
            ) : (
              <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
                <button
                  type="button"
                  className="jt-btn jt-btn-secondary jt-btn-sm"
                  onClick={() => {
                    setReplyingId(item.id);
                    setReplyDraft(item.chefReply ?? '');
                  }}
                >
                  <MessageSquare size={13} />
                  {item.chefReply ? (isVi ? 'Sửa trả lời' : 'Edit Reply') : (isVi ? 'Trả lời' : 'Reply')}
                </button>
                <button
                  type="button"
                  className="jt-btn jt-btn-ghost jt-btn-sm"
                  style={{ color: 'var(--color-status-danger)' }}
                  onClick={() => setDeletingItem(item)}
                >
                  <Trash2 size={13} />
                  {isVi ? 'Xóa' : 'Delete'}
                </button>
              </div>
            )}
          </div>
        ))}
      </div>

      <ConfirmDeleteModal
        open={Boolean(deletingItem)}
        title={isVi ? 'Xóa phản hồi?' : 'Delete Feedback?'}
        itemName={deletingItem?.authorName ?? ''}
        message={deletingItem?.comment ?? ''}
        loading={busy}
        onCancel={() => setDeletingItem(null)}
        onConfirm={() => void handleDelete()}
      />
    </div>
  );
};
