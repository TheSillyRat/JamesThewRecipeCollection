import { describe, expect, it } from 'vitest';
import { scaleIngredientQuantity } from '../pages/RecipeDetailPage';
import { validateContestDeadlines } from '../components/contests/ContestFormModal';
import { resolveMediaUrl } from '../api/client';

describe('JamesThew React Web utilities', () => {
  it('scales metric and US ingredient quantities accurately', () => {
    const ing = {
      id: 1,
      sortOrder: 1,
      name: 'Whole-milk ricotta',
      quantityMetric: 250,
      unitMetric: 'g',
      quantityUs: 1,
      unitUs: 'cup',
      isScalable: true,
    };

    expect(scaleIngredientQuantity(ing, 4, 8, 'metric')).toBe('500 g');
    expect(scaleIngredientQuantity(ing, 4, 2, 'us')).toBe('0.5 cup');
  });

  it('validates contest deadline window rules', () => {
    const futureStart = new Date(Date.now() + 2 * 3600 * 1000).toISOString();
    const futureEnd = new Date(Date.now() + 48 * 3600 * 1000).toISOString();
    const shortEnd = new Date(Date.now() + 2.5 * 3600 * 1000).toISOString();

    expect(validateContestDeadlines(futureStart, futureEnd, 'Open', false)).toBeNull();
    expect(validateContestDeadlines(futureEnd, futureStart, 'Open', false)).toContain('strictly after');
    expect(validateContestDeadlines(futureStart, shortEnd, 'Open', false)).toContain('at least 1 hour');
  });

  it('resolves relative backend upload URLs and editorial fallbacks', () => {
    expect(resolveMediaUrl('/uploads/seed/recipe-risotto.jpg')).toBe(
      'http://localhost:5172/uploads/seed/recipe-risotto.jpg',
    );
    expect(resolveMediaUrl(null)).toBe('/images/recipe-cavatelli.jpg');
  });
});
