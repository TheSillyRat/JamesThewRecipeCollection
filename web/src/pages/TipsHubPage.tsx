import React, { useEffect, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Edit3, Lightbulb, Lock, Plus, Search, Trash2, X } from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { extractApiError, tipsApi } from '../api/client';
import { useApp } from '../contexts/AppContext';
import type { TipDto } from '../types/api';
import { Badge, ConfirmDeleteModal, EditorialImage, EmptyState, PaywallCard } from '../components/ui/EditorialUi';
import { TipFormModal } from '../components/tips/TipFormModal';

export const TipsHubPage: React.FC = () => {
  const { lang, s, currentUser, isAuthenticated, hasPremiumAccess, setRoleModalOpen, showToast } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();
  const [searchParams, setSearchParams] = useSearchParams();

  const initialScope = searchParams.get('scope') || 'all';
  const [scope, setScope] = useState<string>(initialScope);
  const [searchInput, setSearchInput] = useState('');
  const [debouncedQuery, setDebouncedQuery] = useState('');
  const [page, setPage] = useState(1);
  const [items, setItems] = useState<TipDto[]>([]);
  const [totalCount, setTotalCount] = useState(0);
  const [hasNextPage, setHasNextPage] = useState(false);

  const [selectedTipId, setSelectedTipId] = useState<number | null>(null);
  const [formOpen, setFormOpen] = useState(false);
  const [editingTip, setEditingTip] = useState<TipDto | null>(null);
  const [deletingTip, setDeletingTip] = useState<TipDto | null>(null);
  const [isDeleting, setIsDeleting] = useState(false);

  useEffect(() => {
    const paramScope = searchParams.get('scope');
    if (paramScope && ['all', 'free', 'premium', 'mine'].includes(paramScope)) {
      setScope(paramScope);
    }
  }, [searchParams]);

  useEffect(() => {
    if (!isAuthenticated && scope === 'mine') {
      setScope('all');
    }
  }, [isAuthenticated, scope]);

  useEffect(() => {
    const id = window.setTimeout(() => setDebouncedQuery(searchInput.trim()), 300);
    return () => window.clearTimeout(id);
  }, [searchInput]);

  useEffect(() => {
    setPage(1);
    setItems([]);
  }, [scope, debouncedQuery, lang, currentUser?.id, hasPremiumAccess]);

  const tipsQuery = useQuery({
    queryKey: ['tips', lang, currentUser?.id ?? 0, hasPremiumAccess, scope, debouncedQuery, page],
    queryFn: () => tipsApi.getTips({ page, pageSize: 10, scope, q: debouncedQuery }),
  });

  useEffect(() => {
    const data = tipsQuery.data;
    if (!data) return;
    setTotalCount(data.totalCount);
    setHasNextPage(data.hasNextPage);
    setItems((prev) => {
      if (data.page === 1) return data.items;
      const seen = new Set(prev.map((x) => x.id));
      return [...prev, ...data.items.filter((x) => !seen.has(x.id))];
    });
  }, [tipsQuery.data]);

  const selectedTip = items.find((t) => t.id === selectedTipId) ?? items[0] ?? null;

  const handleOpenCreate = () => {
    if (!isAuthenticated) {
      showToast(s.signInToPostTip);
      setRoleModalOpen(true);
      return;
    }
    setEditingTip(null);
    setFormOpen(true);
  };

  const handleOpenEdit = async (tip: TipDto) => {
    try {
      const full = await tipsApi.getTip(tip.id);
      setEditingTip(full);
      setFormOpen(true);
    } catch (err) {
      showToast(extractApiError(err), true);
    }
  };

  const handleConfirmDelete = async () => {
    if (!deletingTip) return;
    setIsDeleting(true);
    try {
      await tipsApi.deleteTip(deletingTip.id);
      showToast(isVi ? 'Đã xóa mẹo nấu ăn.' : 'Cooking tip deleted.');
      setItems((prev) => prev.filter((x) => x.id !== deletingTip.id));
      setTotalCount((c) => Math.max(0, c - 1));
      setDeletingTip(null);
      await queryClient.invalidateQueries({ queryKey: ['tips'] });
      await queryClient.invalidateQueries({ queryKey: ['profile'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setIsDeleting(false);
    }
  };

  const scopes: Array<[string, string]> = [
    ['all', s.all],
    ['free', s.filterFreeOnly],
    ['premium', s.filterPremiumOnly],
    ...(isAuthenticated ? ([['mine', s.myTipsTab]] as Array<[string, string]>) : []),
  ];

  return (
    <div className="jt-container" style={{ display: 'flex', flexDirection: 'column', gap: 22 }}>
      {/* Figma W05 Header */}
      <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 14 }}>
        <div>
          <div className="jt-kicker">{s.tipsKicker}</div>
          <h1 className="jt-serif-lg" style={{ fontSize: 36, marginTop: 6 }}>
            {s.tipsTitle}
          </h1>
        </div>
        <button type="button" className="jt-btn jt-btn-primary" onClick={handleOpenCreate}>
          <Plus size={15} />
          {s.newTip.replace(/^\+\s*/, '')}
        </button>
      </div>

      {/* Toolbar: Search + Scope Pills */}
      <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, alignItems: 'center' }}>
        <div style={{ position: 'relative', width: 320, maxWidth: '100%' }}>
          <Search
            size={15}
            style={{
              position: 'absolute',
              left: 12,
              top: '50%',
              transform: 'translateY(-50%)',
              color: 'var(--color-text-muted)',
              pointerEvents: 'none',
            }}
          />
          <input
            className="jt-input"
            style={{ paddingLeft: 36, paddingRight: searchInput ? 34 : 13 }}
            value={searchInput}
            onChange={(e) => setSearchInput(e.target.value)}
            placeholder={s.searchTipsHint}
          />
          {searchInput && (
            <button
              type="button"
              onClick={() => setSearchInput('')}
              style={{
                position: 'absolute',
                right: 8,
                top: '50%',
                transform: 'translateY(-50%)',
                border: 'none',
                background: 'transparent',
                cursor: 'pointer',
                color: 'var(--color-text-muted)',
              }}
            >
              <X size={15} />
            </button>
          )}
        </div>

        {scopes.map(([key, label]) => (
          <button
            key={key}
            type="button"
            className={`jt-pill ${scope === key ? 'is-active-solid' : ''}`}
            onClick={() => {
              setScope(key);
              if (key === 'all') {
                setSearchParams({});
              } else {
                setSearchParams({ scope: key });
              }
            }}
          >
            {label}
          </button>
        ))}

        <span className="jt-mono" style={{ marginLeft: 'auto', fontSize: 12, color: 'var(--color-text-muted)' }}>
          {totalCount} {isVi ? 'mẹo bếp' : 'tips'}
        </span>
      </div>

      {/* Main Split View (Figma W05) */}
      {tipsQuery.isLoading && items.length === 0 ? (
        <div className="jt-tips-split">
          <div className="jt-card" style={{ height: 380, background: 'var(--color-bg-parchment)', opacity: 0.6 }} />
          <div className="jt-card" style={{ height: 380, background: 'var(--color-bg-parchment)', opacity: 0.6 }} />
        </div>
      ) : tipsQuery.isError && items.length === 0 ? (
        <EmptyState
          icon={<Lightbulb size={24} />}
          title={isVi ? 'Không tải được mẹo nấu ăn' : 'Unable to load cooking tips'}
          message={extractApiError(tipsQuery.error)}
          action={
            <button type="button" className="jt-btn jt-btn-primary" onClick={() => void tipsQuery.refetch()}>
              {s.retry}
            </button>
          }
        />
      ) : items.length === 0 ? (
        <EmptyState
          icon={<Lightbulb size={24} />}
          title={isVi ? 'Chưa có mẹo nấu ăn nào' : 'No cooking tips found'}
          message={
            isVi
              ? 'Hãy chia sẻ mẹo bếp đầu tiên của bạn hoặc thay đổi bộ lọc tìm kiếm.'
              : 'Share your first kitchen shortcut or try another filter.'
          }
          action={
            <button type="button" className="jt-btn jt-btn-primary" onClick={handleOpenCreate}>
              {s.newTip}
            </button>
          }
        />
      ) : (
        <div className="jt-tips-split">
          {/* Left Column: Tip List Cards */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
            {items.map((tip) => {
              const isSelected = selectedTip?.id === tip.id;
              const isOwned = currentUser != null && tip.authorId === currentUser.id;
              return (
                <button
                  key={tip.id}
                  type="button"
                  onClick={() => setSelectedTipId(tip.id)}
                  className="jt-card"
                  style={{
                    textAlign: 'left',
                    cursor: 'pointer',
                    padding: '16px 18px',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: 8,
                    borderColor: isSelected ? 'var(--color-brand-terracotta)' : undefined,
                    background: isSelected ? 'var(--color-bg-surface)' : 'var(--color-bg-surface)',
                    boxShadow: isSelected ? '0 0 0 1px var(--color-brand-terracotta)' : undefined,
                  }}
                >
                  <div style={{ display: 'flex', flexWrap: 'wrap', gap: 6, alignItems: 'center' }}>
                    <Badge tone={tip.isFree ? 'free' : 'paid'}>
                      {tip.isLocked && <Lock size={10} />}
                      {tip.isFree ? 'FREE TIP' : s.membersOnly}
                    </Badge>
                    {isOwned && <Badge tone="terracotta">{s.yourTipBadge}</Badge>}
                    {tip.isFallback && (
                      <Badge tone="neutral">
                        {tip.resolvedLanguage === 'en' ? s.fallbackEn : s.fallbackVi}
                      </Badge>
                    )}
                  </div>
                  <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-text-muted)' }}>
                    {tip.authorName.toUpperCase()} · {tip.readTimeMinutes} MIN READ
                  </div>
                  <h3 className="jt-serif-md" style={{ fontSize: 18 }}>
                    {tip.title}
                  </h3>
                  <p
                    style={{
                      margin: 0,
                      fontSize: 13.5,
                      color: 'var(--color-text-secondary)',
                      display: '-webkit-box',
                      WebkitLineClamp: 2,
                      WebkitBoxOrient: 'vertical',
                      overflow: 'hidden',
                    }}
                  >
                    {tip.summary}
                  </p>
                </button>
              );
            })}

            {hasNextPage && (
              <button
                type="button"
                className="jt-btn jt-btn-secondary"
                onClick={() => setPage((p) => p + 1)}
                disabled={tipsQuery.isFetching}
              >
                {tipsQuery.isFetching ? '...' : isVi ? 'Tải thêm mẹo bếp' : 'Load More Tips'}
              </button>
            )}
          </div>

          {/* Right Column: Figma W05 Editorial Tip Detail Reader */}
          {selectedTip && (
            <article
              className="jt-card"
              style={{
                padding: '30px 32px',
                position: 'sticky',
                top: 94,
                display: 'flex',
                flexDirection: 'column',
                gap: 16,
              }}
            >
              {selectedTip.imageUrl && (
                <EditorialImage
                  src={selectedTip.imageUrl}
                  alt={selectedTip.title}
                  style={{ width: '100%', height: 230, borderRadius: 8 }}
                />
              )}

              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, alignItems: 'center' }}>
                <Badge tone={selectedTip.isFree ? 'free' : 'paid'}>
                  {selectedTip.isLocked && <Lock size={11} />}
                  {selectedTip.isFree ? 'FREE TIP' : s.membersOnly}
                </Badge>
                {currentUser != null && selectedTip.authorId === currentUser.id && (
                  <Badge tone="terracotta">{s.yourTipBadge}</Badge>
                )}
                {selectedTip.isFallback && (
                  <Badge tone="neutral">
                    {selectedTip.resolvedLanguage === 'en' ? s.fallbackEn : s.fallbackVi}
                  </Badge>
                )}
              </div>

              <h2 className="jt-serif-lg" style={{ fontSize: 28 }}>
                {selectedTip.title}
              </h2>

              <div className="jt-mono" style={{ fontSize: 12, color: 'var(--color-text-muted)' }}>
                By {selectedTip.authorName} · {selectedTip.readTimeMinutes} min read ·{' '}
                {new Date(selectedTip.createdAt).toLocaleDateString(lang === 'vi' ? 'vi-VN' : 'en-US')}
              </div>

              {selectedTip.isLocked ? (
                <>
                  <p style={{ margin: 0, fontSize: 15, color: 'var(--color-text-secondary)' }}>{selectedTip.summary}</p>
                  <PaywallCard
                    title={isVi ? 'Mở khóa mẹo bếp 5 sao' : 'Unlock Five-Star Kitchen Wisdom'}
                    subtitle={
                      isVi
                        ? 'Mẹo chuyên sâu này chỉ dành cho thành viên đang hoạt động.'
                        : 'This chef technique is reserved for active subscribers.'
                    }
                  />
                </>
              ) : (
                <div style={{ fontSize: 15.5, lineHeight: 1.75, color: 'var(--color-text-secondary)', whiteSpace: 'pre-line' }}>
                  {selectedTip.content || selectedTip.summary}
                </div>
              )}

              {/* Ownership-validated Edit / Delete Actions */}
              {(selectedTip.canEdit || selectedTip.canDelete) && (
                <div
                  style={{
                    marginTop: 6,
                    paddingTop: 16,
                    borderTop: '1px solid var(--color-border-hairline)',
                    display: 'flex',
                    flexWrap: 'wrap',
                    gap: 10,
                  }}
                >
                  {selectedTip.canEdit && (
                    <button
                      type="button"
                      className="jt-btn jt-btn-secondary"
                      onClick={() => void handleOpenEdit(selectedTip)}
                    >
                      <Edit3 size={14} />
                      {s.edit}
                    </button>
                  )}
                  {selectedTip.canDelete && (
                    <button
                      type="button"
                      className="jt-btn jt-btn-danger-soft"
                      onClick={() => setDeletingTip(selectedTip)}
                    >
                      <Trash2 size={14} />
                      {s.delete}
                    </button>
                  )}
                </div>
              )}
            </article>
          )}
        </div>
      )}

      <TipFormModal
        open={formOpen}
        existingTip={editingTip}
        onClose={() => setFormOpen(false)}
        onSaved={(saved) => {
          setSelectedTipId(saved.id);
          void queryClient.invalidateQueries({ queryKey: ['tips'] });
          void queryClient.invalidateQueries({ queryKey: ['profile'] });
        }}
      />

      <ConfirmDeleteModal
        open={Boolean(deletingTip)}
        title={s.deleteTipTitle}
        itemName={deletingTip?.title ?? ''}
        message={s.deleteTipConfirm}
        loading={isDeleting}
        onCancel={() => setDeletingTip(null)}
        onConfirm={() => void handleConfirmDelete()}
      />
    </div>
  );
};
