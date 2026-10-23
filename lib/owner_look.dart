import 'dart:math';

import 'lang.dart';
import 'owner_parts.dart';

enum Gender { male, female }

Map<Gender, String> get genderLabel =>
    isThai ? const {Gender.male: 'ชาย', Gender.female: 'หญิง'} : const {Gender.male: 'Male', Gender.female: 'Female'};

/// How the company owner looks. Each field is an index into the lists in owner_parts.dart.
class OwnerLook {
  OwnerLook({
    this.gender = Gender.male,
    this.hair = 0,
    this.hairColor = 0,
    this.skin = 0,
    this.top = 2,
    this.topColor = 1,
    this.bottom = 0,
    this.bottomColor = 8,
    this.shoes = 0,
    this.shoeColor = 0,
  });

  /// Sensible starting look for each gender (the player can change everything).
  factory OwnerLook.forGender(Gender g) => g == Gender.male
      ? OwnerLook(gender: g, hair: 0, top: 2, topColor: 1, bottom: 0, bottomColor: 8)
      : OwnerLook(gender: g, hair: 5, hairColor: 1, top: 0, topColor: 0, bottom: 2, bottomColor: 8);

  factory OwnerLook.random(Random r) => OwnerLook(
        gender: Gender.values[r.nextInt(Gender.values.length)],
        hair: r.nextInt(ownerHair.length),
        hairColor: r.nextInt(ownerHairColors.length),
        skin: r.nextInt(ownerSkins.length),
        top: r.nextInt(ownerTops.length),
        topColor: r.nextInt(ownerClothColors.length),
        bottom: r.nextInt(ownerBottoms.length),
        bottomColor: r.nextInt(ownerClothColors.length),
        shoes: r.nextInt(ownerShoes.length),
        shoeColor: r.nextInt(ownerShoeColors.length),
      );

  factory OwnerLook.fromJson(Map<String, dynamic> j) {
    int read(String key, int count) => ((j[key] as num?)?.toInt() ?? 0).clamp(0, count - 1).toInt();
    return OwnerLook(
      gender: j['gender'] == 'female' ? Gender.female : Gender.male,
      hair: read('hair', ownerHair.length),
      hairColor: read('hairColor', ownerHairColors.length),
      skin: read('skin', ownerSkins.length),
      top: read('top', ownerTops.length),
      topColor: read('topColor', ownerClothColors.length),
      bottom: read('bottom', ownerBottoms.length),
      bottomColor: read('bottomColor', ownerClothColors.length),
      shoes: read('shoes', ownerShoes.length),
      shoeColor: read('shoeColor', ownerShoeColors.length),
    );
  }

  Gender gender;
  int hair;
  int hairColor;
  int skin;
  int top;
  int topColor;
  int bottom;
  int bottomColor;
  int shoes;
  int shoeColor;

  OwnerLook copy() => OwnerLook.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'gender': gender.name,
        'hair': hair,
        'hairColor': hairColor,
        'skin': skin,
        'top': top,
        'topColor': topColor,
        'bottom': bottom,
        'bottomColor': bottomColor,
        'shoes': shoes,
        'shoeColor': shoeColor,
      };
}
