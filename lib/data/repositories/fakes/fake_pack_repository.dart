import '../pack_repository.dart';
import '../../../models/pack.dart';
import '../../../models/question.dart';

class FakePackRepository implements PackRepository {
  final Map<String, Pack> _packs = {
    'pack1': Pack(
      id: 'pack1',
      creatorId: 'user1',
      title: 'General Science Pack',
      description: 'Fun trivia on basic biology and physics.',
      questions: [
        Question(
          id: 'q10',
          text: 'What gas do plants absorb?',
          options: ['Oxygen', 'Carbon Dioxide', 'Nitrogen', 'Hydrogen'],
          correctAnswer: 'Carbon Dioxide',
          category: 'Science',
        ),
      ],
      playCount: 42,
    ),
  };

  @override
  Future<String> createPack(Pack pack) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final id = 'pack_${DateTime.now().millisecondsSinceEpoch}';
    _packs[id] = Pack(
      id: id,
      creatorId: pack.creatorId,
      title: pack.title,
      description: pack.description,
      questions: pack.questions,
      playCount: 0,
    );
    return id;
  }

  @override
  Future<Pack?> getPack(String packId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _packs[packId];
  }

  @override
  Future<List<Pack>> getSharedPacks() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _packs.values.toList();
  }
}