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

class Flashcard {
  final String question;
  final String answer;

  const Flashcard({required this.question, required this.answer});

  Map<String, dynamic> toJson() => {'question': question, 'answer': answer};

  factory Flashcard.fromJson(Map<String, dynamic> json) {
    return Flashcard(
      question: json['question'] as String,
      answer: json['answer'] as String,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Flashcard> _cards = [];
  int _currentIndex = 0;
  bool _showFront = true;

  @override
  void initState() {
    super.initState();
    _loadSavedItems();
  }

  Future<void> _loadSavedItems() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String>? rawList = prefs.getStringList('cards');

    if (rawList != null) {
      setState(() {
        _cards = rawList
            .map((item) => Flashcard.fromJson(jsonDecode(item)))
            .toList();
      });
    }
  }

  Future<void> _saveItemsToStorage() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final List<String> encodedList =
    _cards.map((card) => jsonEncode(card.toJson())).toList();
    await prefs.setStringList('cards', encodedList);
  }

  Future<void> _showAddDialog() async {
    final TextEditingController queController = TextEditingController();
    final TextEditingController ansController = TextEditingController();

    final Flashcard? newCard = await showDialog<Flashcard>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Add New Flashcard'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: queController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'What is the Question?',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.help_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ansController,
                decoration: const InputDecoration(
                  hintText: 'What is the Answer?',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.question_answer),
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
                if (queController.text.trim().isNotEmpty &&
                    ansController.text.trim().isNotEmpty) {
                  Navigator.pop(
                    context,
                    Flashcard(
                      question: queController.text.trim(),
                      answer: ansController.text.trim(),
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );

    if (newCard != null) {
      setState(() {
        _cards.add(newCard);
      });
      _saveItemsToStorage();
    }
  }

  // Delete Card Logic
  Future<void> _deleteCard() async {
    if (_cards.isEmpty) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Flashcard'),
        content: const Text('Are you sure you want to delete this flashcard?'),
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
        _cards.removeAt(_currentIndex);
        if (_currentIndex >= _cards.length && _cards.isNotEmpty) {
          _currentIndex = _cards.length - 1;
        }
        _showFront = true;
      });
      _saveItemsToStorage();
    }
  }

  void _nextCard() {
    if (_cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + 1) % _cards.length;
      _showFront = true;
    });
  }

  void _prevCard() {
    if (_cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex - 1 + _cards.length) % _cards.length;
      _showFront = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_currentIndex >= _cards.length && _cards.isNotEmpty) {
      _currentIndex = 0;
    }

    final currentCard = _cards.isNotEmpty ? _cards[_currentIndex] : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Flutter Flashcards'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _cards.isEmpty
          ? const Center(child: Text('No items yet. Tap + to add one!'))
          : Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Card ${_currentIndex + 1} of ${_cards.length}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 20),
            // Animated Flashcard
            GestureDetector(
              onTap: () => setState(() => _showFront = !_showFront),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder:
                    (Widget child, Animation<double> animation) {
                  final rotateY =
                  Tween(begin: pi, end: 0.0).animate(animation);
                  return AnimatedBuilder(
                    animation: rotateY,
                    child: child,
                    builder: (context, child) {
                      final transform = Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(rotateY.value);

                      return Transform(
                        transform: transform,
                        alignment: Alignment.center,
                        child: child,
                      );
                    },
                  );
                },
                child: _showFront
                    ? _CardFace(
                  key: const ValueKey('front'),
                  text: currentCard!.question,
                  title: "QUESTION",
                  cardColor: Theme.of(context)
                      .colorScheme
                      .primaryContainer,
                  textColor: Theme.of(context)
                      .colorScheme
                      .onPrimaryContainer,
                  onDelete: _deleteCard,
                )
                    : _CardFace(
                  key: const ValueKey('back'),
                  text: currentCard!.answer,
                  title: "ANSWER",
                  cardColor: Theme.of(context)
                      .colorScheme
                      .secondaryContainer,
                  textColor: Theme.of(context)
                      .colorScheme
                      .onSecondaryContainer,
                  onDelete: _deleteCard,
                ),
              ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  iconSize: 32,
                  onPressed: _prevCard,
                  icon: const Icon(Icons.arrow_back),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      setState(() => _showFront = !_showFront),
                  icon: const Icon(Icons.flip),
                  label: const Text('Flip Card'),
                ),
                IconButton.filledTonal(
                  iconSize: 32,
                  onPressed: _nextCard,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  final String text;
  final String title;
  final Color cardColor;
  final Color textColor;
  final VoidCallback onDelete;

  const _CardFace({
    super.key,
    required this.text,
    required this.title,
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
                const SizedBox(width: 48),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    color: textColor.withValues(alpha: 0.6),
                  ),
                ),
                // Delete Button on the card corner
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  color: textColor.withValues(alpha: 0.7),
                  onPressed: onDelete,
                  tooltip: 'Delete Card',
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ),
            Text(
              "Tap to flip",
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: textColor.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}