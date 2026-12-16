
import '../pack_repository.dart';
import '../../../models/pack.dart';
import '../../../models/question.dart';

class FakePackRepository implements PackRepository {
  final Map<String, Pack> _packs = {
    'pack1': Pack(
      id: 'pack1',
      creatorId: 'user1',
      title: 'General Science Pack',
      description: 'Fun trivia on basic biology, chemistry, and physics.',
      questions: [
        Question(
          id: 'q10',
          text: 'What gas do plants absorb?',
          options: ['Oxygen', 'Carbon Dioxide', 'Nitrogen', 'Hydrogen'],
          correctAnswer: 'Carbon Dioxide',
          category: 'Science',
          difficulty: 'easy',
        ),
        Question(
          id: 'q11',
          text: 'Which planet is known as the Red Planet?',
          options: ['Venus', 'Mars', 'Jupiter', 'Mercury'],
          correctAnswer: 'Mars',
          category: 'Science',
          difficulty: 'easy',
        ),
        Question(
          id: 'q12',
          text: 'What is the chemical symbol for water?',
          options: ['CO2', 'O2', 'H2O', 'NaCl'],
          correctAnswer: 'H2O',
          category: 'Science',
          difficulty: 'easy',
        ),
        Question(
          id: 'q13',
          text: 'Which part of the cell contains genetic material?',
          options: ['Nucleus', 'Membrane', 'Cytoplasm', 'Ribosome'],
          correctAnswer: 'Nucleus',
          category: 'Science',
          difficulty: 'easy',
        ),
        Question(
          id: 'q14',
          text: 'What force keeps planets in orbit around the Sun?',
          options: ['Friction', 'Magnetism', 'Gravity', 'Electricity'],
          correctAnswer: 'Gravity',
          category: 'Science',
          difficulty: 'medium',
        ),
        Question(
          id: 'q15',
          text: 'What is the chemical symbol for gold?',
          options: ['Ag', 'Au', 'Fe', 'Go'],
          correctAnswer: 'Au',
          category: 'Science',
          difficulty: 'medium',
        ),
        Question(
          id: 'q16',
          text: 'Which gas makes up most of Earth’s atmosphere?',
          options: ['Oxygen', 'Carbon Dioxide', 'Nitrogen', 'Hydrogen'],
          correctAnswer: 'Nitrogen',
          category: 'Science',
          difficulty: 'medium',
        ),
        Question(
          id: 'q17',
          text: 'What is the SI unit of electric current?',
          options: ['Volt', 'Watt', 'Ampere', 'Ohm'],
          correctAnswer: 'Ampere',
          category: 'Science',
          difficulty: 'medium',
        ),
        Question(
          id: 'q18',
          text: 'Which scientist proposed the three laws of motion?',
          options: [
            'Albert Einstein',
            'Isaac Newton',
            'Galileo Galilei',
            'Nikola Tesla',
          ],
          correctAnswer: 'Isaac Newton',
          category: 'Science',
          difficulty: 'hard',
        ),
        Question(
          id: 'q19',
          text: 'What is the approximate speed of light in a vacuum?',
          options: [
            '300,000 km/s',
            '150,000 km/s',
            '30,000 km/s',
            '3,000 km/s',
          ],
          correctAnswer: '300,000 km/s',
          category: 'Science',
          difficulty: 'hard',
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
  @override
  Future<void> updatePack(Pack pack) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _packs[pack.id] = pack;
  }
}
