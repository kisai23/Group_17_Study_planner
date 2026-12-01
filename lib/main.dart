import 'package:flutter/material.dart';

import 'database_helper.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'My Study Planner',
      home: HomeScreen(),
    );
  }
}

// SUMMARY CARD
class SummaryCard extends StatelessWidget {
  final String title;
  final String value;

  const SummaryCard({super.key, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(title, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// ADD GOAL SCREEN
class AddGoalScreen extends StatefulWidget {
  const AddGoalScreen({super.key});

  @override
  State<AddGoalScreen> createState() => _AddGoalScreenState();
}

class _AddGoalScreenState extends State<AddGoalScreen> {
  final TextEditingController subjectController = TextEditingController();

  final TextEditingController hoursController = TextEditingController();

  String? errorMessage;

  void save() {
    final subject = subjectController.text.trim();
    final hours = int.tryParse(hoursController.text.trim());

    if (subject.isEmpty) {
      setState(() => errorMessage = 'Please enter a subject.');
      return;
    }

    if (hours == null || hours <= 0) {
      setState(() {
        errorMessage = 'Hours must be greater than 0.';
      });
      return;
    }

    Navigator.pop(context, {'subject': subject, 'hours': hours, 'done': false});
  }

  @override
  void dispose() {
    subjectController.dispose();
    hoursController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Goal')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: subjectController,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            TextField(
              controller: hoursController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Hours'),
            ),
            if (errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  errorMessage!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

// HOME SCREEN
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Map<String, dynamic>> goals = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadGoals();
  }

  Future<void> loadGoals() async {
    try {
      final saved = await getGoals();

      if (!mounted) return;

      setState(() {
        goals.clear();
        goals.addAll(saved);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);
      showMessage('Could not load goals: $e');
    }
  }

  int get totalHours {
    return goals.fold<int>(0, (sum, goal) => sum + (goal['hours'] as int));
  }

  int get completedCount {
    return goals.where((goal) => goal['done'] == true).length;
  }

  int get remainingCount {
    return goals.length - completedCount;
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> openAddScreen() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const AddGoalScreen()),
    );

    if (result == null) return;

    try {
      final id = await insertGoal(result);
      result['id'] = id;

      if (!mounted) return;

      setState(() {
        goals.add(result);
      });

      showMessage('Goal saved in MySQL successfully.');
    } catch (e) {
      showMessage('Could not save goal: $e');
    }
  }

  Future<void> toggleGoal(int index) async {
    final goal = goals[index];
    final newDone = !(goal['done'] as bool);

    try {
      await updateGoal(goal['id'] as int, newDone);

      if (!mounted) return;

      setState(() {
        goal['done'] = newDone;
      });
    } catch (e) {
      showMessage('Could not update goal: $e');
    }
  }

  Future<void> removeGoal(int index) async {
    final goal = goals[index];

    try {
      await deleteGoal(goal['id'] as int);

      if (!mounted) return;

      setState(() {
        goals.removeAt(index);
      });

      showMessage('Goal deleted successfully.');
    } catch (e) {
      showMessage('Could not delete goal: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Study Planner'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: loadGoals),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SummaryCard(
                        title: 'Total hours',
                        value: '$totalHours',
                      ),
                    ),
                    Expanded(
                      child: SummaryCard(
                        title: 'Completed',
                        value: '$completedCount',
                      ),
                    ),
                    Expanded(
                      child: SummaryCard(
                        title: 'Remaining',
                        value: '$remainingCount',
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: goals.isEmpty
                      ? const Center(
                          child: Text('No goals yet. Tap + to add one.'),
                        )
                      : ListView.builder(
                          itemCount: goals.length,
                          itemBuilder: (context, index) {
                            final goal = goals[index];
                            final bool done = goal['done'] as bool;

                            return Card(
                              child: ListTile(
                                leading: Checkbox(
                                  value: done,
                                  onChanged: (_) => toggleGoal(index),
                                ),
                                title: Text(
                                  goal['subject'],
                                  style: TextStyle(
                                    decoration: done
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                ),
                                subtitle: Text('${goal['hours']} hours'),
                                trailing: IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () => removeGoal(index),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: openAddScreen,
        child: const Icon(Icons.add),
      ),
    );
  }
}
