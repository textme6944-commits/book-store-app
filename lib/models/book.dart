class Book {
  final String id;
  final String title;
  final String? author;
  final String? description;
  final int price;
  final String colorHex;
  final String file;

  Book({
    required this.id,
    required this.title,
    this.author,
    this.description,
    required this.price,
    required this.colorHex,
    required this.file,
  });

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        author: json['author'],
        description: json['description'],
        price: (json['price'] ?? 0) as int,
        colorHex: json['color'] ?? '6C5CE7',
        file: json['file'] ?? '',
      );
}
