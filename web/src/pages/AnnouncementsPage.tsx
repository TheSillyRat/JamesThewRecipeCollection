import React, { useEffect, useState } from 'react';
import { Award, ChevronDown, ChevronUp, Sparkles, Trophy, X } from 'lucide-react';
import { useQuery } from '@tanstack/react-query';
import { announcementsApi, extractApiError } from '../api/client';
import { useApp } from '../contexts/AppContext';
import { Badge, EditorialImage, EmptyState } from '../components/ui/EditorialUi';

function formatDate(iso: string, lang: 'en' | 'vi'): string {
  return new Intl.DateTimeFormat(lang === 'vi' ? 'vi-VN' : 'en-US', {
    month: 'short',
    day: '2-digit',
    year: 'numeric',
  }).format(new Date(iso));
}

function formatMonthYear(iso: string, lang: 'en' | 'vi'): string {
  return new Intl.DateTimeFormat(lang === 'vi' ? 'vi-VN' : 'en-US', {
    month: 'short',
    year: 'numeric',
  }).format(new Date(iso));
}

export const AnnouncementsPage: React.FC = () => {
  const { lang, s, liveAnnouncement, dismissLiveBanner, markAnnouncementsSeen } = useApp();
  const isVi = lang === 'vi';
  const [expandedArchiveId, setExpandedArchiveId] = useState<number | null>(null);

  useEffect(() => {
    markAnnouncementsSeen();
  }, [markAnnouncementsSeen]);

  const query = useQuery({
    queryKey: ['announcements', lang],
    queryFn: () => announcementsApi.getAnnouncements(1, 20),
  });

  const rawItems = query.data?.items ?? [];
  const items = liveAnnouncement
    ? [liveAnnouncement, ...rawItems.filter((x) => x.id !== liveAnnouncement.id)]
    : rawItems;

  const spotlight = items[0];
  const archive = items.slice(1);

  return (
    <div className="jt-container" style={{ display: 'flex', flexDirection: 'column', gap: 26 }}>
      <div>
        <div className="jt-kicker jt-kicker-brass">{s.announcementsKicker}</div>
        <h1 className="jt-serif-lg" style={{ fontSize: 36, marginTop: 6 }}>
          {s.announcementsTitle}
        </h1>
      </div>

      {/* Live Sync Banner when a winner was just published from /admin/contests */}
      {liveAnnouncement && (
        <div
          style={{
            padding: '12px 18px',
            borderRadius: 10,
            background: 'var(--color-accent-sage-tint)',
            border: '1px solid var(--color-accent-sage)',
            color: 'var(--color-accent-sage)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            gap: 12,
            fontSize: 13.5,
            fontWeight: 600,
          }}
        >
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <Sparkles size={16} />
            <span>
              {s.liveSyncNotice} — {liveAnnouncement.winnerDisplayName} ({liveAnnouncement.winningDishTitle})
            </span>
          </div>
          <button
            type="button"
            className="jt-btn jt-btn-ghost jt-btn-sm"
            style={{ color: 'var(--color-accent-sage)' }}
            onClick={dismissLiveBanner}
          >
            <X size={15} />
          </button>
        </div>
      )}

      {query.isLoading && items.length === 0 ? (
        <div className="jt-brass-box" style={{ height: 320, opacity: 0.6 }} />
      ) : query.isError && items.length === 0 ? (
        <EmptyState
          icon={<Trophy size={24} />}
          title={isVi ? 'Không tải được bảng vinh danh' : 'Could not load announcements'}
          message={extractApiError(query.error)}
          action={
            <button type="button" className="jt-btn jt-btn-primary" onClick={() => void query.refetch()}>
              {s.retry}
            </button>
          }
        />
      ) : !spotlight ? (
        <EmptyState
          icon={<Trophy size={24} />}
          title={isVi ? 'Chưa có quán quân nào được công bố' : 'No winners announced yet'}
          message={
            isVi
              ? 'Khi Chef James chọn quán quân tại Cổng Quản trị Cuộc thi, kết quả sẽ hiển thị tức thì tại đây.'
              : 'Once Chef James publishes a winner in Contest Admin, it syncs immediately to this Hall of Fame.'
          }
        />
      ) : (
        <>
          {/* Figma W07 Brass Winner Spotlight Card */}
          <section className="jt-brass-box jt-winner-spotlight">
            <EditorialImage
              src={spotlight.winningDishImageUrl}
              alt={spotlight.winningDishTitle}
              style={{ width: '100%', height: 295, borderRadius: 8, border: '1px solid var(--color-border-gold-soft)' }}
            />
            <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
              <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8, alignItems: 'center' }}>
                <Badge tone="terracotta-solid">
                  <Trophy size={11} />
                  {s.winnerAnnouncedBadge}
                </Badge>
                {spotlight.totalScore != null && (
                  <Badge tone="paid">
                    <Award size={11} />
                    TOTAL {spotlight.totalScore} / 30
                  </Badge>
                )}
              </div>

              <div className="jt-mono" style={{ fontSize: 12, color: 'var(--color-accent-brass)' }}>
                {spotlight.contestTitle.toUpperCase()} · {formatDate(spotlight.publishedAt, lang)}
              </div>

              <h2 className="jt-serif-lg" style={{ fontSize: 29 }}>
                {spotlight.winnerDisplayName} — {spotlight.winningDishTitle}
              </h2>

              <div style={{ fontSize: 13.5, fontWeight: 600, color: 'var(--color-accent-sage)' }}>
                {isVi ? 'Tư cách dự thi: ' : 'Participant Status: '}
                {spotlight.winnerRoleLabel}
              </div>

              <div
                style={{
                  padding: '14px 18px',
                  borderRadius: 8,
                  background: 'rgba(255, 255, 255, 0.72)',
                  borderLeft: '3px solid var(--color-accent-brass)',
                }}
              >
                <p className="jt-chef-quote" style={{ fontSize: 16 }}>
                  "{spotlight.chefNotes}"
                </p>
                <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--color-accent-brass)', marginTop: 8 }}>
                  — CHEF JAMES THEW · HEAD CHEF &amp; OFFICIAL JUDGE
                </div>
              </div>

              {spotlight.contestPrize && (
                <div style={{ fontSize: 13.5, color: 'var(--color-text-secondary)' }}>
                  <strong>{isVi ? 'Giải thưởng:' : 'Prize:'}</strong> {spotlight.contestPrize}
                </div>
              )}
            </div>
          </section>

          {/* Figma W07 Previous Contest Editions Archive */}
          {archive.length > 0 && (
            <section style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
              <h2 className="jt-serif-md" style={{ fontSize: 23 }}>
                {s.previousEditions}
              </h2>

              {archive.map((item) => {
                const open = expandedArchiveId === item.id;
                return (
                  <div key={item.id} className="jt-card">
                    <button
                      type="button"
                      onClick={() => setExpandedArchiveId(open ? null : item.id)}
                      style={{
                        width: '100%',
                        border: 'none',
                        background: 'transparent',
                        cursor: 'pointer',
                        padding: '16px 22px',
                        display: 'flex',
                        flexWrap: 'wrap',
                        justifyContent: 'space-between',
                        alignItems: 'center',
                        gap: 12,
                        textAlign: 'left',
                      }}
                    >
                      <div>
                        <strong className="jt-serif-md" style={{ fontSize: 17 }}>
                          {formatMonthYear(item.publishedAt, lang)} · {item.contestTitle}
                        </strong>
                        <div style={{ fontSize: 13, color: 'var(--color-text-secondary)', marginTop: 2 }}>
                          {item.winningDishTitle}
                        </div>
                      </div>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                        <span style={{ fontSize: 13, color: 'var(--color-text-secondary)' }}>
                          <strong>{item.winnerDisplayName}</strong> ({item.isGuestWinner ? 'Guest' : 'Member'})
                          {item.contestPrize ? ` — ${item.contestPrize}` : ''}
                        </span>
                        {item.totalScore != null && <Badge tone="paid">{item.totalScore}/30</Badge>}
                        {open ? <ChevronUp size={17} /> : <ChevronDown size={17} />}
                      </div>
                    </button>

                    {open && (
                      <div
                        style={{
                          padding: '16px 22px 20px',
                          borderTop: '1px solid var(--color-border-hairline)',
                          background: 'var(--color-bg-parchment)',
                          display: 'flex',
                          flexWrap: 'wrap',
                          gap: 20,
                          alignItems: 'center',
                        }}
                      >
                        <EditorialImage
                          src={item.winningDishImageUrl}
                          alt={item.winningDishTitle}
                          style={{ width: 150, height: 110, borderRadius: 8, flexShrink: 0 }}
                        />
                        <div style={{ flex: 1, minWidth: 240 }}>
                          <p className="jt-chef-quote" style={{ fontSize: 15 }}>
                            "{item.chefNotes}"
                          </p>
                          <div className="jt-mono" style={{ fontSize: 11, color: 'var(--color-accent-brass)', marginTop: 8 }}>
                            — CHEF JAMES THEW · {formatDate(item.publishedAt, lang)}
                          </div>
                        </div>
                      </div>
                    )}
                  </div>
                );
              })}
            </section>
          )}
        </>
      )}
    </div>
  );
};
