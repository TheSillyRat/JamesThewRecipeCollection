import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { BookOpen, Lock, Search, X } from 'lucide-react';
import { useQuery } from '@tanstack/react-query';
import { catalogApi, extractApiError } from '../api/client';
import { useApp } from '../contexts/AppContext';
import type { RecipeCatalogItem } from '../types/api';
import { Badge, EditorialImage, EmptyState } from '../components/ui/EditorialUi';

export const RecipesExplorerPage: React.FC = () => {
  const { lang, s, hasPremiumAccess, isExpiredMember, currentUser, setRoleModalOpen } = useApp();
  const isVi = lang === 'vi';

  const [category, setCategory] = useState('all');
  const [access, setAccess] = useState<'all' | 'free' | 'premium'>('all');
  const [searchInput, setSearchInput] = useState('');
  const [debouncedQuery, setDebouncedQuery] = useState('');
  const [page, setPage] = useState(1);
  const [accumulated, setAccumulated] = useState<RecipeCatalogItem[]>([]);
  const [totalCount, setTotalCount] = useState(0);
  const [hasNextPage, setHasNextPage] = useState(false);

  useEffect(() => {
    const id = window.setTimeout(() => {
      setDebouncedQuery(searchInput.trim());
    }, 320);
    return () => window.clearTimeout(id);
  }, [searchInput]);

  // Reset pagination whenever filters, role, or language change
  useEffect(() => {
    setPage(1);
    setAccumulated([]);
  }, [category, access, debouncedQuery, lang, currentUser?.id, hasPremiumAccess]);

  const categoriesQuery = useQuery({
    queryKey: ['categories', lang],
    queryFn: () => catalogApi.getCategories(),
  });

  const recipesQuery = useQuery({
    queryKey: ['recipes', lang, currentUser?.id ?? 0, hasPremiumAccess, category, access, debouncedQuery, page],
    queryFn: () =>
      catalogApi.getRecipes({
        page,
        pageSize: 6,
        category,
        access,
        q: debouncedQuery,
      }),
  });

  useEffect(() => {
    const data = recipesQuery.data;
    if (!data) return;
    setTotalCount(data.totalCount);
    setHasNextPage(data.hasNextPage);
    setAccumulated((prev) => {
      if (data.page === 1) return data.items;
      const existingIds = new Set(prev.map((x) => x.id));
      const appended = data.items.filter((x) => !existingIds.has(x.id));
      return [...prev, ...appended];
    });
  }, [recipesQuery.data]);

  const categories = categoriesQuery.data ?? [];

  return (
    <div className="jt-container" style={{ display: 'flex', flexDirection: 'column', gap: 24 }}>
      {/* Figma W02 Header */}
      <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 12 }}>
        <div>
          <div className="jt-kicker">{s.catalogKicker}</div>
          <h1 className="jt-serif-lg" style={{ fontSize: 36, marginTop: 6 }}>
            {s.catalogTitle}
          </h1>
        </div>
        <div className="jt-mono" style={{ fontSize: 12, color: 'var(--color-text-muted)' }}>
          {accumulated.length} / {totalCount} {isVi ? 'công thức' : 'recipes'}
        </div>
      </div>

      {/* Figma W02 Search + Category Pills + Access Segmented Bar */}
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
            placeholder={s.searchRecipesHint}
          />
          {searchInput && (
            <button
              type="button"
              onClick={() => setSearchInput('')}
              aria-label="Clear search"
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

        <button
          type="button"
          className={`jt-pill ${category === 'all' ? 'is-active' : ''}`}
          onClick={() => setCategory('all')}
        >
          {s.all}
        </button>

        {categories.map((cat) => (
          <button
            key={cat.id}
            type="button"
            className={`jt-pill ${category === cat.slug ? 'is-active' : ''}`}
            onClick={() => setCategory(cat.slug)}
          >
            {cat.name}
            <span className="jt-mono" style={{ fontSize: 10.5, opacity: 0.75 }}>
              ({cat.recipeCount})
            </span>
          </button>
        ))}

        {/* Figma W02 Access filter strip */}
        <div
          style={{
            marginLeft: 'auto',
            display: 'inline-flex',
            alignItems: 'center',
            gap: 4,
            padding: '4px 6px',
            borderRadius: 8,
            background: 'var(--color-bg-parchment)',
            border: '1px solid var(--color-border-hairline)',
          }}
        >
          <span className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)', padding: '0 6px' }}>
            {isVi ? 'Lọc:' : 'Access:'}
          </span>
          {(
            [
              ['all', s.all],
              ['free', s.filterFreeOnly],
              ['premium', s.filterPremiumOnly],
            ] as const
          ).map(([value, label]) => (
            <button
              key={value}
              type="button"
              onClick={() => setAccess(value)}
              style={{
                border: 'none',
                cursor: 'pointer',
                padding: '5px 10px',
                borderRadius: 6,
                fontSize: 12,
                fontWeight: 600,
                background: access === value ? 'var(--color-bg-surface)' : 'transparent',
                color:
                  access === value
                    ? value === 'premium'
                      ? 'var(--color-accent-brass)'
                      : value === 'free'
                        ? 'var(--color-accent-sage)'
                        : 'var(--color-brand-terracotta)'
                    : 'var(--color-text-secondary)',
                boxShadow: access === value ? '0 1px 3px rgba(30,25,21,0.08)' : 'none',
              }}
            >
              {label}
            </button>
          ))}
        </div>
      </div>

      {/* Figma W02 Guest / Expired Member Paywall Banner */}
      {!hasPremiumAccess && (
        <div
          className="jt-brass-box"
          style={{
            padding: '13px 18px',
            display: 'flex',
            flexWrap: 'wrap',
            justifyContent: 'space-between',
            alignItems: 'center',
            gap: 12,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, fontSize: 13.5 }}>
            <Lock size={16} style={{ color: 'var(--color-accent-brass)', flexShrink: 0 }} />
            <span>{isExpiredMember ? s.expiredCatalogBanner : s.guestCatalogBanner}</span>
          </div>
          <button
            type="button"
            className="jt-btn jt-btn-primary jt-btn-sm"
            onClick={() => setRoleModalOpen(true)}
          >
            {s.joinMembership}
          </button>
        </div>
      )}

      {/* Content states */}
      {recipesQuery.isLoading && accumulated.length === 0 ? (
        <div className="jt-recipes-grid">
          {Array.from({ length: 6 }).map((_, i) => (
            <div key={i} className="jt-card" style={{ height: 340, background: 'var(--color-bg-parchment)', opacity: 0.6 }} />
          ))}
        </div>
      ) : recipesQuery.isError && accumulated.length === 0 ? (
        <EmptyState
          icon={<BookOpen size={24} />}
          title={isVi ? 'Không tải được danh mục công thức' : 'Could not load recipes catalog'}
          message={extractApiError(recipesQuery.error)}
          action={
            <button type="button" className="jt-btn jt-btn-primary" onClick={() => void recipesQuery.refetch()}>
              {s.retry}
            </button>
          }
        />
      ) : accumulated.length === 0 ? (
        <EmptyState
          icon={<BookOpen size={24} />}
          title={isVi ? 'Không tìm thấy công thức phù hợp' : 'No matching recipes found'}
          message={
            isVi
              ? 'Hãy thử thay đổi chuyên mục, quyền truy cập hoặc từ khóa tìm kiếm.'
              : 'Try adjusting your category filter, access level, or search keyword.'
          }
        />
      ) : (
        <>
          <div className="jt-recipes-grid">
            {accumulated.map((item) => (
              <Link
                key={item.id}
                to={`/recipes/${item.slug}`}
                className="jt-card jt-card-clickable"
                style={{
                  display: 'flex',
                  flexDirection: 'column',
                  borderColor: item.isLocked ? 'rgba(154, 123, 62, 0.55)' : undefined,
                }}
              >
                <div style={{ position: 'relative', height: 224, overflow: 'hidden', background: 'var(--color-bg-parchment)' }}>
                  <EditorialImage src={item.imageUrl} alt={item.title} style={{ width: '100%', height: '100%' }} />
                  <div style={{ position: 'absolute', top: 12, left: 12, display: 'flex', gap: 6 }}>
                    <Badge tone={item.isFree ? 'overlay' : 'paid'}>
                      {item.isLocked && <Lock size={11} />}
                      {item.isFree ? s.free : s.membersOnly}
                    </Badge>
                  </div>
                  {item.isFallback && (
                    <div style={{ position: 'absolute', top: 12, right: 12 }}>
                      <Badge tone="overlay">
                        {item.resolvedLanguage === 'en' ? s.fallbackEn : s.fallbackVi}
                      </Badge>
                    </div>
                  )}
                  {item.isLocked && (
                    <div
                      title={isVi ? 'Công thức dành cho thành viên' : 'Members-only formula'}
                      style={{
                        position: 'absolute',
                        right: 12,
                        bottom: 12,
                        width: 32,
                        height: 32,
                        borderRadius: '50%',
                        background: 'rgba(30, 25, 21, 0.78)',
                        color: '#FFFFFF',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                      }}
                    >
                      <Lock size={14} />
                    </div>
                  )}
                </div>

                <div style={{ padding: '18px 18px 16px', flex: 1, display: 'flex', flexDirection: 'column', gap: 8 }}>
                  <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-text-muted)' }}>
                    {item.categoryName.toUpperCase()} · {item.baseServings} {isVi ? 'PHẦN' : 'SERVINGS'}
                  </div>
                  <h2 className="jt-serif-md" style={{ fontSize: 19 }}>
                    {item.title}
                  </h2>
                  <p
                    style={{
                      margin: 0,
                      fontSize: 13,
                      color: 'var(--color-text-secondary)',
                      display: '-webkit-box',
                      WebkitLineClamp: 2,
                      WebkitBoxOrient: 'vertical',
                      overflow: 'hidden',
                    }}
                  >
                    {item.descriptionPreview}
                  </p>
                  <div
                    style={{
                      marginTop: 'auto',
                      paddingTop: 10,
                      borderTop: '1px solid var(--color-border-hairline)',
                      display: 'flex',
                      justifyContent: 'space-between',
                      alignItems: 'center',
                      fontSize: 12.5,
                      color: 'var(--color-text-secondary)',
                    }}
                  >
                    <span>
                      {item.estimatedMinutes}m · {item.ingredientCount} {isVi ? 'nguyên liệu' : 'ing.'} · {item.stepCount}{' '}
                      {isVi ? 'bước' : 'steps'}
                    </span>
                    <span
                      className="jt-mono"
                      style={{
                        fontSize: 11,
                        color: item.isLocked ? 'var(--color-accent-brass)' : 'var(--color-text-muted)',
                      }}
                    >
                      {item.isLocked ? (isVi ? 'Đã khóa' : 'Members-Only') : `${item.viewCount} views`}
                    </span>
                  </div>
                </div>
              </Link>
            ))}
          </div>

          {/* Pagination Footer */}
          <div style={{ display: 'flex', justifyContent: 'center', paddingTop: 10 }}>
            {hasNextPage ? (
              <button
                type="button"
                className="jt-btn jt-btn-secondary"
                disabled={recipesQuery.isFetching}
                onClick={() => setPage((p) => p + 1)}
              >
                {recipesQuery.isFetching ? (isVi ? 'Đang tải...' : 'Loading...') : s.loadMoreRecipes}
              </button>
            ) : (
              <span className="jt-mono" style={{ fontSize: 11.5, color: 'var(--color-text-muted)' }}>
                {s.endOfCatalog} ({totalCount})
              </span>
            )}
          </div>
        </>
      )}
    </div>
  );
};
