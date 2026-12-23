class Book {
  final String id;
  final String title;
  final String? author;
  final String? description;
  final int price;
  final String colorHex;

  Book({
    required this.id,
    required this.title,
    this.author,
    this.description,
    required this.price,
    required this.colorHex,
  });

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        author: json['author'],
        description: json['description'],
        price: (json['price'] ?? 0) as int,
        colorHex: json['color'] ?? '6C5CE7',
      );
}
