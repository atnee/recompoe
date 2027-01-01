# Backup na nuvem do Recompõe (Supabase)

O backup é opcional. Quem não liga continua com tudo só no próprio celular. Quem liga faz login com um código enviado por e-mail, autoriza o envio dos dados e pode desligar ou excluir tudo pelo app.

## Configurar (uma vez só)

1. Crie uma conta em https://supabase.com e um projeto novo. Em **Region**, escolha **South America (São Paulo)**. Guarde a senha do banco que ele pedir.
2. No projeto, abra **SQL Editor > New query**, cole todo o conteúdo de `schema.sql` (desta pasta) e clique em **Run**. Deve aparecer "Success".
3. Em **Authentication > Sign In / Providers > Email**, deixe o login por e-mail ligado.
4. Em **Authentication > Emails > Templates > Magic Link**, troque o texto do e-mail para mostrar o código de 6 dígitos, por exemplo:

   ```
   <h2>Seu código do Recompõe</h2>
   <p>Digite este código no app: <strong>{{ .Token }}</strong></p>
   <p>Se você não pediu, ignore este e-mail.</p>
   ```

5. Em **Project Settings > API**, copie a **Project URL** e a chave **publishable** (em projetos antigos, **anon public**).
6. Coloque os dois valores no arquivo `config.js` da raiz do repositório:

   ```js
   window.RECOMPOE_SB_URL = 'https://SEU-PROJETO.supabase.co';
   window.RECOMPOE_SB_KEY = 'sb_publishable_...';
   ```

   A chave publishable (ou anon) pode ficar pública: as regras do banco (Row Level Security, no `schema.sql`) só deixam cada pessoa ler e gravar as próprias linhas. Nunca coloque no site a chave **secret** (ou **service_role**).

## Aluno e professor

Depois do `schema.sql`, rode também `aluno-professor.sql` em **SQL Editor > New query**. Pode rodar mais de uma vez sem perder dados.

Ele cria `vinculos`, `fichas_enviadas` e `treinos_compartilhados`. O professor cria um convite (vale 7 dias, serve uma vez) e o aluno aceita pelo link ou pelo código. Cada aluno tem um professor por vez. O professor só lê treinos se o aluno ligar "Mostrar meus treinos", e só os feitos depois do aceite; peso, exames, água e alimentação nunca são compartilhados. Desligar a opção ou encerrar o vínculo apaga os treinos compartilhados. Ao encerrar, as fichas recebidas continuam no app do aluno.

## Antes de divulgar

Teste a entrada com um e-mail que nunca usou o app. Se chegar um link em vez do código, coloque `{{ .Token }}` também no modelo **Authentication > Emails > Templates > Confirm signup**.


O servidor de e-mail que vem com o Supabase tem limite baixo de envios por hora e serve para testes. Para várias pessoas entrando, configure um SMTP próprio em **Authentication > Emails > SMTP Settings** (por exemplo Resend, Brevo ou o e-mail do seu domínio).

No plano gratuito, o projeto é pausado depois de uma semana sem uso e não tem backup automático do banco. Com pessoas usando todo dia ele não pausa; se pausar, basta reativar no painel.

## O que fica no banco

`perfis`, `exames`, `exercicios_proprios`, `fichas`, `fichas_exercicios`, `treinos`, `series`, `agua`, `alimentos_proprios` e `refeicoes`, todas ligadas ao usuário. A função `excluir_minha_conta()` apaga o usuário e, em cascata, todos os dados dele; o botão "Excluir meus dados da nuvem" do app chama essa função.

## Login e tipo de uso

O app abre numa tela de entrada: a pessoa digita o e-mail, recebe o código e, no primeiro acesso, escolhe se é **aluno** ou **profissional**. Essa escolha fica no próprio usuário do Supabase (`user_metadata.tipo`), sem tabela nova. Entrar não liga o backup: os dados continuam no aparelho até a pessoa autorizar o envio em Ajustes > Conta e backup. O perfil só muda a tela: ele não dá acesso a dado de ninguém.
