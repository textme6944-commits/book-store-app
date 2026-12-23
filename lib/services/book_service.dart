import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/book.dart';

class BookService {
  Future<List<Book>> fetchBooks() async {
    final jsonStr = await rootBundle.loadString('assets/books.json');
    final list = jsonDecode(jsonStr) as List;
    return list
        .map((e) => Book.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
