# Project memory

## Product intent & audience

- Sistema interno multi-abas para a Nexteer Automotive: gestão de inventário/contagem cíclica em CD.
- Abas principais incluem Custos, Painel de Contagem Cíclica, Calendário de Contagens, Histórico, Gráficos e visão do operador.
- Suporte a arquivos Excel (XLS/XLSX) para importação de catálogos (PN, descrição, fornecedor, classe ABC, custo em USD) já integrado; abas leem de fonte de dados única.
- Público: usuários internos da Nexteer (ferramenta corporativa).

## Brand personality & voice

- Marca: Nexteer Automotive; comunicação direta e funcional, em português.

## Visual design & UX direction

- Cabeçalho global vermelho Nexteer com leve degradê, textos/links em branco, faixa cinza na borda inferior, linha branca sob item de menu ativo.
- Botão de tema com borda branca e cores invertidas no hover; leitura/contraste garantidos em tema claro e escuro.
- Modais/formulários seguem o mesmo padrão da aba Histórico.
- Padrão para seleção entre muitos PNs: caixa de busca (typeahead) que filtra por código ou descrição ao digitar, com lista de opções abaixo, "Todos os itens" no topo e mensagem quando nada é encontrado — aplicado no gráfico "Variação Física x QAD por Mês"; preferir esse padrão em outros selects longos.

## Decisions, constraints & rationale

- Identidade Nexteer (vermelho/branco/cinza) aplicada globalmente no cabeçalho.
- Dependência `xlsx` fixada em 0.20.3 via CDN oficial do SheetJS (`https://cdn.sheetjs.com/xlsx-0.20.3/xlsx-0.20.3.tgz`) com `--save-exact` (correção CVE-2024-22363; pacote não está no npm público, não usar caminho de arquivo local). CDN falha de forma intermitente: contorno é apontar temporariamente para pacote local, instalar, restaurar referência oficial nos manifests após o build — restauração já feita.
- App roda em dois modos: Bolt/Supabase e Catalyst/REST; features são implementadas nos dois, com módulo de API fazendo o encaminhamento.
- Gráfico "Variação Física x QAD por Mês" lê tudo do histórico. Botão "Adicionar PN" nesse gráfico foi removido a pedido do usuário (código e rota excluídos); não reimplementar sem novo pedido.
- Seleção de PN no gráfico convertida em busca filtrável para facilitar localizar qualquer item; build passou sem erros.
- Regras de contagem cíclica consolidadas: frequência ABC (A = 7 dias, B = 14, C = 30), 2 contagens por dia útil (sem sábados/domingos/feriados nacionais), prioridade de preenchimento por classe (A primeiro) e PN.
- Calendário de contagens gerado a partir da aba Custos: catálogo "ITEN JFK" com 154 itens (55 A, 44 B, 54 C, 1 sem classe); 256 contagens agendadas de 09/12/2026 a jun/2027. Capacidade diária (2) faz itens B/C acumarem menos repetições — mesmo comportamento do botão "Recalcular".
- Dados de Custos, painel do operador, calendário e histórico compartilham a mesma fonte, evitando duplicação.
- Restrições recorrentes: sem deploy, sem alterações em banco de produção ou autenticação, sem commitar artefatos gerados (`.gitignore` cobre).

## Open questions & assumptions

- Comportamento do cabeçalho em resoluções menores (responsividade) não validado.
- Códigos hex exatos das cores Nexteer não documentados.
- Novo seletor-busca no gráfico validado apenas por build; sem teste em navegador pelo usuário.
- Ambiente não é repositório Git (sem remote/histórico); sincronização com GitHub pendente de conexão do projeto.
- Presumido que feriados nacionais (BR) são a lista de referência para dias úteis; não confirmado explicitamente.