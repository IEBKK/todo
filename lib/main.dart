import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TodoApp());
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF6750A4);
    return MaterialApp(
      title: 'ToDo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: seed,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: seed,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      home: const TodoHomePage(),
    );
  }
}

class Todo {
  Todo({required this.id, required this.title, this.done = false});

  final String id;
  String title;
  bool done;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'done': done};

  factory Todo.fromJson(Map<String, dynamic> j) => Todo(
        id: j['id'] as String,
        title: j['title'] as String,
        done: (j['done'] as bool?) ?? false,
      );
}

class TodoHomePage extends StatefulWidget {
  const TodoHomePage({super.key});

  @override
  State<TodoHomePage> createState() => _TodoHomePageState();
}

class _TodoHomePageState extends State<TodoHomePage> {
  static const _storageKey = 'todos.v1';

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<Todo> _todos = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _todos = list.map(Todo.fromJson).toList();
    }
    if (!mounted) return;
    setState(() => _loaded = true);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_todos.map((t) => t.toJson()).toList()),
    );
  }

  void _add() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _todos.insert(
        0,
        Todo(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: text,
        ),
      );
    });
    _controller.clear();
    _focusNode.requestFocus();
    _save();
  }

  void _toggle(Todo t) {
    setState(() => t.done = !t.done);
    _save();
  }

  void _delete(Todo t) {
    setState(() => _todos.removeWhere((x) => x.id == t.id));
    _save();
  }

  void _clearCompleted() {
    setState(() => _todos.removeWhere((t) => t.done));
    _save();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final completed = _todos.where((t) => t.done).length;
    final total = _todos.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('할 일'),
        actions: [
          if (completed > 0)
            IconButton(
              tooltip: '완료된 항목 비우기',
              icon: const Icon(Icons.cleaning_services_outlined),
              onPressed: _clearCompleted,
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        focusNode: _focusNode,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _add(),
                        decoration: InputDecoration(
                          hintText: '할 일을 입력하세요',
                          filled: true,
                          fillColor: scheme.surfaceContainerHighest,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _add,
                      icon: const Icon(Icons.add),
                      label: const Text('추가'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (total > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$completed / $total 완료',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ),
              Expanded(
                child: !_loaded
                    ? const Center(child: CircularProgressIndicator())
                    : _todos.isEmpty
                        ? _EmptyState(scheme: scheme)
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                            itemCount: _todos.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 6),
                            itemBuilder: (context, i) {
                              final t = _todos[i];
                              return Card(
                                elevation: 0,
                                color: scheme.surfaceContainerLow,
                                margin: EdgeInsets.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  leading: Checkbox(
                                    value: t.done,
                                    onChanged: (_) => _toggle(t),
                                  ),
                                  title: Text(
                                    t.title,
                                    style: TextStyle(
                                      fontSize: 16,
                                      decoration: t.done
                                          ? TextDecoration.lineThrough
                                          : null,
                                      color: t.done
                                          ? scheme.onSurfaceVariant
                                          : scheme.onSurface,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    tooltip: '삭제',
                                    icon: Icon(
                                      Icons.close,
                                      color: scheme.outline,
                                    ),
                                    onPressed: () => _delete(t),
                                  ),
                                  onTap: () => _toggle(t),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 64, color: scheme.outline),
          const SizedBox(height: 12),
          Text(
            '할 일이 없어요',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '위에서 새 할 일을 추가해 보세요',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.outline,
                ),
          ),
        ],
      ),
    );
  }
}
