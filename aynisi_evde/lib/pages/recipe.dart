class User {
  final int userId;
  final String username;
  final String password;
  final String privilege_level;
  final String email;

  const User({
    required this.userId,
    required this.username,
    required this.password,
    required this.privilege_level,
    required this.email
  });


  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: json['userid'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
      privilege_level: json['level'] as String? ?? '',
      email: json['email'] as String? ?? '',
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'userid':userId,
      'username': username,
      'password': password,
      'level':privilege_level,
      'email':email,
    };
  }
}

class Ingredient {
  final String name;
  final num amount; // int yerine num veya double kullanarak 10.00 gibi ondalıklı tipleri de güvenle alırız
  final String unit;

  const Ingredient({
    required this.name,
    required this.amount,
    required this.unit,
  });


  factory Ingredient.fromJson(Map<String, dynamic> json) {
    return Ingredient(
      name: json['name'] as String? ?? '',
      amount: json['amount'] as num? ?? 0, 
      unit: json['unit'] as String? ?? '',
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'amount': amount,
      'unit': unit,
    };
  }
}


class Recipe {
  final int recipeId;
  final String recipeName;
  final String recipeText;
  final String recipe_video;
  final List<Ingredient> ingredients;

  const Recipe({
    required this.recipeId,
    required this.recipeName,
    required this.recipeText,
    this.recipe_video = '',
    required this.ingredients,
  });

  factory Recipe.fromJson(Map<String, dynamic> json) {
    return Recipe(
      recipeId: json['recipe_id'] as int? ?? 0,
      recipeName: json['recipe_name'] as String? ?? 'İsimsiz Tarif',
      recipeText: json['recipe'] as String? ?? '',
      recipe_video: json['recipe_video'] as String? ?? '',
      ingredients: (json['ingredients'] as List<dynamic>?)
              ?.map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'recipe_id': recipeId,
      'recipe_name': recipeName,
      'recipe': recipeText,
      // Listeyi otomatik JSON Map listesine dönüştürür
      'ingredients': ingredients.map((e) => e.toJson()).toList(), 
    };
  }
}