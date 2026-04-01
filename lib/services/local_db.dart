import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/recipe.dart';

class LocalDB {
  static final LocalDB instance = LocalDB._init();
  static Database? _database;

  LocalDB._init();

  Future<Database> get database async {
    if (kIsWeb) {
      throw UnsupportedError('SQLite is not supported on Web');
    }

    if (_database != null) return _database!;
    _database = await _initDB('recipes.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE recipes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        image TEXT NOT NULL,
        ingredients TEXT NOT NULL,
        calories INTEGER NOT NULL,
        rating REAL NOT NULL
      )
    ''');
  }

  Future<int> insertRecipe(Recipe recipe) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final recipes = await getRecipes();
      final newId = recipes.isEmpty ? 1 : ((recipes.first.id ?? 0) + 1);

      final newRecipe = Recipe(
        id: newId,
        title: recipe.title,
        image: recipe.image,
        ingredients: recipe.ingredients,
        calories: recipe.calories,
        rating: recipe.rating,
      );

      recipes.insert(0, newRecipe);

      final encoded = recipes.map((e) => jsonEncode(e.toMap())).toList();
      await prefs.setStringList('recipes_web', encoded);
      return newId;
    }

    final db = await database;
    return await db.insert('recipes', recipe.toMap());
  }

  Future<List<Recipe>> getRecipes() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('recipes_web') ?? [];
      return saved
          .map((e) => Recipe.fromMap(jsonDecode(e) as Map<String, dynamic>))
          .toList();
    }

    final db = await database;
    final result = await db.query('recipes', orderBy: 'id DESC');
    return result.map((e) => Recipe.fromMap(e)).toList();
  }

  Future<int> deleteRecipe(int id) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final recipes = await getRecipes();
      recipes.removeWhere((recipe) => recipe.id == id);

      final encoded = recipes.map((e) => jsonEncode(e.toMap())).toList();
      await prefs.setStringList('recipes_web', encoded);
      return 1;
    }

    final db = await database;
    return await db.delete(
      'recipes',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateRecipe(Recipe recipe) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final recipes = await getRecipes();

      final index = recipes.indexWhere((r) => r.id == recipe.id);
      if (index != -1) {
        recipes[index] = recipe;
      }

      final encoded = recipes.map((e) => jsonEncode(e.toMap())).toList();
      await prefs.setStringList('recipes_web', encoded);
      return 1;
    }

    final db = await database;
    return await db.update(
      'recipes',
      recipe.toMap(),
      where: 'id = ?',
      whereArgs: [recipe.id],
    );
  }
}