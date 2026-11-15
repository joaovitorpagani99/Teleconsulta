# AGENTS.md

Regras deste repositório para qualquer IA (Codex, Claude) e para quem chega
agora. Valem para todo código novo e para todo código que for alterado.

## Contexto
Aplicação Rails de telemedicina (saúde mental): paciente encontra
profissional, agenda, reagenda, cancela, conversa por chat e faz a consulta
por vídeo (WebRTC).

## Como agir neste projeto
- Antes de criar código, verificar se já existe implementação parecida.
- Mudanças pequenas e incrementais; considerar impacto em rotas, models,
  controllers, views e testes.
- Código morto sai no mesmo diff que o tornou morto: método, partial, rota,
  constante, chave de i18n e o teste dele.
- Não acrescentar opção, parâmetro, variante ou método que nada usa hoje.
- Nunca commitar nem dar push sem o dono do repo pedir.

## Código
- Identificadores e nomes de teste em inglês. Texto que o usuário vê fica em
  português, no i18n.
- Sem comentários no código. O nome do método/classe e o teste explicam.
  Exceções: `# frozen_string_literal: true` e os blocos
  `# == Schema Information` gerados pela gem `annotate`.
- Sem concerns. Repetir duas ou três linhas custa menos que um módulo com
  contrato implícito.
- Sem `send` para furar `private`, sem `class << self` para guardar
  configuração. Valor padrão de keyword pode chamar método privado da
  instância (`key_id: configured_key_id`).
- Constantes e erros internos com `private_constant`. Dependências externas
  (HTTP, logger) entram por keyword para o teste simular.

## Rotas
- REST com `resources`/`resource` e `only:`.
- Ação que não é CRUD vira recurso próprio quando tem tela ou regra própria:
  reagendar é `resource :reschedule` (`ReschedulesController#new/create`);
  ICE servers do vídeo é `resource :ice_servers` dentro de `video_room`.
- Exceção aceita: verbo de negócio de uma linha sobre a consulta
  (`patch :cancel`, `patch :accept`).
- Ao mover uma rota, manter URL e nome do helper quando o JS ou outra tela
  dependem deles.

## Controllers
- Namespace compacto com superclasse qualificada:
  `class PatientArea::AppointmentsController < PatientArea::BaseController`.
  (`< BaseController` sozinho é procurado no topo e não acha o da área.)
- Áreas separadas: `PatientArea::` e `ProfessionalArea::`. Cada área tem seus
  controllers; não unificar só porque hoje estão iguais.
- Carregar registro pelo id da URL: `before_action :set_*, only: [...]`.
- Guarda de regra de negócio fica dentro da ação, visível (ex.: consulta
  cancelada não pode ser reagendada).
- Autorização com Pundit (`app/policies/`). Registro vindo da URL é buscado
  com `policy_scope(Model).find(...)` (registro alheio dá 404) e a ação chama
  `authorize @registro, :acao?` na primeira linha. A área (paciente ou
  profissional) é checada no `BaseController` por policy headless
  (`authorize :patient_area, :access?`). Policy responde "quem pode"; regra de
  estado ("cancelada não reagenda") continua na ação, com mensagem própria.
- Sem permissão: `ApplicationController#deny_access` redireciona para o painel
  do usuário com `flash.authorization.denied` (JSON recebe 403).
- `render` com caminho explícito: `render "patient_area/reschedules/new"`.
- Sem `helper_method` para escolher URL/título conforme o estado. Se a view
  pergunta "estou criando ou editando?", são duas telas com um partial
  compartilhado que recebe locals.
- Controller não monta estado de tela com vários `@` soltos: se a ação
  precisa de vários valores derivados dos params (busca, filtros, faixa de
  preço), isso é um PORO (`ProfessionalSearch`) e a view lê dele.

## Mensagens (flash) e i18n
- Nenhum texto de `notice:`/`alert:`/`flash[...]` escrito no controller.
  Sempre `t("flash.<dominio>.<chave>")` com a chave completa, em
  `config/locales/pt-br.yml`, seção `flash:`.
- Não usar o atalho `t(".chave")`: ele depende do nome da ação e obriga a
  duplicar a mesma frase para `new` e `create`.
- Mesma frase nas duas áreas usa a mesma chave
  (`flash.appointments.cancelled`).
- Plural com `count:` e chaves `zero`/`one`/`other`, nunca `if count == 1`.
- Teste roda com `config.i18n.raise_on_missing_translations = true`: chave
  errada ou tradução faltando quebra o teste.

## Onde cada regra mora
- `app/interactors/`: operação de negócio em passos que podem falhar
  (`Appointments::Create`, `Appointments::Reschedule`, com `context.fail!`).
- `app/services/`: integração com serviço externo
  (`VideoRooms::IceServers`, Cloudflare com fallback para STUN).
- `app/models/` (PORO, sem banco próprio): regra de domínio pura e estado de
  tela derivado de params (`AppointmentAvailability`, `ProfessionalSearch`,
  `IceServer`, `Messages::Inbox`). Leitura de params da URL (mês, data,
  `scheduled_at`) mora no PORO, não no controller.
- Views podem ler constantes do model (`Professional::GENDER_OPTIONS`), mas
  não consultam o banco: consulta vem pronta do controller ou do PORO.

## Views, componentes e Stimulus
- Componentes em `app/components/ui/`. Usar o componente em vez de repetir
  classes Tailwind.
- Todo botão é `Ui::ButtonComponent`: `href:` gera link, `url:` + `method:`
  gera formulário (`button_to`), sem nenhum dos dois gera
  `<button type="button">`. Não usar `button_to` direto na view.
- Confirmação de ação destrutiva é `Ui::ConfirmDialogComponent` (modal), não
  `turbo_confirm`/`confirm()` do navegador.
- Texto do modal não promete o que o sistema não faz (ex.: "o profissional
  será avisado" só se houver notificação).
- Controllers Stimulus de pacote (stimulus-components) ganham um arquivo em
  `app/javascript/controllers/<nome>_controller.js` que estende o pacote.
  Não registrar à mão no `index.js`; o `eagerLoadControllersFrom` registra
  pelo nome do arquivo e o editor reconhece o controller.
- Turbo/Stimulus antes de JS próprio.
- Pendente: as views usam cores hex fixas (`bg-[#1565D8]`) e o tema do
  Tailwind não define tokens de cor. Tela nova não acrescenta hex fixo.

## Testes
- Sem lógica em teste: nada de `.each` sobre tabela de casos, nada de `if`.
  Um `test` linear por caso (preparar, agir, verificar).
- Não assumir quantos registros as fixtures têm. Para filtro, verificar que
  o esperado está e que um não relacionado não está
  (`assert_includes`/`assert_not_includes`). Dado que o teste precisa ser
  único, o próprio teste cria (`update!` no começo do teste).
- Ao mover uma ação de controller, os testes vão junto para o arquivo do
  novo controller.
- PORO novo ganha teste próprio em `test/models/`.
- Antes de entregar: `bin/rails test`, `bin/rails test:system`,
  `node --test test/javascript/*.mjs` e `bin/rubocop`.

## Checklist para qualquer mudança
- Existe teste ou deveria existir?
- Sobrou código, chave de i18n ou teste sem uso?
- Algum texto para o usuário ficou fora do i18n?
- A modelagem continua simples?
