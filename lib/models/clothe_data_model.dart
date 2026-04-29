//import 'package:uuid/uuid.dart';

//const uuid = Uuid();

enum ClothingCategory { shirt, pants, jacket, shoes, accessories }

class ClotheDataModel {
  ClotheDataModel({
    required this.id,
    required this.name,
    required this.category,
    this.brand,
    required this.area,
    // required this.image,
    // required this.model3D,
  });

  final int id;
  final String name;
  final String category;
  final String area;
  //final ClothingCategory category;
  final String? brand;
  // final String image;
  // final String? model3D;
}
