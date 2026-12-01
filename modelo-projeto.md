# {{PROJETO}}

## Como trabalhar aqui
Todo item segue o fluxo completo: refina (`architect` ou `planner`) > desenvolve > testa > corrige o que os
testes pegaram > revisa (`code-reviewer`, `security-reviewer`; `ux-ui-reviewer` quando há tela) > corrige o que
os revisores pegaram. Use os agentes instalados em `.claude/agents/`; se um deles não estiver lá, diga e siga.

## Quando precisar de uma decisão do dono
Não fique parado no terminal. Crie um cartão; a resposta chega nesta sessão como mensagem quando você estiver livre:

    {{CARTAO}} "pergunta curta" "opção A" "opção B"

Enquanto espera, adiante o que não depende da resposta. Só o dono decide: escrita em dado de produção, credencial,
dinheiro, regra de negócio, gasto e qualquer coisa irreversível.

## Máquina compartilhada
Uma carga pesada por vez (suíte, build, migração), paralelismo baixo e explícito. Olhe `uptime` e `free -h` antes.
