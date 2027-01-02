import React, { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import {
  ArrowLeft,
  ArrowRight,
  BookOpen,
  Clock,
  Edit3,
  ExternalLink,
  Gavel,
  LayoutGrid,
  Lightbulb,
  List,
  Lock,
  Plus,
  Search,
  Shield,
  Sparkles,
  Trash2,
  Trophy,
} from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { announcementsApi, catalogApi, contestAdminApi, extractApiError, tipsApi } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import type { ContestAdminDto, ContestEntryReviewDto, TipDto } from '../../types/api';
import { AdminFeedbackPanel } from '../../components/admin/AdminFeedbackPanel';
import { ConfirmDeleteModal, EditorialImage } from '../../components/ui/EditorialUi';
import { TipFormModal } from '../../components/tips/TipFormModal';
import { ContestFormModal } from '../../components/contests/ContestFormModal';

export type AdminSectionId = 'overview' | 'recipes' | 'tips' | 'contests' | 'feedback';

function parseJsonList(raw?: string | null): string[] {
  if (!raw?.trim()) return [];
  try {
    const parsed: unknown = JSON.parse(raw);
    if (Array.isArray(parsed)) return parsed.map((x) => String(x));
  } catch {
    return raw
      .split('\n')
      .map((l) => l.trim())
      .filter(Boolean);
  }
  return [];
}

function fmtDateTime(iso: string, lang: 'en' | 'vi'): string {
  return new Intl.DateTimeFormat(lang === 'vi' ? 'vi-VN' : 'en-US', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(new Date(iso));
}

function statusChipClass(status: string): string {
  switch (status.toLowerCase()) {
    case 'open':
      return 'adm-chip adm-chip-secondary';
    case 'reviewing':
      return 'adm-chip adm-chip-primary';
    case 'announced':
      return 'adm-chip adm-chip-gold';
    case 'cancelled':
      return 'adm-chip adm-chip-danger';
    default:
      return 'adm-chip adm-chip-neutral';
  }
}

export interface AdminWorkspaceProps {
  section: AdminSectionId;
  onSelectSection: (next: AdminSectionId) => void;
  onOpenCreateContest: () => void;
  onOpenCreateTip: () => void;
}

export const AdminWorkspaceContent: React.FC<AdminWorkspaceProps> = ({
  section,
  onSelectSection,
  onOpenCreateContest,
  onOpenCreateTip,
}) => {
  const { lang, isAdmin, switchToAdmin, publishLiveWinner, showToast } = useApp();
  const isVi = lang === 'vi';
  const navigate = useNavigate();
  const queryClient = useQueryClient();

  // Shared API queries for Admin Portal
  const categoriesQuery = useQuery({
    queryKey: ['admin-categories', lang],
    queryFn: () => catalogApi.getCategories(),
  });
  const recipesQuery = useQuery({
    queryKey: ['admin-recipes', lang, isAdmin],
    queryFn: () => catalogApi.getRecipes({ page: 1, pageSize: 24 }),
  });
  const tipsQuery = useQuery({
    queryKey: ['admin-tips', lang, isAdmin],
    queryFn: () => tipsApi.getTips({ page: 1, pageSize: 24, scope: 'all' }),
  });
  const announcementsQuery = useQuery({
    queryKey: ['admin-announcements', lang],
    queryFn: () => announcementsApi.getAnnouncements(1, 5),
  });
  const contestsQuery = useQuery({
    queryKey: ['admin-contests', lang, 'all'],
    queryFn: () => contestAdminApi.getContests('all'),
    enabled: isAdmin,
  });

  // Recipes view state
  const [recipeViewMode, setRecipeViewMode] = useState<'table' | 'grid'>('table');
  const [recipeCat, setRecipeCat] = useState('all');
  const [recipeAccess, setRecipeAccess] = useState<'all' | 'free' | 'premium'>('all');
  const [localSearch, setLocalSearch] = useState('');

  // Tips CRUD state
  const [tipScope, setTipScope] = useState<'all' | 'free' | 'premium'>('all');
  const [editingTip, setEditingTip] = useState<TipDto | null>(null);
  const [tipModalOpen, setTipModalOpen] = useState(false);
  const [deletingTip, setDeletingTip] = useState<TipDto | null>(null);

  // Contests & Judging state
  const [contestStatusFilter, setContestStatusFilter] = useState('all');
  const [activeContestId, setActiveContestId] = useState<number | null>(null);
  const [selectedEntryId, setSelectedEntryId] = useState<number | null>(null);
  const [editingContest, setEditingContest] = useState<ContestAdminDto | null>(null);
  const [contestModalOpen, setContestModalOpen] = useState(false);
  const [deletingContest, setDeletingContest] = useState<ContestAdminDto | null>(null);
  const [busy, setBusy] = useState(false);

  // Judging criteria state
  const [taste, setTaste] = useState(9);
  const [creativity, setCreativity] = useState(9);
  const [presentation, setPresentation] = useState(9);
  const [judgeNotes, setJudgeNotes] = useState('');
  const [headlineEn, setHeadlineEn] = useState('');
  const [notesEn, setNotesEn] = useState('');
  const [headlineVi, setHeadlineVi] = useState('');
  const [notesVi, setNotesVi] = useState('');

  const categories = categoriesQuery.data ?? [];
  const recipes = recipesQuery.data?.items ?? [];
  const tips = tipsQuery.data?.items ?? [];
  const latestWinner = announcementsQuery.data?.items?.[0] ?? null;
  const contests = contestsQuery.data ?? [];

  const activeContest = contests.find((c) => c.id === activeContestId) ?? null;

  const entriesQuery = useQuery({
    queryKey: ['admin-contest-entries', activeContestId],
    queryFn: () => contestAdminApi.getEntries(activeContestId!),
    enabled: isAdmin && activeContestId != null,
  });

  const entries = entriesQuery.data ?? [];
  const selectedEntry: ContestEntryReviewDto | null =
    entries.find((e) => e.id === selectedEntryId) ?? entries[0] ?? null;

  useEffect(() => {
    if (!selectedEntry || !activeContest) return;
    setTaste(selectedEntry.tasteScore ?? 8);
    setCreativity(selectedEntry.creativityScore ?? 8);
    setPresentation(selectedEntry.presentationScore ?? 8);
    const existing = selectedEntry.chefJudgeNotes ?? '';
    setJudgeNotes(existing);
    setHeadlineEn(`${selectedEntry.participantName} Wins ${activeContest.title}`);
    setNotesEn(
      existing ||
        'Outstanding flavor balance, original technique, and five-star presentation. Well-deserved first place.',
    );
    setHeadlineVi(`${selectedEntry.participantName} Giành Giải Nhất ${activeContest.title}`);
    setNotesVi(
      'Hương vị cân bằng xuất sắc, kỹ thuật sáng tạo và trình bày tinh tế chuẩn khách sạn 5 sao. Chiến thắng hoàn toàn xứng đáng.',
    );
  }, [selectedEntry?.id, activeContest?.id]);

  const effectiveSearch = localSearch.trim().toLowerCase();

  const filteredRecipes = recipes.filter((r) => {
    if (recipeCat !== 'all' && r.categorySlug !== recipeCat) return false;
    if (recipeAccess === 'free' && !r.isFree) return false;
    if (recipeAccess === 'premium' && r.isFree) return false;
    if (effectiveSearch && !`${r.title} ${r.categoryName} ${r.authorName}`.toLowerCase().includes(effectiveSearch)) {
      return false;
    }
    return true;
  });

  const filteredTips = tips.filter((t) => {
    if (tipScope === 'free' && !t.isFree) return false;
    if (tipScope === 'premium' && t.isFree) return false;
    if (effectiveSearch && !`${t.title} ${t.summary} ${t.authorName}`.toLowerCase().includes(effectiveSearch)) {
      return false;
    }
    return true;
  });

  const filteredContests = contests.filter((c) => {
    if (contestStatusFilter !== 'all' && c.status.toLowerCase() !== contestStatusFilter.toLowerCase()) return false;
    if (effectiveSearch && !`${c.title} ${c.description}`.toLowerCase().includes(effectiveSearch)) return false;
    return true;
  });

  const freeRecipesCount = recipes.filter((r) => r.isFree).length;
  const premiumRecipesCount = recipes.length - freeRecipesCount;
  const totalEntriesCount = contests.reduce((acc, c) => acc + c.totalEntries, 0);
  const scoredEntriesCount = contests.reduce((acc, c) => acc + c.scoredEntries, 0);
  const maxCatCount = Math.max(1, ...categories.map((c) => c.recipeCount));

  // Handlers
  const handleEditTip = async (tip: TipDto) => {
    try {
      const full = await tipsApi.getTip(tip.id);
      setEditingTip(full);
      setTipModalOpen(true);
    } catch (err) {
      showToast(extractApiError(err), true);
    }
  };

  const handleDeleteTip = async () => {
    if (!deletingTip) return;
    setBusy(true);
    try {
      await tipsApi.deleteTip(deletingTip.id);
      setDeletingTip(null);
      showToast(isVi ? 'Đã xóa mẹo bếp.' : 'Cooking tip deleted.');
      await queryClient.invalidateQueries({ queryKey: ['admin-tips'] });
      await queryClient.invalidateQueries({ queryKey: ['tips'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  const handleTransitionContest = async (contest: ContestAdminDto, nextStatus: string) => {
    if (!window.confirm(`${contest.title}\n\n${contest.status.toUpperCase()} -> ${nextStatus.toUpperCase()}`)) return;
    setBusy(true);
    try {
      await contestAdminApi.transitionStatus(contest.id, nextStatus);
      showToast(`Contest moved to ${nextStatus}.`);
      await queryClient.invalidateQueries({ queryKey: ['admin-contests'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  const handleDeleteContest = async () => {
    if (!deletingContest) return;
    setBusy(true);
    try {
      await contestAdminApi.deleteContest(deletingContest.id);
      setDeletingContest(null);
      showToast(isVi ? 'Đã xóa cuộc thi.' : 'Contest deleted.');
      await queryClient.invalidateQueries({ queryKey: ['admin-contests'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  const handleSaveScore = async () => {
    if (!activeContest || !selectedEntry) return;
    setBusy(true);
    try {
      await contestAdminApi.judgeEntry(activeContest.id, selectedEntry.id, {
        tasteScore: taste,
        creativityScore: creativity,
        presentationScore: presentation,
        chefJudgeNotes: judgeNotes.trim() || null,
      });
      showToast(`Score saved (${taste + creativity + presentation}/30).`);
      await queryClient.invalidateQueries({ queryKey: ['admin-contest-entries', activeContest.id] });
      await queryClient.invalidateQueries({ queryKey: ['admin-contests'] });
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  const handlePublishWinner = async () => {
    if (!activeContest || !selectedEntry) return;
    if (!headlineEn.trim() || !notesEn.trim()) {
      showToast('Headline (EN) and Chef Commentary (EN) are required.', true);
      return;
    }
    setBusy(true);
    try {
      await contestAdminApi.judgeEntry(activeContest.id, selectedEntry.id, {
        tasteScore: taste,
        creativityScore: creativity,
        presentationScore: presentation,
        chefJudgeNotes: judgeNotes.trim() || notesEn.trim(),
      });
      const published = await contestAdminApi.announceWinner(activeContest.id, {
        winnerEntryId: selectedEntry.id,
        headlineEn: headlineEn.trim(),
        chefNotesEn: notesEn.trim(),
        headlineVi: headlineVi.trim() || null,
        chefNotesVi: notesVi.trim() || null,
      });
      publishLiveWinner(published);
      showToast(
        isVi
          ? 'Đã công bố quán quân và đồng bộ tức thì lên trang Vinh danh!'
          : 'Winner published & synced live to Announcements!',
      );
      navigate('/announcements');
    } catch (err) {
      showToast(extractApiError(err), true);
    } finally {
      setBusy(false);
    }
  };

  const canJudge = activeContest?.status === 'Reviewing' || activeContest?.status === 'Open';
  const totalScore = taste + creativity + presentation;

  const adminBanner = !isAdmin ? (
    <div
      className="adm-accent-box"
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
        <Shield size={17} style={{ color: 'var(--adm-gold)', flexShrink: 0 }} />
        <span>
          {isVi
            ? 'Bạn đang xem trước giao diện Admin ở chế độ Khách/Thành viên. Chuyển sang Admin (Chef James) để mở đầy đủ dữ liệu Cuộc thi & Chấm giải.'
            : 'Previewing Admin templates as Guest/Member. Switch to Admin (Chef James) to unlock full Contest Management & Judging.'}
        </span>
      </div>
      <button type="button" className="adm-btn adm-btn-primary adm-btn-sm" onClick={switchToAdmin}>
        <Shield size={14} />
        {isVi ? 'Chuyển sang Admin (Chef James)' : 'Switch to Admin (Chef James)'}
      </button>
    </div>
  ) : null;

  return (
    <div className="adm-content">
      {adminBanner}

      {/* =====================================================================
          SECTION 1: OVERVIEW DASHBOARD (TAILORED PER TEMPLATE)
         ===================================================================== */}
      {section === 'overview' && (
        <>
          <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 14 }}>
            <div>
              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-primary)', letterSpacing: '0.07em' }}>
                CHEF JAMES ADMIN · STUDIO OVERVIEW
              </div>
              <h1 className="adm-heading" style={{ fontSize: 32, marginTop: 4 }}>
                {isVi ? 'Tổng Quan Quản Trị Công Thức & Cuộc Thi' : 'Chef Studio Overview'}
              </h1>
            </div>
            <div style={{ display: 'flex', gap: 10 }}>
              <button type="button" className="adm-btn adm-btn-outline adm-btn-sm" onClick={onOpenCreateTip}>
                <Lightbulb size={14} />
                {isVi ? '+ Mẹo bếp mới' : '+ New Tip'}
              </button>
              <button type="button" className="adm-btn adm-btn-primary adm-btn-sm" onClick={onOpenCreateContest}>
                <Plus size={14} />
                {isVi ? 'Tạo cuộc thi' : 'New Contest'}
              </button>
            </div>
          </div>

          {/* 4 KPI Cards */}
          <div className="adm-kpi-grid">
            {[
              {
                label: isVi ? 'CÔNG THỨC ĐÃ XUẤT BẢN' : 'PUBLISHED RECIPES',
                value: String(recipesQuery.data?.totalCount ?? recipes.length),
                sub: `${freeRecipesCount} Free · ${premiumRecipesCount} Members-Only`,
                icon: <BookOpen size={18} />,
                tone: 'primary',
                onClick: () => onSelectSection('recipes'),
              },
              {
                label: isVi ? 'MẸO NẤU ĂN (CRUD)' : 'CULINARY TIPS',
                value: String(tipsQuery.data?.totalCount ?? tips.length),
                sub: isVi ? 'Hỗ trợ song ngữ EN / VI' : 'Bilingual EN / VI kitchen notes',
                icon: <Lightbulb size={18} />,
                tone: 'secondary',
                onClick: () => onSelectSection('tips'),
              },
              {
                label: isVi ? 'CUỘC THI ẨM THỰC' : 'STUDIO CONTESTS',
                value: isAdmin ? String(contests.length) : 'Admin',
                sub: isAdmin
                  ? `${contests.filter((c) => c.status === 'Reviewing' || c.status === 'Open').length} active · ${contests.filter((c) => c.status === 'Announced').length} announced`
                  : isVi
                    ? 'Bật Admin để xem'
                    : 'Switch to Admin',
                icon: <Gavel size={18} />,
                tone: 'gold',
                onClick: () => onSelectSection('contests'),
              },
              {
                label: isVi ? 'TIẾN ĐỘ CHẤM BÀI' : 'ENTRIES SCORED',
                value: isAdmin ? `${scoredEntriesCount}/${totalEntriesCount}` : '—',
                sub: latestWinner
                  ? `${isVi ? 'Quán quân:' : 'Latest:'} ${latestWinner.winnerDisplayName}`
                  : isVi
                    ? 'Chưa công bố'
                    : 'No winner yet',
                icon: <Trophy size={18} />,
                tone: 'primary',
                onClick: () => onSelectSection('contests'),
              },
            ].map((kpi) => (
              <button
                key={kpi.label}
                type="button"
                onClick={kpi.onClick}
                className="adm-card"
                style={{
                  padding: '20px 20px',
                  textAlign: 'left',
                  cursor: 'pointer',
                  display: 'flex',
                  flexDirection: 'column',
                  gap: 8,
                }}
              >
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span className="jt-mono" style={{ fontSize: 10.5, color: 'var(--adm-fg-subtle)' }}>
                    {kpi.label}
                  </span>
                  <span
                    style={{
                      width: 34,
                      height: 34,
                      borderRadius: 8,
                      background:
                        kpi.tone === 'secondary'
                          ? 'var(--adm-secondary-tint)'
                          : kpi.tone === 'gold'
                            ? 'var(--adm-gold-tint)'
                            : 'var(--adm-primary-tint)',
                      color:
                        kpi.tone === 'secondary'
                          ? 'var(--adm-secondary)'
                          : kpi.tone === 'gold'
                            ? 'var(--adm-gold)'
                            : 'var(--adm-primary)',
                      display: 'inline-flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                    }}
                  >
                    {kpi.icon}
                  </span>
                </div>
                <div className="adm-heading" style={{ fontSize: 32, fontWeight: 700, color: 'var(--adm-primary)' }}>
                  {kpi.value}
                </div>
                <div style={{ fontSize: 12.5, color: 'var(--adm-fg-muted)' }}>{kpi.sub}</div>
              </button>
            ))}
          </div>

          {/* Asymmetric 2-Column Analytical & Operations Row */}
          <div className="adm-bento-grid">
            {/* Left: Category Distribution + Recent Dishes */}
            <div className="adm-card" style={{ padding: 22, display: 'flex', flexDirection: 'column', gap: 16 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <div>
                  <h2 className="adm-heading" style={{ fontSize: 20 }}>
                    {isVi ? 'Phân Bổ Kho Công Thức Theo Chuyên Mục' : 'Recipe Archive by Category'}
                  </h2>
                  <div style={{ fontSize: 12.5, color: 'var(--adm-fg-muted)', marginTop: 2 }}>
                    {isVi ? 'Dữ liệu trực tiếp từ GET /api/v1/categories' : 'Live data from GET /api/v1/categories'}
                  </div>
                </div>
                <button type="button" className="adm-btn adm-btn-outline adm-btn-sm" onClick={() => onSelectSection('recipes')}>
                  {isVi ? 'Mở kho công thức' : 'Manage Recipes'}
                </button>
              </div>

              <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
                {categories.map((cat) => {
                  const pct = Math.round((cat.recipeCount / maxCatCount) * 100);
                  return (
                    <div key={cat.id} style={{ display: 'flex', flexDirection: 'column', gap: 5 }}>
                      <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 13 }}>
                        <span style={{ fontWeight: 600 }}>{cat.name}</span>
                        <span className="jt-mono" style={{ color: 'var(--adm-fg-muted)', fontSize: 12 }}>
                          {cat.recipeCount} {isVi ? 'công thức' : 'formulas'}
                        </span>
                      </div>
                      <div
                        style={{
                          height: 7,
                          borderRadius: 999,
                          background: 'var(--adm-surface-alt)',
                          overflow: 'hidden',
                        }}
                      >
                        <div
                          style={{
                            width: `${pct}%`,
                            height: '100%',
                            borderRadius: 999,
                            background: 'var(--adm-primary)',
                          }}
                        />
                      </div>
                    </div>
                  );
                })}
              </div>

              {/* Quick Dish Strip */}
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, minmax(0, 1fr))', gap: 10, paddingTop: 6 }}>
                {recipes.slice(0, 3).map((r) => (
                  <Link
                    key={r.id}
                    to={`/recipes/${r.slug}`}
                    className="adm-subbox"
                    style={{ overflow: 'hidden', display: 'flex', flexDirection: 'column' }}
                  >
                    <EditorialImage src={r.imageUrl} alt={r.title} style={{ width: '100%', height: 92 }} />
                    <div style={{ padding: '8px 10px' }}>
                      <div className="jt-mono" style={{ fontSize: 9.5, color: 'var(--adm-fg-subtle)' }}>
                        {r.isFree ? 'FREE' : 'MEMBERS ONLY'}
                      </div>
                      <div
                        style={{
                          fontSize: 12.5,
                          fontWeight: 600,
                          marginTop: 2,
                          whiteSpace: 'nowrap',
                          overflow: 'hidden',
                          textOverflow: 'ellipsis',
                        }}
                      >
                        {r.title}
                      </div>
                    </div>
                  </Link>
                ))}
              </div>
            </div>

            {/* Right: Active Contests Judging Queue + Latest Winner */}
            <div style={{ display: 'flex', flexDirection: 'column', gap: 18 }}>
              <div className="adm-card" style={{ padding: 22, display: 'flex', flexDirection: 'column', gap: 12 }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <h2 className="adm-heading" style={{ fontSize: 20 }}>
                    {isVi ? 'Hàng Đợi Chấm Giải' : 'Judging Queue'}
                  </h2>
                  <button type="button" className="adm-btn adm-btn-outline adm-btn-sm" onClick={() => onSelectSection('contests')}>
                    {isVi ? 'Tất cả' : 'View All'}
                  </button>
                </div>

                {!isAdmin ? (
                  <div style={{ fontSize: 13, color: 'var(--adm-fg-muted)' }}>
                    {isVi
                      ? 'Chuyển sang tài khoản Admin để xem danh sách cuộc thi và chấm điểm bài dự thi.'
                      : 'Switch to Admin to inspect contests and score entries.'}
                  </div>
                ) : contests.length === 0 ? (
                  <div style={{ fontSize: 13, color: 'var(--adm-fg-muted)' }}>No contests yet.</div>
                ) : (
                  contests.slice(0, 3).map((c) => {
                    const pct = c.totalEntries > 0 ? Math.round((c.scoredEntries / c.totalEntries) * 100) : 0;
                    return (
                      <div key={c.id} className="adm-subbox" style={{ padding: '12px 14px', display: 'flex', flexDirection: 'column', gap: 8 }}>
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 8 }}>
                          <span className={statusChipClass(c.status)}>{c.status}</span>
                          <span className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-primary)' }}>
                            {c.scoredEntries}/{c.totalEntries} scored
                          </span>
                        </div>
                        <div style={{ fontWeight: 600, fontSize: 14 }}>{c.title}</div>
                        <div style={{ height: 6, borderRadius: 999, background: 'var(--adm-border)', overflow: 'hidden' }}>
                          <div style={{ width: `${pct}%`, height: '100%', background: 'var(--adm-secondary)' }} />
                        </div>
                        <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
                          <button
                            type="button"
                            className="adm-btn adm-btn-primary adm-btn-sm"
                            onClick={() => {
                              setActiveContestId(c.id);
                              setSelectedEntryId(null);
                              onSelectSection('contests');
                            }}
                          >
                            <Gavel size={12} />
                            {isVi ? 'Chấm bài' : 'Judge Entries'}
                          </button>
                        </div>
                      </div>
                    );
                  })
                )}
              </div>

              {latestWinner && (
                <div className="adm-accent-box" style={{ padding: 18, display: 'flex', gap: 14, alignItems: 'center' }}>
                  <EditorialImage
                    src={latestWinner.winningDishImageUrl}
                    alt={latestWinner.winningDishTitle}
                    style={{ width: 84, height: 84, borderRadius: 10, flexShrink: 0 }}
                  />
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <span className="adm-chip adm-chip-gold">
                      <Trophy size={10} />
                      LATEST WINNER
                    </span>
                    <div className="adm-heading" style={{ fontSize: 16, marginTop: 5 }}>
                      {latestWinner.winningDishTitle}
                    </div>
                    <div style={{ fontSize: 12.5, color: 'var(--adm-fg-muted)', marginTop: 2 }}>
                      {latestWinner.winnerDisplayName} · {latestWinner.contestTitle}
                    </div>
                  </div>
                </div>
              )}
            </div>
          </div>
        </>
      )}

      {/* =====================================================================
          SECTION 2: RECIPES MANAGER (TABLE & VISUAL GRID VIEWS)
         ===================================================================== */}
      {section === 'recipes' && (
        <>
          <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 12 }}>
            <div>
              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-primary)' }}>
                RECIPE LIBRARY CMS · {filteredRecipes.length} ITEMS
              </div>
              <h1 className="adm-heading" style={{ fontSize: 30, marginTop: 4 }}>
                {isVi ? 'Quản Lý Kho Công Thức Nấu Ăn' : 'Recipes Library Management'}
              </h1>
            </div>
            <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
              <button
                type="button"
                className={`adm-btn adm-btn-sm ${recipeViewMode === 'table' ? 'adm-btn-primary' : 'adm-btn-outline'}`}
                onClick={() => setRecipeViewMode('table')}
              >
                <List size={14} />
                Table
              </button>
              <button
                type="button"
                className={`adm-btn adm-btn-sm ${recipeViewMode === 'grid' ? 'adm-btn-primary' : 'adm-btn-outline'}`}
                onClick={() => setRecipeViewMode('grid')}
              >
                <LayoutGrid size={14} />
                Grid
              </button>
            </div>
          </div>

          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, alignItems: 'center' }}>
            <div style={{ position: 'relative', width: 280, maxWidth: '100%' }}>
              <Search
                size={15}
                style={{ position: 'absolute', left: 11, top: '50%', transform: 'translateY(-50%)', color: 'var(--adm-fg-subtle)' }}
              />
              <input
                className="adm-input"
                style={{ paddingLeft: 34 }}
                value={localSearch}
                onChange={(e) => setLocalSearch(e.target.value)}
                placeholder={isVi ? 'Lọc nhanh theo tên món...' : 'Filter dishes...'}
              />
            </div>

            {(['all', 'free', 'premium'] as const).map((a) => (
              <button
                key={a}
                type="button"
                className={`adm-btn adm-btn-sm ${recipeAccess === a ? 'adm-btn-primary' : 'adm-btn-outline'}`}
                onClick={() => setRecipeAccess(a)}
              >
                {a === 'all' ? (isVi ? 'Tất cả' : 'All') : a === 'free' ? 'FREE' : 'MEMBERS ONLY'}
              </button>
            ))}

            <select
              className="adm-input"
              style={{ width: 190 }}
              value={recipeCat}
              onChange={(e) => setRecipeCat(e.target.value)}
            >
              <option value="all">{isVi ? 'Tất cả chuyên mục' : 'All Categories'}</option>
              {categories.map((c) => (
                <option key={c.id} value={c.slug}>
                  {c.name} ({c.recipeCount})
                </option>
              ))}
            </select>
          </div>

          {recipeViewMode === 'table' ? (
            <div className="adm-card" style={{ overflowX: 'auto' }}>
              <table className="adm-table">
                <thead>
                  <tr>
                    <th>{isVi ? 'Món ăn' : 'Recipe'}</th>
                    <th>{isVi ? 'Chuyên mục' : 'Category'}</th>
                    <th>{isVi ? 'Quyền truy cập' : 'Access'}</th>
                    <th>{isVi ? 'Thông số' : 'Metrics'}</th>
                    <th>{isVi ? 'Lượt xem' : 'Views'}</th>
                    <th style={{ textAlign: 'right' }}>{isVi ? 'Thao tác' : 'Action'}</th>
                  </tr>
                </thead>
                <tbody>
                  {filteredRecipes.map((r) => (
                    <tr key={r.id}>
                      <td>
                        <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                          <EditorialImage src={r.imageUrl} alt={r.title} style={{ width: 52, height: 42, borderRadius: 8, flexShrink: 0 }} />
                          <div>
                            <div style={{ fontWeight: 600 }}>{r.title}</div>
                            <div style={{ fontSize: 12, color: 'var(--adm-fg-subtle)' }}>By {r.authorName}</div>
                          </div>
                        </div>
                      </td>
                      <td>
                        <span className="adm-chip adm-chip-neutral">{r.categoryName}</span>
                      </td>
                      <td>
                        <span className={`adm-chip ${r.isFree ? 'adm-chip-secondary' : 'adm-chip-gold'}`}>
                          {!r.isFree && <Lock size={10} />}
                          {r.isFree ? 'FREE' : 'MEMBERS ONLY'}
                        </span>
                      </td>
                      <td className="jt-mono" style={{ fontSize: 12, color: 'var(--adm-fg-muted)' }}>
                        {r.estimatedMinutes}m · {r.ingredientCount} ing · {r.stepCount} steps
                      </td>
                      <td className="jt-mono" style={{ fontSize: 12.5 }}>
                        {r.viewCount}
                      </td>
                      <td style={{ textAlign: 'right' }}>
                        <Link to={`/recipes/${r.slug}`} className="adm-btn adm-btn-outline adm-btn-sm">
                          <ExternalLink size={12} />
                          {isVi ? 'Xem chi tiết' : 'Inspect'}
                        </Link>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <div className="adm-recipe-cards">
              {filteredRecipes.map((r) => (
                <div key={r.id} className="adm-card" style={{ display: 'flex', flexDirection: 'column' }}>
                  <div style={{ position: 'relative', height: 170 }}>
                    <EditorialImage src={r.imageUrl} alt={r.title} style={{ width: '100%', height: '100%' }} />
                    <div style={{ position: 'absolute', top: 10, left: 10 }}>
                      <span className={`adm-chip ${r.isFree ? 'adm-chip-secondary' : 'adm-chip-gold'}`}>
                        {r.isFree ? 'FREE' : 'MEMBERS ONLY'}
                      </span>
                    </div>
                  </div>
                  <div style={{ padding: 16, display: 'flex', flexDirection: 'column', gap: 8, flex: 1 }}>
                    <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--adm-fg-subtle)' }}>
                      {r.categoryName.toUpperCase()} · {r.estimatedMinutes} MIN · {r.baseServings} SERV
                    </div>
                    <h3 className="adm-heading" style={{ fontSize: 17 }}>
                      {r.title}
                    </h3>
                    <div style={{ marginTop: 'auto', paddingTop: 10, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <span className="jt-mono" style={{ fontSize: 11.5, color: 'var(--adm-fg-muted)' }}>
                        {r.ingredientCount} ing · {r.stepCount} steps
                      </span>
                      <Link to={`/recipes/${r.slug}`} className="adm-btn adm-btn-outline adm-btn-sm">
                        {isVi ? 'Mở bài' : 'Open'}
                      </Link>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </>
      )}

      {/* =====================================================================
          SECTION 3: COOKING TIPS CRUD MANAGER
         ===================================================================== */}
      {section === 'tips' && (
        <>
          <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 12 }}>
            <div>
              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-primary)' }}>
                BILINGUAL COOKING TIPS CRUD · {filteredTips.length} TIPS
              </div>
              <h1 className="adm-heading" style={{ fontSize: 30, marginTop: 4 }}>
                {isVi ? 'Quản Lý Mẹo Nấu Ăn' : 'Cooking Tips Management'}
              </h1>
            </div>
            <button
              type="button"
              className="adm-btn adm-btn-primary"
              onClick={() => {
                setEditingTip(null);
                setTipModalOpen(true);
              }}
            >
              <Plus size={15} />
              {isVi ? 'Đăng mẹo mới' : 'Post New Tip'}
            </button>
          </div>

          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
            {(['all', 'free', 'premium'] as const).map((sc) => (
              <button
                key={sc}
                type="button"
                className={`adm-btn adm-btn-sm ${tipScope === sc ? 'adm-btn-primary' : 'adm-btn-outline'}`}
                onClick={() => setTipScope(sc)}
              >
                {sc === 'all' ? (isVi ? 'Tất cả' : 'All') : sc === 'free' ? 'FREE' : 'MEMBERS ONLY'}
              </button>
            ))}
          </div>

          <div className="adm-card" style={{ overflowX: 'auto' }}>
            <table className="adm-table">
              <thead>
                <tr>
                  <th>{isVi ? 'Tiêu đề mẹo bếp' : 'Cooking Tip'}</th>
                  <th>{isVi ? 'Tác giả' : 'Author'}</th>
                  <th>{isVi ? 'Phân loại' : 'Access'}</th>
                  <th>{isVi ? 'Thời gian đọc' : 'Read'}</th>
                  <th style={{ textAlign: 'right' }}>{isVi ? 'Thao tác CRUD' : 'Actions'}</th>
                </tr>
              </thead>
              <tbody>
                {filteredTips.map((tip) => (
                  <tr key={tip.id}>
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                        <EditorialImage src={tip.imageUrl} alt={tip.title} style={{ width: 48, height: 42, borderRadius: 8, flexShrink: 0 }} />
                        <div>
                          <div style={{ fontWeight: 600 }}>{tip.title}</div>
                          <div style={{ fontSize: 12, color: 'var(--adm-fg-muted)', maxWidth: 420 }}>{tip.summary}</div>
                        </div>
                      </div>
                    </td>
                    <td style={{ fontSize: 13 }}>{tip.authorName}</td>
                    <td>
                      <span className={`adm-chip ${tip.isFree ? 'adm-chip-secondary' : 'adm-chip-gold'}`}>
                        {tip.isFree ? 'FREE' : 'MEMBERS ONLY'}
                      </span>
                    </td>
                    <td className="jt-mono" style={{ fontSize: 12 }}>
                      {tip.readTimeMinutes}m
                    </td>
                    <td style={{ textAlign: 'right' }}>
                      <div style={{ display: 'inline-flex', gap: 6 }}>
                        {tip.canEdit && (
                          <button type="button" className="adm-btn adm-btn-outline adm-btn-sm" onClick={() => void handleEditTip(tip)}>
                            <Edit3 size={13} />
                            {isVi ? 'Sửa' : 'Edit'}
                          </button>
                        )}
                        {tip.canDelete && (
                          <button type="button" className="adm-btn adm-btn-danger adm-btn-sm" onClick={() => setDeletingTip(tip)}>
                            <Trash2 size={13} />
                          </button>
                        )}
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </>
      )}

      {/* =====================================================================
          SECTION 4: CONTESTS STATE MACHINE & SPLIT-SCREEN JUDGING PANEL (W14)
         ===================================================================== */}
      {section === 'contests' && (
        <>
          {!isAdmin ? (
            <div className="adm-card" style={{ padding: 40, textAlign: 'center', display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 12 }}>
              <Shield size={32} style={{ color: 'var(--adm-gold)' }} />
              <h2 className="adm-heading" style={{ fontSize: 24 }}>
                {isVi ? 'Cần quyền Admin (Chef James)' : 'Chef James Admin Access Required'}
              </h2>
              <p style={{ margin: 0, maxWidth: 480, color: 'var(--adm-fg-muted)', fontSize: 14 }}>
                {isVi
                  ? 'Hãy chuyển sang tài khoản Admin (Chef James) để tạo/sửa cuộc thi, chuyển State Machine, chấm điểm 3 tiêu chí và công bố quán quân.'
                  : 'Switch to Chef James (Admin) to manage contests, transition states, score entries, and publish official winners.'}
              </p>
              <button type="button" className="adm-btn adm-btn-primary" onClick={switchToAdmin}>
                <Shield size={15} />
                {isVi ? 'Chuyển sang Admin (Chef James)' : 'Switch to Admin (Chef James)'}
              </button>
            </div>
          ) : !activeContest ? (
            <>
              <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-end', gap: 12 }}>
                <div>
                  <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-primary)' }}>
                    CONTEST LIFECYCLE · STATE MACHINE &amp; JUDGING
                  </div>
                  <h1 className="adm-heading" style={{ fontSize: 30, marginTop: 4 }}>
                    {isVi ? 'Quản Lý Cuộc Thi & Chấm Giải' : 'Contests & Judging Panel'}
                  </h1>
                </div>
                <button
                  type="button"
                  className="adm-btn adm-btn-primary"
                  onClick={() => {
                    setEditingContest(null);
                    setContestModalOpen(true);
                  }}
                >
                  <Plus size={15} />
                  {isVi ? 'Tạo cuộc thi' : 'New Contest'}
                </button>
              </div>

              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                {['all', 'Reviewing', 'Open', 'Upcoming', 'Announced'].map((st) => (
                  <button
                    key={st}
                    type="button"
                    className={`adm-btn adm-btn-sm ${contestStatusFilter === st ? 'adm-btn-primary' : 'adm-btn-outline'}`}
                    onClick={() => setContestStatusFilter(st)}
                  >
                    {st === 'all' ? (isVi ? 'Tất cả' : 'All') : st}
                  </button>
                ))}
              </div>

              <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
                {filteredContests.map((contest) => {
                  const isAnnounced = contest.status.toLowerCase() === 'announced';
                  return (
                    <div key={contest.id} className="adm-card" style={{ padding: 20, display: 'flex', flexDirection: 'column', gap: 12 }}>
                      <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'flex-start', gap: 12 }}>
                        <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
                          <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                            <span className={statusChipClass(contest.status)}>{contest.status}</span>
                            <span className="adm-chip adm-chip-neutral">{contest.entryType}</span>
                            {contest.isDeadlinePassed && !isAnnounced && (
                              <span className="adm-chip adm-chip-danger">
                                <Clock size={10} />
                                DEADLINE PASSED
                              </span>
                            )}
                          </div>
                          <h2 className="adm-heading" style={{ fontSize: 21 }}>
                            {contest.title}
                          </h2>
                          <p style={{ margin: 0, fontSize: 13.5, color: 'var(--adm-fg-muted)', maxWidth: 740 }}>
                            {contest.description}
                          </p>
                        </div>

                        <div style={{ display: 'flex', gap: 8 }}>
                          <button
                            type="button"
                            className="adm-btn adm-btn-primary adm-btn-sm"
                            onClick={() => {
                              setActiveContestId(contest.id);
                              setSelectedEntryId(null);
                            }}
                          >
                            <Gavel size={14} />
                            {isVi ? 'Chấm bài' : 'Judging Panel'} ({contest.totalEntries})
                          </button>
                          {!isAnnounced && (
                            <>
                              <button
                                type="button"
                                className="adm-btn adm-btn-outline adm-btn-sm"
                                onClick={() => {
                                  setEditingContest(contest);
                                  setContestModalOpen(true);
                                }}
                              >
                                <Edit3 size={14} />
                              </button>
                              <button
                                type="button"
                                className="adm-btn adm-btn-danger adm-btn-sm"
                                onClick={() => setDeletingContest(contest)}
                              >
                                <Trash2 size={14} />
                              </button>
                            </>
                          )}
                        </div>
                      </div>

                      <div
                        className="adm-subbox"
                        style={{
                          padding: '10px 14px',
                          display: 'flex',
                          flexWrap: 'wrap',
                          justifyContent: 'space-between',
                          gap: 8,
                          fontSize: 12,
                        }}
                      >
                        <span className="jt-mono" style={{ color: 'var(--adm-fg-muted)' }}>
                          WINDOW: {fmtDateTime(contest.submissionStartAt, lang)} → {fmtDateTime(contest.submissionEndAt, lang)}
                        </span>
                        <span className="jt-mono" style={{ color: 'var(--adm-primary)', fontWeight: 700 }}>
                          {contest.totalEntries} entries · {contest.scoredEntries}/{contest.totalEntries} scored
                        </span>
                      </div>

                      {isAnnounced && contest.winnerName && (
                        <div className="adm-accent-box" style={{ padding: '10px 14px', display: 'flex', alignItems: 'center', gap: 8, fontSize: 13, fontWeight: 600 }}>
                          <Trophy size={15} style={{ color: 'var(--adm-gold)' }} />
                          Winner: {contest.winnerName} — {contest.winnerDishTitle}
                        </div>
                      )}

                      {contest.allowedNextStatuses.length > 0 && (
                        <div style={{ display: 'flex', flexWrap: 'wrap', alignItems: 'center', gap: 8 }}>
                          <span className="jt-mono" style={{ fontSize: 10.5, color: 'var(--adm-fg-subtle)' }}>
                            STATE MACHINE:
                          </span>
                          {contest.allowedNextStatuses.map((next) => (
                            <button
                              key={next}
                              type="button"
                              disabled={busy}
                              className={`adm-btn adm-btn-sm ${next.toLowerCase() === 'cancelled' ? 'adm-btn-danger' : 'adm-btn-outline'}`}
                              onClick={() => void handleTransitionContest(contest, next)}
                            >
                              <ArrowRight size={12} />
                              {next}
                            </button>
                          ))}
                        </div>
                      )}
                    </div>
                  );
                })}
              </div>
            </>
          ) : (
            /* Split-Screen Judging Cockpit */
            <>
              <div style={{ display: 'flex', flexWrap: 'wrap', justifyContent: 'space-between', alignItems: 'center', gap: 12 }}>
                <div>
                  <button
                    type="button"
                    className="adm-btn adm-btn-outline adm-btn-sm"
                    style={{ marginBottom: 8 }}
                    onClick={() => setActiveContestId(null)}
                  >
                    <ArrowLeft size={14} />
                    {isVi ? 'Quay lại danh sách cuộc thi' : 'Back to Contests'}
                  </button>
                  <h1 className="adm-heading" style={{ fontSize: 27 }}>
                    {activeContest.title}
                  </h1>
                  <div style={{ fontSize: 13, color: 'var(--adm-fg-muted)', marginTop: 2 }}>
                    {entries.length} entries submitted · Guest &amp; Member side-by-side judging
                  </div>
                </div>
                <span className={statusChipClass(activeContest.status)}>{activeContest.status}</span>
              </div>

              <div className="adm-judging-grid">
                <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
                  {entries.map((entry) => {
                    const selected = selectedEntry?.id === entry.id;
                    return (
                      <button
                        key={entry.id}
                        type="button"
                        onClick={() => setSelectedEntryId(entry.id)}
                        className={selected || entry.isWinner ? 'adm-accent-box' : 'adm-card'}
                        style={{ padding: '14px 16px', textAlign: 'left', cursor: 'pointer' }}
                      >
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                          <span className="jt-mono" style={{ fontSize: 10.5, color: 'var(--adm-fg-subtle)' }}>
                            {entry.isGuest ? 'GUEST ENTRANT' : 'SITE MEMBER'}
                          </span>
                          <span className="jt-mono" style={{ fontSize: 12, fontWeight: 700, color: 'var(--adm-primary)' }}>
                            {entry.totalScore != null ? `${entry.totalScore} / 30` : 'UNSCORED'}
                          </span>
                        </div>
                        <div className="adm-heading" style={{ fontSize: 16, margin: '6px 0 3px' }}>
                          {entry.title}
                        </div>
                        <div style={{ fontSize: 12, color: 'var(--adm-fg-muted)' }}>
                          {entry.participantName}
                          {entry.participantEmail ? ` · ${entry.participantEmail}` : ''}
                        </div>
                      </button>
                    );
                  })}
                </div>

                {selectedEntry && (
                  <div className="adm-card" style={{ padding: 24, display: 'flex', flexDirection: 'column', gap: 16 }}>
                    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 18, alignItems: 'flex-start' }}>
                      <EditorialImage
                        src={selectedEntry.imageUrl}
                        alt={selectedEntry.title}
                        style={{ width: 200, height: 142, borderRadius: 10, flexShrink: 0 }}
                      />
                      <div style={{ flex: 1, minWidth: 220 }}>
                        <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-gold)' }}>
                          ENTRY #{String(selectedEntry.id).padStart(4, '0')} · {selectedEntry.participantRoleLabel.toUpperCase()}
                        </div>
                        <h2 className="adm-heading" style={{ fontSize: 24, margin: '5px 0 6px' }}>
                          {selectedEntry.title}
                        </h2>
                        <div style={{ fontSize: 13, color: 'var(--adm-fg-muted)' }}>
                          {[selectedEntry.participantName, selectedEntry.participantEmail, selectedEntry.participantPhone]
                            .filter(Boolean)
                            .join(' · ')}
                        </div>
                      </div>
                    </div>

                    {(() => {
                      const ings = parseJsonList(selectedEntry.ingredientsJson);
                      const steps = parseJsonList(selectedEntry.stepsJson);
                      if (!ings.length && !steps.length && !selectedEntry.tipContent) return null;
                      return (
                        <div
                          className="adm-subbox"
                          style={{ padding: 14, display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))', gap: 14, fontSize: 13 }}
                        >
                          {ings.length > 0 && (
                            <div>
                              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-fg-subtle)', marginBottom: 6 }}>
                                INGREDIENTS
                              </div>
                              <ul style={{ margin: 0, paddingLeft: 18, color: 'var(--adm-fg-muted)' }}>
                                {ings.map((i, idx) => (
                                  <li key={idx}>{i}</li>
                                ))}
                              </ul>
                            </div>
                          )}
                          {steps.length > 0 && (
                            <div>
                              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-fg-subtle)', marginBottom: 6 }}>
                                PROCEDURE
                              </div>
                              <ol style={{ margin: 0, paddingLeft: 18, color: 'var(--adm-fg-muted)' }}>
                                {steps.map((st, idx) => (
                                  <li key={idx}>{st}</li>
                                ))}
                              </ol>
                            </div>
                          )}
                          {selectedEntry.tipContent && (
                            <div>
                              <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-fg-subtle)', marginBottom: 6 }}>
                                SUBMITTED TIP
                              </div>
                              <p style={{ margin: 0, color: 'var(--adm-fg-muted)' }}>{selectedEntry.tipContent}</p>
                            </div>
                          )}
                        </div>
                      );
                    })()}

                    <div className="adm-subbox jt-score-strip">
                      {(
                        [
                          ['Taste & Balance', taste, setTaste],
                          ['Creativity', creativity, setCreativity],
                          ['Presentation', presentation, setPresentation],
                        ] as const
                      ).map(([label, val, setter]) => (
                        <div key={label}>
                          <div style={{ fontSize: 12, color: 'var(--adm-fg-muted)', fontWeight: 600 }}>{label}</div>
                          <div className="jt-mono" style={{ fontSize: 19, fontWeight: 700, color: 'var(--adm-primary)', margin: '4px 0' }}>
                            {val} / 10
                          </div>
                          <input
                            type="range"
                            min={1}
                            max={10}
                            value={val}
                            disabled={!canJudge}
                            onChange={(e) => setter(Number(e.target.value))}
                            style={{ width: '100%', accentColor: 'var(--adm-primary)' }}
                          />
                        </div>
                      ))}
                      <div>
                        <div style={{ fontSize: 12, fontWeight: 700 }}>TOTAL SCORE</div>
                        <div className="jt-mono" style={{ fontSize: 23, fontWeight: 700, color: 'var(--adm-gold)', marginTop: 4 }}>
                          {totalScore} / 30
                        </div>
                      </div>
                    </div>

                    <div>
                      <div style={{ fontSize: 12, fontWeight: 600, color: 'var(--adm-fg-muted)', marginBottom: 6 }}>
                        Chef Judge Notes
                      </div>
                      <textarea
                        className="adm-textarea"
                        rows={2}
                        disabled={!canJudge}
                        value={judgeNotes}
                        onChange={(e) => {
                          setJudgeNotes(e.target.value);
                          if (e.target.value.trim()) setNotesEn(e.target.value);
                        }}
                      />
                      {canJudge && (
                        <div style={{ marginTop: 10 }}>
                          <button type="button" className="adm-btn adm-btn-outline adm-btn-sm" disabled={busy} onClick={() => void handleSaveScore()}>
                            {isVi ? `Lưu điểm chấm (${totalScore}/30)` : `Save Score (${totalScore}/30)`}
                          </button>
                        </div>
                      )}
                    </div>

                    {canJudge && activeContest.status.toLowerCase() !== 'announced' && (
                      <div className="adm-accent-box" style={{ padding: 18, display: 'flex', flexDirection: 'column', gap: 12 }}>
                        <div className="jt-mono" style={{ fontSize: 11, color: 'var(--adm-gold)', display: 'flex', alignItems: 'center', gap: 6 }}>
                          <Sparkles size={13} />
                          PUBLISH WINNER ANNOUNCEMENT (EN &amp; VI)
                        </div>
                        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
                          <input className="adm-input" value={headlineEn} onChange={(e) => setHeadlineEn(e.target.value)} placeholder="Headline (EN) *" />
                          <input className="adm-input" value={headlineVi} onChange={(e) => setHeadlineVi(e.target.value)} placeholder="Tiêu đề (VI)" />
                          <textarea className="adm-textarea" rows={2} value={notesEn} onChange={(e) => setNotesEn(e.target.value)} placeholder="Commentary (EN) *" />
                          <textarea className="adm-textarea" rows={2} value={notesVi} onChange={(e) => setNotesVi(e.target.value)} placeholder="Lời bình (VI)" />
                        </div>
                        <div>
                          <button type="button" className="adm-btn adm-btn-gold" disabled={busy} onClick={() => void handlePublishWinner()}>
                            <Trophy size={15} />
                            {isVi ? 'Chọn Quán Quân & Công Bố' : 'Select Winner & Publish Announcement'}
                          </button>
                        </div>
                      </div>
                    )}
                  </div>
                )}
              </div>
            </>
          )}
        </>
      )}

      {section === 'feedback' && <AdminFeedbackPanel />}

      {/* Modals */}
      <TipFormModal
        open={tipModalOpen}
        existingTip={editingTip}
        onClose={() => setTipModalOpen(false)}
        onSaved={() => {
          void queryClient.invalidateQueries({ queryKey: ['admin-tips'] });
          void queryClient.invalidateQueries({ queryKey: ['tips'] });
        }}
      />

      <ContestFormModal
        open={contestModalOpen}
        existing={editingContest}
        onClose={() => setContestModalOpen(false)}
        onSaved={() => void queryClient.invalidateQueries({ queryKey: ['admin-contests'] })}
      />

      <ConfirmDeleteModal
        open={Boolean(deletingTip)}
        title={isVi ? 'Xóa mẹo nấu ăn?' : 'Delete Cooking Tip?'}
        itemName={deletingTip?.title ?? ''}
        message={isVi ? 'Bài viết và bản dịch sẽ bị xóa vĩnh viễn.' : 'This tip and its translations will be permanently deleted.'}
        loading={busy}
        onCancel={() => setDeletingTip(null)}
        onConfirm={() => void handleDeleteTip()}
      />

      <ConfirmDeleteModal
        open={Boolean(deletingContest)}
        title={isVi ? 'Xóa cuộc thi?' : 'Delete Contest?'}
        itemName={deletingContest?.title ?? ''}
        message={isVi ? 'Toàn bộ bài dự thi liên quan sẽ bị xóa vĩnh viễn.' : 'All entries for this contest will be permanently deleted.'}
        loading={busy}
        onCancel={() => setDeletingContest(null)}
        onConfirm={() => void handleDeleteContest()}
      />
    </div>
  );
};
