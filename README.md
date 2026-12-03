# Sororidade em Jogo + Violência Digital (versão do evento)

Cópia do app Sororidade em Jogo com o conteúdo de Violência Digital do outro grupo
incorporado. O projeto original continua separado e não foi alterado.

## O que foi juntado

A barra de baixo do app ganhou a aba Proteção, entre Trilha e Perfil. Ela tem uma
barra própria no topo que separa o conteúdo do outro grupo em cinco partes
(Início, Histórias, Detetive, Provas e Ajuda):

- página inicial da área, com a missão Detetive Virtual, os cartões "Vamos entender a
  violência digital?", a prévia da biblioteca, como guardar provas digitais e os
  contatos de ajuda (190, 180, 181 e SaferNet, que abrem a ligação ou o site);
- biblioteca com as 33 histórias em quadrinhos, busca por tema e filtro por assunto;
- leitor da história, com zoom no quadrinho, as falas em texto, orientações e
  referências;
- quiz Detetive Virtual com os 6 níveis e as 33 perguntas, estrelas por acerto e o
  botão para rever o quadrinho de cada pergunta.

O código novo está em `lib/violencia_digital/` e as imagens em
`assets/violencia_digital/`. O editor de imagens que existia no site não foi trazido,
porque era uma ferramenta de edição da página e não conteúdo.

## Missões, gemas e XP

A barra de baixo tem a aba Missões, entre Trilha e Proteção. Ali ficam:

- 4 missões diárias, que renovam à meia-noite: concluir uma lição, tirar 3 estrelas
  numa lição, responder 3 missões do Detetive Virtual e ler uma história;
- 8 missões da jornada, que valem uma vez só (concluir lições, estudar 3 dias
  seguidos, terminar um nível do Detetive, ler 10 histórias, comprar na loja...).

Cada missão concluída mostra o botão Resgatar, que dá gemas (somadas ao saldo da
loja) e XP. A cada 100 XP a aluna sobe um nível; o nível e o XP aparecem também no
Perfil. O botão Ir leva para onde a missão é feita. O ícone da aba mostra quantas
recompensas estão esperando. As missões ficam em `lib/app/missoes.dart`.

## Certificado digital

Quem conclui todas as lições da trilha (as 10 do app e as criadas pela área
administrativa) ganha um certificado digital. Ele aparece no fim da trilha (o
cadeado vira uma medalha) e em Perfil > Meu certificado, com o botão para baixar
em PDF.

O servidor confere se todas as lições foram feitas antes de emitir. Cada
certificado tem um código (tipo `K7QM-3XPA`) impresso no PDF; qualquer pessoa pode
conferir se ele é verdadeiro em `/api/certificados/<código>`. A tela está em
`lib/screens/certificado.dart`.

## Área administrativa

Contas de administradora veem o ícone de escudo no topo da trilha e a opção
"Área administrativa" no Perfil. Ali há duas abas:

- **Usuárias**: lista todas as contas (com quantas lições cada uma fez e se já
  tem certificado), cria contas novas, define uma nova senha, dá ou tira o acesso
  de admin e exclui contas (junto com todo o progresso).
- **Lições**: lista a trilha e cria lições novas, que entram depois das lições do
  app. A lição pode ser de **texto** (o texto aparece antes das perguntas) ou de
  **vídeo** (o vídeo é enviado na hora, MP4 ou WebM até 80 MB, com um resumo
  opcional). Depois vêm as perguntas, cada uma com 2 a 4 alternativas e a certa
  marcada. As lições criadas aqui podem ser excluídas; as do app, não.

Os vídeos enviados ficam no próprio PostgreSQL (tabela `videos`), para não se
perderem a cada deploy no Render. O código está em `lib/admin/`.

**Como criar a primeira administradora:** defina a variável `ADMIN_EMAILS` na
API com um ou mais e-mails separados por vírgula. Essas contas viram admin quando
a API sobe (se já existirem) ou quando se cadastram. Depois disso, as próprias
admins podem dar acesso a outras pessoas pelo app.

```
ADMIN_EMAILS=professora@escola.com dart run bin/servidor.dart
```

## Banco de dados (PostgreSQL)

Esta versão não usa o Firebase: contas, progresso da trilha, perfil e o quiz
Detetive Virtual ficam num PostgreSQL próprio, através de uma API em Dart na pasta
`server/`. Assim o Firebase do app original não recebe nada desta versão.

Tabelas: `usuarias`, `sessoes`, `perfis`, `tentativas`, `respostas_detetive`,
`historias_lidas`, `missoes_resgatadas`, `licoes`, `videos` e `certificados`.
Elas são criadas sozinhas quando a API sobe. As senhas ficam com hash PBKDF2.

Como o login agora é próprio, saíram o "Entrar com Google" e o "Esqueci minha
senha" (que mandava e-mail pelo Firebase). A troca de senha fica em
Configurações, digitando a senha atual e a nova.

## Como rodar

São três terminais:

```
# 1. Banco (cria um PostgreSQL em server/.dados-postgres, porta 5433, sem sudo)
server/banco.sh

# 2. API (porta 8787, rotas em /api)
cd server && dart pub get && dart run bin/servidor.dart

# 3. App
flutter pub get
flutter run -d chrome
```

Para usar outro PostgreSQL, defina `DATABASE_URL` antes de subir a API, por exemplo
`DATABASE_URL=postgresql://usuario:senha@host:5432/banco dart run bin/servidor.dart`.

O app procura a API em `http://localhost:8787/api` (no emulador Android, em
`http://10.0.2.2:8787/api`). Num celular de verdade, passe o IP do computador:

```
flutter run --dart-define=API_URL=http://192.168.0.10:8787/api
```

Para desligar o banco: `server/banco.sh parar`.

O pacote `url_launcher` foi adicionado para as ligações e os links. O nome do pacote
Android continua o mesmo do app original, então instalar esta versão no celular
substitui a outra.

## Hospedagem (versão web)

Na versão hospedada um único servidor entrega o site e a API: o site fica em `/` e a
API em `/api`, no mesmo endereço. O `Dockerfile` da raiz compila o Flutter web (com
`API_URL=/api`) e a API, e a imagem final só precisa da variável `DATABASE_URL`.

Para testar a mesma coisa sem Docker:

```
flutter build web --release --dart-define=API_URL=/api
cd server && WEB_DIR=../build/web dart run bin/servidor.dart
# abra http://localhost:8787
```

### No Render (render.yaml)

1. Suba este projeto para um repositório no GitHub.
2. No Render: New > Blueprint, escolha o repositório. O `render.yaml` cria o banco
   PostgreSQL e o serviço web, e já liga um ao outro.
3. O primeiro build demora (baixa o Flutter). Depois o site fica em
   `https://sororidade-em-jogo.onrender.com` (ou o nome que o Render der).

No plano grátis o serviço dorme depois de 15 minutos sem acesso (a primeira visita
depois disso leva cerca de 1 minuto) e o banco grátis expira em 30 dias. Para o
dia do evento, vale passar o serviço para o plano pago mais barato.

### Em outro lugar

Qualquer serviço que rode Docker funciona (Railway, Fly.io, um VPS...). Basta
definir `DATABASE_URL` com a URL do PostgreSQL (e `ADMIN_EMAILS`, para ter a primeira admin). Sem `sslmode` na URL a conexão usa
SSL; para um banco sem SSL, acrescente `?sslmode=disable`. O servidor escuta na
porta da variável `PORT` (padrão 8080 na imagem).
