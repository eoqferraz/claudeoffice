# Escritório de agentes

Um escritório no navegador para as suas sessões do Claude Code. Cada projeto é uma sala com a sua equipe. Quando um agente precisa de uma decisão, ele sai da sala e vai até a sua mesa com um papel; você escolhe, e a resposta volta para a sessão.

    python3 server.py --demo      # só olhar, com dados fictícios

## Instalar
Clone, abra o Claude Code na pasta e diga **"instala"**. Ou, com `python3`, `tmux`, `ttyd` e `claude` já instalados:

    ./start.sh                    # mostra o endereço com o token

Configurações fixas (`ESCRITORIO_PROJETOS`, `ESCRITORIO_PORTA`, `ESCRITORIO_PLANTAO`, `ESCRITORIO_TAILSCALE`) vão em `~/.escritorio/ambiente`, no formato `export NOME=valor`. Se `escritorio.localhost` não abrir no seu navegador, troque por `127.0.0.1`.

Linux. Testado com Python 3.14, tmux 3.6, ttyd 1.7.7 e Claude Code 2.1.333.

## O que faz
- **Projetos:** cria a pasta, instala os agentes escolhidos em `.claude/agents` e um `CLAUDE.md` com o fluxo de trabalho.
- **Equipe:** 14 agentes prontos em `agents/`. Arquivo que você editou no projeto nunca é sobrescrito nem apagado.
- **Decisões:** a sessão roda `server.py --cartao`; a resposta é digitada nela quando fica livre. Opcional: `ESCRITORIO_PLANTAO=nome` manda tudo a uma sessão coordenadora, que você instrui a repassar.
- **Terminais, kanban e wiki** no mesmo lugar. **Memória e carga** à vista antes de abrir mais um agente.

## Segurança
Isto controla um terminal na sua máquina. Escuta só em `127.0.0.1`, exige o token do endereço e o terminal fica em um socket que só o seu usuário alcança. Não exponha na internet. Um processo do seu próprio usuário, inclusive uma sessão do Claude, consegue ler o token e os dados.

O estado das sessões vem de um formato interno do Claude Code. Se ele mudar, o estado some e nada é digitado.

## Créditos
Alguns agentes derivam do projeto ECC, de Affaan Mustafa (MIT, ver `LICENSE-ECC`). Os terminais usam [ttyd](https://github.com/tsl0922/ttyd) (MIT); `index-ttyd.html` é a página dele com um script de cópia.

Projeto independente, sem vínculo com a Anthropic.
