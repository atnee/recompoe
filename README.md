# Recompõe

App pessoal de bioimpedância (Evolt 360), treino com carga, água e alimentação. Funciona no navegador e pode ser instalado na tela inicial do Android e do iPhone, sem loja.

Os dados ficam no aparelho de quem usa. Só vão para o servidor se a pessoa ligar o backup na nuvem ou, tendo um professor, a opção de mostrar os treinos a ele. A configuração do servidor está em `supabase/LEIA-ME.md`.

## Publicar no GitHub Pages (uma vez só)

1. No GitHub, crie um repositório **público** chamado `recompoe` (sem README).
2. Na página do repositório, clique em **uploading an existing file** e arraste **todo o conteúdo** desta pasta (index.html, sw.js, manifest.webmanifest e as pastas icons e lib). Clique em **Commit changes**.
3. Vá em **Settings > Pages**. Em *Build and deployment*, escolha **Deploy from a branch**, branch **main**, pasta **/ (root)**, e salve.
4. Em um ou dois minutos o app fica em: `https://atnee.github.io/recompoe/`

## Instalar no celular

**Android (Chrome):** abra o link. Aparece o aviso "Instale o Recompõe" no topo do app; toque em Instalar. Se não aparecer, use o menu ⋮ > *Instalar app* ou *Adicionar à tela inicial*.

**iPhone (Safari):** abra o link no **Safari**, toque em **Compartilhar** (quadrado com seta) e depois em **Adicionar à Tela de Início**.

Depois de instalado, o app abre em tela cheia, com ícone próprio, e funciona sem internet.

## Atualizar

Substitua o `index.html` no repositório (Add file > Upload files). O app instalado pega a versão nova na próxima vez que for aberto com internet.

## Vídeos dos exercícios

O botão *Ver como faz* abre o vídeo no player oficial do YouTube, só quando a pessoa toca. Os vídeos são dos canais creditados na tela e ficam na lista `VID`, no `index.html`. Em *Usar outro vídeo* dá para trocar por qualquer link do YouTube; o que o professor escolher vai junto com a ficha.

## Lembretes de água

Toque em *Diário > Lembretes de água > Testar lembrete* e autorize as notificações. Os lembretes aparecem enquanto o app está aberto ou minimizado há pouco tempo. No iPhone, notificações só funcionam com o app instalado na tela inicial.

## Levar os dados para outro aparelho

*Ajustes > Backup em texto*: copie o texto num aparelho e cole no outro.
