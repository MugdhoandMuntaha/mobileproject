import 'package:flutter/material.dart';
import 'cgpa_advisor_view.dart';
import 'lab_generator_view.dart';
import '../../../flashcards/presentation/views/flashcards_deck_list_view.dart';

class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Academic Advisor'),
        bottom: TabBar(
          controller: _tabController,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: const [
            Tab(
              icon: Icon(Icons.show_chart),
              text: 'CGPA Advisor',
            ),
            Tab(
              icon: Icon(Icons.analytics_outlined),
              text: 'Lab Generator',
            ),
            Tab(
              icon: Icon(Icons.card_membership_outlined),
              text: 'Flashcards',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          CgpaAdvisorView(),
          LabGeneratorView(),
          FlashcardsDeckListView(),
        ],
      ),
    );
  }
}
