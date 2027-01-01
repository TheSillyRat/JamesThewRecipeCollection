import axios, { AxiosError } from 'axios';
import type {
  AnnouncementDto,
  AnnounceWinnerRequest,
  CategoryDto,
  ContestAdminDto,
  ContestEntryReviewDto,
  DevPersona,
  JudgeEntryRequest,
  PagedResult,
  RecipeCatalogItem,
  RecipeDetailDto,
  TipDto,
  UpdateProfileRequest,
  UpsertContestRequest,
  UpsertTipRequest,
  UserProfileDto,
} from '../types/api';

export const API_BASE_URL =
  (import.meta.env.VITE_API_BASE_URL as string | undefined)?.replace(/\/+$/, '') ||
  'http://localhost:5172/api/v1';

export const MEDIA_BASE_URL =
  (import.meta.env.VITE_MEDIA_BASE_URL as string | undefined)?.replace(/\/+$/, '') ||
  'http://localhost:5172';

let currentLang: 'en' | 'vi' = 'en';
let currentDevUserId: number | null = null;

export function setApiRequestContext(opts: { lang?: 'en' | 'vi'; devUserId?: number | null }) {
  if (opts.lang !== undefined) currentLang = opts.lang;
  if (opts.devUserId !== undefined) currentDevUserId = opts.devUserId;
}

export function resolveMediaUrl(path?: string | null): string {
  const fallback = fallbackImageForPath(path);
  if (!path || !path.trim()) return fallback;
  const trimmed = path.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) return trimmed;
  return trimmed.startsWith('/') ? `${MEDIA_BASE_URL}${trimmed}` : `${MEDIA_BASE_URL}/${trimmed}`;
}

export function fallbackImageForPath(path?: string | null): string {
  const lower = (path ?? '').toLowerCase();
  if (lower.includes('cauliflower') || lower.includes('tofu') || lower.includes('tartine') || lower.includes('squash')) {
    return '/images/recipe-cauliflower.jpg';
  }
  if (lower.includes('risotto') || lower.includes('gnocchi') || lower.includes('stock')) {
    return '/images/recipe-risotto.jpg';
  }
  if (
    lower.includes('carrot') ||
    lower.includes('detox') ||
    lower.includes('hibiscus') ||
    lower.includes('pineapple') ||
    lower.includes('blood-orange') ||
    lower.includes('watermelon')
  ) {
    return '/images/recipe-carrot-tonic.jpg';
  }
  if (lower.includes('duck') || lower.includes('ribs') || lower.includes('salmon')) {
    return '/images/recipe-duck-breast.jpg';
  }
  return '/images/recipe-cavatelli.jpg';
}

export function extractApiError(err: unknown): string {
  if (axios.isAxiosError(err)) {
    const axiosErr = err as AxiosError<{ detail?: string; title?: string; message?: string; errors?: Record<string, string[]> }>;
    const data = axiosErr.response?.data;
    if (data?.detail) return data.detail;
    if (data?.message) return data.message;
    if (data?.errors) {
      const firstList = Object.values(data.errors)[0];
      if (firstList?.length) return firstList[0];
    }
    if (data?.title) return data.title;
    if (axiosErr.code === 'ERR_NETWORK') {
      return `Cannot reach JamesThewAPI at ${API_BASE_URL}. Make sure the ASP.NET Core backend is running on port 5172.`;
    }
    return axiosErr.message;
  }
  if (err instanceof Error) return err.message;
  return 'An unexpected error occurred.';
}

export const http = axios.create({
  baseURL: API_BASE_URL,
  timeout: 15000,
});

http.interceptors.request.use((config) => {
  config.headers = config.headers ?? {};
  config.headers['Accept-Language'] = currentLang;
  config.headers['Accept'] = 'application/json';
  if (currentDevUserId != null && currentDevUserId > 0) {
    config.headers['X-Dev-User-Id'] = String(currentDevUserId);
  } else {
    delete config.headers['X-Dev-User-Id'];
  }
  return config;
});

export const devAuthApi = {
  getPersonas: async (): Promise<DevPersona[]> => {
    const { data } = await http.get<DevPersona[]>('/dev-auth/personas');
    return data;
  },
};

export const catalogApi = {
  getCategories: async (): Promise<CategoryDto[]> => {
    const { data } = await http.get<CategoryDto[]>('/categories');
    return data;
  },
  getRecipes: async (params: {
    page?: number;
    pageSize?: number;
    category?: string;
    access?: string;
    q?: string;
  }): Promise<PagedResult<RecipeCatalogItem>> => {
    const query: Record<string, string | number> = {
      page: params.page ?? 1,
      pageSize: params.pageSize ?? 6,
    };
    if (params.category && params.category !== 'all') query.category = params.category;
    if (params.access && params.access !== 'all') query.access = params.access;
    if (params.q?.trim()) query.q = params.q.trim();
    const { data } = await http.get<PagedResult<RecipeCatalogItem>>('/recipes', { params: query });
    return data;
  },
  getRecipeDetail: async (idOrSlug: string | number): Promise<RecipeDetailDto> => {
    const { data } = await http.get<RecipeDetailDto>(`/recipes/${idOrSlug}`);
    return data;
  },
};

export const tipsApi = {
  getTips: async (params: {
    page?: number;
    pageSize?: number;
    scope?: string;
    q?: string;
  }): Promise<PagedResult<TipDto>> => {
    const query: Record<string, string | number> = {
      page: params.page ?? 1,
      pageSize: params.pageSize ?? 10,
      scope: params.scope ?? 'all',
    };
    if (params.q?.trim()) query.q = params.q.trim();
    const { data } = await http.get<PagedResult<TipDto>>('/tips', { params: query });
    return data;
  },
  getTip: async (idOrSlug: string | number): Promise<TipDto> => {
    const { data } = await http.get<TipDto>(`/tips/${idOrSlug}`);
    return data;
  },
  createTip: async (payload: UpsertTipRequest): Promise<TipDto> => {
    const { data } = await http.post<TipDto>('/tips', payload);
    return data;
  },
  updateTip: async (id: number, payload: UpsertTipRequest): Promise<TipDto> => {
    const { data } = await http.put<TipDto>(`/tips/${id}`, payload);
    return data;
  },
  deleteTip: async (id: number): Promise<void> => {
    await http.delete(`/tips/${id}`);
  },
};

export const announcementsApi = {
  getAnnouncements: async (page = 1, pageSize = 20): Promise<PagedResult<AnnouncementDto>> => {
    const { data } = await http.get<PagedResult<AnnouncementDto>>('/announcements', {
      params: { page, pageSize },
    });
    return data;
  },
};

export const contestAdminApi = {
  getContests: async (status?: string): Promise<ContestAdminDto[]> => {
    const params = status && status !== 'all' ? { status } : undefined;
    const { data } = await http.get<ContestAdminDto[]>('/admin/contests', { params });
    return data;
  },
  createContest: async (payload: UpsertContestRequest): Promise<ContestAdminDto> => {
    const { data } = await http.post<ContestAdminDto>('/admin/contests', payload);
    return data;
  },
  updateContest: async (id: number, payload: UpsertContestRequest): Promise<ContestAdminDto> => {
    const { data } = await http.put<ContestAdminDto>(`/admin/contests/${id}`, payload);
    return data;
  },
  transitionStatus: async (id: number, status: string): Promise<ContestAdminDto> => {
    const { data } = await http.patch<ContestAdminDto>(`/admin/contests/${id}/status`, { status });
    return data;
  },
  deleteContest: async (id: number): Promise<void> => {
    await http.delete(`/admin/contests/${id}`);
  },
  getEntries: async (contestId: number): Promise<ContestEntryReviewDto[]> => {
    const { data } = await http.get<ContestEntryReviewDto[]>(`/admin/contests/${contestId}/entries`);
    return data;
  },
  judgeEntry: async (
    contestId: number,
    entryId: number,
    payload: JudgeEntryRequest,
  ): Promise<ContestEntryReviewDto> => {
    const { data } = await http.patch<ContestEntryReviewDto>(
      `/admin/contests/${contestId}/entries/${entryId}/judge`,
      payload,
    );
    return data;
  },
  announceWinner: async (
    contestId: number,
    payload: AnnounceWinnerRequest,
  ): Promise<AnnouncementDto> => {
    const { data } = await http.post<AnnouncementDto>(
      `/admin/contests/${contestId}/announce-winner`,
      payload,
    );
    return data;
  },
};

export const profileApi = {
  getMyProfile: async (): Promise<UserProfileDto> => {
    const { data } = await http.get<UserProfileDto>('/profile');
    return data;
  },
  updateMyProfile: async (payload: UpdateProfileRequest): Promise<UserProfileDto> => {
    const { data } = await http.put<UserProfileDto>('/profile', payload);
    return data;
  },
};

export const mediaApi = {
  uploadImage: async (file: File, folder: 'tips' | 'avatars' | 'recipes' = 'tips'): Promise<string> => {
    const formData = new FormData();
    formData.append('file', file);
    const { data } = await http.post<{ url: string }>('/media/upload', formData, {
      params: { folder },
    });
    return data.url;
  },
};
