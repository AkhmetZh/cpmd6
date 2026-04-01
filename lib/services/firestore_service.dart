import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/recipe.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addRecipe(Recipe recipe) async {
    await _firestore.collection('recipes').add({
      'title': recipe.title,
      'image': recipe.image,
      'ingredients': recipe.ingredients,
      'calories': recipe.calories,
      'rating': recipe.rating,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<Recipe>> getRecipes() {
    return _firestore
        .collection('recipes')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs.map((doc) {
          final data = doc.data();
          return Recipe(
            title: data['title'] ?? '',
            image: data['image'] ?? '',
            ingredients: data['ingredients'] ?? '',
            calories: data['calories'] ?? 0,
            rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
          );
        }).toList();
      },
    );
  }
}