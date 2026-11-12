import 'package:postgres/postgres.dart';

// Tabelas da versão do evento. São criadas sozinhas quando o servidor sobe.
const _esquema = [
  '''
  CREATE TABLE IF NOT EXISTS usuarias (
    id         SERIAL PRIMARY KEY,
    nome       TEXT NOT NULL,
    email      TEXT NOT NULL UNIQUE,
    senha_hash TEXT NOT NULL,
    criado_em  TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  '''
  CREATE TABLE IF NOT EXISTS sessoes (
    token_hash TEXT PRIMARY KEY,
    usuaria_id INTEGER NOT NULL REFERENCES usuarias(id) ON DELETE CASCADE,
    criado_em  TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  // Avatar, roupinhas, gemas gastas e configurações (mesmo formato do app)
  '''
  CREATE TABLE IF NOT EXISTS perfis (
    usuaria_id    INTEGER PRIMARY KEY REFERENCES usuarias(id) ON DELETE CASCADE,
    dados         JSONB NOT NULL DEFAULT '{}'::jsonb,
    atualizado_em TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  // Uma linha por lição concluída na trilha
  '''
  CREATE TABLE IF NOT EXISTS tentativas (
    id         SERIAL PRIMARY KEY,
    usuaria_id INTEGER NOT NULL REFERENCES usuarias(id) ON DELETE CASCADE,
    lesson_id  INTEGER NOT NULL,
    erros      INTEGER NOT NULL,
    data       TEXT NOT NULL,
    criado_em  TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  'CREATE INDEX IF NOT EXISTS tentativas_usuaria ON tentativas(usuaria_id)',
  // Respostas do quiz Detetive Virtual (aba Proteção)
  '''
  CREATE TABLE IF NOT EXISTS respostas_detetive (
    usuaria_id  INTEGER NOT NULL REFERENCES usuarias(id) ON DELETE CASCADE,
    nivel       INTEGER NOT NULL,
    ordem       INTEGER NOT NULL,
    alternativa INTEGER NOT NULL,
    PRIMARY KEY (usuaria_id, nivel, ordem)
  )
  ''',
  // Hora de cada resposta, para as missões diárias
  'ALTER TABLE respostas_detetive '
      'ADD COLUMN IF NOT EXISTS respondido_em TIMESTAMPTZ NOT NULL DEFAULT now()',
  // Histórias abertas na biblioteca (uma linha por leitura)
  '''
  CREATE TABLE IF NOT EXISTS historias_lidas (
    id         SERIAL PRIMARY KEY,
    usuaria_id INTEGER NOT NULL REFERENCES usuarias(id) ON DELETE CASCADE,
    historia   INTEGER NOT NULL,
    lida_em    TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  'CREATE INDEX IF NOT EXISTS historias_lidas_usuaria ON historias_lidas(usuaria_id)',
  // Recompensas de missões já resgatadas. "periodo" é o dia (AAAA-MM-DD) nas
  // missões diárias e "sempre" nas missões da jornada.
  '''
  CREATE TABLE IF NOT EXISTS missoes_resgatadas (
    usuaria_id   INTEGER NOT NULL REFERENCES usuarias(id) ON DELETE CASCADE,
    missao_id    TEXT NOT NULL,
    periodo      TEXT NOT NULL,
    gemas        INTEGER NOT NULL,
    xp           INTEGER NOT NULL,
    resgatado_em TIMESTAMPTZ NOT NULL DEFAULT now(),
    PRIMARY KEY (usuaria_id, missao_id, periodo)
  )
  ''',
];

Future<Pool> abrirBanco(String url) async {
  final pool = Pool.withUrl(url);
  for (final comando in _esquema) {
    await pool.execute(comando);
  }
  return pool;
}
