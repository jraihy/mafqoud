import 'package:flutter/material.dart';

enum PostCategory {
  people,
  animals,
  documents,
  electronics,
  keysWallets,
  vehicles,
  others;

  String get storageValue => name;

  static PostCategory fromStorage(String? value) {
    return PostCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => PostCategory.others,
    );
  }

  String label(bool isArabic) => switch (this) {
    PostCategory.people => isArabic ? 'أشخاص' : 'People',
    PostCategory.animals => isArabic ? 'حيوانات' : 'Animals',
    PostCategory.documents => isArabic ? 'مستندات' : 'Documents',
    PostCategory.electronics => isArabic ? 'إلكترونيات' : 'Electronics',
    PostCategory.keysWallets => isArabic ? 'مفاتيح ومحافظ' : 'Keys & Wallets',
    PostCategory.vehicles => isArabic ? 'مركبات' : 'Vehicles',
    PostCategory.others => isArabic ? 'أخرى' : 'Others',
  };

  IconData get icon => switch (this) {
    PostCategory.people => Icons.person_search_rounded,
    PostCategory.animals => Icons.pets_rounded,
    PostCategory.documents => Icons.folder_shared_rounded,
    PostCategory.electronics => Icons.devices_other_rounded,
    PostCategory.keysWallets => Icons.vpn_key_rounded,
    PostCategory.vehicles => Icons.directions_car_filled_rounded,
    PostCategory.others => Icons.category_rounded,
  };
}
