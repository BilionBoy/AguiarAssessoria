# ADR-001 — Evolução do SimpliConsig conforme o Dossiê v1.0

| | |
|---|---|
| **Status** | Proposta, em validação com o escritório |
| **Data** | 19/12/2026 |
| **Pedido do cliente** | `docs/SimpliConsig_Dossie_v1.0.docx` (17/12/2026) e `docs/SimpliConsig_Anexo_Visual_v1.0.pdf` (14 telas) |
| **Sistema de partida** | Commit `46f448e`, o que está no ar. Rails 8.1, PostgreSQL 16, Devise, CanCanCan, Active Storage |
| **Prioridade do cliente** | Fase 1: eliminar a ficha de papel e centralizar simulação e digitação, mantendo o visual e tudo que já está cadastrado. O resto vem aos poucos. |

---

## 1. O que o cliente pediu

**Objetivo do dossiê:** tirar a ficha de papel e os pedidos internos do WhatsApp, reduzir retrabalho e liberar tempo para vender. O sistema passa a ser a central operacional, comercial e financeira do escritório.

**Quem usa:**
- o dono (opera, vende e cuida do dinheiro);
- a irmã (opera e vende);
- 4 vendedores.

O volume é de até cerca de 10 contratos por dia.

**Diretrizes inegociáveis do cliente** (valem para todas as decisões abaixo):
1. Preservar o visual, a navegação e o que já existe: Home, Clientes, Contratos, Bancos e Metas. Nada de redesenho.
2. Preservar dados e anexos. O cadastro manual e retroativo continua.
3. Simples: CPF primeiro, poucos cliques, campos que aparecem conforme a escolha e reaproveitamento do que já foi digitado.
4. O WhatsApp continua sendo o canal com o cliente final. Os pedidos internos passam para o sistema.

**Como o pedido se divide:**

| Fase | Seções do dossiê | Telas do anexo |
|---|---|---|
| **1 — Operação** | 02 a 06 (OP-01 a OP-10, usuários) | 01 a 09 |
| **2 — Financeiro** | 07 e 08 (FIN-01 a FIN-07) | 10 a 12 |
| **3 — CRM e automações** | 09 (CRM-01, CRM-02, AUT-01, AUT-02) | 13 e 14 |
| Transversal | 10 (SEC-01 e testes T01 a T10) | — |

Na tabela de cada requisito, a coluna **Tipo** usa a legenda do dossiê: **[R]** regra confirmada pelo dono, **[S]** sugestão do planejamento, **[V]** ponto a validar.

---

## 2. Fase 1 — Operação

### 2.1 Entrada única e cadastro (OP-01 a OP-03, telas 01 e 02)

| Req. | Tipo | Decisão |
|---|---|---|
| OP-01 | [R] | Botão **"+ Nova solicitação"** na Home → **CPF** → o sistema localiza o cliente → o vendedor escolhe **Simulação** ou **Digitação**. Se o CPF não existe, cria o cliente só com **nome, CPF e convênio**, e o restante do cadastro é completado na venda. Um CPF é um cliente (o índice único já existe), com vários convênios, benefícios e operações. |
| OP-01 | [R] | Qualquer vendedor pode atender o mesmo cliente, mas **não vê a produção de outro vendedor**. |
| OP-02 | [R] | As **4 etapas do cadastro atual ficam iguais** (Identificação, Localização e Contato, Dados Funcionais, Documentos). |
| OP-02 | [S] | Cliente que já existe aparece como **resumo editável**, sem obrigar a refazer as etapas. |
| OP-02 | [R] | **Simulação nunca é bloqueada por falta de anexo.** Cliente novo: identificação, residência e contracheque. Cliente existente: normalmente o contracheque atualizado. |
| OP-02 | [S] | Os anexos válidos são reaproveitados e mostram a data de envio. Contracheque novo **não apaga o antigo**, vira uma nova versão. Dá para arrastar o arquivo e pré-visualizar. |
| OP-02 | [S] | Os dados funcionais ficam ligados ao convênio ou benefício, e um cliente pode ter várias matrículas (D-03). **Nenhuma senha de banco ou de consulta é guardada.** |
| OP-02 | [V] | Tipo de conta (corrente/poupança) e referências pessoais da ficha antiga: só entram se o escritório confirmar (Q-06). |
| OP-03 | [S] | O CPF é normalizado e tem os dígitos validados (já é feito hoje). A unicidade é garantida no banco. Cadastros antigos duplicados **nunca são mesclados automaticamente**: eles vão para uma revisão humana. |
| OP-03 | [S] | Vendedor que localiza um CPF já cadastrado vê **só o necessário para atender**: nome, contato, convênios, dados funcionais e documentos vigentes. Não vê carteira, histórico nem documentos de outro vendedor. |

### 2.2 Simulação por convênio (seção 03, tela 03)

**Solicitação mínima [R]:** CPF, nome (quando o cliente é novo) e convênio. A tela mostra só os campos do convênio escolhido. Margem em branco não impede o envio.

| Convênio | Campos da consulta | Tipo |
|---|---|---|
| Gov. RO / Pref. PVH | Matrícula **obrigatória** e 3 margens opcionais | [R] |
| INSS | NB e espécie (código e descrição), **um ou mais benefícios**, e 3 margens opcionais | [R] |
| Federal | 3 margens opcionais; SIAPE **opcional até confirmar** | [R]/[V] Q-02 |
| FGTS | Telefone, nascimento e bancos autorizados (um ou mais, da lista de Bancos) | [R] |
| Crédito do Trabalhador | CPF e telefone | [R] |
| IPAM PVH / Outros | **Só observação livre**, até o escritório definir. Não se inventam requisitos | [V] Q-02 |

**Detalhes [S]:**
- As margens são **disponível, cartão e cartão benefício**. Margem vazia é diferente de zero, e margem negativa é aceita.
- O contracheque é anexo **opcional**, usado para analisar refinanciamento.
- Filtrar bancos elegíveis por produto: só se houver regra confiável. Na Fase 1, todos os bancos aparecem.

### 2.3 Resposta e conversão (OP-04, tela 05)

| Tipo | Decisão |
|---|---|
| [R] | O operador **responde dentro do sistema**. O vendedor consulta a resposta e copia a oferta para negociar no WhatsApp. |
| [S] | A resposta tem texto livre, **uma ou mais ofertas** (banco, produto, parcela, prazo e valor liberado), observações e anexos. |
| [S] | O botão **"Copiar oferta"** monta um texto pronto para o WhatsApp, só com o necessário: banco, valor liberado e parcelas. Sem CPF e sem dado bancário. O texto termina com "Condições sujeitas a nova consulta". |
| [S] | O sistema registra o autor, a data e o histórico. |
| [S] | **"Solicitar digitação"** numa oferta aceita converte a oferta em digitação, reaproveitando cliente e dados, sem duplicar nada. A solicitação de origem fica ligada à nova. |
| [S] | A resposta encerra a tarefa do operador, não a negociação. A oferta é histórica e não garante a margem atual. Uma nova consulta é sempre permitida. |

### 2.4 Fila, prioridades e pendências (OP-05 a OP-07, telas 04 e 07)

**Fila compartilhada [R]**
- O dono e a irmã veem a fila completa.
- **Prioridade 1:** simulação com cliente **presencial** (caixa de marcar).
- **Prioridade 2:** digitação.
- **Prioridade 3:** simulação comum.

**Regras da fila [S]**
- Dentro de cada prioridade, vale a ordem de chegada.
- Tarefa já assumida não é interrompida.
- **"Assumir" é exclusivo, garantido no banco de dados:** o primeiro clique leva, e o segundo operador vê "Fulano já assumiu".
- O operador pode **devolver o pedido à fila**. Tudo fica no histórico.

**Avisos**
- **[R] Alerta sonoro para o presencial.**
- **[S]** Notificação visual para os operadores, mesmo com outra aba aberta, e aviso quando outro operador assume um pedido.
- **[S]** O vendedor é avisado quando o pedido é respondido, quando pedem correção e quando muda um status importante.

**Como o aviso funciona**
- A fila consulta o servidor a cada 15 segundos.
- O navegador só deixa tocar som depois de um clique na página (fonte 1). Por isso a fila tem um botão **"Ativar alertas"**, que também pede a permissão de notificação (fonte 3).
- Uma aba que fica muito tempo em segundo plano pode atrasar o aviso em até 1 minuto (fonte 2). Se isso atrapalhar no dia a dia, troca-se para aviso instantâneo (WebSocket) sem mudar as telas.

**Horário [R]:** pedidos fora do expediente e no fim de semana entram normalmente. **Só o som** silencia fora do horário configurado (Q-05). Nenhum pedido se perde.

**Ciclo da solicitação (OP-06) [S]**

```
Simulação:  Aguardando → Em atendimento → Respondida
Digitação:  Aguardando → Em atendimento → Digitada
Correção:   Em atendimento → Aguardando correção → Corrigida → volta para o mesmo operador
Sempre:     Cancelada (motivo obrigatório, fica no histórico)
```

Pedido em aberto **não some na virada do mês nem do ano**.

**Correções (OP-07) [R/S]**
- O vendedor resolve a pendência com o cliente; o operador resolve com o banco.
- O botão **"Solicitar correção"** pede motivo e detalhe. Os motivos são: documento ilegível ou ausente, cadastro, dados bancários, operação divergente, assinatura e outros.
- O vendedor recebe o aviso, corrige ou anexa o documento e **devolve o mesmo pedido**, sem criar outro.
- Enquanto espera, o pedido sai da fila ativa, e o contador de pendências aparece. O operador é avisado quando o pedido volta.
- **Uma pendência numa operação não trava as outras.** Depois da digitação, a pendência fica ligada ao contrato.

**Home (tela 01) [S]**
- Os indicadores atuais ficam.
- Entram: "+ Nova solicitação", a fila por prioridade, "Minhas tarefas", correções pendentes e contratos em andamento.
- Busca, filtros, botão de copiar número e ações rápidas.
- **Uma mesma etapa nunca é contada duas vezes.**

### 2.5 Digitação e contratos (OP-08 a OP-10, telas 06 e 08)

**Pedido de digitação (OP-08) [R]**
- Entra direto pela Home ou pela conversão de uma simulação.
- Cliente novo completa o cadastro. Cliente existente atualiza só o necessário.
- **Um pedido pode ter várias operações.** Cada operação tem andamento próprio e vira **um contrato** depois de digitada no portal do banco.
- **Não se cria contrato definitivo antes de existir a proposta no banco.**

**Quem informa o quê**
- **Vendedor:** convênio, tipo de operação, banco, produto/tabela, prazo, parcela, valor liberado e observações. As listas que já existem são reaproveitadas.
- **Operador:** número da proposta, status, capa da proposta, comissão (quando souber) e data de pagamento (quando o contrato for pago).
- **[S]:** promotora e os números de proposta da promotora e do banco, separados, quando houver. Esses campos ficam prontos para a Fase 2.

**Acompanhamento (OP-09) [R]**
- A proposta é registrada **em andamento** e acompanhada até o fim.
- Os portais dos bancos continuam sendo consultados à mão. Integração com banco não é pré-requisito.
- Status propostos [S]: em análise, aguardando assinatura, com pendência, aguardando pagamento, pago, recusado e cancelado. A lista é validada contra os status atuais (Q-04), e nenhum status em uso é apagado.

**Datas**
- A **data de pagamento só é exigida ao marcar Pago**. Hoje ela é obrigatória sempre; essa regra muda.
- As datas ficam separadas: venda, digitação, pagamento e inclusão no sistema.
- A entrada manual e retroativa continua, e os 32 contratos atuais continuam válidos.
- A comissão pode continuar desconhecida mesmo depois de pago.

**Acompanhamento [S]**
- Filtros por banco, convênio, corretor, período e status.
- Botão de copiar a proposta e atalho para o portal do banco.
- **Atualização rápida de status**, sem abrir o formulário inteiro.
- Última atualização e quem atualizou.
- Proposta parada há muitos dias aparece sinalizada.
- Duplicidade checada pelo número da proposta + banco/promotora, sem bloquear operações diferentes e legítimas.

**Indicadores (OP-10)**
- **[S]** Venda fechada, proposta digitada e contrato pago são contados separados. A Home deixa de somar tudo como produção.
- **[R]** O corretor histórico é preservado. Nas solicitações novas, o vendedor vem do login, e o **digitador fica separado do corretor**. Em registro retroativo, o admin escolhe o corretor.

### 2.6 Usuários e permissões (seção 06, tela 09)

**[R]** As permissões são alteráveis pelo administrador, e **as funções se combinam no mesmo login**.

| Acesso | Admin | Irmã | Vendedor |
|---|---|---|---|
| Clientes, solicitações e contratos | Todos | Todos | Próprios; cadastro com acesso restrito |
| Responder, digitar e atualizar | Sim | Sim | Não |
| Solicitar, vender e corrigir os próprios | Sim | Sim | Sim |
| Comissão da promotora | Sim | Sim | Não |
| Comissão individual | Todas | Própria | Própria |
| Pagamentos de outros vendedores | Sim | Não | Não |
| Fechamentos e estornos | Sim | Não | Não |
| Faturamento geral e gestão de usuários | Sim | Não | Não |

**Decisão:** o cadastro de usuário ganha **chaves que se combinam**: Opera, Vende, Vê comissão da promotora, Gerencia financeiro e Recebe comissão sobre vendas próprias. O admin tem todas.

**Nesta fase:**
- as chaves Opera e Vende valem nas telas da Fase 1;
- as chaves financeiras já ficam no cadastro, prontas para a Fase 2.

**[R]** O dono vende, mas **não recebe comissão individual**: a chave "Recebe comissão" fica desligada para ele.

**[S]**
- As permissões são aplicadas no servidor (CanCanCan), por tela e por campo. Esconder botão não basta.
- Exportações e relatórios seguem as mesmas regras.
- Desativar um usuário **não apaga o histórico** dele.

---

## 3. Fase 2 — Financeiro (desenhada agora, construída depois)

### 3.1 Eventos e promotoras (FIN-01 a FIN-03, tela 10)

**FIN-01 [R]**
- O pagamento do empréstimo ao cliente **não é** comissão recebida. O dono espera o relatório da promotora.
- Ele trabalha com várias promotoras.
- Estados da comissão [S]: aguardando apuração, apurada, recebida, zerada e estornada. O histórico guarda eventos parciais.
- **Valor desconhecido nunca vira zero.** Uma comissão zerada pode ter vários motivos (tabela sem comissão, Não Me Perturbe, SRCC). Quando o motivo não vem informado, fica "não informado", sem adivinhar.

**FIN-02 — Relatório Credfranco (amostra do dossiê)**
- É um PDF de uma página, **com texto que dá para extrair**, e uma tabela de propostas.
- Colunas: Proposta, Cod. Banco, Autoregulada, Data, Usuário Digitador, Cliente, Produto, Vl Bruto, Vl Líquido, %, Comissão, % Bônus e Vl Bônus.
- O rodapé traz créditos, adiantamentos, estornos e total pago.

**FIN-03 — Importação (viabilidade: alta para PDF com texto)**
1. Cadastrar a promotora → anexar o PDF.
2. **Extrair o texto** com a gem `pdf-reader` (Ruby puro, sem serviço externo e sem enviar o arquivo para fora). Há um leitor por layout de promotora, começando pela Credfranco.
3. Cruzar com os contratos pelo número da proposta e pelo código do banco, conferindo CPF e produto quando necessário.
4. Mostrar a tela de conferência: correspondências, divergências, zerados e não encontrados.
5. **Revisão humana → confirmar o lote** numa única transação. Linha sem correspondência **não cria contrato**.

**Regras da importação**
- Somatórios, bônus, créditos, adiantamentos e estornos são conferidos separados. Nem todo relatório prova recebimento.
- **Reimportação bloqueada** de dois jeitos:
  - impressão digital do arquivo (pega o mesmo PDF renomeado);
  - chave por linha (promotora + proposta + evento + valor + data), que pega a segunda via com outro arquivo mas o mesmo conteúdo.
- Um pagamento complementar legítimo entra como evento novo.
- Fica registrado o arquivo, a data, o usuário, as linhas e os eventos. Correção sempre auditada. A entrada manual continua.
- Se o botão "Exportar" do portal da promotora gerar planilha, ela é preferida ao PDF, por ser mais confiável. **A verificar com o escritório.**
- **PDF escaneado ou de outra promotora** só entra depois de testado com uma amostra real. Não se promete IA.

### 3.2 Vendedores, fechamento e estornos (FIN-04 a FIN-07, telas 11 e 12)

**FIN-04 — Comissão individual [R]**
- O vendedor recebe sobre a comissão **recebida** da promotora. O percentual varia, e o pagamento sai geralmente na sexta, conforme os recebimentos.

**Decisão:**
- Uma tabela de **regras** por vendedor, promotora, banco, convênio, operação e produto. **A regra mais específica vence** (precedência [V], Q-07).
- Cada comissão **grava a regra e o valor aplicados**. Mudar uma regra depois **não recalcula o passado**.

**FIN-05/FIN-06 — Fechamento e estornos: conta corrente do vendedor**
- Cada vendedor tem um extrato de lançamentos: **crédito** (comissão elegível) e **débito** (estorno).
- O fechamento seleciona os créditos ainda não pagos e os débitos pendentes, mostra o líquido, e o admin confirma.
- O **pagamento confirmado é um passo separado**, com comprovante opcional. **Nenhuma transferência é automática.**
- Um mesmo lançamento não entra em dois fechamentos: isso é travado no banco.
- **Estorno:** é ligado ao contrato e ao evento original, pode ser parcial ou total, e tem motivo e data. O pagamento original nunca é apagado.

**Exemplos do dossiê:**
- 350 de crédito − 50 de estorno = **300 a pagar**.
- 30 de crédito − 50 de estorno (T08) = **0 a pagar**, e os **20 restantes ficam pendentes** para o próximo fechamento, sem expirar e sem descontar duas vezes.
- Se a comissão ainda não tinha sido paga ao vendedor, o estorno **ajusta a obrigação** em vez de criar um desconto.

**Regras de acesso [R]:** o vendedor vê **só o próprio valor**, nunca a comissão da promotora nem a margem da empresa.

**FIN-07 — Central financeira (só o admin):**
- comissões aguardando apuração;
- valores a receber das promotoras;
- valores a pagar aos vendedores;
- estornos a compensar.

Valor desconhecido fica fora das somas confirmadas. As pendências não somem na virada do período. A parte da empresa **não é lucro líquido**, e a tela diz isso.

---

## 4. Fase 3 — CRM e automações (desenhada agora, construída depois)

| Req. | Decisão | Viabilidade |
|---|---|---|
| **CRM-01** Oportunidades [R/S] | Na simulação respondida, uma classificação **opcional**: fechou (vira digitação), em negociação, oferecer depois (com data de retorno) ou sem interesse. Carteira do vendedor com retornos do dia, simulações não convertidas e histórico; o admin vê tudo. Reativação por convênio e período da última simulação. Atalho de WhatsApp individual pelo link oficial `wa.me` (fonte 5). Registra o contato e abre nova consulta sem recadastro. | Alta. São só telas e campos sobre a Fase 1. |
| CRM-01 [S] | Respeitar restrições de contato: o cliente ganha uma marca **"não contatar"**, e o atalho some. Nada de campanha em massa (Q-08). | Alta. |
| **CRM-02** Consulta em lote [R/S] | Colar CPFs (um por linha) → escolher o convênio → o sistema valida, aponta os campos que faltam por cliente e cria **uma solicitação por CPF**, todas ligadas ao lote. Cada resposta é independente. Avisa repetição ativa, sem bloquear consulta legítima. | Alta. |
| **AUT-01** Leitura de documentos [R/S] | **Capa da proposta primeiro.** Se o PDF tem texto, extrai os campos com `pdf-reader`, sugere o preenchimento e exige revisão humana. Se for imagem, usa OCR local (Tesseract, sem enviar para fora) numa segunda etapa. RG, CNH, contracheque e comprovante só depois, avaliando caso a caso. **Nenhum documento real vai para serviço externo** sem avaliar segurança e autorização (LGPD, fonte 6). | Média. Depende do layout de cada banco; testar com amostras reais. |
| **AUT-02** OneDrive [R] | **Adiado**, como o cliente pediu. Os arquivos não são movidos nem migrados. Os anexos do sistema vêm primeiro. Quando for a hora, a integração seria pela Microsoft Graph API (fonte 7), com registro do app na conta Microsoft do escritório. | Média. Depende da conta e das permissões do escritório. |
| AUT-02 | APIs de banco e automação de status: dependem de cada banco liberar. As Metas atuais ficam como estão. | Baixa e externa. Fora do controle do sistema. |

---

## 5. Segurança e testes (seção 10)

**SEC-01**, no que cabe ao porte do sistema:
- Login obrigatório e permissões checadas no servidor (2.6).
- Anexos sem link público: os links são temporários e só saem para quem tem acesso ao registro.
- HTTPS.
- Nenhuma senha nem dado sensível no histórico ou em log.
- Histórico de autor, data e hora de status e valores.
- Dados fictícios no desenvolvimento.
- Backup antes de cada publicação.

**Testes de aceite do cliente**, cada um amarrado à entrega em que é cobrado:

| Teste | O que prova | Fase |
|---|---|---|
| T01 | CPF existente com dois vendedores: um cadastro só, históricos separados, nenhum vazamento por tela, busca, exportação ou anexo | 1 |
| T02 | CPF novo simula sem cadastro completo nem contracheque; os campos mudam por convênio; INSS com vários benefícios | 1 |
| T03 | Dois operadores assumem juntos e só um leva; presencial antes de digitação e de simulação; a fila continua igual depois de recarregar | 1 |
| T04 | A correção volta no mesmo pedido; a operação irmã segue; o vendedor é avisado; o histórico fica | 1 |
| T05 | Simulação → duas operações → dois contratos, sem recadastro e com o corretor preservado | 1 |
| T06 | Proposta sem pagamento nem comissão; Pago exige data; o retroativo continua funcionando | 1 |
| T07 | Importar o Credfranco duas vezes não duplica; total R$ 242,81 com 5 zerados; divergência só entra com revisão | 2 |
| T08 | Estorno de 50 com 30 novos: paga 0 e ficam 20 de saldo, sem desconto duplo | 2 |
| T09 | A irmã opera e vende sem ver os pagamentos dos outros; o admin vende sem comissão; mudar permissão vale na hora | 1 (acesso) e 2 (financeiro) |
| T10 | Depois de cada publicação: cadastros, contratos, anexos, Home, Bancos e Metas íntegros | Todas |

Os testes rodam com dados fictícios. O valor de T07 vem do exemplo agregado do dossiê, sem nenhum dado pessoal.

---

## 6. Ordem de entrega da Fase 1

Cada entrega vai ao ar sozinha, fora do expediente, e termina com um PDF de "Solicitação atendida" para o escritório:

| Entrega | Conteúdo | Telas do anexo | Testes |
|---|---|---|---|
| **1** | Usuários com funções combinadas; Nova solicitação (CPF primeiro); simulação por convênio; fila com prioridade, Assumir e alerta; resposta com ofertas e "Copiar oferta" | 01, 02, 03, 04, 05, 09 | T01, T02, T03, T09 |
| **2** | Digitação com várias operações; a proposta vira contrato em andamento; data de pagamento só no Pago; corretor e digitador separados; Home contando produção certa | 06, 08 (parte) | T05, T06 |
| **3** | Correções no mesmo pedido; avisos ao vendedor; acompanhamento com filtros e atualização rápida; Home completa | 07, 08, 01 | T04 |

---

## 7. Perguntas para o escritório

Os pontos [V] do dossiê. Cada um tem um padrão proposto, e nenhum trava o começo da Entrega 1.

| # | Pergunta | Fase | Padrão |
|---|---|---|---|
| Q-01 | Logins: a irmã e os 4 vendedores já têm e-mail? | 1 | Começar com o dono e a irmã |
| Q-02 | Federal: SIAPE é obrigatório? IPAM PVH e Outros: quais campos? | 1 | SIAPE opcional; IPAM/Outros com observação |
| Q-03 | Digitação também pode ser "presencial"? | 1 | Não, só simulação |
| Q-04 | Status de contrato: a lista do item 2.5 serve? "Pendente" e "Aprovado" saem? | 1 | Acrescentar sem apagar |
| Q-05 | Horário para silenciar o som | 1 | Seg–sex, 8h–18h |
| Q-06 | Documentos obrigatórios para digitar, por convênio ou operação; tipo de conta; referências pessoais da ficha antiga | 1 | Aviso sem bloquear; sem referências |
| Q-07 | Percentuais reais de comissão, precedência, base de cálculo e arredondamento | 2 | — |
| Q-08 | A irmã vê o relatório bruto da promotora? As Metas entram na comissão? | 2 | Não, até confirmar |
| Q-09 | O portal da Credfranco exporta planilha? Há amostras de outras promotoras? | 2 | Usar o PDF |
| Q-10 | Regras de restrição de contato e de elegibilidade para refinanciamento | 3 | Marca "não contatar" manual |

---

## 8. Fontes

1. MDN — *Autoplay guide*: o som só toca depois de interação do usuário. https://developer.mozilla.org/en-US/docs/Web/Media/Guides/Autoplay
2. Chrome for Developers — *Timer throttling in Chrome 88*: abas escondidas executam timers no máximo 1 vez por minuto. https://developer.chrome.com/blog/timer-throttling-in-chrome-88
3. MDN — *Using the Notifications API*: exige HTTPS e permissão do usuário. https://developer.mozilla.org/en-US/docs/Web/API/Notifications_API/Using_the_Notifications_API
4. `pdf-reader` (Ruby): extração de texto de PDF sem dependência externa. https://github.com/yob/pdf-reader
5. WhatsApp — *Click to Chat* (`wa.me`). https://faq.whatsapp.com/5913398998672934
6. Lei nº 13.709/2018 (LGPD), arts. 6º e 46. https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
7. Microsoft Graph — *Working with files in Microsoft Graph* (OneDrive). https://learn.microsoft.com/en-us/graph/api/resources/onedrive
8. Tesseract OCR (local, código aberto). https://github.com/tesseract-ocr/tesseract
