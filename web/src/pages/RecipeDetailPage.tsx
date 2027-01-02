import React, { useEffect, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { ArrowLeft, Check, Lock, Pause, Play, Printer, RotateCcw, Timer } from 'lucide-react';
import { useQuery } from '@tanstack/react-query';
import { catalogApi, extractApiError } from '../api/client';
import { useApp } from '../contexts/AppContext';
import type { RecipeIngredientDto } from '../types/api';
import { RecipeFeedbackSection } from '../components/feedback/RecipeFeedbackSection';
import { Badge, EditorialImage, EmptyState, PaywallCard } from '../components/ui/EditorialUi';

function formatTimer(seconds: number): string {
  const m = String(Math.floor(seconds / 60)).padStart(2, '0');
  const s = String(seconds % 60).padStart(2, '0');
  return `${m}:${s}`;
}

export function scaleIngredientQuantity(
  ing: RecipeIngredientDto,
  baseServings: number,
  servings: number,
  unit: 'metric' | 'us',
): string {
  const useUs = unit === 'us' && ing.quantityUs != null;
  const rawQty = useUs ? ing.quantityUs : ing.quantityMetric;
  const unitLabel = useUs ? ing.unitUs : ing.unitMetric;
  if (rawQty == null) return 'To taste';
  const ratio = baseServings > 0 ? servings / baseServings : 1;
  const scaled = ing.isScalable ? rawQty * ratio : rawQty;
  const clean = Number.isInteger(scaled) ? String(scaled) : Number(scaled.toFixed(1)).toString();
  return `${clean} ${unitLabel ?? ''}`.trim();
}

export const RecipeDetailPage: React.FC = () => {
  const { slug = '' } = useParams();
  const { lang, s, currentUser, hasPremiumAccess } = useApp();
  const isVi = lang === 'vi';

  const [servings, setServings] = useState(4);
  const [unit, setUnit] = useState<'metric' | 'us'>('metric');
  const [checkedIds, setCheckedIds] = useState<Record<number, boolean>>({});
  const [timers, setTimers] = useState<Record<number, { remaining: number; running: boolean }>>({});

  const detailQuery = useQuery({
    queryKey: ['recipe-detail', slug, lang, currentUser?.id ?? 0, hasPremiumAccess],
    queryFn: () => catalogApi.getRecipeDetail(slug),
    enabled: Boolean(slug),
  });

  useEffect(() => {
    if (detailQuery.data) {
      setServings(detailQuery.data.baseServings || 2);
      setCheckedIds({});
      const initTimers: Record<number, { remaining: number; running: boolean }> = {};
      detailQuery.data.steps.forEach((st) => {
        if (st.timerSeconds > 0) {
          initTimers[st.id] = { remaining: st.timerSeconds, running: false };
        }
      });
      setTimers(initTimers);
    }
  }, [detailQuery.data]);

  useEffect(() => {
    const anyRunning = Object.values(timers).some((t) => t.running && t.remaining > 0);
    if (!anyRunning) return;
    const id = window.setInterval(() => {
      setTimers((prev) => {
        const next: typeof prev = {};
        for (const [k, v] of Object.entries(prev)) {
          const numKey = Number(k);
          if (v.running && v.remaining > 0) {
            const rem = v.remaining - 1;
            next[numKey] = { remaining: rem, running: rem > 0 };
          } else {
            next[numKey] = v;
          }
        }
        return next;
      });
    }, 1000);
    return () => window.clearInterval(id);
  }, [timers]);

  if (detailQuery.isLoading) {
    return (
      <div className="jt-container">
        <div className="jt-card" style={{ height: 420, background: 'var(--color-bg-parchment)', opacity: 0.6 }} />
      </div>
    );
  }

  if (detailQuery.isError || !detailQuery.data) {
    return (
      <div className="jt-container">
        <EmptyState
          icon={<Lock size={24} />}
          title={isVi ? 'Không tìm thấy công thức' : 'Recipe could not be loaded'}
          message={extractApiError(detailQuery.error)}
          action={
            <Link to="/recipes" className="jt-btn jt-btn-primary">
              {s.backToCatalog}
            </Link>
          }
        />
      </div>
    );
  }

  const detail = detailQuery.data;

  return (
    <div className="jt-container" style={{ display: 'flex', flexDirection: 'column', gap: 28 }}>
      <div className="jt-no-print">
        <Link to="/recipes" className="jt-btn jt-btn-ghost jt-btn-sm" style={{ paddingLeft: 4 }}>
          <ArrowLeft size={15} />
          {s.backToCatalog}
        </Link>
      </div>

      {/* Figma W03 / W03-Locked Two-Column Editorial Hero */}
      <section className="jt-detail-hero">
        <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
          <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-text-muted)' }}>
            RECIPES / {detail.categoryName.toUpperCase()} / {detail.isFree ? 'FREE FORMULA' : 'CHEF SIGNATURE'}
          </div>
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
            <Badge tone={detail.isFree ? 'free' : 'paid'}>
              {detail.isLocked && <Lock size={11} />}
              {detail.isFree ? 'FREE FORMULA' : s.membersOnly}
            </Badge>
            {detail.isFallback && (
              <Badge tone="neutral">
                {detail.resolvedLanguage === 'en' ? s.fallbackEn : s.fallbackVi}
              </Badge>
            )}
          </div>
          <h1 className="jt-serif-xl">{detail.title}</h1>
          <div style={{ fontSize: 14, color: 'var(--color-text-secondary)' }}>
            By <strong>{detail.authorName}</strong> · {detail.estimatedMinutes} min · {detail.baseServings}{' '}
            {isVi ? 'khẩu phần' : 'servings'} · {detail.viewCount} views
          </div>

          {!detail.isLocked && (
            <div className="jt-no-print" style={{ display: 'flex', flexWrap: 'wrap', gap: 10, marginTop: 4 }}>
              <button type="button" className="jt-btn jt-btn-secondary" onClick={() => window.print()}>
                <Printer size={15} />
                {s.printRecipeCard}
              </button>
            </div>
          )}
        </div>

        <div>
          <EditorialImage
            src={detail.imageUrl}
            alt={detail.title}
            style={{
              width: '100%',
              height: 350,
              borderRadius: 10,
              border: '1px solid var(--color-border-hairline)',
            }}
          />
        </div>
      </section>

      {/* Figma W03 Chef James's Note */}
      <section
        className="jt-parchment-box"
        style={{ padding: '18px 24px', borderLeft: '3.5px solid var(--color-brand-terracotta)' }}
      >
        <div className="jt-kicker" style={{ marginBottom: 6 }}>
          {s.chefNote}
        </div>
        <p className="jt-chef-quote">"{detail.description}"</p>
      </section>

      {/* Figma W03-Locked Paywall View vs W03 Full Interactive View */}
      {detail.isLocked ? (
        <section className="jt-detail-body">
          <div className="jt-card" style={{ padding: 24 }}>
            <h2 className="jt-serif-md" style={{ marginBottom: 14 }}>
              {s.previewIngredients} ({detail.ingredients.length} / {detail.totalIngredientsCount})
            </h2>
            {detail.ingredients.map((ing) => (
              <div key={ing.id} className="jt-ing-row" style={{ cursor: 'default' }}>
                <span className="jt-mono" style={{ color: 'var(--color-brand-terracotta)', minWidth: 88, fontSize: 12.5 }}>
                  {scaleIngredientQuantity(ing, detail.baseServings, detail.baseServings, 'metric')}
                </span>
                <span style={{ flex: 1 }}>{ing.name}</span>
              </div>
            ))}
            {detail.totalIngredientsCount > detail.ingredients.length && (
              <p className="jt-chef-quote" style={{ fontSize: 14, color: 'var(--color-text-secondary)', marginTop: 14 }}>
                + {detail.totalIngredientsCount - detail.ingredients.length}{' '}
                {isVi ? 'nguyên liệu & ' : 'locked ingredients & '}
                {detail.totalStepsCount}{' '}
                {isVi ? 'bước nấu được bảo vệ phía máy chủ...' : 'server-protected cooking steps...'}
              </p>
            )}
          </div>

          <PaywallCard
            subtitle={
              isVi
                ? 'Nội dung bước thực hiện và định lượng đầy đủ được bảo vệ ở tầng máy chủ ASP.NET Core cho thành viên còn hạn.'
                : 'Full step-by-step temperatures, timings, and remaining ingredients are server-protected for active members.'
            }
          />
        </section>
      ) : (
        <section className="jt-detail-body">
          {/* Left Card: Ingredients + Serving Scaler + Unit Toggle */}
          <div className="jt-card" style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16 }}>
            <h2 className="jt-serif-md" style={{ fontSize: 22 }}>
              {s.ingredients} ({detail.ingredients.length})
            </h2>

            <div
              className="jt-parchment-box jt-no-print"
              style={{
                padding: '10px 12px',
                display: 'flex',
                flexWrap: 'wrap',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: 8,
              }}
            >
              <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <span style={{ fontSize: 12.5, fontWeight: 600 }}>{s.servings}:</span>
                <button
                  type="button"
                  className="jt-btn jt-btn-secondary jt-btn-sm"
                  style={{ width: 28, height: 28, padding: 0 }}
                  onClick={() => setServings((v) => Math.max(1, v - 1))}
                >
                  −
                </button>
                <span className="jt-mono" style={{ minWidth: 22, textAlign: 'center', fontWeight: 700, fontSize: 13 }}>
                  {servings}
                </span>
                <button
                  type="button"
                  className="jt-btn jt-btn-secondary jt-btn-sm"
                  style={{ width: 28, height: 28, padding: 0 }}
                  onClick={() => setServings((v) => Math.min(20, v + 1))}
                >
                  +
                </button>
              </div>
              <button
                type="button"
                className="jt-pill is-active-solid"
                style={{ padding: '4px 11px', fontSize: 11.5 }}
                onClick={() => setUnit((u) => (u === 'metric' ? 'us' : 'metric'))}
              >
                {unit === 'metric' ? 'Metric (g/ml)' : 'US (cup/oz)'}
              </button>
            </div>

            <div>
              {detail.ingredients.map((ing) => {
                const checked = Boolean(checkedIds[ing.id]);
                return (
                  <div
                    key={ing.id}
                    className={`jt-ing-row ${checked ? 'is-checked' : ''}`}
                    onClick={() => setCheckedIds((prev) => ({ ...prev, [ing.id]: !prev[ing.id] }))}
                  >
                    <div style={{ display: 'flex', alignItems: 'center', gap: 10, flex: 1 }}>
                      <span
                        style={{
                          width: 18,
                          height: 18,
                          borderRadius: '50%',
                          flexShrink: 0,
                          display: 'inline-flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          background: checked ? 'var(--color-accent-sage)' : 'transparent',
                          border: `1.5px solid ${checked ? 'var(--color-accent-sage)' : 'var(--color-border-strong)'}`,
                          color: '#FFFFFF',
                        }}
                      >
                        {checked && <Check size={11} />}
                      </span>
                      <span>{ing.name}</span>
                    </div>
                    <span className="jt-mono" style={{ color: 'var(--color-brand-terracotta)', fontSize: 12.5, whiteSpace: 'nowrap' }}>
                      {scaleIngredientQuantity(ing, detail.baseServings, servings, unit)}
                    </span>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Right Column: Cooking Procedure + Live Step Timers */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
            <h2 className="jt-serif-md" style={{ fontSize: 22 }}>
              {s.procedure} ({detail.steps.length})
            </h2>

            {detail.steps.map((st) => {
              const timerState = timers[st.id];
              return (
                <div key={st.id} className="jt-card" style={{ padding: '20px 22px', display: 'flex', gap: 18 }}>
                  <div
                    className="jt-serif-md"
                    style={{ fontSize: 24, color: 'var(--color-brand-terracotta)', minWidth: 32 }}
                  >
                    {String(st.stepNumber).padStart(2, '0')}
                  </div>
                  <div style={{ flex: 1 }}>
                    <p style={{ margin: 0, fontSize: 15, lineHeight: 1.65 }}>{st.instruction}</p>
                    {st.timerSeconds > 0 && timerState && (
                      <div className="jt-no-print" style={{ display: 'flex', alignItems: 'center', gap: 8, marginTop: 10 }}>
                        <button
                          type="button"
                          className={`jt-pill ${timerState.running ? 'is-active-solid' : 'is-active'}`}
                          style={{ padding: '5px 12px', fontSize: 12 }}
                          onClick={() =>
                            setTimers((prev) => ({
                              ...prev,
                              [st.id]: { ...prev[st.id], running: !prev[st.id].running },
                            }))
                          }
                        >
                          {timerState.running ? <Pause size={12} /> : <Play size={12} />}
                          <Timer size={12} />
                          <span className="jt-mono">{formatTimer(timerState.remaining)}</span>
                        </button>
                        {timerState.remaining !== st.timerSeconds && (
                          <button
                            type="button"
                            className="jt-btn jt-btn-ghost jt-btn-sm"
                            onClick={() =>
                              setTimers((prev) => ({
                                ...prev,
                                [st.id]: { remaining: st.timerSeconds, running: false },
                              }))
                            }
                          >
                            <RotateCcw size={13} />
                          </button>
                        )}
                      </div>
                    )}
                  </div>
                </div>
              );
            })}
          </div>
        </section>
      )}

      <RecipeFeedbackSection recipeId={detail.id} />
    </div>
  );
};
