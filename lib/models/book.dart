class Book {
  final String id;
  final String title;
  final String? author;
  final String? description;
  final int price;
  final String colorHex;
  final String category;
  final int pages;
  final double rating;
  final String file;
  final String? sample;
  final String? cover;

  Book({
    required this.id,
    required this.title,
    this.author,
    this.description,
    required this.price,
    required this.colorHex,
    required this.category,
    required this.pages,
    required this.rating,
    required this.file,
    this.sample,
    this.cover,
  });

  factory Book.fromJson(Map<String, dynamic> json) => Book(
        id: json['id'].toString(),
        title: json['title'] ?? '',
        author: json['author'],
        description: json['description'],
        price: (json['price'] ?? 0) as int,
        colorHex: json['color'] ?? '6C5CE7',
        category: json['category'] ?? 'عمومی',
        pages: (json['pages'] ?? 0) as int,
        rating: ((json['rating'] ?? 4.5) as num).toDouble(),
        file: json['file'] ?? '',
        sample: json['sample'],
        cover: json['cover'],
      );
}
