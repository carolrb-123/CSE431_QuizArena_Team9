const createPlayersTable = '''
CREATE TABLE players (
  player_id TEXT NOT NULL PRIMARY KEY,
  firebase_uid TEXT UNIQUE,
  nickname TEXT NOT NULL,
  created_at TEXT NOT NULL
);
''';

const createCategoriesTable = '''
CREATE TABLE categories (
  category_id INTEGER PRIMARY KEY,
  name TEXT NOT NULL
);
''';

const createCachedQuestionsTable = '''
CREATE TABLE cached_questions (
  question_id TEXT NOT NULL PRIMARY KEY,
  category_id INTEGER NOT NULL REFERENCES categories(category_id),
  question_text TEXT NOT NULL,
  options_json TEXT NOT NULL,
  correct_answer TEXT NOT NULL,
  difficulty TEXT NOT NULL CHECK (difficulty IN ('easy', 'medium', 'hard')),
  fetched_at TEXT NOT NULL
);
''';

const createQuestionPacksTable = '''
CREATE TABLE question_packs (
  pack_id TEXT NOT NULL PRIMARY KEY,
  owner_player_id TEXT NOT NULL REFERENCES players(player_id),
  title TEXT NOT NULL,
  description TEXT,
  cloud_id TEXT UNIQUE,
  updated_at TEXT NOT NULL,
  sync_status TEXT NOT NULL DEFAULT 'local'
);
''';

const createPackQuestionsTable = '''
CREATE TABLE pack_questions (
  pack_question_id TEXT NOT NULL PRIMARY KEY,
  pack_id TEXT NOT NULL REFERENCES question_packs(pack_id) ON DELETE CASCADE,
  question_text TEXT NOT NULL,
  options_json TEXT NOT NULL,
  correct_answer TEXT NOT NULL,
  position INTEGER NOT NULL CHECK (position >= 1),
  UNIQUE (pack_id, position)
);
''';

const createMatchesTable = '''
CREATE TABLE matches (
  match_id TEXT NOT NULL PRIMARY KEY,
  created_by_player_id TEXT NOT NULL REFERENCES players(player_id),
  category_id INTEGER REFERENCES categories(category_id),
  pack_id TEXT REFERENCES question_packs(pack_id),
  challenge_id TEXT,
  mode TEXT NOT NULL CHECK (
    mode IN ('solo', 'pass_and_play', 'challenge', 'custom_pack')
  ),
  difficulty TEXT CHECK (difficulty IN ('easy', 'medium', 'hard')),
  status TEXT NOT NULL DEFAULT 'playing' CHECK (
    status IN ('playing', 'completed', 'abandoned')
  ),
  started_at TEXT NOT NULL,
  completed_at TEXT
);
''';

// Solo games also have a participant row. Scores belong to participants.
const createMatchPlayersTable = '''
CREATE TABLE match_players (
  match_player_id TEXT NOT NULL PRIMARY KEY,
  match_id TEXT NOT NULL REFERENCES matches(match_id) ON DELETE CASCADE,
  player_id TEXT REFERENCES players(player_id),
  display_name TEXT NOT NULL COLLATE NOCASE,
  turn_order INTEGER NOT NULL CHECK (turn_order >= 1),
  score INTEGER NOT NULL DEFAULT 0,
  correct_count INTEGER NOT NULL DEFAULT 0 CHECK (correct_count >= 0),
  UNIQUE (match_id, turn_order),
  UNIQUE (match_id, player_id),
  UNIQUE (match_id, display_name)
);
''';

// Keep a snapshot so review survives cache eviction or edits to a pack.
const createMatchAnswersTable = '''
CREATE TABLE match_answers (
  match_answer_id TEXT NOT NULL PRIMARY KEY,
  match_player_id TEXT NOT NULL
    REFERENCES match_players(match_player_id) ON DELETE CASCADE,
  question_position INTEGER NOT NULL CHECK (question_position >= 1),
  source_question_id TEXT,
  question_text TEXT NOT NULL,
  options_json TEXT NOT NULL,
  correct_answer TEXT NOT NULL,
  chosen_answer TEXT,
  outcome TEXT NOT NULL CHECK (outcome IN ('answered', 'skipped', 'timed_out')),
  is_correct INTEGER NOT NULL DEFAULT 0 CHECK (is_correct IN (0, 1)),
  time_taken_ms INTEGER NOT NULL CHECK (time_taken_ms >= 0),
  points_awarded INTEGER NOT NULL DEFAULT 0,
  UNIQUE (match_player_id, question_position)
);
''';

// Reuse upload_id on every retry. Remove only after cloud acknowledgement.
const createPendingScoresTable = '''
CREATE TABLE pending_scores (
  upload_id TEXT NOT NULL PRIMARY KEY,
  match_player_id TEXT NOT NULL UNIQUE
    REFERENCES match_players(match_player_id) ON DELETE CASCADE,
  payload_json TEXT NOT NULL,
  queued_at TEXT NOT NULL,
  retry_count INTEGER NOT NULL DEFAULT 0 CHECK (retry_count >= 0),
  next_retry_at TEXT,
  last_error TEXT
);
''';

// The question-selection repository manages each player's category cycles.
const createPlayerQuestionUsageTable = '''
CREATE TABLE player_question_usage (
  player_id TEXT NOT NULL REFERENCES players(player_id),
  question_id TEXT NOT NULL
    REFERENCES cached_questions(question_id) ON DELETE CASCADE,
  cycle_number INTEGER NOT NULL CHECK (cycle_number >= 1),
  used_at TEXT NOT NULL,
  PRIMARY KEY (player_id, question_id, cycle_number)
);
''';

const createApiCacheTable = '''
CREATE TABLE api_cache (
  cache_key TEXT NOT NULL PRIMARY KEY,
  response_json TEXT NOT NULL,
  fetched_at TEXT NOT NULL,
  expires_at TEXT
);
''';

const createHomePlayDaysTable = '''
CREATE TABLE home_play_days (
  player_id TEXT NOT NULL,
  played_on TEXT NOT NULL,
  daily_completed INTEGER NOT NULL DEFAULT 0 CHECK (daily_completed IN (0, 1)),
  PRIMARY KEY (player_id, played_on)
);
''';

// Version 2 adds these to the existing version 1 players table.
const additionalTableStatements = [
  createCategoriesTable,
  createCachedQuestionsTable,
  createQuestionPacksTable,
  createPackQuestionsTable,
  createMatchesTable,
  createMatchPlayersTable,
  createMatchAnswersTable,
  createPendingScoresTable,
  createPlayerQuestionUsageTable,
  createApiCacheTable,
];

// UNIQUE and PRIMARY KEY constraints already provide their own indexes.
const createIndexStatements = [
  'CREATE INDEX idx_cached_questions_category_difficulty '
      'ON cached_questions(category_id, difficulty)',
  'CREATE INDEX idx_question_packs_owner '
      'ON question_packs(owner_player_id)',
  'CREATE INDEX idx_matches_creator_started '
      'ON matches(created_by_player_id, started_at)',
  'CREATE INDEX idx_matches_category ON matches(category_id)',
  'CREATE INDEX idx_matches_pack ON matches(pack_id)',
  'CREATE INDEX idx_matches_challenge ON matches(challenge_id)',
  'CREATE INDEX idx_match_players_player ON match_players(player_id, match_id)',
  'CREATE INDEX idx_pending_scores_retry ON pending_scores(next_retry_at)',
  'CREATE INDEX idx_question_usage_question ON player_question_usage(question_id)',
];
