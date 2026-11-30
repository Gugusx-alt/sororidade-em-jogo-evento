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
  // Quem pode abrir a área administrativa
  'ALTER TABLE usuarias ADD COLUMN IF NOT EXISTS admin BOOLEAN NOT NULL DEFAULT false',
  // Vídeos enviados pela área administrativa. Ficam no próprio banco para não
  // se perderem a cada deploy (o disco do Render é apagado).
  '''
  CREATE TABLE IF NOT EXISTS videos (
    id        SERIAL PRIMARY KEY,
    nome      TEXT NOT NULL,
    tipo      TEXT NOT NULL,
    dados     BYTEA NOT NULL,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  // Sem compressão, o PostgreSQL consegue ler só um pedaço do vídeo
  // (necessário para o navegador avançar e voltar no vídeo).
  'ALTER TABLE videos ALTER COLUMN dados SET STORAGE EXTERNAL',
  // Lições criadas pela área administrativa. Elas entram na trilha depois das
  // lições fixas do app; o lesson_id delas em "tentativas" é 1000 + id.
  '''
  CREATE TABLE IF NOT EXISTS licoes (
    id        SERIAL PRIMARY KEY,
    titulo    TEXT NOT NULL,
    tipo      TEXT NOT NULL CHECK (tipo IN ('texto', 'video')),
    conteudo  TEXT NOT NULL DEFAULT '',
    video_id  INTEGER REFERENCES videos(id) ON DELETE SET NULL,
    perguntas JSONB NOT NULL,
    criado_em TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  // Certificado de quem concluiu a trilha inteira (um por aluna)
  '''
  CREATE TABLE IF NOT EXISTS certificados (
    usuaria_id INTEGER PRIMARY KEY REFERENCES usuarias(id) ON DELETE CASCADE,
    codigo     TEXT NOT NULL UNIQUE,
    emitido_em TIMESTAMPTZ NOT NULL DEFAULT now()
  )
  ''',
  // Vídeos enviados há mais de um dia que nenhuma lição usa (o admin enviou o
  // vídeo mas desistiu de salvar a lição).
  '''
  DELETE FROM videos WHERE criado_em < now() - interval '1 day'
    AND id NOT IN (SELECT video_id FROM licoes WHERE video_id IS NOT NULL)
  ''',
];

// [admins]: e-mails que viram administradores ao subir o servidor
// (variável ADMIN_EMAILS). É assim que o primeiro admin é criado.
Future<Pool> abrirBanco(String url, {Set<String> admins = const {}}) async {
  final pool = Pool.withUrl(url);
  for (final comando in _esquema) {
    await pool.execute(comando);
  }
  if (admins.isNotEmpty) {
    await pool.execute(
      Sql.named('UPDATE usuarias SET admin = true WHERE email = ANY(@emails)'),
      parameters: {'emails': TypedValue(Type.textArray, admins.toList())},
    );
  }
  return pool;
}
