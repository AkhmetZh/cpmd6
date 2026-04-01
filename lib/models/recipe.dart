class Recipe {
  final int? id;
  final String title;
  final String image;
  final String ingredients;
  final int calories;
  final double rating;

  Recipe({
    this.id,
    required this.title,
    required this.image,
    required this.ingredients,
    required this.calories,
    required this.rating,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'image': image,
      'ingredients': ingredients,
      'calories': calories,
      'rating': rating,
    };
  }

  factory Recipe.fromMap(Map<String, dynamic> map) {
    return Recipe(
      id: map['id'],
      title: map['title'] ?? '',
      image: map['image'] ?? '',
      ingredients: map['ingredients'] ?? '',
      calories: map['calories'] ?? 0,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
    );
  }
}