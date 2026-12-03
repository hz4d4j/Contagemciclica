# Project memory

## Product intent & audience

- Sistema interno com múltiplas abas/telas, voltado à Nexteer Automotive.
- Funcionalidade em andamento: adição e integração de suporte a arquivos Excel (importação XLS/XLSX).
- Público: usuários internos da Nexteer (ferramenta corporativa).

## Brand personality & voice

- Marca: Nexteer Automotive.
- Identidade visual orientada pelas cores institucionais: vermelho, branco e cinza.
- Comunicação direta e funcional, em português.

## Visual design & UX direction

- Cabeçalho de todas as abas usa vermelho Nexteer com leve degradê.
- Textos e links do cabeçalho em branco.
- Faixa cinza na borda inferior do cabeçalho.
- Item de menu ativo recebe linha branca embaixo.
- Botão de alternância de tema: borda branca, cores invertidas no hover.
- Deve funcionar corretamente em temas claro e escuro (leitura e contraste preservados).
- Framework: DEFAULT_TO_DEV.

## Decisions, constraints & rationale

- Aplicar identidade Nexteer (vermelho/branco/cinza) de forma global no cabeçalho.
- Manter leitura e contraste em ambos os temas claro e escuro.
- Dependência `xlsx` atualizada de ^0.18.5 para 0.20.3 via CDN oficial do SheetJS (`https://cdn.sheetjs.com/xlsx-0.20.3/xlsx-0.20.3.tgz`), como correção para CVE-2024-22363 — fixado com `--save-exact` em `package.json` e `package-lock.json` regenerado apontando à URL do CDN (pacote não publicado no npm público; não usar resolução por caminho de arquivo local).
- Código e importações XLS/XLSX preservados; alteração limitada aos dois manifests.
- Build Catalyst (`npm run build`) passou; 23/23 testes sem regressões. Bundle de importação Excel cresceu ~30 KB (370 KB vs 339 KB), esperado pela 0.20.3.
- Restrições recorrentes: sem deploy, sem alterações em banco ou autenticação, sem commitar artefatos gerados (`.gitignore` cobre).

## Open questions & assumptions

- Não houve teste no navegador; apenas validação por compilação e testes.
- Códigos hex exatos das cores Nexteer ainda não definidos/documentados.
- Comportamento do cabeçalho em resoluções menores (responsividade) não validado.
- Ambiente não é repositório Git (sem remote/histórico); sincronização com GitHub main fica pendente de conexão do projeto.