export interface PagedResult<T> {
  items: T[];
  page: number;
  pageSize: number;
  totalCount: number;
  totalPages: number;
  hasNextPage: boolean;
}

export interface DevPersona {
  id: number;
  fullName: string;
  email: string;
  role: string;
  avatarUrl?: string | null;
  preferredLang: 'en' | 'vi' | string;
  isActiveMember: boolean;
  label: string;
}

export interface CategoryDto {
  id: number;
  slug: string;
  displayOrder: number;
  name: string;
  recipeCount: number;
}

export interface RecipeCatalogItem {
  id: number;
  slug: string;
  categoryId: number;
  categorySlug: string;
  categoryName: string;
  authorId: number;
  authorName: string;
  title: string;
  descriptionPreview: string;
  imageUrl?: string | null;
  baseServings: number;
  estimatedMinutes: number;
  ingredientCount: number;
  stepCount: number;
  isFree: boolean;
  isLocked: boolean;
  accessBadge: string;
  viewCount: number;
  resolvedLanguage: string;
  isFallback: boolean;
  createdAt: string;
}

export interface RecipeIngredientDto {
  id: number;
  sortOrder: number;
  name: string;
  quantityMetric?: number | null;
  unitMetric?: string | null;
  quantityUs?: number | null;
  unitUs?: string | null;
  isScalable: boolean;
}

export interface RecipeStepDto {
  id: number;
  stepNumber: number;
  instruction: string;
  timerSeconds: number;
}

export interface RecipeDetailDto {
  id: number;
  slug: string;
  categoryName: string;
  categorySlug: string;
  authorName: string;
  title: string;
  description: string;
  imageUrl?: string | null;
  baseServings: number;
  estimatedMinutes: number;
  isFree: boolean;
  isLocked: boolean;
  totalIngredientsCount: number;
  totalStepsCount: number;
  viewCount: number;
  resolvedLanguage: string;
  isFallback: boolean;
  ingredients: RecipeIngredientDto[];
  steps: RecipeStepDto[];
}

export interface TipTranslationDto {
  langCode: string;
  title: string;
  content: string;
}

export interface TipDto {
  id: number;
  slug: string;
  authorId: number;
  authorName: string;
  authorRole: string;
  imageUrl?: string | null;
  isFree: boolean;
  isLocked: boolean;
  status: string;
  title: string;
  summary: string;
  content?: string | null;
  readTimeMinutes: number;
  resolvedLanguage: string;
  isFallback: boolean;
  canEdit: boolean;
  canDelete: boolean;
  createdAt: string;
  translations: TipTranslationDto[];
}

export interface UpsertTipRequest {
  titleEn?: string | null;
  contentEn?: string | null;
  titleVi?: string | null;
  contentVi?: string | null;
  imageUrl?: string | null;
  isFree: boolean;
  status?: string;
}

export interface AnnouncementDto {
  id: number;
  contestId: number;
  contestTitle: string;
  contestPrize?: string | null;
  entryType: string;
  winnerEntryId: number;
  winnerDisplayName: string;
  isGuestWinner: boolean;
  winnerRoleLabel: string;
  winningDishTitle: string;
  winningDishImageUrl?: string | null;
  totalScore?: number | null;
  headline: string;
  chefNotes: string;
  resolvedLanguage: string;
  isFallback: boolean;
  publishedAt: string;
}

export interface ContestTranslationDto {
  langCode: string;
  title: string;
  description: string;
  prizeInfo?: string | null;
}

export interface ContestAdminDto {
  id: number;
  entryType: string;
  status: string;
  submissionStartAt: string;
  submissionEndAt: string;
  isDeadlinePassed: boolean;
  createdBy: number;
  creatorName: string;
  title: string;
  description: string;
  prizeInfo?: string | null;
  resolvedLanguage: string;
  isFallback: boolean;
  totalEntries: number;
  scoredEntries: number;
  winnerEntryId?: number | null;
  winnerName?: string | null;
  winnerDishTitle?: string | null;
  allowedNextStatuses: string[];
  translations: ContestTranslationDto[];
}

export interface UpsertContestRequest {
  entryType: string;
  status: string;
  submissionStartAt: string;
  submissionEndAt: string;
  titleEn: string;
  descriptionEn: string;
  prizeInfoEn?: string | null;
  titleVi?: string | null;
  descriptionVi?: string | null;
  prizeInfoVi?: string | null;
}

export interface ContestEntryReviewDto {
  id: number;
  contestId: number;
  userId?: number | null;
  isGuest: boolean;
  participantName: string;
  participantEmail?: string | null;
  participantPhone?: string | null;
  participantRoleLabel: string;
  title: string;
  ingredientsJson?: string | null;
  stepsJson?: string | null;
  tipContent?: string | null;
  imageUrl?: string | null;
  tasteScore?: number | null;
  creativityScore?: number | null;
  presentationScore?: number | null;
  totalScore?: number | null;
  chefJudgeNotes?: string | null;
  isWinner: boolean;
  submittedAt: string;
}

export interface JudgeEntryRequest {
  tasteScore: number;
  creativityScore: number;
  presentationScore: number;
  chefJudgeNotes?: string | null;
}

export interface AnnounceWinnerRequest {
  winnerEntryId: number;
  headlineEn: string;
  chefNotesEn: string;
  headlineVi?: string | null;
  chefNotesVi?: string | null;
}

export interface SubscriptionSummaryDto {
  id: number;
  planCode: string;
  planName: string;
  priceUsd: number;
  status: string;
  startDate: string;
  endDate: string;
  isExpired: boolean;
}

export interface PaymentHistoryItemDto {
  id: number;
  receiptCode: string;
  method: string;
  amountUsd: number;
  amountVnd?: number | null;
  cardBrand?: string | null;
  cardLast4?: string | null;
  status: string;
  createdAt: string;
}

export interface UserProfileDto {
  id: number;
  fullName: string;
  email: string;
  phone?: string | null;
  city?: string | null;
  bio?: string | null;
  avatarUrl?: string | null;
  preferredLang: string;
  role: string;
  isActive: boolean;
  isActiveMember: boolean;
  createdAt: string;
  myTipsCount: number;
  myRecipesCount: number;
  currentSubscription?: SubscriptionSummaryDto | null;
  paymentHistory: PaymentHistoryItemDto[];
}

export interface UpdateProfileRequest {
  fullName: string;
  phone?: string | null;
  city?: string | null;
  bio?: string | null;
  avatarUrl?: string | null;
  preferredLang: 'en' | 'vi';
}

export interface AuthResponseDto {
  accessToken: string;
  accessTokenExpiresAt: string;
  refreshToken: string;
  refreshTokenExpiresAt: string;
  user: DevPersona;
}

export interface ContestWinnerSummaryDto {
  winnerEntryId: number;
  winnerDisplayName: string;
  isGuestWinner: boolean;
  winningDishTitle: string;
  headline: string;
  chefNotes: string;
  totalScore?: number | null;
  publishedAt: string;
}

export interface PublicContestDto {
  id: number;
  entryType: string;
  status: string;
  submissionStartAt: string;
  submissionEndAt: string;
  title: string;
  description: string;
  prizeInfo?: string | null;
  entryCount: number;
  canSubmit: boolean;
  hasUserSubmitted: boolean;
  resolvedLanguage: string;
  isFallback: boolean;
  winnerAnnouncement?: ContestWinnerSummaryDto | null;
}

export interface SubmitContestEntryRequest {
  title: string;
  ingredients?: string[] | null;
  steps?: string[] | null;
  tipContent?: string | null;
  imageUrl?: string | null;
  guestName?: string | null;
  guestEmail?: string | null;
  guestPhone?: string | null;
}

export interface ContestEntryPublicDto {
  id: number;
  contestId: number;
  contestTitle: string;
  entryType: string;
  title: string;
  participantName: string;
  isGuest: boolean;
  ingredients: string[];
  steps: string[];
  tipContent?: string | null;
  imageUrl?: string | null;
  tasteScore?: number | null;
  creativityScore?: number | null;
  presentationScore?: number | null;
  totalScore?: number | null;
  chefJudgeNotes?: string | null;
  isWinner: boolean;
  submittedAt: string;
}

export interface CreateFeedbackRequest {
  targetType: 'Recipe' | 'Site';
  recipeId?: number | null;
  rating: number;
  comment: string;
  imageUrl?: string | null;
  guestName?: string | null;
  guestEmail?: string | null;
}

export interface FeedbackItemDto {
  id: number;
  targetType: string;
  recipeId?: number | null;
  recipeSlug?: string | null;
  recipeTitle?: string | null;
  userId?: number | null;
  authorName: string;
  authorEmail?: string | null;
  isGuest: boolean;
  rating: number;
  comment: string;
  imageUrl?: string | null;
  chefReply?: string | null;
  repliedAt?: string | null;
  createdAt: string;
}

export interface FeedbackSummaryDto {
  totalCount: number;
  recipeFeedbackCount: number;
  siteFeedbackCount: number;
  unrepliedCount: number;
  averageRating: number;
  ratingBreakdown: Record<string, number>;
}

export interface RecipeFeedbackPageDto {
  summary: FeedbackSummaryDto;
  page: PagedResult<FeedbackItemDto>;
}
