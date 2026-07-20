import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          secondary: Colors.blue,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class Quote {
  final String qText;
  final String author;

  const Quote({required this.qText, required this.author});

  Map<String, dynamic> toJson() => {
    'qText': qText,
    'author': author,
  };

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      qText: json['qText'] as String,
      author: json['author'] as String,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Quote> _quotes = [];
  int _currentIndex = 0;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _loadSavedItems();
  }

  // Initial default quotes if storage is completely empty
  final List<Quote> _defaultQuotes = const [
    Quote(
      qText: "The only way to do great work is to love what you do.",
      author: "Steve Jobs",
    ),
    Quote(
      qText: "Life is what happens when you're busy making other plans.",
      author: "John Lennon",
    ),
    Quote(
      qText: "Be yourself; everyone else is already taken.",
      author: "Oscar Wilde",
    ),
  ];

  Future<void> _loadSavedItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String>? rawList = prefs.getStringList('quotes');

    if (rawList != null && rawList.isNotEmpty) {
      setState(() {
        _quotes = rawList.map((item) => Quote.fromJson(jsonDecode(item))).toList();
      });
    } else {
      setState(() {
        _quotes = List.from(_defaultQuotes);
      });
      _saveItemsToStorage();
    }
  }

  Future<void> _saveItemsToStorage() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> encodedList = _quotes.map((quote) => jsonEncode(quote.toJson())).toList();
    await prefs.setStringList('quotes', encodedList);
  }

  void _getRandomQuote() {
    if (_quotes.length <= 1) return;

    int newIndex;
    do {
      newIndex = _random.nextInt(_quotes.length);
    } while (newIndex == _currentIndex);

    setState(() {
      _currentIndex = newIndex;
    });
  }

  Future<void> _showAddDialog() async {
    final TextEditingController quoteController = TextEditingController();
    final TextEditingController authorController = TextEditingController();

    final Quote? newQuote = await showDialog<Quote>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Add New Quote'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: quoteController,
                autofocus: true,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Enter the quote...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.format_quote),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: authorController,
                decoration: const InputDecoration(
                  hintText: 'Author name',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              child: const Text('Add'),
              onPressed: () {
                if (quoteController.text.trim().isNotEmpty &&
                    authorController.text.trim().isNotEmpty) {
                  Navigator.pop(
                    context,
                    Quote(
                      qText: quoteController.text.trim(),
                      author: authorController.text.trim(),
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );

    if (newQuote != null) {
      setState(() {
        _quotes.add(newQuote);
        _currentIndex = _quotes.length - 1;
      });
      _saveItemsToStorage();
    }
  }

  Future<void> _deleteQuote() async {
    if (_quotes.isEmpty) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Quote'),
        content: const Text('Are you sure you want to delete this quote?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _quotes.removeAt(_currentIndex);
        if (_currentIndex >= _quotes.length && _quotes.isNotEmpty) {
          _currentIndex = _quotes.length - 1;
        }
      });
      _saveItemsToStorage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentQuote = _quotes.isNotEmpty ? _quotes[_currentIndex] : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Random Quote Generator'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _quotes.isEmpty
          ? const Center(child: Text('No quotes left! Tap + to add one.'))
          : Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [

            const SizedBox(height: 20),

            // Quote Card Display
            _QuoteCard(
              quote: currentQuote!,
              cardColor: Theme.of(context).colorScheme.primaryContainer,
              textColor:
              Theme.of(context).colorScheme.onPrimaryContainer,
              onDelete: _deleteQuote,
            ),

            const SizedBox(height: 40),

            // Action Buttons
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 16),
                textStyle: const TextStyle(fontSize: 18),
              ),
              onPressed: _getRandomQuote,
              icon: const Icon(Icons.shuffle),
              label: const Text('New Random Quote'),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        tooltip: 'Add Quote',
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  final Quote quote;
  final Color cardColor;
  final Color textColor;
  final VoidCallback onDelete;

  const _QuoteCard({
    required this.quote,
    required this.cardColor,
    required this.textColor,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      color: cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: double.infinity,
        height: 320,
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  Icons.format_quote,
                  color: textColor.withValues(alpha: 0.5),
                  size: 32,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  color: textColor.withValues(alpha: 0.7),
                  onPressed: onDelete,
                  tooltip: 'Delete Quote',
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '"${quote.qText}"',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontStyle: FontStyle.italic,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '— ${quote.author}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textColor.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}