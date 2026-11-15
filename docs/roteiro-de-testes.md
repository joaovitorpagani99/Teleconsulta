# Roteiro de testes das funcionalidades

Lista de tudo que o sistema faz, com o teste automático que cobre cada caso e
o passo a passo para conferir na mão (por exemplo, antes da apresentação).

Endereço de produção: https://soul-tele.duckdns.org

## Como rodar os testes automáticos

```bash
bin/rails test              # models, controllers, policies, interactors, mailer
bin/rails test:system       # navegador de verdade (Chrome headless)
node --test test/javascript/*.mjs
bin/rubocop
```

O teste de sistema da foto de perfil precisa da `libvips` instalada
(`sudo apt install libvips42`); no CI e no servidor ela já existe.

## 1. Cadastro e login

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Abrir "Cadastre-se" | Mostra a escolha Paciente / Psicólogo | `test/system/auth_flow_test.rb` — registration page starts with role selection cards |
| Etapa 1 (nome, e-mail, senha) | Nome pedido uma única vez | `test/controllers/users/registrations_controller_test.rb` — profile name comes from the account step |
| Etapa 2 do paciente | Data de nascimento, telefone com código do país, endereço e país | registrations_controller_test — patient wizard stores phone country code, address and country |
| Etapa 2 do psicólogo | CRP, especialidades, públicos atendidos, telefone, endereço e país | registrations_controller_test — professional wizard flow; professional signup stores the audiences served |
| Termos e privacidade | Caixa obrigatória no fim da etapa 2, com links que abrem em nova aba | registrations_controller_test — profile step asks to accept the terms; auth_flow_test — patient completes signup accepting the terms |
| Botão "Voltar" | Etapa 2 → etapa 1 (nome e e-mail mantidos) → escolha de conta | auth_flow_test — back links walk the signup steps in reverse |
| Trocar de Psicólogo para Paciente | Cadastro segue como paciente | registrations_controller_test — sign up uses the role from the url |
| Erro no formulário | Caixa vermelha com o motivo | registrations_controller_test — account step shows the validation errors |
| E-mail repetido | Recusa o cadastro | registrations_controller_test — account step rejects duplicate email |
| Login | Entra com e-mail e senha e vai para o painel certo (paciente ou psicólogo) | appointments_flow_test — patient and professional log in to schedule accept reschedule and cancel an appointment |
| Esqueci a senha | Abre a tela de redefinição | auth_flow_test — forgot password link opens the reset page |
| Login/cadastro com Google | Conta existente entra direto; nova vai para a etapa 2 | `test/controllers/users/omniauth_callbacks_controller_test.rb` |

Conferir na mão: cadastrar um paciente e um psicólogo novos, testar o
"Voltar" nas duas etapas e entrar com Google (a conta precisa estar em
"Usuários de teste" enquanto o app do Google estiver em modo Teste).

## 2. Permissões (Pundit)

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Paciente abre a área do psicólogo | Volta ao próprio painel com aviso | auth_flow_test — patient is blocked from professional area |
| Psicólogo abre a área do paciente | Volta ao próprio painel com aviso | auth_flow_test — professional is blocked from patient area |
| Abrir consulta de outra pessoa | Página não encontrada (404) | `test/controllers/*/appointments_controller_test.rb` |
| Regras de cada ação | Quem pode ver, cancelar, aceitar, remarcar, curtir | `test/policies/*` |

## 3. Busca, perfil do psicólogo e curtidas

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Curtir psicólogo | Botão vira "Curtido" e ele aparece em "Meus psicólogos curtidos" no painel | `test/system/appointments_flow_test.rb` — patient likes a professional and sees them on the dashboard |
| Filtrar a busca por curtidos | Caixa "Somente psicólogos curtidos" nos filtros; cartões curtidos mostram o selo "Curtido" | professionals_controller_test — filters the listing by liked professionals; `test/models/professional_search_test.rb` |
| Descurtir | Sai da lista do painel | `test/controllers/patient_area/favorites_controller_test.rb` |
| Redes sociais do psicólogo | Instagram e LinkedIn aparecem no perfil público quando preenchidos; endereço inválido é recusado | professionals_controller_test — shows the social network links; professional profiles_controller_test — saves / rejects a social network link |

## 4. Agendamento, choque de horário, aceite, remarcação e cancelamento

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Paciente agenda | Consulta fica "aguardando aceite" e aparece a mensagem de solicitação enviada | appointments_flow_test — patient and professional log in to schedule accept reschedule and cancel an appointment |
| Psicólogo aceita | Consulta passa a confirmada | mesmo teste acima |
| Aceitar e cancelar pelo painel do psicólogo | Botões "Aceitar" e "Cancelar consulta" no cartão; volta para o painel | professional dashboard_controller_test; appointments_flow_test — patient sees the confirmation without reloading when the professional accepts from the dashboard |
| Paciente avisado do aceite | A tela do paciente muda para "Agendada" sem recarregar e chega a mensagem "Consulta confirmada para ..." na caixa de mensagens | appointments_flow_test — patient sees the confirmation without reloading when the professional accepts from the dashboard; accept_test |
| Dois pacientes no mesmo horário | O segundo recebe "Esse horário acabou de ser reservado. Escolha outro." | appointments_flow_test — two patients log in separately and only one can book the same time |
| Mesmo paciente com dois psicólogos no mesmo horário | Recusado: "Você já tem outra consulta nesse horário. Escolha outro." | appointments_flow_test — patient cannot book two professionals at the same time; create_test e reschedule_test — patient busy |
| Horário em dia sem atendimento ou em folga do psicólogo | Recusado | `test/interactors/appointments/create_test.rb` |
| Remarcar | Novo horário salvo, volta a aguardar aceite | appointments_flow_test — patient reschedules the appointment to another free time |
| Remarcar para horário ocupado | Recusado | `test/interactors/appointments/reschedule_test.rb` — does not reschedule to conflicting slot |
| Cancelar (paciente) | Modal de confirmação; depois some o "Reagendar" | appointments_flow_test — patient cancels through the dialog and can no longer reschedule |
| Cancelar (psicólogo) | Modal de confirmação e consulta cancelada | appointments_flow_test — professional cancels through the dialog |
| Consulta cancelada não remarca | Mensagem de aviso | `test/controllers/patient_area/reschedules_controller_test.rb` |

O fluxo completo também entra com e-mail e senha pela tela, alterna entre
paciente e profissional, agenda, aceita, remarca, aceita novamente e cancela
a mesma consulta. O teste de conflito usa dois pacientes autenticados pelo
formulário em sessões independentes, com o mesmo horário aberto antes da reserva.

Conferir na mão: com duas abas (paciente e psicólogo), agendar, aceitar pelo
painel do psicólogo (a aba do paciente muda sozinha para "Agendada"),
remarcar e cancelar a mesma consulta. Para o choque de horário, abrir o mesmo
horário em dois pacientes e confirmar nos dois.

## 5. Mensagens e vídeo

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Mensagem nova | Aparece na hora para quem está com a conversa aberta, sem apagar o rascunho | `test/system/messages_test.rb` |
| Envio recusado | Mostra o motivo e mantém o rascunho | messages_test |
| Videochamada | Paciente e psicólogo se veem e usam o chat da chamada | `test/system/video_room_test.rb` |
| Relatar problema técnico na sala | Mensagem enviada à outra pessoa pela caixa de mensagens e aviso "Aviso enviado" na tela | appointments_flow_test — patient reports a technical problem from the video room; `test/controllers/*/technical_issues_controller_test.rb` |
| Cancelar pela sala de vídeo (paciente) | Modal de confirmação e consulta cancelada | patient video_rooms_controller_test — offers to report a problem and to cancel |
| Cartões do painel | Paciente: "Ver perfil" e "Mensagem". Psicólogo: "Mensagem" com contador de mensagens novas | dashboard_controller_test das duas áreas |
| Entrar por outro aparelho | O anterior sai e a chamada continua no novo | video_room_test |
| Sala fora do horário | Liberada pelo botão "Entrar agora para testar" | `test/controllers/*/video_rooms_controller_test.rb` |

## 6. Perfil e foto

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Enquadrar a foto | Ao escolher a imagem aparece um círculo: arrastar posiciona o rosto, o zoom aproxima; vai para o servidor só o recorte | appointments_flow_test — patient frames the photo before uploading; `test/javascript/photo_cropper_controller_test.mjs` |
| Enviar foto JPG/PNG/WEBP até 5 MB | Foto aparece no perfil e nos cartões | appointments_flow_test — professional uploads a photo and an invalid file shows a warning |
| Arquivo que não é imagem ou maior que 5 MB | Aviso na tela, sem erro | o mesmo teste; `test/validators/photo_validator_test.rb`; profiles_controller_test — rejects a file that is not an image |
| Objetivos terapêuticos | Aparecem no painel e no perfil do paciente | `test/controllers/patient_area/dashboard_controller_test.rb` |

## 7. Horários de atendimento do psicólogo

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Abrir "Horários" no menu | Os 7 dias, com início, fim, almoço, duração da sessão e intervalo | `test/controllers/professional_area/schedules_controller_test.rb` |
| Mudar qualquer campo | "Horários oferecidos" mostra na hora a lista que o paciente vai ver | appointments_flow_test — professional opens schedule settings from the menu and previews available times; `test/javascript/schedule_day_controller_test.mjs` |
| Sem almoço | Deixar os dois campos de almoço vazios | schedules_controller_test — opens a day that had no hours |
| Almoço fora do expediente | Aviso no próprio dia e nada é salvo | schedules_controller_test — shows the problem when the lunch is outside the working hours |
| Hora salva | Volta exatamente como digitada (sem deslocar pelo fuso) | professional_schedule_test — keeps the clock time typed in the form |

## 8. E-mails

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Solicitação, remarcação, aceite e cancelamento | E-mail para a outra parte | `test/mailers/appointment_mailer_test.rb`, `test/interactors/appointments/*` |

O envio só acontece com `SMTP_ADDRESS` configurado no `.env` do servidor.
Sem isso o sistema funciona normalmente e nenhum e-mail sai.

## 9. Páginas públicas

| Caso | Resultado esperado | Teste automático |
|---|---|---|
| Política de Privacidade (`/privacidade`) e Termos de Uso (`/termos`) | Abrem sem login, a partir do rodapé e do cadastro | appointments_flow_test — privacy and terms links open the public pages; `test/controllers/privacy_policies_controller_test.rb`, `terms_controller_test.rb` |
