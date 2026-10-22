# Revisão de usabilidade, chat, vídeo e cobertura

Base: `2209598cc0016bad805097ff9a532c423f597ece` (HEAD/main informada), branch `melhoria/usabilidade-chat-video`. Comparação: `git diff 2209598`, incluindo leitura dos arquivos novos não rastreados. Spec: pedido e resumo fornecidos na conversa. Revisão em 21/10/2026.

O working tree recebeu alterações de outro processo durante a revisão, principalmente testes JavaScript e CI. Os resultados abaixo distinguem execução observada de cobertura inferida por leitura. Não foi medida cobertura percentual. Este relatório não modifica a implementação.

## Standards

Não foi encontrada violação inequívoca das regras documentadas. A ampliação do escopo foi solicitada; a duplicação preexistente entre áreas não justifica refatoração ampla.

Sugestão não bloqueante: possível **Divergent Change** em `app/javascript/controllers/video_room_controller.js:690`. O controller acumula negociação WebRTC, recuperação, controles e construção visual do chat. Separar apenas a apresentação das mensagens em outro controller Stimulus pode reduzir o risco de alterações futuras, respeitando a orientação de mudanças pequenas.

Contagem: zero violações documentadas, uma sugestão de manutenção.

## Spec

1. **P1 — Chat da chamada é persistido.** O requisito diz “SEM persistir”. `app/channels/video_room_channel.rb:37` transmite pelo Solid Cable (`config/cable.yml:15`). A gem grava o payload em `solid_cable_messages`; `message_retention: 1.minute` somente define quando ele se torna elegível à limpeza. A limpeza automática é probabilística e acionada por broadcasts, não uma garantia de apagar após um minuto. Usar transporte sem persistência para esse chat, ou alterar explicitamente o requisito e o texto exibido ao usuário.
2. **P2 — Falha de envio apaga o rascunho.** A spec pede “reset + foco após sucesso”. Os dois MessagesControllers redirecionam também quando `save` falha (`app/controllers/patient_area/messages_controller.rb:19` e equivalente profissional). O GET final é bem-sucedido para o Turbo; `message_composer_controller.js:19` limpa o campo com `event.detail.success`. Texto apenas com espaços passa no `required` do navegador e é rejeitado pelo model. Devolver erro reconhecível pelo Turbo e preservar o texto. O teste unitário que simula `success: false` não reproduz esse redirect real.
3. **P2 — Troca de aparelho aceita sinal atrasado do anterior.** A spec pede troca imediata e descarte de eventos antigos. Em `video_room_controller.js:291`, `forgetPeer()` deixa o peer sem identificador e não seleciona o recém-chegado. A sequência `participant_joined(new) → ready(old) → ready(new)` termina conectada a `old`. Reproduzido executando o controller real em Node: resultado `{expectedPeer: "new", actualPeer: "old"}`. Fixar o novo peer ao processar a entrada e testar eventos antigos nesse intervalo. O teste existente atribui manualmente o novo `peerClientId`, escondendo a falha.
4. **P2 — Envio próprio remove o filtro de busca.** A spec pretende preservar a busca. Formulário e redirects de `create` não transportam `query`; `messages_controller.rb:17` mantém somente `conversation_id`. Buscar, abrir uma conversa e enviar retorna à lista sem filtro. Refresh recebido preserva a URL, mas o envio próprio não. Transportar o filtro e testar o fluxo completo.

Contagem: quatro achados; maior gravidade neste eixo: persistência do chat prometido como temporário.

## Validação executada

O PostgreSQL padrão estava parado. Foi iniciado um cluster temporário isolado, via socket próprio e porta 55439, sem usar os dados locais de desenvolvimento ou produção.

| Comando | Resultado observado |
| --- | --- |
| `RAILS_ENV=test bin/rails db:prepare` no cluster isolado | Banco de teste criado a partir do schema |
| `bin/rails test` no cluster isolado | 169 testes, 640 assertions, 0 falhas, **1 erro** |
| `bin/rails test:system` no cluster isolado | 6 testes, 20 assertions, sem erros |
| `node --test test/javascript/*.mjs` após as atualizações externas | 18 testes, todos passaram |
| Execução de `handleSignal` com entrada nova e `ready` antigo | Reproduz seleção incorreta do aparelho antigo |
| Traduções por `rails runner` | `body` aparece como `Body`; `blank` e `too_long` retornam `Translation missing` em pt-BR |

O erro Rails é `NoMethodError: undefined method assert_turbo_stream_broadcasts`, em `test/models/message_test.rb:54`. Verificar os helpers de teste da versão instalada do turbo-rails e incluir explicitamente o módulo adequado. A alegação de 170 testes verdes do resumo não foi reproduzida neste ambiente.

Os seis testes de sistema usam `rack_test` (`test/application_system_test_case.rb:4`), portanto não executam JavaScript. Não validam visualmente responsividade, Turbo morph, câmera, microfone ou comunicação real entre dois navegadores. As verificações manuais em 390/1280/1600px descritas no resumo não foram repetidas nesta revisão.

## Mapa funcional e lacunas de testes

| Área | Implementação encontrada | Cobertura existente | Lacunas prioritárias |
| --- | --- | --- | --- |
| Home | Apresentação e CTA para cadastro | Controller da home | Navegação completa dos CTAs |
| Cadastro e autenticação | Devise, seleção de papel, cadastro por etapas, redirecionamento por perfil | Models, cadastro dos dois papéis, HTML de login e restrição entre áreas | Login real, senha incorreta, logout, recuperação de senha e sessão expirada; testes de sistema atuais usam login simulado |
| Perfis | Visualizar/editar paciente e profissional; contatos, bio e dados profissionais; links para conversas | Controllers de show/edit/update e componentes | Dados inválidos, e-mail duplicado, tentativa de alterar perfil alheio, valores nos limites |
| Busca de profissionais | Publicados, texto, especialidade, gênero, público e preço; perfil e início do agendamento | Testes de filtros, publicados e Turbo Stream | Combinações de filtros, paginação/volume e interação real no celular |
| Disponibilidade | Agenda semanal, duração, almoço, bloqueios e exclusão de horários ocupados | Models de agenda/bloqueio e interactor de disponibilidade | Limites de datas/fuso, intervalos adjacentes e concorrência; não há CRUD de agenda/bloqueios exposto nas rotas |
| Consultas do paciente | Solicitar, listar, detalhar, reagendar, cancelar e histórico | Controllers, model e interactors | Duas reservas simultâneas, tentativas sobre consulta alheia em cada ação, cancelamento/reagendamento concorrente |
| Consultas do profissional | Listar, detalhar, aceitar, cancelar e histórico | Controllers e interactors | Aceite repetido/concorrente e isolamento entre profissionais em cada endpoint |
| Dashboards | Próximas consultas e contagem de sessões passadas | Testes de dashboards e saudação | Limites de horário, estado vazio e significado de sessão concluída: hoje deriva de horário final passado, não de presença |
| Mensagens persistentes | Conversas derivadas de consultas, texto, busca, não lidas e refresh para participantes | Models, controllers, componentes; testes unitários novos de composer e rolagem | Duas sessões reais; rascunho em refresh/troca de conversa; falha via redirect; busca preservada no envio; leitura na lista móvel; limite de 1.000 caracteres e tradução |
| Vídeo e TURN | Sala por consulta, sinalização, câmera/microfone, recuperação, ICE/TURN | Canal, controllers, serviço ICE e JS com dublês | Vídeo bidirecional real, rede interrompida, TURN forçado, permissão negada, disputa de ofertas e liberação efetiva de tracks |
| Controles de vídeo | Autoplay com fallback, som por clique, cronômetro, tela cheia, sair e preview | Testes unitários novos de autoplay, toggles e controles indisponíveis | Navegador real e aparelhos móveis; rejeição de fullscreen; reconexão e cronômetro |
| Chat da chamada | Texto pelo canal, validação de tamanho e renderização com textContent | Canal e testes unitários JS | Persistência real no adapter de produção, entrega/reconexão e ausência de confirmação de recebimento |
| Troca de dispositivo | Evento de entrada encerra o aparelho anterior no cliente | Testes unitários de despacho e aviso | Corrida reproduzida acima; entradas simultâneas; câmera pendente durante saída; efetiva liberação de recursos |
| Interface responsiva | Sidebar/dialog, lista ou conversa no celular, composição adaptada do vídeo, notificações | Componentes e inspeção de HTML; unidades JS | Browser com JavaScript, teclado/foco, menu e scroll em tamanhos móveis |
| Anexos | **Não implementados**; somente `body` é permitido e não há associação/tabelas Active Storage | Nenhuma | Upload, autorização de download, limites de tamanho/tipo e exclusão devem acompanhar a implementação |
| Recorrência | Aba com placeholder | Teste confirma placeholder | Funcionalidade ausente; não confundir existência da aba com recorrência implementada |
| Consulta por telefone | Modalidade de agendamento; sala de vídeo bloqueada | Model/controller | Não foi encontrada integração de telefonia; não é uma chamada telefônica implementada no sistema |

## Erro de tradução e anexos

A nova tela esconde o erro técnico atrás de um alerta genérico, mas **não corrige a tradução**. Continuam faltando `pt-BR.errors.messages.blank`, `too_long` e o nome traduzido de `Message.body`. Adicionar traduções e testes que verifiquem o texto completo, não apenas a existência de um erro.

Anexos são viáveis como incremento separado usando Active Storage. Hoje não existe upload: a presença da gem `image_processing` e da configuração `active_storage.service` não implementa anexos. O mínimo é associação no model, tabelas, campo e parâmetros de upload, armazenamento durável, download autorizado aos participantes e validações testadas. Decidir também se uma mensagem pode conter só arquivo. Isso se aplica ao chat persistente; anexos no chat da chamada exigiriam compatibilidade com o requisito de não persistência.

## Melhorias fora dos defeitos novos

- `Messages::Inbox` materializa todas as conversas e mensagens; os controllers montam a caixa duas vezes ao marcar leitura. Com refresh a cada mensagem, o custo cresce. Paginar o histórico e consultar somente resumo das demais conversas.
- No celular, `index` seleciona e marca a primeira conversa como lida mesmo quando só a lista está visível. Adicionar teste de leitura por conversa efetivamente aberta antes de ajustar.
- A regra `video_room_accessible?` permite acesso fora da janela de horário; o canal valida participante, mas não reaplica a regra de acesso da sala. Tornar a regra de produto explícita e testar cancelamento durante uma assinatura existente.
- Pundit está instalado, mas só há `ApplicationPolicy`; os endpoints usam escopo de associações e guardas de papel. Isso não comprova vazamento, mas a preferência por policies ainda não foi concretizada. Acrescentar policies gradualmente, com testes de autorização.
- O CI remoto em `.github/workflows/ci.yml` não chama a suíte Node encontrada em `config/ci.rb`. Integrar os testes JavaScript ao workflow efetivamente executado.
- `db:prepare` de teste passou usando schema; isso não valida a cadeia inteira de migrations num banco vazio. O problema de migração e o `public/assets` antigo citados no resumo não foram reproduzidos nesta revisão. A flag `--ensure-latest` não consta no comando atual do workflow inspecionado.

## Ordem sugerida

1. Corrigir o teste Rails quebrado e executar CI com Node.
2. Corrigir perda de rascunho e traduções, preservando busca ao enviar.
3. Resolver persistência do chat da chamada e corrida entre aparelhos.
4. Acrescentar testes reais com dois navegadores para mensagens e vídeo.
5. Implementar anexos no chat persistente e paginação do histórico em incrementos separados.
