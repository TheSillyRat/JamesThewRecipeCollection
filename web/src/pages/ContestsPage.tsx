import React, { useState } from 'react';
import { Plus, Trash2, Trophy, X } from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { contestsApi, extractApiError, mediaApi } from '../api/client';
import { useApp } from '../contexts/AppContext';
import type { PublicContestDto } from '../types/api';
import { Badge, EmptyState } from '../components/ui/EditorialUi';

export const ContestsPage: React.FC = () => {
  const { lang, currentUser, isGuest, isAuthenticated, showToast } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();

  const [status, setStatus] = useState('all');
  const [activeContest, setActiveContest] = useState<PublicContestDto | null>(null);

  const contestsQuery = useQuery({
    queryKey: ['public-contests', lang, currentUser?.id ?? 0, status],
    queryFn: () => contestsApi.getContests(status),
  });

  const myEntriesQuery = useQuery({
    queryKey: ['my-contest-entries', lang, currentUser?.id ?? 0],
    queryFn: () => contestsApi.getMyEntries(),
    enabled: isAuthenticated,
  });

  const contests = contestsQuery.data ?? [];
  const myEntries = myEntriesQuery.data ?? [];

  return (
    <div className="jt-container" style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
      <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 12 }}>
        <div>
          <div className="jt-kicker">CULINARY COMPETITIONS</div>
          <h1 className="jt-serif-lg" style={{ fontSize: 36, marginTop: 6 }}>
            {isVi ? 'Cuộc Thi Nấu Ăn' : 'Cooking Contests'}
          </h1>
        </div>
        <div className="jt-mono" style={{ fontSize: 12, color: 'var(--color-text-muted)' }}>
          {contests.length} {isVi ? 'cuộc thi' : 'contests'}
        </div>
      </div>

      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
        {['all', 'Open', 'Upcoming', 'Reviewing', 'Announced'].map((st) => (
          <button
            key={st}
            type="button"
            className={`jt-pill ${status === st ? 'is-active' : ''}`}
            onClick={() => setStatus(st)}
          >
            {st === 'all' ? (isVi ? 'Tất cả' : 'All') : st}
          </button>
        ))}
      </div>

      {contestsQuery.isLoading ? (
        <div style={{ padding: 24, color: 'var(--color-text-muted)' }}>Loading contests...</div>
      ) : contests.length === 0 ? (
        <EmptyState
          icon={<Trophy size={26} />}
          title={isVi ? 'Không có cuộc thi phù hợp' : 'No contests found'}
          message={isVi ? 'Hãy thử bộ lọc trạng thái khác.' : 'Try another status filter.'}
        />
      ) : (
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(320px, 1fr))', gap: 16 }}>
          {contests.map((c) => {
            const isRecipe = c.entryType.toLowerCase() === 'recipe';
            return (
              <div key={c.id} className="jt-card" style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 10 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <Badge tone={c.status === 'Open' ? 'free' : c.status === 'Announced' ? 'paid' : 'neutral'}>
                      {c.status.toUpperCase()}
                    </Badge>
                    <Badge tone="neutral">{c.entryType.toUpperCase()}</Badge>
                  </div>
                  <span className="jt-mono" style={{ fontSize: 11, color: 'var(--color-text-muted)' }}>
                    {c.entryCount} {isVi ? 'bài' : 'entries'}
                  </span>
                </div>

                <h2 className="jt-serif-md" style={{ fontSize: 21, margin: 0 }}>{c.title}</h2>
                <p style={{ margin: 0, fontSize: 13.5, lineHeight: 1.55, color: 'var(--color-text-secondary)' }}>
                  {c.description}
                </p>

                <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-text-muted)' }}>
                  {new Date(c.submissionStartAt).toLocaleDateString()} — {new Date(c.submissionEndAt).toLocaleDateString()}
                </div>

                {c.prizeInfo && (
                  <div style={{ fontSize: 12.5, color: 'var(--color-accent-brass)', fontWeight: 600 }}>
                    {isVi ? 'Giải thưởng: ' : 'Prize: '}
                    {c.prizeInfo}
                  </div>
                )}

                {c.winnerAnnouncement && (
                  <div
                    style={{
                      padding: 10,
                      borderRadius: 8,
                      background: 'var(--color-bg-gold-card)',
                      border: '1px solid var(--color-border-gold-soft)',
                      fontSize: 12.5,
                    }}
                  >
                    <strong>{isVi ? 'Quán quân: ' : 'Winner: '}</strong>
                    {c.winnerAnnouncement.winnerDisplayName} — {c.winnerAnnouncement.winningDishTitle}
                  </div>
                )}

                <div style={{ marginTop: 'auto', paddingTop: 6 }}>
                  {c.canSubmit && !c.hasUserSubmitted && (
                    <button
                      type="button"
                      className="jt-btn jt-btn-primary jt-btn-sm"
                      style={{ width: '100%' }}
                      onClick={() => setActiveContest(c)}
                    >
                      {isRecipe
                        ? (isVi ? 'Nộp công thức dự thi' : 'Submit Recipe Entry')
                        : (isVi ? 'Nộp mẹo nấu ăn dự thi' : 'Submit Tip Entry')}
                    </button>
                  )}
                  {c.hasUserSubmitted && (
                    <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" style={{ width: '100%' }} disabled>
                      {isVi ? 'Bạn đã nộp bài' : 'Entry Submitted'}
                    </button>
                  )}
                </div>
              </div>
            );
          })}
        </div>
      )}

      {isAuthenticated && myEntries.length > 0 && (
        <section style={{ marginTop: 8 }}>
          <h2 className="jt-serif-md" style={{ fontSize: 22, marginBottom: 12 }}>
            {isVi ? 'Bài dự thi của tôi' : 'My Submitted Entries'}
          </h2>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(280px, 1fr))', gap: 12 }}>
            {myEntries.map((e) => (
              <div key={e.id} className="jt-card" style={{ padding: 14 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div style={{ display: 'flex', gap: 6 }}>
                    <Badge tone="neutral">{e.entryType.toUpperCase()}</Badge>
                    {e.isWinner && <Badge tone="paid">WINNER</Badge>}
                  </div>
                  {e.totalScore != null && (
                    <span className="jt-mono" style={{ color: 'var(--color-brand-terracotta)', fontSize: 12 }}>
                      {e.totalScore}/30
                    </span>
                  )}
                </div>
                <div style={{ fontWeight: 700, fontSize: 15, marginTop: 8 }}>{e.title}</div>
                <div style={{ fontSize: 12.5, color: 'var(--color-text-secondary)' }}>{e.contestTitle}</div>
              </div>
            ))}
          </div>
        </section>
      )}

      {activeContest && (
        <ContestEntryModal
          contest={activeContest}
          isGuest={isGuest}
          onClose={() => setActiveContest(null)}
          onSubmitted={() => {
            setActiveContest(null);
            showToast(isVi ? 'Đã gửi bài dự thi thành công.' : 'Contest entry submitted.');
            void queryClient.invalidateQueries({ queryKey: ['public-contests'] });
            void queryClient.invalidateQueries({ queryKey: ['my-contest-entries'] });
          }}
        />
      )}
    </div>
  );
};

const ContestEntryModal: React.FC<{
  contest: PublicContestDto;
  isGuest: boolean;
  onClose: () => void;
  onSubmitted: () => void;
}> = ({ contest, isGuest, onClose, onSubmitted }) => {
  const { lang, currentUser } = useApp();
  const isVi = lang === 'vi';
  const isRecipe = contest.entryType.toLowerCase() === 'recipe';

  const [title, setTitle] = useState('');
  const [ingredients, setIngredients] = useState<string[]>(['']);
  const [steps, setSteps] = useState<string[]>(['']);
  const [tipContent, setTipContent] = useState('');
  const [guestName, setGuestName] = useState('');
  const [guestEmail, setGuestEmail] = useState('');
  const [guestPhone, setGuestPhone] = useState('');
  const [imageUrl, setImageUrl] = useState<string | null>(null);
  const [uploading, setUploading] = useState(false);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleUpload = async (file?: File | null) => {
    if (!file) return;
    setUploading(true);
    try {
      const url = await mediaApi.uploadImage(file, 'contests');
      setImageUrl(url);
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setUploading(false);
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError(null);

    if (title.trim().length < 3) {
      setError(isVi ? 'Tiêu đề tối thiểu 3 ký tự.' : 'Title must be at least 3 characters.');
      return;
    }
    if (isGuest && (guestName.trim().length < 2 || !guestEmail.includes('@'))) {
      setError(isVi ? 'Khách dự thi cần nhập họ tên và email hợp lệ.' : 'Guest name and valid email are required.');
      return;
    }

    const cleanIngs = ingredients.map((x) => x.trim()).filter(Boolean);
    const cleanSteps = steps.map((x) => x.trim()).filter(Boolean);
    if (isRecipe && (cleanIngs.length === 0 || cleanSteps.length === 0)) {
      setError(isVi ? 'Cần ít nhất 1 nguyên liệu và 1 bước thực hiện.' : 'Provide at least 1 ingredient and 1 step.');
      return;
    }
    if (!isRecipe && tipContent.trim().length < 20) {
      setError(isVi ? 'Nội dung mẹo tối thiểu 20 ký tự.' : 'Tip content must be at least 20 characters.');
      return;
    }

    setSubmitting(true);
    try {
      await contestsApi.submitEntry(contest.id, {
        title: title.trim(),
        ingredients: isRecipe ? cleanIngs : null,
        steps: isRecipe ? cleanSteps : null,
        tipContent: isRecipe ? null : tipContent.trim(),
        imageUrl,
        guestName: isGuest ? guestName.trim() : null,
        guestEmail: isGuest ? guestEmail.trim() : null,
        guestPhone: isGuest && guestPhone.trim() ? guestPhone.trim() : null,
      });
      onSubmitted();
    } catch (err) {
      setError(extractApiError(err));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="jt-modal-backdrop" onClick={onClose}>
      <div className="jt-modal" style={{ maxWidth: 560, maxHeight: '90vh', overflowY: 'auto' }} onClick={(e) => e.stopPropagation()}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12 }}>
          <div>
            <div className="jt-kicker">{isRecipe ? 'RECIPE ENTRY FORM' : 'TIP ENTRY FORM'}</div>
            <h2 className="jt-serif-lg" style={{ fontSize: 22, marginTop: 4 }}>{contest.title}</h2>
          </div>
          <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={onClose} aria-label="Close">
            <X size={18} />
          </button>
        </div>

        <form onSubmit={(e) => void handleSubmit(e)} style={{ display: 'flex', flexDirection: 'column', gap: 12, marginTop: 14 }}>
          {isGuest ? (
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(170px, 1fr))', gap: 10 }}>
              <input className="jt-input" placeholder={isVi ? 'Họ và tên *' : 'Full Name *'} value={guestName} onChange={(e) => setGuestName(e.target.value)} />
              <input className="jt-input" type="email" placeholder="Email *" value={guestEmail} onChange={(e) => setGuestEmail(e.target.value)} />
              <input className="jt-input" placeholder={isVi ? 'Điện thoại' : 'Phone (optional)'} value={guestPhone} onChange={(e) => setGuestPhone(e.target.value)} />
            </div>
          ) : (
            <div style={{ padding: 10, borderRadius: 8, background: 'var(--color-accent-sage-tint)', color: 'var(--color-accent-sage)', fontSize: 12.5, fontWeight: 600 }}>
              {isVi ? 'Thành viên: ' : 'Submitting as Member: '}
              {currentUser?.fullName} ({currentUser?.email})
            </div>
          )}

          <input
            className="jt-input"
            placeholder={isRecipe ? (isVi ? 'Tên món ăn *' : 'Dish Title *') : (isVi ? 'Tiêu đề mẹo *' : 'Tip Title *')}
            value={title}
            onChange={(e) => setTitle(e.target.value)}
          />

          {isRecipe ? (
            <>
              <div>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 }}>
                  <span className="jt-mono" style={{ fontSize: 11 }}>{isVi ? 'NGUYÊN LIỆU' : 'INGREDIENTS'}</span>
                  <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={() => setIngredients((p) => [...p, ''])}>
                    <Plus size={13} /> {isVi ? 'Thêm' : 'Add'}
                  </button>
                </div>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                  {ingredients.map((val, idx) => (
                    <div key={idx} style={{ display: 'flex', gap: 6 }}>
                      <input
                        className="jt-input"
                        placeholder={`${isVi ? 'Nguyên liệu' : 'Ingredient'} ${idx + 1}`}
                        value={val}
                        onChange={(e) => setIngredients((p) => p.map((x, i) => (i === idx ? e.target.value : x)))}
                      />
                      {ingredients.length > 1 && (
                        <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={() => setIngredients((p) => p.filter((_, i) => i !== idx))}>
                          <Trash2 size={14} />
                        </button>
                      )}
                    </div>
                  ))}
                </div>
              </div>

              <div>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 }}>
                  <span className="jt-mono" style={{ fontSize: 11 }}>{isVi ? 'CÁC BƯỚC THỰC HIỆN' : 'COOKING STEPS'}</span>
                  <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={() => setSteps((p) => [...p, ''])}>
                    <Plus size={13} /> {isVi ? 'Thêm' : 'Add'}
                  </button>
                </div>
                <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                  {steps.map((val, idx) => (
                    <div key={idx} style={{ display: 'flex', gap: 6 }}>
                      <input
                        className="jt-input"
                        placeholder={`${isVi ? 'Bước' : 'Step'} ${idx + 1}`}
                        value={val}
                        onChange={(e) => setSteps((p) => p.map((x, i) => (i === idx ? e.target.value : x)))}
                      />
                      {steps.length > 1 && (
                        <button type="button" className="jt-btn jt-btn-ghost jt-btn-sm" onClick={() => setSteps((p) => p.filter((_, i) => i !== idx))}>
                          <Trash2 size={14} />
                        </button>
                      )}
                    </div>
                  ))}
                </div>
              </div>
            </>
          ) : (
            <textarea
              className="jt-input"
              rows={5}
              placeholder={isVi ? 'Nội dung mẹo nấu ăn (tối thiểu 20 ký tự)...' : 'Cooking tip content (minimum 20 characters)...'}
              value={tipContent}
              onChange={(e) => setTipContent(e.target.value)}
            />
          )}

          {isGuest ? (
            <div style={{ fontSize: 12, color: 'var(--color-text-muted)' }}>
              {isVi ? 'Đăng nhập nếu bạn muốn đính kèm ảnh minh họa.' : 'Sign in if you want to attach a photo to your entry.'}
            </div>
          ) : (
            <label style={{ fontSize: 12.5, color: 'var(--color-text-secondary)' }}>
              {uploading ? (isVi ? 'Đang tải ảnh...' : 'Uploading photo...') : imageUrl ? (isVi ? 'Đã đính kèm ảnh' : 'Photo uploaded') : (isVi ? 'Ảnh minh họa (tùy chọn)' : 'Photo (optional)')}
              <input type="file" accept="image/*" style={{ display: 'block', marginTop: 4 }} onChange={(e) => void handleUpload(e.target.files?.[0])} />
            </label>
          )}

          {error && <div style={{ fontSize: 12.5, color: 'var(--color-status-danger)' }}>{error}</div>}

          <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8 }}>
            <button type="button" className="jt-btn jt-btn-secondary jt-btn-sm" onClick={onClose}>
              {isVi ? 'Hủy' : 'Cancel'}
            </button>
            <button type="submit" className="jt-btn jt-btn-primary jt-btn-sm" disabled={submitting || uploading}>
              {submitting ? (isVi ? 'Đang gửi...' : 'Submitting...') : (isVi ? 'Gửi bài dự thi' : 'Submit Entry')}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
