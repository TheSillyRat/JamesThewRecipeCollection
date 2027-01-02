import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { AppProvider } from './contexts/AppContext';
import { AppLayout } from './components/layout/AppLayout';
import { RecipesExplorerPage } from './pages/RecipesExplorerPage';
import { RecipeDetailPage } from './pages/RecipeDetailPage';
import { TipsHubPage } from './pages/TipsHubPage';
import { AnnouncementsPage } from './pages/AnnouncementsPage';
import { ProfilePage } from './pages/ProfilePage';
import { ContestsPage } from './pages/ContestsPage';
import { AdminPortalPage } from './pages/admin/AdminPortalPage';

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      retry: 1,
      refetchOnWindowFocus: false,
    },
  },
});

export const App: React.FC = () => (
  <QueryClientProvider client={queryClient}>
    <AppProvider>
      <BrowserRouter>
        <Routes>
          <Route element={<AppLayout />}>
            <Route path="/" element={<Navigate to="/recipes" replace />} />
            <Route path="/recipes" element={<RecipesExplorerPage />} />
            <Route path="/recipes/:slug" element={<RecipeDetailPage />} />
            <Route path="/tips" element={<TipsHubPage />} />
            <Route path="/announcements" element={<AnnouncementsPage />} />
            <Route path="/contests" element={<ContestsPage />} />
            <Route path="/profile" element={<ProfilePage />} />
            <Route path="/admin" element={<AdminPortalPage initialSection="overview" />} />
            <Route path="/admin/contests" element={<AdminPortalPage initialSection="contests" />} />
            <Route path="/admin/feedback" element={<AdminPortalPage initialSection="feedback" />} />
            <Route path="*" element={<Navigate to="/recipes" replace />} />
          </Route>
        </Routes>
      </BrowserRouter>
    </AppProvider>
  </QueryClientProvider>
);

export default App;
