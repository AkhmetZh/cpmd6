import 'package:flutter/material.dart';
import '../models/recipe.dart';
import '../screens/recipe_detail.dart';
import '../services/firestore_service.dart';
import '../services/local_db.dart';
import '../widgets/recipe_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirestoreService firestoreService = FirestoreService();
  List<Recipe> localRecipes = [];
  bool isLoadingLocal = true;

  @override
  void initState() {
    super.initState();
    loadLocalRecipes();
  }

  Future<void> loadLocalRecipes() async {
    setState(() {
      isLoadingLocal = true;
    });

    final recipes = await LocalDB.instance.getRecipes();

    setState(() {
      localRecipes = recipes;
      isLoadingLocal = false;
    });
  }

  Future<void> addRecipeDialog() async {
    final titleController = TextEditingController();
    final imageController = TextEditingController();
    final ingredientsController = TextEditingController();
    final caloriesController = TextEditingController();
    final ratingController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Add Recipe'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                TextField(
                  controller: imageController,
                  decoration: const InputDecoration(labelText: 'Image URL'),
                ),
                TextField(
                  controller: ingredientsController,
                  decoration: const InputDecoration(labelText: 'Ingredients'),
                ),
                TextField(
                  controller: caloriesController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Calories'),
                ),
                TextField(
                  controller: ratingController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Rating'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty ||
                    imageController.text.trim().isEmpty ||
                    ingredientsController.text.trim().isEmpty ||
                    caloriesController.text.trim().isEmpty ||
                    ratingController.text.trim().isEmpty) {
                  return;
                }

                final recipe = Recipe(
                  title: titleController.text.trim(),
                  image: imageController.text.trim(),
                  ingredients: ingredientsController.text.trim(),
                  calories: int.tryParse(caloriesController.text.trim()) ?? 0,
                  rating: double.tryParse(ratingController.text.trim()) ?? 0,
                );

                await LocalDB.instance.insertRecipe(recipe);
                await firestoreService.addRecipe(recipe);
                await loadLocalRecipes();

                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget buildSectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildEmptyBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.grey.shade700,
          fontSize: 16,
        ),
      ),
    );
  }

  int getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width > 1200) return 4;
    if (width > 850) return 3;
    if (width > 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final crossAxisCount = getCrossAxisCount(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Recipe Saver',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addRecipeDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Recipe'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1300),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildSectionTitle('Local Recipes', Icons.storage),
                if (isLoadingLocal)
                  const Center(child: CircularProgressIndicator())
                else if (localRecipes.isEmpty)
                  buildEmptyBox(
                    'No local recipes yet. Click "Add Recipe" to create your first recipe.',
                  )
                else
                  GridView.builder(
                    itemCount: localRecipes.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.78,
                    ),
                    itemBuilder: (context, index) {
                      final recipe = localRecipes[index];
                      return RecipeCard(
                        recipe: recipe,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RecipeDetail(recipe: recipe),
                            ),
                          );
                        },
                        onDelete: () async {
                          if (recipe.id != null) {
                            await LocalDB.instance.deleteRecipe(recipe.id!);
                            await loadLocalRecipes();
                          }
                        },
                      );
                    },
                  ),
                const SizedBox(height: 28),
                buildSectionTitle('Cloud Recipes', Icons.cloud),
                StreamBuilder<List<Recipe>>(
                  stream: firestoreService.getRecipes(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return buildEmptyBox(
                        'Error while loading cloud recipes.',
                      );
                    }

                    final cloudRecipes = snapshot.data ?? [];

                    if (cloudRecipes.isEmpty) {
                      return buildEmptyBox(
                        'No cloud recipes yet. Add a recipe and it will appear here.',
                      );
                    }

                    return GridView.builder(
                      itemCount: cloudRecipes.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 0.78,
                      ),
                      itemBuilder: (context, index) {
                        final recipe = cloudRecipes[index];
                        return RecipeCard(
                          recipe: recipe,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RecipeDetail(recipe: recipe),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}