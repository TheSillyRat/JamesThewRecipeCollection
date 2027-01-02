import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { BookOpen, Gavel, LayoutDashboard, Lightbulb, MessageSquare, Trophy, User } from 'lucide-react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { catalogApi, contestAdminApi, tipsApi } from '../../api/client';
import { useApp } from '../../contexts/AppContext';
import { TipFormModal } from '../../components/tips/TipFormModal';
import { ContestFormModal } from '../../components/contests/ContestFormModal';
import { AdminWorkspaceContent, type AdminSectionId } from './AdminPanels';

export const AdminPortalPage: React.FC<{ initialSection?: AdminSectionId }> = ({
  initialSection = 'overview',
}) => {
  const { lang, isAdmin, switchToAdmin } = useApp();
  const isVi = lang === 'vi';
  const queryClient = useQueryClient();

  const [section, setSection] = useState<AdminSectionId>(initialSection);
  const [quickTipOpen, setQuickTipOpen] = useState(false);
  const [quickContestOpen, setQuickContestOpen] = useState(false);

  useEffect(() => {
    setSection(initialSection);
  }, [initialSection]);

  const recipesSummary = useQuery({
    queryKey: ['admin-recipes', lang, isAdmin],
    queryFn: () => catalogApi.getRecipes({ page: 1, pageSize: 24 }),
  });
  const tipsSummary = useQuery({
    queryKey: ['admin-tips', lang, isAdmin],
    queryFn: () => tipsApi.getTips({ page: 1, pageSize: 24, scope: 'all' }),
  });
  const contestsSummary = useQuery({
    queryKey: ['admin-contests', lang, 'all'],
    queryFn: () => contestAdminApi.getContests('all'),
    enabled: isAdmin,
  });

  const navItems: Array<{ id: AdminSectionId; label: string; icon: React.ReactNode; badge?: number }> = [
    {
      id: 'overview',
      label: isVi ? 'Tổng quan' : 'Overview',
      icon: <LayoutDashboard size={17} />,
    },
    {
      id: 'recipes',
      label: isVi ? 'Công thức' : 'Recipes',
      icon: <BookOpen size={17} />,
      badge: recipesSummary.data?.totalCount,
    },
    {
      id: 'tips',
      label: isVi ? 'Mẹo nấu ăn' : 'Cooking Tips',
      icon: <Lightbulb size={17} />,
      badge: tipsSummary.data?.totalCount,
    },
    {
      id: 'contests',
      label: isVi ? 'Cuộc thi & Chấm giải' : 'Contests & Judging',
      icon: <Gavel size={17} />,
      badge: contestsSummary.data?.length,
    },
    {
      id: 'feedback',
      label: isVi ? 'Phản hồi & Đánh giá' : 'Feedback',
      icon: <MessageSquare size={17} />,
    },
  ];

  const handleOpenQuickContest = () => {
    if (!isAdmin) {
      switchToAdmin();
      return;
    }
    setQuickContestOpen(true);
  };

  return (
    <div className="adm-root">
      <div className="adm-shell-editorial">
        <aside className="adm-editorial-sidebar" aria-label="Chef James Admin Navigation">
          <div style={{ padding: '4px 10px 14px', borderBottom: '1px solid var(--adm-border)', marginBottom: 8 }}>
            <div className="jt-mono" style={{ fontSize: 10.5, color: 'var(--adm-gold)' }}>
              CHEF JAMES ADMIN
            </div>
            <div className="adm-heading" style={{ fontSize: 20, marginTop: 3 }}>
              {isVi ? 'Cổng Quản Trị' : 'Studio Console'}
            </div>
          </div>

          {navItems.map((item) => (
            <button
              key={item.id}
              type="button"
              className={`adm-editorial-nav-btn ${section === item.id ? 'is-active' : ''}`}
              onClick={() => setSection(item.id)}
            >
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 9 }}>
                {item.icon}
                {item.label}
              </span>
              {item.badge != null && (
                <span className="jt-mono" style={{ fontSize: 11, opacity: 0.75 }}>
                  {item.badge}
                </span>
              )}
            </button>
          ))}

          <div
            style={{
              marginTop: 14,
              paddingTop: 14,
              borderTop: '1px solid var(--adm-border)',
              display: 'flex',
              flexDirection: 'column',
              gap: 4,
            }}
          >
            <Link to="/announcements" className="adm-editorial-nav-btn">
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 9 }}>
                <Trophy size={16} />
                {isVi ? 'Bảng Vinh Danh' : 'Winners Hall'}
              </span>
            </Link>
            <Link to="/profile" className="adm-editorial-nav-btn">
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 9 }}>
                <User size={16} />
                {isVi ? 'Hồ Sơ Chef' : 'My Profile'}
              </span>
            </Link>
          </div>
        </aside>

        <div>
          <AdminWorkspaceContent
            section={section}
            onSelectSection={setSection}
            onOpenCreateContest={handleOpenQuickContest}
            onOpenCreateTip={() => setQuickTipOpen(true)}
          />
        </div>
      </div>

      <TipFormModal
        open={quickTipOpen}
        onClose={() => setQuickTipOpen(false)}
        onSaved={() => {
          void queryClient.invalidateQueries({ queryKey: ['admin-tips'] });
          void queryClient.invalidateQueries({ queryKey: ['tips'] });
        }}
      />

      <ContestFormModal
        open={quickContestOpen}
        onClose={() => setQuickContestOpen(false)}
        onSaved={() => void queryClient.invalidateQueries({ queryKey: ['admin-contests'] })}
      />
    </div>
  );
};
