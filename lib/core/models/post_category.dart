import 'package:flutter/cupertino.dart';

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
    PostCategory.people => CupertinoIcons.person_crop_circle,
    PostCategory.animals => CupertinoIcons.paw,
    PostCategory.documents => CupertinoIcons.doc_text,
    PostCategory.electronics => CupertinoIcons.device_laptop,
    PostCategory.keysWallets => CupertinoIcons.bag,
    PostCategory.vehicles => CupertinoIcons.car_detailed,
    PostCategory.others => CupertinoIcons.ellipsis_circle,
  };
}
