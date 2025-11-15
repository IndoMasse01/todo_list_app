import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart'; // Digunakan untuk membuat ID unik

// --- 1. MODEL DATA TODO ---
// Model data sesuai permintaan, ditambahkan konstruktor copy untuk kemudahan editing.
class Todo {
  String id;
  String title;
  bool isCompleted;
  DateTime createdAt;

  Todo({
    required this.id,
    required this.title,
    this.isCompleted = false,
    required this.createdAt,
  });

  // Konstruktor copy untuk membuat Todo baru dari Todo yang sudah ada
  Todo copyWith({
    String? id,
    String? title,
    bool? isCompleted,
    DateTime? createdAt,
  }) {
    return Todo(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Konversi dari Map (untuk membaca dari SharedPreferences)
  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      id: json['id'],
      title: json['title'],
      isCompleted: json['isCompleted'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  // Konversi ke Map (untuk menyimpan ke SharedPreferences)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

// --- FUNGSI UTAMA & WIDGET APLIKASI ---

void main() {
  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo List App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const TodoListScreen(),
    );
  }
}

enum TodoFilter { all, completed, incomplete }

class TodoListScreen extends StatefulWidget {
  const TodoListScreen({super.key});

  @override
  State<TodoListScreen> createState() => _TodoListScreenState();
}

class _TodoListScreenState extends State<TodoListScreen> {
  final _uuid = const Uuid();
  List<Todo> _todos = [];
  TodoFilter _filter = TodoFilter.all;

  @override
  void initState() {
    super.initState();
    _loadTodos(); // Memuat data saat aplikasi dimulai
  }

  // --- 2. PENYIMPANAN DATA PERSISTEN (SharedPreferences) ---

  // Key untuk SharedPreferences
  static const String _todoKey = 'todoList';

  // Menyimpan List<Todo> ke SharedPreferences
  Future<void> _saveTodos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todosJson = _todos.map((todo) => todo.toJson()).toList();
      final todosString = jsonEncode(todosJson);
      await prefs.setString(_todoKey, todosString);
    } catch (e) {
      if (mounted) {
        _showSnackbar('Gagal menyimpan data: $e');
      }
    }
  }

  // Memuat List<Todo> dari SharedPreferences
  Future<void> _loadTodos() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final todosString = prefs.getString(_todoKey);

      if (todosString != null) {
        final todosJson = jsonDecode(todosString) as List<dynamic>;
        setState(() {
          _todos = todosJson.map((json) => Todo.fromJson(json)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        _showSnackbar('Gagal memuat data: $e');
      }
    }
  }

  // --- 3. OPERASI CRUD ---

  // Tambah Todo
  void _addTodo(String title) {
    setState(() {
      _todos.add(Todo(
        id: _uuid.v4(),
        title: title,
        createdAt: DateTime.now(),
      ));
    });
    _saveTodos();
  }

  // Tandai/Toggle Status Selesai
  void _toggleTodoStatus(int index) {
    setState(() {
      final todo = _todos[index];
      _todos[index] = todo.copyWith(isCompleted: !todo.isCompleted);
    });
    _saveTodos();
  }

  // Hapus Todo
  void _deleteTodo(int index) {
    setState(() {
      _todos.removeAt(index);
    });
    _saveTodos();
    _showSnackbar('Tugas dihapus.');
  }

  // Edit Todo
  void _editTodo(int index, String newTitle) {
    setState(() {
      final todo = _todos[index];
      _todos[index] = todo.copyWith(title: newTitle);
    });
    _saveTodos();
  }

  // --- 4. FILTERING ---

  List<Todo> get _filteredTodos {
    switch (_filter) {
      case TodoFilter.completed:
        return _todos.where((todo) => todo.isCompleted).toList();
      case TodoFilter.incomplete:
        return _todos.where((todo) => !todo.isCompleted).toList();
      case TodoFilter.all:
        return _todos;
    }
  }

  // --- 5. UI/DIALOGS ---

  // Menampilkan Snackbar
  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Dialog untuk Tambah/Edit Todo
  void _showTodoDialog({Todo? todo, int? index}) {
    final isEdit = todo != null;
    final TextEditingController controller = TextEditingController(text: isEdit ? todo.title : '');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(isEdit ? 'Edit Tugas' : 'Tambah Tugas Baru'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama Tugas',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              if (value.trim().isNotEmpty) {
                if (isEdit && index != null) {
                  _editTodo(index, value.trim());
                  _showSnackbar('Tugas diperbarui!');
                } else {
                  _addTodo(value.trim());
                  _showSnackbar('Tugas ditambahkan!');
                }
                Navigator.pop(context);
              }
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  if (isEdit && index != null) {
                    _editTodo(index, controller.text.trim());
                    _showSnackbar('Tugas diperbarui!');
                  } else {
                    _addTodo(controller.text.trim());
                    _showSnackbar('Tugas ditambahkan!');
                  }
                  Navigator.pop(context);
                }
              },
              child: Text(isEdit ? 'Simpan Perubahan' : 'Tambah'),
            ),
          ],
        );
      },
    );
  }

  // Dialog Konfirmasi Hapus
  void _showDeleteConfirmation(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tugas'),
        content: Text('Yakin ingin menghapus tugas "${_filteredTodos[index].title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () {
              final originalIndex = _todos.indexOf(_filteredTodos[index]);
              if (originalIndex != -1) {
                _deleteTodo(originalIndex);
              }
              Navigator.pop(context);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }


  // --- 6. WIDGET BUILD ---

  @override
  Widget build(BuildContext context) {
    final displayTodos = _filteredTodos;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Todo List Saya'),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        elevation: 4,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat Ulang Data',
            onPressed: _loadTodos,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Section
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildFilterButton('Semua', TodoFilter.all),
                _buildFilterButton('Belum Selesai', TodoFilter.incomplete),
                _buildFilterButton('Selesai', TodoFilter.completed),
              ],
            ),
          ),
          // List View
          Expanded(
            child: displayTodos.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.playlist_add_check,
                          size: 80,
                          color: Colors.blue.shade200,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _filter == TodoFilter.all
                              ? 'Belum ada tugas!'
                              : 'Tidak ada tugas yang ${_filter == TodoFilter.completed ? 'Selesai' : 'Belum Selesai'}.',
                          style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: displayTodos.length,
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    itemBuilder: (context, index) {
                      final todo = displayTodos[index];

                      // Mendapatkan index asli di list _todos agar update bisa dilakukan
                      final originalIndex = _todos.indexOf(todo);

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: todo.isCompleted
                              ? BorderSide(color: Colors.green.shade400, width: 2)
                              : BorderSide(color: Colors.blue.shade100, width: 1),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                          leading: Checkbox(
                            value: todo.isCompleted,
                            onChanged: (_) {
                              // Pastikan originalIndex ditemukan sebelum toggle
                              if (originalIndex != -1) {
                                _toggleTodoStatus(originalIndex);
                              }
                            },
                            activeColor: Colors.green,
                          ),
                          title: Text(
                            todo.title,
                            style: TextStyle(
                              decoration: todo.isCompleted
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              fontWeight: FontWeight.w500,
                              color: todo.isCompleted ? Colors.grey.shade700 : Colors.black,
                            ),
                          ),
                          subtitle: Text(
                            'Dibuat: ${todo.createdAt.day}/${todo.createdAt.month}/${todo.createdAt.year}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                tooltip: 'Edit',
                                onPressed: () {
                                  if (originalIndex != -1) {
                                    _showTodoDialog(todo: todo, index: originalIndex);
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                tooltip: 'Hapus',
                                onPressed: () => _showDeleteConfirmation(index),
                              ),
                            ],
                          ),
                          onTap: () {
                            if (originalIndex != -1) {
                              _toggleTodoStatus(originalIndex);
                            }
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTodoDialog(),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
        tooltip: 'Tambah Tugas',
        child: const Icon(Icons.add),
      ),
    );
  }

  // Widget Pembantu untuk Tombol Filter
  Widget _buildFilterButton(String text, TodoFilter filter) {
    final isSelected = _filter == filter;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _filter = filter;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? Colors.blue.shade800 : Colors.grey.shade200,
        foregroundColor: isSelected ? Colors.white : Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        elevation: isSelected ? 4 : 0,
      ),
      child: Text(text),
    );
  }
}