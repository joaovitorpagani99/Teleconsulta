# Render Production

## Banco de producao

`config/database.yml` usa:

- `DATABASE_URL`
- `CACHE_DATABASE_URL`
- `QUEUE_DATABASE_URL`
- `CABLE_DATABASE_URL`

Se necessario simplificar na Render, `CACHE_DATABASE_URL`, `QUEUE_DATABASE_URL` e `CABLE_DATABASE_URL` podem apontar para o mesmo banco de `DATABASE_URL`.

## Variaveis importantes

- `SECRET_KEY_BASE`
- `APP_HOST`
- `DATABASE_URL`
- `CACHE_DATABASE_URL`
- `QUEUE_DATABASE_URL`
- `CABLE_DATABASE_URL`

Para WebRTC em redes diferentes, configurar tambem:

- `TURN_URL`
- `TURN_USERNAME`
- `TURN_CREDENTIAL`

Sem TURN, e comum audio funcionar e video falhar em algumas combinacoes de rede/NAT.

## Puma e Solid Queue

- `config/puma.rb` so ativa `plugin :solid_queue` se `SOLID_QUEUE_IN_PUMA == "1"`.
- Na Render free, deixar `SOLID_QUEUE_IN_PUMA` vazio, ausente ou `0`, a menos que exista motivo claro para ativar.
- Isso evita falhas vistas com o plugin do Solid Queue em producao.

## Cable

- `config/cable.yml` usa `solid_cable` em producao, conectado ao banco `cable`.
- Se `/cable` conecta mas a midia nao fecha, o problema tende a estar em WebRTC/TURN, nao no subscription em si.

## Seeds

- `db/seeds.rb` cria profissionais demo e agenda padrao.
- Em ambiente sem shell, considerar rodar seed temporariamente pela estrategia de deploy escolhida antes de voltar o start command ao normal.

## Diagnostico rapido de video

1. Confirmar que as duas pontas conectaram em `/cable`.
2. Confirmar que ambas entraram na mesma sala de consulta.
3. Confirmar permissao de camera e microfone.
4. Se houver audio sem video, suspeitar de TURN ausente ou negociacao WebRTC instavel.
5. Se houver problema de deploy na Render, revisar tambem se a versao nova do JS foi publicada e se o navegador foi recarregado sem cache.
