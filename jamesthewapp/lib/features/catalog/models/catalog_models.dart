class CategoryModel {
  final int id;
  final String slug;
  final int displayOrder;
  final String name;
  final int recipeCount;

  const CategoryModel({
    required this.id,
    required this.slug,
    required this.displayOrder,
    required this.name,
    required this.recipeCount,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
    id: (json['id'] as num).toInt(),
    slug: json['slug'] as String? ?? '',
    displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    name: json['name'] as String? ?? '',
    recipeCount: (json['recipeCount'] as num?)?.toInt() ?? 0,
  );
}

class RecipeCatalogItem {
  final int id;
  final String slug;
  final int categoryId;
  final String categorySlug;
  final String categoryName;
  final int authorId;
  final String authorName;
  final String title;
  final String descriptionPreview;
  final String? imageUrl;
  final int baseServings;
  final int estimatedMinutes;
  final int ingredientCount;
  final int stepCount;
  final bool isFree;
  final bool isLocked;
  final int viewCount;
  final String resolvedLanguage;
  final bool isFallback;

  const RecipeCatalogItem({
    required this.id,
    required this.slug,
    required this.categoryId,
    required this.categorySlug,
    required this.categoryName,
    required this.authorId,
    required this.authorName,
    required this.title,
    required this.descriptionPreview,
    this.imageUrl,
    required this.baseServings,
    required this.estimatedMinutes,
    required this.ingredientCount,
    required this.stepCount,
    required this.isFree,
    required this.isLocked,
    required this.viewCount,
    required this.resolvedLanguage,
    required this.isFallback,
  });

  factory RecipeCatalogItem.fromJson(Map<String, dynamic> json) =>
      RecipeCatalogItem(
        id: (json['id'] as num).toInt(),
        slug: json['slug'] as String? ?? '',
        categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
        categorySlug: json['categorySlug'] as String? ?? '',
        categoryName: json['categoryName'] as String? ?? '',
        authorId: (json['authorId'] as num?)?.toInt() ?? 0,
        authorName: json['authorName'] as String? ?? '',
        title: json['title'] as String? ?? '',
        descriptionPreview: json['descriptionPreview'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        baseServings: (json['baseServings'] as num?)?.toInt() ?? 2,
        estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 25,
        ingredientCount: (json['ingredientCount'] as num?)?.toInt() ?? 0,
        stepCount: (json['stepCount'] as num?)?.toInt() ?? 0,
        isFree: json['isFree'] as bool? ?? false,
        isLocked: json['isLocked'] as bool? ?? false,
        viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
        resolvedLanguage: json['resolvedLanguage'] as String? ?? 'en',
        isFallback: json['isFallback'] as bool? ?? false,
      );
}

class RecipeDetailPreview {
  final int id;
  final String slug;
  final String categoryName;
  final String authorName;
  final String title;
  final String description;
  final String? imageUrl;
  final int baseServings;
  final int estimatedMinutes;
  final bool isFree;
  final bool isLocked;
  final int totalIngredientsCount;
  final int totalStepsCount;
  final int viewCount;
  final List<RecipeIngredientItem> ingredients;
  final List<RecipeStepItem> steps;

  const RecipeDetailPreview({
    required this.id,
    required this.slug,
    required this.categoryName,
    required this.authorName,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.baseServings,
    required this.estimatedMinutes,
    required this.isFree,
    required this.isLocked,
    required this.totalIngredientsCount,
    required this.totalStepsCount,
    required this.viewCount,
    required this.ingredients,
    required this.steps,
  });

  factory RecipeDetailPreview.fromJson(Map<String, dynamic> json) =>
      RecipeDetailPreview(
        id: (json['id'] as num).toInt(),
        slug: json['slug'] as String? ?? '',
        categoryName: json['categoryName'] as String? ?? '',
        authorName: json['authorName'] as String? ?? '',
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        baseServings: (json['baseServings'] as num?)?.toInt() ?? 2,
        estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 25,
        isFree: json['isFree'] as bool? ?? false,
        isLocked: json['isLocked'] as bool? ?? false,
        totalIngredientsCount:
            (json['totalIngredientsCount'] as num?)?.toInt() ?? 0,
        totalStepsCount: (json['totalStepsCount'] as num?)?.toInt() ?? 0,
        viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
        ingredients: (json['ingredients'] as List<dynamic>? ?? [])
            .map(
              (e) => RecipeIngredientItem.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(),
        steps: (json['steps'] as List<dynamic>? ?? [])
            .map(
              (e) =>
                  RecipeStepItem.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList(),
      );
}

class RecipeIngredientItem {
  final int id;
  final String name;
  final double? quantityMetric;
  final String? unitMetric;
  final bool isScalable;

  const RecipeIngredientItem({
    required this.id,
    required this.name,
    this.quantityMetric,
    this.unitMetric,
    required this.isScalable,
  });

  factory RecipeIngredientItem.fromJson(Map<String, dynamic> json) =>
      RecipeIngredientItem(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        quantityMetric: (json['quantityMetric'] as num?)?.toDouble(),
        unitMetric: json['unitMetric'] as String?,
        isScalable: json['isScalable'] as bool? ?? true,
      );

  String get formattedQuantity {
    if (quantityMetric == null) return 'To taste';
    final clean = quantityMetric! == quantityMetric!.truncateToDouble()
        ? quantityMetric!.toInt().toString()
        : quantityMetric!.toStringAsFixed(1);
    return '$clean ${unitMetric ?? ''}'.trim();
  }
}

class RecipeStepItem {
  final int id;
  final int stepNumber;
  final String instruction;
  final int timerSeconds;

  const RecipeStepItem({
    required this.id,
    required this.stepNumber,
    required this.instruction,
    required this.timerSeconds,
  });

  factory RecipeStepItem.fromJson(Map<String, dynamic> json) => RecipeStepItem(
    id: (json['id'] as num).toInt(),
    stepNumber: (json['stepNumber'] as num?)?.toInt() ?? 1,
    instruction: json['instruction'] as String? ?? '',
    timerSeconds: (json['timerSeconds'] as num?)?.toInt() ?? 0,
  );
}
