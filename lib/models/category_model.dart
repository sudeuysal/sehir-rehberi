import 'package:flutter/material.dart';

class SubCategoryModel {
  final String id;
  final String categoryId;
  final String name;

  const SubCategoryModel({
    required this.id,
    required this.categoryId,
    required this.name,
  });
}

class CategoryModel {
  final String id;
  final String name;
  final IconData icon;

  /// Gün içi rota akışındaki sırası (küçük olan önce gelir).
  final int dayOrder;

  /// Durakta geçirilecek tahmini süre (dakika).
  final int stayMinutes;

  final List<SubCategoryModel> subCategories;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.dayOrder,
    required this.stayMinutes,
    required this.subCategories,
  });
}
