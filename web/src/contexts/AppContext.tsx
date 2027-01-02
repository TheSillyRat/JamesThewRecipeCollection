import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { authApi, devAuthApi, extractApiError, setApiRequestContext } from '../api/client';
import { STRINGS, type AppStringSet, type LangCode } from '../locales/strings';
import type { AnnouncementDto, DevPersona } from '../types/api';

const LANG_KEY = 'jt_web_lang';
const DEV_USER_KEY = 'jt_web_dev_user_id';
const ACCESS_TOKEN_KEY = 'jt_web_access_token';
const REFRESH_TOKEN_KEY = 'jt_web_refresh_token';

interface ToastItem {
  id: number;
  message: string;
  isError: boolean;
}

interface AppContextValue {
  lang: LangCode;
  s: AppStringSet;
  setLang: (next: LangCode) => void;

  personas: DevPersona[];
  loadingPersonas: boolean;
  personasError: string | null;
  reloadPersonas: () => Promise<void>;

  currentUser: DevPersona | null;
  isGuest: boolean;
  isAuthenticated: boolean;
  isAdmin: boolean;
  hasPremiumAccess: boolean;
  isExpiredMember: boolean;

  isJwtSession: boolean;
  login: (email: string, password: string) => Promise<void>;
  register: (payload: { fullName: string; email: string; password: string }) => Promise<void>;
  logout: () => Promise<void>;
  switchToGuest: () => void;
  switchToUser: (user: DevPersona) => void;
  switchToAdmin: () => void;
  syncProfileUpdate: (patch: { fullName: string; avatarUrl?: string | null; preferredLang: LangCode }) => void;

  roleModalOpen: boolean;
  setRoleModalOpen: (open: boolean) => void;

  liveAnnouncement: AnnouncementDto | null;
  unreadAnnouncements: number;
  publishLiveWinner: (item: AnnouncementDto) => void;
  markAnnouncementsSeen: () => void;
  dismissLiveBanner: () => void;

  toasts: ToastItem[];
  showToast: (message: string, isError?: boolean) => void;
}

const AppContext = createContext<AppContextValue | null>(null);

function readInitialLang(): LangCode {
  try {
    const saved = localStorage.getItem(LANG_KEY);
    if (saved === 'vi') return 'vi';
  } catch {
    // ignore storage errors
  }
  return 'en';
}

function readInitialDevUserId(): number | null {
  try {
    const raw = localStorage.getItem(DEV_USER_KEY);
    if (!raw) return null;
    const parsed = Number(raw);
    return Number.isFinite(parsed) && parsed > 0 ? parsed : null;
  } catch {
    return null;
  }
}

function readStoredToken(key: string): string | null {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const queryClient = useQueryClient();
  const [lang, setLangState] = useState<LangCode>(readInitialLang);
  const [personas, setPersonas] = useState<DevPersona[]>([]);
  const [loadingPersonas, setLoadingPersonas] = useState(false);
  const [personasError, setPersonasError] = useState<string | null>(null);
  const [currentUser, setCurrentUser] = useState<DevPersona | null>(null);
  const [isJwtSession, setIsJwtSession] = useState(false);
  const [roleModalOpen, setRoleModalOpen] = useState(false);

  const [liveAnnouncement, setLiveAnnouncement] = useState<AnnouncementDto | null>(null);
  const [unreadAnnouncements, setUnreadAnnouncements] = useState(0);
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  // Synchronously keep axios headers updated
  const initialAccessToken = readStoredToken(ACCESS_TOKEN_KEY);
  setApiRequestContext({
    lang,
    accessToken: isJwtSession ? readStoredToken(ACCESS_TOKEN_KEY) : initialAccessToken,
    devUserId: initialAccessToken ? null : (currentUser?.id ?? readInitialDevUserId()),
  });

  const showToast = useCallback((message: string, isError = false) => {
    const id = Date.now() + Math.floor(Math.random() * 1000);
    setToasts((prev) => [...prev, { id, message, isError }]);
    window.setTimeout(() => {
      setToasts((prev) => prev.filter((t) => t.id !== id));
    }, 3800);
  }, []);

  const setLang = useCallback(
    (next: LangCode) => {
      setLangState(next);
      setApiRequestContext({ lang: next });
      try {
        localStorage.setItem(LANG_KEY, next);
      } catch {
        // ignore
      }
      queryClient.invalidateQueries();
    },
    [queryClient],
  );

  const clearTokens = useCallback(() => {
    setApiRequestContext({ accessToken: null });
    try {
      localStorage.removeItem(ACCESS_TOKEN_KEY);
      localStorage.removeItem(REFRESH_TOKEN_KEY);
    } catch {
      // ignore
    }
  }, []);

  const saveTokens = useCallback((accessToken: string, refreshToken: string) => {
    setApiRequestContext({ accessToken, devUserId: null });
    try {
      localStorage.setItem(ACCESS_TOKEN_KEY, accessToken);
      localStorage.setItem(REFRESH_TOKEN_KEY, refreshToken);
      localStorage.removeItem(DEV_USER_KEY);
    } catch {
      // ignore
    }
  }, []);

  const reloadPersonas = useCallback(async () => {
    setLoadingPersonas(true);
    setPersonasError(null);
    try {
      let restoredJwt = false;
      const savedAccess = readStoredToken(ACCESS_TOKEN_KEY);
      if (savedAccess) {
        setApiRequestContext({ accessToken: savedAccess, devUserId: null });
        try {
          const me = await authApi.me();
          setCurrentUser(me);
          setIsJwtSession(true);
          restoredJwt = true;
        } catch {
          const savedRefresh = readStoredToken(REFRESH_TOKEN_KEY);
          if (savedRefresh) {
            try {
              const refreshed = await authApi.refresh(savedRefresh);
              saveTokens(refreshed.accessToken, refreshed.refreshToken);
              setCurrentUser(refreshed.user);
              setIsJwtSession(true);
              restoredJwt = true;
            } catch {
              clearTokens();
            }
          } else {
            clearTokens();
          }
        }
      }

      const list = await devAuthApi.getPersonas();
      setPersonas(list);
      if (!restoredJwt) {
        const savedId = readInitialDevUserId();
        if (savedId) {
          const match = list.find((u) => u.id === savedId) ?? null;
          setCurrentUser(match);
          setApiRequestContext({ devUserId: match?.id ?? null, accessToken: null });
        }
      }
    } catch (err) {
      setPersonasError(extractApiError(err));
    } finally {
      setLoadingPersonas(false);
    }
  }, [clearTokens, saveTokens]);

  useEffect(() => {
    void reloadPersonas();
  }, [reloadPersonas]);

  const login = useCallback(
    async (email: string, password: string) => {
      clearTokens();
      const res = await authApi.login({ email, password });
      saveTokens(res.accessToken, res.refreshToken);
      setCurrentUser(res.user);
      setIsJwtSession(true);
      const pref: LangCode = res.user.preferredLang?.toLowerCase().startsWith('vi') ? 'vi' : 'en';
      setLangState(pref);
      setApiRequestContext({ lang: pref, accessToken: res.accessToken, devUserId: null });
      queryClient.invalidateQueries();
    },
    [clearTokens, queryClient, saveTokens],
  );

  const register = useCallback(
    async (payload: { fullName: string; email: string; password: string }) => {
      clearTokens();
      const res = await authApi.register({ ...payload, preferredLang: lang });
      saveTokens(res.accessToken, res.refreshToken);
      setCurrentUser(res.user);
      setIsJwtSession(true);
      queryClient.invalidateQueries();
    },
    [clearTokens, lang, queryClient, saveTokens],
  );

  const logout = useCallback(async () => {
    const refresh = readStoredToken(REFRESH_TOKEN_KEY);
    if (refresh) {
      try {
        await authApi.logout(refresh);
      } catch {
        // ignore network errors on logout
      }
    }
    clearTokens();
    setIsJwtSession(false);
    setCurrentUser(null);
    setApiRequestContext({ devUserId: null, accessToken: null });
    try {
      localStorage.removeItem(DEV_USER_KEY);
    } catch {
      // ignore
    }
    queryClient.invalidateQueries();
  }, [clearTokens, queryClient]);

  const switchToGuest = useCallback(() => {
    clearTokens();
    setIsJwtSession(false);
    setCurrentUser(null);
    setApiRequestContext({ devUserId: null, accessToken: null });
    try {
      localStorage.removeItem(DEV_USER_KEY);
    } catch {
      // ignore
    }
    queryClient.invalidateQueries();
  }, [clearTokens, queryClient]);

  const switchToUser = useCallback(
    (user: DevPersona) => {
      clearTokens();
      setIsJwtSession(false);
      setCurrentUser(user);
      setApiRequestContext({ devUserId: user.id, accessToken: null });
      try {
        localStorage.setItem(DEV_USER_KEY, String(user.id));
      } catch {
        // ignore
      }
      const pref: LangCode = user.preferredLang?.toLowerCase().startsWith('vi') ? 'vi' : 'en';
      setLangState(pref);
      setApiRequestContext({ lang: pref, devUserId: user.id, accessToken: null });
      try {
        localStorage.setItem(LANG_KEY, pref);
      } catch {
        // ignore
      }
      queryClient.invalidateQueries();
    },
    [clearTokens, queryClient],
  );

  const switchToAdmin = useCallback(() => {
    const admin = personas.find((u) => u.role.toLowerCase() === 'admin');
    if (admin) {
      switchToUser(admin);
    } else {
      setRoleModalOpen(true);
    }
  }, [personas, switchToUser]);

  const syncProfileUpdate = useCallback(
    (patch: { fullName: string; avatarUrl?: string | null; preferredLang: LangCode }) => {
      setCurrentUser((prev) =>
        prev
          ? {
              ...prev,
              fullName: patch.fullName,
              avatarUrl: patch.avatarUrl !== undefined ? patch.avatarUrl : prev.avatarUrl,
              preferredLang: patch.preferredLang,
            }
          : prev,
      );
      setPersonas((prev) =>
        prev.map((u) =>
          currentUser && u.id === currentUser.id
            ? {
                ...u,
                fullName: patch.fullName,
                avatarUrl: patch.avatarUrl !== undefined ? patch.avatarUrl : u.avatarUrl,
                preferredLang: patch.preferredLang,
              }
            : u,
        ),
      );
      if (patch.preferredLang !== lang) {
        setLang(patch.preferredLang);
      }
    },
    [currentUser, lang, setLang],
  );

  const publishLiveWinner = useCallback(
    (item: AnnouncementDto) => {
      setLiveAnnouncement(item);
      setUnreadAnnouncements((c) => c + 1);
      queryClient.invalidateQueries({ queryKey: ['announcements'] });
      queryClient.invalidateQueries({ queryKey: ['admin-contests'] });
    },
    [queryClient],
  );

  const markAnnouncementsSeen = useCallback(() => {
    setUnreadAnnouncements(0);
  }, []);

  const dismissLiveBanner = useCallback(() => {
    setLiveAnnouncement(null);
  }, []);

  const isGuest = currentUser === null;
  const isAuthenticated = !isGuest;
  const isAdmin = currentUser?.role.toLowerCase() === 'admin';
  const hasPremiumAccess = isAdmin || Boolean(currentUser?.isActiveMember);
  const isExpiredMember = isAuthenticated && !hasPremiumAccess;

  const value = useMemo<AppContextValue>(
    () => ({
      lang,
      s: STRINGS[lang],
      setLang,
      personas,
      loadingPersonas,
      personasError,
      reloadPersonas,
      currentUser,
      isGuest,
      isAuthenticated,
      isAdmin,
      hasPremiumAccess,
      isExpiredMember,
      isJwtSession,
      login,
      register,
      logout,
      switchToGuest,
      switchToUser,
      switchToAdmin,
      syncProfileUpdate,
      roleModalOpen,
      setRoleModalOpen,
      liveAnnouncement,
      unreadAnnouncements,
      publishLiveWinner,
      markAnnouncementsSeen,
      dismissLiveBanner,
      toasts,
      showToast,
    }),
    [
      lang,
      setLang,
      personas,
      loadingPersonas,
      personasError,
      reloadPersonas,
      currentUser,
      isGuest,
      isAuthenticated,
      isAdmin,
      hasPremiumAccess,
      isExpiredMember,
      isJwtSession,
      login,
      register,
      logout,
      switchToGuest,
      switchToUser,
      switchToAdmin,
      syncProfileUpdate,
      roleModalOpen,
      liveAnnouncement,
      unreadAnnouncements,
      publishLiveWinner,
      markAnnouncementsSeen,
      dismissLiveBanner,
      toasts,
      showToast,
    ],
  );

  return <AppContext.Provider value={value}>{children}</AppContext.Provider>;
};

export function useApp(): AppContextValue {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used inside AppProvider');
  return ctx;
}
